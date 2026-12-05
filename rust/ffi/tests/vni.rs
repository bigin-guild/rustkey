use std::ffi::CStr;
use std::sync::{Mutex, MutexGuard};

use rustkey_ffi::{
    VietkeyAction, VietkeyResult, vietkey_init, vietkey_process_char, vietkey_process_key,
    vietkey_set_input_method,
};

static TEST_LOCK: Mutex<()> = Mutex::new(());

fn lock() -> MutexGuard<'static, ()> {
    TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner())
}

const SHIFT: u64 = 1 << 17;
const KEY_A: u16 = 0;
const KEY_1: u16 = 18;

fn text(result: &VietkeyResult) -> String {
    if result.text.is_null() {
        return String::new();
    }
    unsafe { CStr::from_ptr(result.text) }.to_string_lossy().into_owned()
}

#[test]
fn vni_digits_reach_the_engine() {
    let _guard = lock();

    // By keycode.
    vietkey_init(0);
    vietkey_set_input_method(1);
    vietkey_process_key(KEY_A, 0, 0);
    let tone = vietkey_process_key(KEY_1, 0, 0);
    assert_eq!(tone.action, VietkeyAction::Replace, "keycode 1 in VNI");
    assert_eq!(text(&tone), "á");

    // By character: AZERTY types `1` with Shift held.
    vietkey_init(0);
    vietkey_set_input_method(1);
    vietkey_process_char(KEY_A + 12, 'a' as u32, 0, 0);
    let tone = vietkey_process_char(KEY_1, '1' as u32, SHIFT, 0);
    assert_eq!(tone.action, VietkeyAction::Replace, "character 1 in VNI");
    assert_eq!(text(&tone), "á");

    // Shift+1 on the keycode path is `!`: it ends the word.
    vietkey_init(0);
    vietkey_set_input_method(1);
    vietkey_process_key(KEY_A, 0, 0);
    let bang = vietkey_process_key(KEY_1, SHIFT, 0);
    assert_ne!(bang.action, VietkeyAction::Replace, "Shift+1 marked the vowel");
    let next = vietkey_process_key(KEY_1, 0, 0);
    assert_eq!(next.action, VietkeyAction::PassThrough, "the word did not end at Shift+1");

    // A layout with no character data (0) reads the key as US: Shift+1 is `!`.
    vietkey_init(0);
    vietkey_set_input_method(1);
    vietkey_process_char(KEY_A, 0, 0, 0);
    let bang = vietkey_process_char(KEY_1, 0, SHIFT, 0);
    assert_ne!(bang.action, VietkeyAction::Replace, "Shift+1 with no layout data marked the vowel");

    // Telex keeps digits as word ends, and the method survives a word.
    vietkey_init(0);
    vietkey_process_key(KEY_A, 0, 0);
    assert_eq!(vietkey_process_key(KEY_1, 0, 0).action, VietkeyAction::PassThrough, "Telex marked a1");
    vietkey_set_input_method(0);
    vietkey_process_key(KEY_A, 0, 0);
    assert_eq!(vietkey_process_key(KEY_1, 0, 0).action, VietkeyAction::PassThrough, "Telex after VNI marked a1");
}
