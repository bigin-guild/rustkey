//! macOS virtual keycodes (US layout) to the keys the engine understands.

use rustkey_engine::Key;

/// The engine key for a captured keycode; `None` means the shell forwards the
/// event and the current word ends.
pub(crate) fn key_for(keycode: u16) -> Option<Key> {
    Some(match keycode {
        0 => Key::Char('a'),
        1 => Key::Char('s'),
        2 => Key::Char('d'),
        3 => Key::Char('f'),
        4 => Key::Char('h'),
        5 => Key::Char('g'),
        6 => Key::Char('z'),
        7 => Key::Char('x'),
        8 => Key::Char('c'),
        9 => Key::Char('v'),
        11 => Key::Char('b'),
        12 => Key::Char('q'),
        13 => Key::Char('w'),
        14 => Key::Char('e'),
        15 => Key::Char('r'),
        16 => Key::Char('y'),
        17 => Key::Char('t'),
        31 => Key::Char('o'),
        32 => Key::Char('u'),
        34 => Key::Char('i'),
        35 => Key::Char('p'),
        37 => Key::Char('l'),
        38 => Key::Char('j'),
        40 => Key::Char('k'),
        45 => Key::Char('n'),
        46 => Key::Char('m'),
        36 | 76 => Key::Enter,
        49 => Key::Space,
        51 => Key::Backspace,
        53 => Key::Escape,
        _ => return None,
    })
}

/// Digit and punctuation keys: they type a character that cannot be part of a
/// word, so they end it the way Space does (prd.md § 5.2, § 6.1).
pub(crate) fn ends_word(keycode: u16) -> bool {
    matches!(
        keycode,
        18..=23 | 25 | 26 | 28 | 29 | 24 | 27 | 30 | 33 | 39 | 41 | 42 | 43 | 44 | 47 | 50
    )
}
