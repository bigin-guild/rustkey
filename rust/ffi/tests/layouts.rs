//! Keys typed on non-US layouts arrive with the character the layout prints.

use std::ffi::CStr;
use std::sync::{Mutex, MutexGuard};
use std::time::Instant;

use rustkey_ffi::{VietkeyAction, vietkey_init, vietkey_process_char};

static TEST_LOCK: Mutex<()> = Mutex::new(());

fn lock() -> MutexGuard<'static, ()> {
    TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner())
}

const OLD_STYLE: i32 = 0;
const SPACE: u16 = 49;

// AZERTY keycodes (the US positions) for the letters it prints.
fn azerty(letter: char) -> u16 {
    match letter {
        'a' => 12, // US q
        'z' => 13, // US w
        'q' => 0,  // US a
        'w' => 6,  // US z
        'm' => 41, // US ;
        'v' => 9,
        'i' => 34,
        'e' => 14,
        'j' => 38,
        't' => 17,
        'o' => 31,
        'n' => 45,
        's' => 1,
        _ => panic!("no AZERTY keycode for {letter}"),
    }
}

// Applies each key as the shell would, on a field that starts empty.
fn type_chars(keys: &[(u16, char)]) -> (String, Vec<VietkeyAction>) {
    let mut field = String::new();
    let mut actions = Vec::new();
    for &(keycode, ch) in keys {
        let result = vietkey_process_char(keycode, ch as u32, 0, 0);
        actions.push(result.action);
        if result.action != VietkeyAction::PassThrough {
            let keep = field.chars().count().saturating_sub(result.backspaces);
            field = field.chars().take(keep).collect();
            if !result.text.is_null() {
                field.push_str(unsafe { CStr::from_ptr(result.text) }.to_str().unwrap());
            }
        }
        if result.action != VietkeyAction::Replace {
            field.push(if keycode == SPACE { ' ' } else { ch });
        }
    }
    (field, actions)
}

fn word(text: &str) -> Vec<(u16, char)> {
    text.chars().map(|ch| (azerty(ch), ch)).collect()
}

#[test]
fn azerty_letters_type_vietnamese() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);
    assert_eq!(type_chars(&word("vieejt")).0, "việt");

    vietkey_init(OLD_STYLE);
    assert_eq!(type_chars(&word("aa")).0, "â", "AZERTY's a key twice");
}

#[test]
fn a_non_ascii_letter_passes_and_ends_the_word() {
    let _guard = lock();
    for other in ['é', 'ç', 'д'] {
        vietkey_init(OLD_STYLE);
        let mut keys = word("vieej");
        keys.push((19, other));
        keys.extend(word("s"));
        let (field, actions) = type_chars(&keys);
        assert_eq!(actions[5], VietkeyAction::PassThrough, "{other} must pass through");
        assert_eq!(field, format!("việ{other}s"), "{other} must end the word");
    }
}

#[test]
fn a_digit_or_punctuation_character_ends_the_word() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);
    // `test` renders `tét` and is restored when the word ends.
    let mut keys = word("test");
    keys.push((43, ','));
    let (field, actions) = type_chars(&keys);
    assert_eq!(actions[4], VietkeyAction::ReplaceAndPass);
    assert_eq!(field, "test,");

    vietkey_init(OLD_STYLE);
    let mut keys = word("vieej");
    keys.push((18, '1'));
    keys.extend(word("s"));
    assert_eq!(type_chars(&keys).0, "việ1s");
}

#[test]
fn no_character_falls_back_to_the_us_keycode() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);
    let us: Vec<(u16, char)> = [(9, 'v'), (34, 'i'), (14, 'e'), (14, 'e'), (38, 'j'), (17, 't')].to_vec();
    let mut field = String::new();
    for (keycode, letter) in us {
        let result = vietkey_process_char(keycode, 0, 0, 0);
        if result.action == VietkeyAction::PassThrough {
            field.push(letter);
        } else {
            let keep = field.chars().count().saturating_sub(result.backspaces);
            field = field.chars().take(keep).collect();
            field.push_str(unsafe { CStr::from_ptr(result.text) }.to_str().unwrap());
        }
    }
    assert_eq!(field, "việt");
}

#[test]
fn characters_stay_within_the_key_budget() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);
    let keys = word("vieejt");
    let count = 100_000;
    let start = Instant::now();
    for i in 0..count {
        if i % keys.len() == 0 {
            vietkey_process_char(SPACE, ' ' as u32, 0, 0);
        }
        let (keycode, ch) = keys[i % keys.len()];
        vietkey_process_char(keycode, ch as u32, 0, 0);
    }
    let per_key_ms = start.elapsed().as_secs_f64() * 1000.0 / count as f64;
    assert!(per_key_ms < 1.0, "{per_key_ms:.4} ms per key");

    // The measured keys did the real work, not a pass-through.
    vietkey_init(OLD_STYLE);
    assert_eq!(type_chars(&keys).0, "việt");
}

#[test]
fn a_shortcut_after_a_layout_period_does_not_expand() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);
    // AZERTY prints `;` on the US `,` key and `.` with Shift: the US key would be `<`.
    vietkey_process_char(43, '.' as u32, 1 << 17, 0);
    let (_, actions) = type_chars(&[(azerty('v'), 'v'), (azerty('n'), 'n'), (SPACE, ' ')]);
    assert_eq!(actions.last(), Some(&VietkeyAction::PassThrough), "vn after . stays vn");
    vietkey_process_char(43, ';' as u32, 0, 0);
    let (_, actions) = type_chars(&[(azerty('v'), 'v'), (azerty('n'), 'n'), (SPACE, ' ')]);
    assert_ne!(actions.last(), Some(&VietkeyAction::PassThrough), "vn after ; expands");
}
