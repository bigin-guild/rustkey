//! The "Escape gives back the typed keys" switch, through the C ABI.

use std::ffi::CStr;
use std::sync::{Mutex, MutexGuard};

use rustkey_ffi::{VietkeyAction, vietkey_escaped_keys, vietkey_init, vietkey_process_key, vietkey_set_escape_restores};

const ESCAPE: u16 = 53;

static TEST_LOCK: Mutex<()> = Mutex::new(());

fn lock() -> MutexGuard<'static, ()> {
    TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner())
}

#[test]
fn switch_off_plain_escape_passes_and_ends_the_word() {
    let _guard = lock();
    vietkey_init(0);
    vietkey_set_escape_restores(0);
    for keycode in [9u16, 34, 14, 14] {
        vietkey_process_key(keycode, 0, 0); // "viê"
    }
    let escape = vietkey_process_key(ESCAPE, 0, 0);
    let keys = vietkey_escaped_keys();
    let escaped = if keys.is_null() { String::new() } else { unsafe { CStr::from_ptr(keys) }.to_string_lossy().into_owned() };
    let after_word = vietkey_process_key(14, 0, 0);
    vietkey_set_escape_restores(1);
    assert_eq!(escape.action, VietkeyAction::PassThrough, "Escape was taken with the switch off");
    assert_eq!(escaped, "", "Escape gave keys back to learn with the switch off");
    assert_eq!(after_word.action, VietkeyAction::PassThrough, "the word went on after Escape");
}
