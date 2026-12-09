//! A kept word survives a tone style change and leaves shortcuts on its keys working.

use std::ffi::CStr;
use std::sync::{Mutex, MutexGuard};

use rustkey_ffi::{
    VietkeyAction, vietkey_add_learned_word, vietkey_init, vietkey_process_key, vietkey_set_abbreviations,
    vietkey_set_tone_style,
};

const A: u16 = 0;
const D: u16 = 2;
const C: u16 = 8;
const B: u16 = 11;
const R: u16 = 15;
const O: u16 = 31;
const SPACE: u16 = 49;

static TEST_LOCK: Mutex<()> = Mutex::new(());

fn lock() -> MutexGuard<'static, ()> {
    TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner())
}

/// The focused field after `keys`: a passed key is inserted by the app, a
/// replacement is `backspaces` deletions plus `text`.
fn typed(keys: &[(u16, char)]) -> String {
    let mut screen = String::new();
    for &(keycode, ch) in keys {
        let result = vietkey_process_key(keycode, 0, 0);
        if result.action != VietkeyAction::PassThrough {
            let keep = screen.chars().count().saturating_sub(result.backspaces);
            screen = screen.chars().take(keep).collect();
            if !result.text.is_null() {
                screen.push_str(unsafe { CStr::from_ptr(result.text) }.to_str().expect("UTF-8"));
            }
        }
        if result.action != VietkeyAction::Replace {
            screen.push(ch);
        }
    }
    screen
}

const BOAR: [(u16, char); 5] = [(B, 'b'), (O, 'o'), (A, 'a'), (R, 'r'), (SPACE, ' ')];

#[test]
fn a_kept_word_still_matches_after_the_tone_style_changes() {
    let _guard = lock();
    vietkey_init(1);
    assert_eq!(typed(&BOAR), "boar ", "boar is an English word that restores");
    unsafe { vietkey_add_learned_word(c"boả".as_ptr()) };
    assert_eq!(typed(&BOAR), "boả ");
    vietkey_set_tone_style(0);
    assert_eq!(typed(&BOAR), "bỏa ", "the kept word in the old style");
}

#[test]
fn a_kept_word_leaves_a_shortcut_on_its_keys_expanding() {
    let _guard = lock();
    vietkey_init(0);
    assert_eq!(unsafe { vietkey_set_abbreviations(c"ddc\tđược".as_ptr()) }, 0);
    unsafe { vietkey_add_learned_word(c"đc".as_ptr()) };
    let shown = typed(&[(D, 'd'), (D, 'd'), (C, 'c'), (SPACE, ' ')]);
    unsafe { vietkey_set_abbreviations(std::ptr::null()) };
    assert_eq!(shown, "được ");
}
