//! The "Escape gives back the typed keys" switch, through the C ABI.

use std::ffi::CStr;
use std::sync::{Mutex, MutexGuard};

use rustkey_ffi::{
    VietkeyAction, vietkey_escaped_keys, vietkey_init, vietkey_process_key, vietkey_set_capitalize_sentences,
    vietkey_set_escape_restores, vietkey_set_mode,
};

const COMMAND: u64 = 1 << 20;
const OPTION: u64 = 1 << 19;
const CONTROL: u64 = 1 << 18;
const ESCAPE: u16 = 53;

static TEST_LOCK: Mutex<()> = Mutex::new(());

fn lock() -> MutexGuard<'static, ()> {
    TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner())
}

/// "a. " typed with Capitalize sentences on: the next letter starts a sentence.
fn start_a_sentence(escape_restores: bool) {
    vietkey_init(0);
    vietkey_set_capitalize_sentences(1);
    vietkey_set_escape_restores(i32::from(escape_restores));
    for keycode in [0u16, 47, 49] {
        vietkey_process_key(keycode, 0, 0);
    }
}

/// What the engine answers to `b` typed next: "B" while the sentence capital is pending.
fn next_letter() -> String {
    let result = vietkey_process_key(11, 0, 0);
    let text = if result.text.is_null() {
        "b".to_owned()
    } else {
        unsafe { CStr::from_ptr(result.text) }.to_string_lossy().into_owned()
    };
    vietkey_set_capitalize_sentences(0);
    vietkey_set_escape_restores(1);
    text
}

#[test]
fn switch_off_plain_escape_passes_and_keeps_the_capital() {
    let _guard = lock();
    start_a_sentence(false);
    for keycode in [9u16, 34, 14, 14] {
        vietkey_process_key(keycode, 0, 0); // "Viê"
    }
    let escape = vietkey_process_key(ESCAPE, 0, 0);
    let keys = vietkey_escaped_keys();
    let escaped = if keys.is_null() { String::new() } else { unsafe { CStr::from_ptr(keys) }.to_string_lossy().into_owned() };
    assert_eq!(escape.action, VietkeyAction::PassThrough, "Escape was taken with the switch off");
    assert_eq!(escaped, "", "Escape gave keys back to learn with the switch off");

    let after_word = vietkey_process_key(14, 0, 0);
    assert_eq!(after_word.action, VietkeyAction::PassThrough, "the word went on after Escape");

    start_a_sentence(false);
    vietkey_process_key(ESCAPE, 0, 0);
    assert_eq!(next_letter(), "B", "plain Escape cancelled the sentence capital");
}

#[test]
fn escape_that_cancels_the_capital_does_so_either_way() {
    let _guard = lock();
    let cases: [(&str, u64, i32, bool); 5] = [
        ("Cmd", COMMAND, 0, false),
        ("Option", OPTION, 0, false),
        ("Control", CONTROL, 0, false),
        ("Secure Input", 0, 1, false),
        ("English mode", 0, 0, true),
    ];
    for (name, flags, secure, english) in cases {
        for on in [true, false] {
            start_a_sentence(on);
            if english {
                vietkey_set_mode(1);
            }
            vietkey_process_key(ESCAPE, flags, secure);
            if english {
                vietkey_set_mode(0);
            }
            assert_eq!(next_letter(), "b", "{name} Escape kept the capital with the switch {}", if on { "on" } else { "off" });
        }
    }
}
