//! The Quick Telex and Quick consonants settings through the C ABI, against a
//! model of the text field.

use std::ffi::CStr;
use std::sync::{Mutex, MutexGuard};

use rustkey_ffi::{
    VietkeyAction, vietkey_init, vietkey_process_key, vietkey_set_quick_consonants, vietkey_set_quick_telex,
};

const SPACE: u16 = 49;

static TEST_LOCK: Mutex<()> = Mutex::new(());

fn lock() -> MutexGuard<'static, ()> {
    TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner())
}

/// What a text field shows after `keys` (US keycodes for lowercase letters and space).
fn typed(keys: &str) -> String {
    let mut text = String::new();
    for ch in keys.chars() {
        let code = match ch {
            'a' => 0,
            'c' => 8,
            'f' => 3,
            'g' => 5,
            'o' => 31,
            's' => 1,
            't' => 17,
            'i' => 34,
            'h' => 4,
            ' ' => SPACE,
            _ => panic!("no keycode for {ch:?}"),
        };
        let result = vietkey_process_key(code, 0, 0);
        if result.action != VietkeyAction::PassThrough {
            let keep = text.chars().count().saturating_sub(result.backspaces);
            text = text.chars().take(keep).collect();
            if !result.text.is_null() {
                text.push_str(unsafe { CStr::from_ptr(result.text) }.to_str().expect("UTF-8"));
            }
        }
        if result.action != VietkeyAction::Replace {
            text.push(ch);
        }
    }
    text
}

#[test]
fn ac_004_the_setting_reaches_every_word() {
    let _guard = lock();
    vietkey_init(0);
    assert_eq!(typed("ccos "), "ccos ", "Quick Telex is on after init");

    vietkey_set_quick_telex(1);
    assert_eq!(typed("ccos ttooi "), "chó thôi ", "on, every word");

    vietkey_set_quick_telex(0);
    assert_eq!(typed("ccos "), "ccos ", "off again");
}

#[test]
fn ac_005_quick_consonants_reach_every_word() {
    let _guard = lock();
    vietkey_init(0);
    assert_eq!(typed("fas "), "fas ", "Quick consonants are on after init");

    vietkey_set_quick_consonants(1);
    assert_eq!(typed("fas hoag "), "phá hoang ", "on, every word");

    vietkey_set_quick_consonants(0);
    assert_eq!(typed("fas "), "fas ", "off again");
}
