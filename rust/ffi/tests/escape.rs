//! Escape and word-boundary behaviour.

use std::ffi::CStr;
use std::sync::{Mutex, MutexGuard};

use rustkey_ffi::{VietkeyAction, vietkey_init, vietkey_process_key};

const OLD_STYLE: i32 = 0;

const A: u16 = 0;
const S: u16 = 1;
const F: u16 = 3;
const H: u16 = 4;
const X: u16 = 7;
const V: u16 = 9;
const Q: u16 = 12;
const E: u16 = 14;
const T: u16 = 17;
const O: u16 = 31;
const U: u16 = 32;
const I: u16 = 34;
const J: u16 = 38;
const N: u16 = 45;
const SPACE: u16 = 49;
const BACKSPACE: u16 = 51;
const ESCAPE: u16 = 53;

static TEST_LOCK: Mutex<()> = Mutex::new(());

fn lock() -> MutexGuard<'static, ()> {
    TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner())
}

fn process(keycode: u16) -> (bool, Option<String>, usize) {
    let result = vietkey_process_key(keycode, 0, 0);
    let text = if result.text.is_null() {
        None
    } else {
        Some(
            unsafe { CStr::from_ptr(result.text) }
                .to_str()
                .expect("the FFI returns UTF-8")
                .to_owned(),
        )
    };
    (
        result.action == VietkeyAction::Replace,
        text,
        result.backspaces,
    )
}

#[test]
fn escape_with_no_word_passes_through() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);
    let (replace, text, backspaces) = process(ESCAPE);
    assert!(!replace, "Escape was consumed with nothing to restore");
    assert!(text.is_none());
    assert_eq!(backspaces, 0);
}

#[test]
fn escape_after_an_untransformed_word_passes_through() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);
    for keycode in [X, I, N] {
        process(keycode);
    }
    let (replace, _, _) = process(ESCAPE);
    assert!(!replace, "Escape was consumed although `xin` renders as typed");

    // The word ended, so the next letter starts cleanly.
    let (replace, text, _) = process(S);
    assert!(!replace);
    assert!(text.is_none());
}

#[test]
fn escape_restores_a_key_that_changed_nothing() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);
    // `qu` + the tone key `s`: the s is consumed but changes nothing visible,
    // so Escape must still restore the raw keys including it.
    for keycode in [Q, U, S] {
        process(keycode);
    }
    let (replace, text, backspaces) = process(ESCAPE);
    assert!(replace);
    assert_eq!(text.as_deref(), Some("qus"));
    assert_eq!(backspaces, 2);
}

#[test]
fn escape_after_backspace_makes_raw_keys_match_passes_through() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);
    for keycode in [H, O, A, F] {
        process(keycode);
    }
    process(BACKSPACE);
    // Backspace recomputed `hòa` to `hoa`, so the raw keys now match the word.
    let (replace, _, _) = process(ESCAPE);
    assert!(!replace, "Escape was consumed although raw keys match the word");
}

#[test]
fn escape_restores_every_key_after_a_trailing_pass_through() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);
    // `vieejt`: the final `t` passes through, so the raw keys and the word are
    // no longer the same length when Escape restores.
    for keycode in [V, I, E, E, J, T] {
        process(keycode);
    }
    let (replace, text, backspaces) = process(ESCAPE);
    assert!(replace);
    assert_eq!(text.as_deref(), Some("vieejt"));
    assert_eq!(backspaces, 4);
}

#[test]
fn a_word_boundary_drops_the_previous_word() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);
    for keycode in [V, I, E, E, J] {
        process(keycode);
    }
    process(SPACE);
    // Escape after the boundary must see an empty word, never the ended one.
    let (replace, text, _) = process(ESCAPE);
    assert!(!replace);
    assert!(text.is_none());
}
