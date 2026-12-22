//! Learned words with marks keep the word as shown at word end.

use std::ffi::CStr;
use std::sync::{Mutex, MutexGuard};

use rustkey_ffi::{
    vietkey_add_learned_word, vietkey_clear_learned_words, vietkey_init,
    vietkey_render_keys, vietkey_set_input_method,
};

const A: u16 = 0;
const E: u16 = 14;
const R: u16 = 15;
const O: u16 = 31;
const M: u16 = 46;
const W: u16 = 13;
const S: u16 = 1;
const PERIOD: u16 = 47;
const SPACE: u16 = 49;

mod common;
use common::Field;

static TEST_LOCK: Mutex<()> = Mutex::new(());

fn lock() -> MutexGuard<'static, ()> {
    TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner())
}

fn typed(text: &str) -> String {
    let mut field = Field::default();
    for ch in text.chars() {
        let keycode = match ch {
            'a' => A,
            'e' => E,
            'r' => R,
            'o' => O,
            'm' => M,
            'w' => W,
            's' => S,
            '.' => PERIOD,
            ' ' => SPACE,
            other => panic!("no keycode for {other}"),
        };
        field.press(keycode, 0, Some(ch));
    }
    field.text
}

fn render(keys: &std::ffi::CStr) -> Option<String> {
    let text = unsafe { vietkey_render_keys(keys.as_ptr()) };
    (!text.is_null()).then(|| unsafe { CStr::from_ptr(text) }.to_str().expect("UTF-8").to_owned())
}

#[test]
fn a_learned_word_with_marks_keeps_its_rendering() {
    let _guard = lock();
    vietkey_init(0);
    assert_eq!(typed("aar "), "aar ", "without the learned word, aar restores");
    unsafe { vietkey_add_learned_word(c"ẩ".as_ptr()) };
    assert_eq!(typed("aar "), "ẩ ");
}

#[test]
fn a_learned_word_with_marks_changes_no_other_word() {
    let _guard = lock();
    vietkey_init(0);
    unsafe {
        vietkey_add_learned_word(c"ẩ".as_ptr());
        vietkey_add_learned_word(c"rows".as_ptr());
    }
    assert_eq!(typed("aar "), "ẩ ");
    assert_eq!(typed("more "), "more ");
    assert_eq!(typed("rows "), "rows ");
    vietkey_clear_learned_words();
    assert_eq!(typed("aar "), "aar ");
}

#[test]
fn render_keys_gives_the_word_the_keys_type() {
    let _guard = lock();
    vietkey_init(0);
    assert_eq!(render(c"eer").as_deref(), Some("ể"));
    assert_eq!(render(c"abc").as_deref(), Some("abc"));
    vietkey_set_input_method(1);
    assert_eq!(render(c"e63").as_deref(), Some("ể"));
    vietkey_set_input_method(0);
    assert!(unsafe { vietkey_render_keys(std::ptr::null()) }.is_null());
    assert!(render(c"\xff").is_none());
}
