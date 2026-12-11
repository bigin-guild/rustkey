//! A kept word survives a tone style change and leaves shortcuts on its keys working.

use std::ffi::CStr;
use std::sync::{Mutex, MutexGuard};

use rustkey_ffi::{
    VietkeyAction, vietkey_add_learned_word, vietkey_init, vietkey_keys_type, vietkey_process_key,
    vietkey_set_abbreviations, vietkey_set_input_method, vietkey_set_quick_telex, vietkey_set_tone_style,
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
    typed_after(String::new(), keys)
}

fn typed_after(mut screen: String, keys: &[(u16, char)]) -> String {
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

const E: u16 = 14;
const T: u16 = 17;
const I: u16 = 34;
const V: u16 = 9;
const J: u16 = 38;

fn keys_type(keys: &std::ffi::CStr, word: &std::ffi::CStr) -> bool {
    (unsafe { vietkey_keys_type(keys.as_ptr(), word.as_ptr()) }) != 0
}

#[test]
fn keys_type_a_word_in_any_style_or_method() {
    let _guard = lock();
    vietkey_init(1);
    vietkey_set_input_method(1);
    assert!(keys_type(c"eer", c"ể"), "Telex keys, set to VNI");
    assert!(keys_type(c"e63", c"ể"), "VNI keys, set to VNI");
    vietkey_set_input_method(0);
    assert!(keys_type(c"e63", c"ể"), "VNI keys, set to Telex");
    assert!(keys_type(c"hoaf", c"hoà"), "new style, set to new");
    assert!(keys_type(c"hoaf", c"hòa"), "old style, set to new");
    vietkey_set_tone_style(0);
    assert!(keys_type(c"hoaf", c"hoà"), "new style, set to old");
    assert!(!keys_type(c"eer", c"ê"), "eer never types ê");
    assert!(!keys_type(c"abc", c"ábc"), "abc types no marks in any setting");
    assert_eq!(unsafe { vietkey_keys_type(std::ptr::null(), c"ể".as_ptr()) }, 0, "NULL keys");
    assert_eq!(unsafe { vietkey_keys_type(c"eer".as_ptr(), std::ptr::null()) }, 0, "NULL word");
    let invalid = [0xffu8, 0];
    assert_eq!(unsafe { vietkey_keys_type(invalid.as_ptr().cast(), c"ể".as_ptr()) }, 0, "invalid UTF-8");

    let started = typed(&[(V, 'v'), (I, 'i'), (E, 'e')]);
    assert!(keys_type(c"eer", c"ể"));
    let word = typed_after(started, &[(E, 'e'), (T, 't'), (J, 'j'), (SPACE, ' ')]);
    assert_eq!(word, "việt ", "the word being typed was disturbed");
}

#[test]
fn keys_type_follows_the_quick_telex_setting() {
    let _guard = lock();
    vietkey_init(1);
    assert!(keys_type(c"ccos", c"ccó"), "Quick Telex off");
    vietkey_set_quick_telex(1);
    assert!(keys_type(c"ccos", c"chó"), "the same keys, checked again after Quick Telex turned on");
    assert!(!keys_type(c"ccos", c"ccó"));
    vietkey_set_quick_telex(0);
}
