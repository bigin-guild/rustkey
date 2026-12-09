//! Learned words with marks keep the word as shown at word end.

use std::ffi::CStr;
use std::sync::{Mutex, MutexGuard};

use rustkey_ffi::{
    VietkeyAction, vietkey_add_learned_word, vietkey_clear_learned_words, vietkey_init, vietkey_process_key,
    vietkey_render_keys, vietkey_set_capitalize_sentences, vietkey_set_input_method,
};

const E: u16 = 14;
const R: u16 = 15;
const O: u16 = 31;
const M: u16 = 46;
const W: u16 = 13;
const S: u16 = 1;
const PERIOD: u16 = 47;
const SPACE: u16 = 49;
const BACKSPACE: u16 = 51;

static TEST_LOCK: Mutex<()> = Mutex::new(());

fn lock() -> MutexGuard<'static, ()> {
    TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner())
}

/// The focused field: a passed key is inserted by the app, a replacement is
/// `backspaces` deletions plus `text`.
#[derive(Default)]
struct Screen {
    text: String,
}

impl Screen {
    fn press(&mut self, keycode: u16, typed: char) {
        let result = vietkey_process_key(keycode, 0, 0);
        if result.action != VietkeyAction::PassThrough {
            let keep = self.text.chars().count().saturating_sub(result.backspaces);
            self.text = self.text.chars().take(keep).collect();
            if !result.text.is_null() {
                self.text.push_str(unsafe { CStr::from_ptr(result.text) }.to_str().expect("UTF-8"));
            }
        }
        if result.action != VietkeyAction::Replace {
            if keycode == BACKSPACE {
                self.text.pop();
            } else {
                self.text.push(typed);
            }
        }
    }

    fn type_text(&mut self, text: &str) -> &str {
        for ch in text.chars() {
            let keycode = match ch {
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
            self.press(keycode, ch);
        }
        &self.text
    }
}

fn typed(text: &str) -> String {
    Screen::default().type_text(text).to_owned()
}

fn render(keys: &std::ffi::CStr) -> Option<String> {
    let text = unsafe { vietkey_render_keys(keys.as_ptr()) };
    (!text.is_null()).then(|| unsafe { CStr::from_ptr(text) }.to_str().expect("UTF-8").to_owned())
}

#[test]
fn a_learned_word_with_marks_keeps_its_rendering() {
    let _guard = lock();
    vietkey_init(0);
    assert_eq!(typed("eer "), "eer ", "without the learned word, eer restores");
    unsafe { vietkey_add_learned_word(c"ể".as_ptr()) };
    assert_eq!(typed("eer "), "ể ");
}

#[test]
fn a_learned_word_with_marks_changes_no_other_word() {
    let _guard = lock();
    vietkey_init(0);
    unsafe {
        vietkey_add_learned_word(c"ể".as_ptr());
        vietkey_add_learned_word(c"rows".as_ptr());
    }
    assert_eq!(typed("eer "), "ể ");
    assert_eq!(typed("more "), "more ");
    assert_eq!(typed("rows "), "rows ");
    vietkey_clear_learned_words();
    assert_eq!(typed("eer "), "eer ");
}

#[test]
fn a_learned_word_with_marks_keeps_the_sentence_capital() {
    let _guard = lock();
    vietkey_init(0);
    vietkey_set_capitalize_sentences(1);
    unsafe { vietkey_add_learned_word(c"ể".as_ptr()) };
    let shown = typed("e. eer ");
    vietkey_set_capitalize_sentences(0);
    assert_eq!(shown, "e. Ể ");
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
