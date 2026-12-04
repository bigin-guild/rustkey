//! Keypad keys, shifted word ends and untranslatable keys on non-US layouts.

use std::ffi::CStr;
use std::sync::{Mutex, MutexGuard};

use rustkey_ffi::{VietkeyAction, vietkey_init, vietkey_process_char, vietkey_process_key};

static TEST_LOCK: Mutex<()> = Mutex::new(());

fn lock() -> MutexGuard<'static, ()> {
    TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner())
}

const OLD_STYLE: i32 = 0;
const SHIFT: u64 = 1 << 17;
// t e s t on the US layout, which renders `tét`.
const TEST: [(u16, char); 4] = [(17, 't'), (14, 'e'), (1, 's'), (17, 't')];

fn type_test_then(keycode: u16, ch: u32, flags: u64) -> VietkeyAction {
    vietkey_init(OLD_STYLE);
    for (code, letter) in TEST {
        vietkey_process_char(code, letter as u32, 0, 0);
    }
    vietkey_process_char(keycode, ch, flags, 0).action
}

#[test]
fn keypad_keys_behave_as_on_the_us_keycode_path() {
    let _guard = lock();
    // Keypad 1, 5, 0, ., *, +, -, /, =: the US table drops the word, no restore.
    for (keycode, ch) in [(83u16, '1'), (87, '5'), (82, '0'), (65, '.'), (67, '*'), (69, '+'), (78, '-'), (75, '/'), (81, '=')] {
        let by_char = type_test_then(keycode, ch as u32, 0);
        vietkey_init(OLD_STYLE);
        for (code, _) in TEST {
            vietkey_process_key(code, 0, 0);
        }
        let by_keycode = vietkey_process_key(keycode, 0, 0).action;
        assert_eq!(by_char, by_keycode, "keypad keycode {keycode} ({ch})");
    }
}

#[test]
fn a_shifted_digit_ends_the_word_with_a_restore() {
    let _guard = lock();
    // AZERTY's é key with Shift types `2`: the shell sends the shifted character.
    assert_eq!(type_test_then(19, '2' as u32, SHIFT), VietkeyAction::ReplaceAndPass);
    // QWERTZ's ß key with Shift types `?`.
    assert_eq!(type_test_then(27, '?' as u32, SHIFT), VietkeyAction::ReplaceAndPass);
}

#[test]
fn an_untranslatable_key_on_a_real_layout_is_not_read_as_us() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);
    // Keycode 0 is US `a`; the layout could not translate it (U+FFFD).
    let first = vietkey_process_char(0, 0xFFFD, 0, 0);
    let second = vietkey_process_char(0, 0xFFFD, 0, 0);
    assert_eq!(first.action, VietkeyAction::PassThrough);
    assert_eq!(second.action, VietkeyAction::PassThrough, "read as US `aa`");
    assert!(second.text.is_null() || unsafe { CStr::from_ptr(second.text) }.to_bytes().is_empty());
}
