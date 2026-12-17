//! Overlay IPC stubs for WIN-OVL (geometry helpers). Full layered HWND path is GUI-side.
pub fn map_point_dpi(x: i32, y: i32, dpi: u32) -> (i32, i32) {
    let scale = dpi as f64 / 96.0;
    (((x as f64) * scale).round() as i32, ((y as f64) * scale).round() as i32)
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn dpi_125_maps() {
        assert_eq!(map_point_dpi(100, 50, 120), (125, 62));
    }
}
