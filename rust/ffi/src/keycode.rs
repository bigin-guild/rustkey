//! macOS virtual keycodes and layout characters to the keys the engine understands.

use rustkey_engine::Key;

/// What a captured key means for the word.
pub(crate) enum Input {
    Key(Key),
    /// A top-row digit: a VNI mark key, or a word end in Telex.
    Digit(char),
    /// Punctuation, or a shifted digit: it ends the word the way Space does.
    EndsWord,
    /// Anything else: the word ends and the key passes untouched.
    Other,
}

/// The input for a keycode on the US layout, where Shift turns a digit into
/// a symbol (`!`).
pub(crate) fn input_for(keycode: u16, shifted: bool) -> Input {
    if let Some(digit) = digit_for(keycode) {
        return if shifted { Input::EndsWord } else { Input::Digit(digit) };
    }
    match key_for(keycode) {
        Some(key) => Input::Key(key),
        None if ends_word(keycode) => Input::EndsWord,
        None => Input::Other,
    }
}

/// True for `.`, `!` and `?`, the marks that can end a sentence: the layout's
/// character when known, else the US key (`!` and `?` with Shift).
pub(crate) fn is_sentence_mark(keycode: u16, ch: u32, shifted: bool) -> bool {
    if ch != 0 && !matches!(keycode, 36 | 49 | 51 | 53 | 66..=92) {
        return matches!(char::from_u32(ch), Some('.' | '!' | '?'));
    }
    matches!((keycode, shifted), (47 | 65, false) | (18, true) | (44, true))
}

/// The key's character when it is `.`, `@`, `/`, `\`, `:`, `-`, `_`, `=`, `&`,
/// `?` or `#`, which join the parts of a domain, path, URL or email address:
/// the layout's character when known, else the US key's.
pub(crate) fn joining_char(keycode: u16, ch: u32, shifted: bool) -> Option<char> {
    if ch != 0 && !matches!(keycode, 36 | 49 | 51 | 53 | 66..=92) {
        return char::from_u32(ch).filter(|c| matches!(c, '.' | '@' | '/' | '\\' | ':' | '-' | '_' | '=' | '&' | '?' | '#'));
    }
    Some(match (keycode, shifted) {
        (47 | 65, false) => '.',
        (44, false) | (75, _) => '/',
        (42, false) => '\\',
        (41, true) => ':',
        (19, true) => '@',
        (27, false) | (78, _) => '-',
        (27, true) => '_',
        (24, false) | (81, _) => '=',
        (26, true) => '&',
        (44, true) => '?',
        (20, true) => '#',
        _ => return None,
    })
}

/// The input for the character the active layout prints on `keycode`, so
/// AZERTY or Dvorak letters reach the engine as typed. Space, Return,
/// Backspace, Escape and the keypad are the same keys on every layout; 0 (no
/// layout data) reads the keycode as US.
pub(crate) fn input_for_char(keycode: u16, ch: u32, shifted: bool) -> Input {
    if ch == 0 || matches!(keycode, 36 | 49 | 51 | 53 | 65..=92) {
        return input_for(keycode, shifted);
    }
    match char::from_u32(ch) {
        Some(c) if c.is_ascii_alphabetic() => Input::Key(Key::Char(c.to_ascii_lowercase())),
        Some(c) if c.is_ascii_digit() => Input::Digit(c),
        Some(c) if c.is_ascii_punctuation() => Input::EndsWord,
        _ => Input::Other,
    }
}

/// The engine key for a captured keycode; `None` means the shell forwards the
/// event and the current word ends.
fn key_for(keycode: u16) -> Option<Key> {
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

// The US top row's digits; the keypad is not here.
fn digit_for(keycode: u16) -> Option<char> {
    Some(match keycode {
        18 => '1',
        19 => '2',
        20 => '3',
        21 => '4',
        23 => '5',
        22 => '6',
        26 => '7',
        28 => '8',
        25 => '9',
        29 => '0',
        _ => return None,
    })
}

/// Punctuation keys: they type a character that cannot be part of a word, so
/// they end it the way Space does (prd.md § 5.2, § 6.1).
fn ends_word(keycode: u16) -> bool {
    matches!(keycode, 24 | 27 | 30 | 33 | 39 | 41 | 42 | 43 | 44 | 47 | 50)
}
