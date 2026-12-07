//! A replacement reports the characters at the start of the word it leaves
//! alone, so the shell retypes only what changed and the caret moves forward.

use std::ffi::CStr;
use std::sync::{Mutex, MutexGuard};

use rustkey_ffi::{VietkeyAction, vietkey_init, vietkey_process_key};

const OLD_STYLE: i32 = 0;

const D: u16 = 2;
const E: u16 = 14;
const I: u16 = 34;
const J: u16 = 38;
const T: u16 = 17;
const V: u16 = 9;
const X: u16 = 7;
const SPACE: u16 = 49;
const ESCAPE: u16 = 53;

// The engine is global state, and the tests run on parallel threads.
static TEST_LOCK: Mutex<()> = Mutex::new(());

fn start(keys: &[u16]) -> MutexGuard<'static, ()> {
    let guard = TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    vietkey_init(OLD_STYLE);
    for &key in keys {
        press(key);
    }
    guard
}

fn press(keycode: u16) -> (VietkeyAction, usize, usize, String) {
    let result = vietkey_process_key(keycode, 0, 0);
    let text = if result.text.is_null() {
        String::new()
    } else {
        unsafe { CStr::from_ptr(result.text) }.to_str().unwrap().to_owned()
    };
    (result.action, result.backspaces, result.kept, text)
}

#[test]
fn a_mark_keeps_the_letters_before_it() {
    let _guard = start(&[V, I, E]);
    assert_eq!(press(E), (VietkeyAction::Replace, 3, 2, "viê".to_owned()));
}

#[test]
fn a_tone_keeps_the_letters_before_its_vowel() {
    let _guard = start(&[V, I, E, E]);
    assert_eq!(press(J), (VietkeyAction::Replace, 3, 2, "việ".to_owned()));
}

#[test]
fn escape_keeps_the_letters_it_restores_unchanged() {
    let _guard = start(&[V, I, E, E, J]);
    assert_eq!(press(ESCAPE), (VietkeyAction::Replace, 3, 2, "vieej".to_owned()));
}

#[test]
fn a_changed_first_letter_keeps_nothing() {
    let _guard = start(&[D]);
    assert_eq!(press(D), (VietkeyAction::Replace, 1, 0, "đ".to_owned()));
}

#[test]
fn an_english_restore_keeps_the_letters_before_the_change() {
    let _guard = start(&[T, E, X, T]);
    assert_eq!(press(SPACE), (VietkeyAction::ReplaceAndPass, 3, 1, "text".to_owned()));
}
