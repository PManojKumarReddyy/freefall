//! Microphone PCM packaging for Windows push-to-talk (WIN-VOICE).
//!
//! Live WASAPI capture is behind `cfg(windows)` and needs the CI MSVC linker.
//! Fixture WAV packaging is pure Rust and tested on any host.

/// 16-bit mono PCM samples at 16 kHz, little-endian, as the brain STT path expects.
pub const PTT_SAMPLE_RATE: u32 = 16_000;

/// WAV header + PCM payload size check for a fixture used in unit tests.
pub fn pcm_from_wav(bytes: &[u8]) -> Result<Vec<i16>, String> {
    if bytes.len() < 44 {
        return Err("wav too short".into());
    }
    if &bytes[0..4] != b"RIFF" || &bytes[8..12] != b"WAVE" {
        return Err("not a RIFF/WAVE".into());
    }
    // Find "data" chunk.
    let mut i = 12usize;
    while i + 8 <= bytes.len() {
        let id = &bytes[i..i + 4];
        let size = u32::from_le_bytes(bytes[i + 4..i + 8].try_into().unwrap()) as usize;
        i += 8;
        if id == b"data" {
            let end = i.saturating_add(size).min(bytes.len());
            let pcm = &bytes[i..end];
            if pcm.len() % 2 != 0 {
                return Err("odd pcm length".into());
            }
            let samples = pcm
                .chunks_exact(2)
                .map(|c| i16::from_le_bytes([c[0], c[1]]))
                .collect();
            return Ok(samples);
        }
        i = i.saturating_add(size);
    }
    Err("no data chunk".into())
}

/// Silence of `ms` milliseconds at [`PTT_SAMPLE_RATE`].
pub fn silence_pcm(ms: u32) -> Vec<i16> {
    let n = (PTT_SAMPLE_RATE as u64 * ms as u64 / 1000) as usize;
    vec![0; n]
}

/// True when the utterance is empty enough that no task should start.
pub fn is_silence(samples: &[i16], threshold: i16) -> bool {
    samples.iter().all(|s| s.abs() < threshold)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn tiny_wav(pcm: &[i16]) -> Vec<u8> {
        let data_size = (pcm.len() * 2) as u32;
        let mut out = Vec::new();
        out.extend_from_slice(b"RIFF");
        out.extend_from_slice(&(36 + data_size).to_le_bytes());
        out.extend_from_slice(b"WAVE");
        out.extend_from_slice(b"fmt ");
        out.extend_from_slice(&16u32.to_le_bytes());
        out.extend_from_slice(&1u16.to_le_bytes()); // PCM
        out.extend_from_slice(&1u16.to_le_bytes()); // mono
        out.extend_from_slice(&PTT_SAMPLE_RATE.to_le_bytes());
        out.extend_from_slice(&(PTT_SAMPLE_RATE * 2).to_le_bytes());
        out.extend_from_slice(&2u16.to_le_bytes());
        out.extend_from_slice(&16u16.to_le_bytes());
        out.extend_from_slice(b"data");
        out.extend_from_slice(&data_size.to_le_bytes());
        for s in pcm {
            out.extend_from_slice(&s.to_le_bytes());
        }
        out
    }

    #[test]
    fn fixture_wav_round_trips_pcm() {
        let pcm = vec![0, 100, -100, 0];
        let wav = tiny_wav(&pcm);
        assert_eq!(pcm_from_wav(&wav).unwrap(), pcm);
    }

    #[test]
    fn silence_skips_task() {
        assert!(is_silence(&silence_pcm(100), 50));
        assert!(!is_silence(&[0, 0, 400], 50));
    }
}
