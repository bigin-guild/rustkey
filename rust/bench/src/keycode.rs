const SHIFT: u64 = 1 << 17;

// US ANSI virtual keycodes (Carbon `kVK_ANSI_*`), with Shift for capitals.
pub fn keycode(ch: char) -> Option<(u16, u64)> {
    let lower = ch.to_ascii_lowercase();
    let code = match lower {
        'a' => 0, 's' => 1, 'd' => 2, 'f' => 3, 'h' => 4, 'g' => 5, 'z' => 6, 'x' => 7,
        'c' => 8, 'v' => 9, 'b' => 11, 'q' => 12, 'w' => 13, 'e' => 14, 'r' => 15,
        'y' => 16, 't' => 17, '1' => 18, '2' => 19, '3' => 20, '4' => 21, '6' => 22,
        '5' => 23, '9' => 25, '7' => 26, '8' => 28, '0' => 29, 'o' => 31, 'u' => 32,
        'i' => 34, 'p' => 35, 'l' => 37, 'j' => 38, 'k' => 40, ',' => 43, 'n' => 45,
        'm' => 46, '.' => 47, ' ' => 49,
        _ => return None,
    };
    let flags = if ch.is_ascii_uppercase() { SHIFT } else { 0 };
    Some((code, flags))
}
