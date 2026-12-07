//! A replacement reports the characters at the start of the word it leaves
//! alone, so the shell retypes only what changed and the caret moves forward.

use std::ffi::CStr;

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
fn replacements_report_the_kept_prefix() {
    vietkey_init(OLD_STYLE);
    for key in [V, I, E] {
        press(key);
    }
    assert_eq!(press(E), (VietkeyAction::Replace, 3, 2, "viê".to_owned()));
    assert_eq!(press(J), (VietkeyAction::Replace, 3, 2, "việ".to_owned()));
    assert_eq!(press(ESCAPE), (VietkeyAction::Replace, 3, 2, "vieej".to_owned()));

    vietkey_init(OLD_STYLE);
    press(D);
    assert_eq!(press(D), (VietkeyAction::Replace, 1, 0, "đ".to_owned()));

    vietkey_init(OLD_STYLE);
    for key in [T, E, X, T] {
        press(key);
    }
    assert_eq!(press(SPACE), (VietkeyAction::ReplaceAndPass, 3, 1, "text".to_owned()));
}
