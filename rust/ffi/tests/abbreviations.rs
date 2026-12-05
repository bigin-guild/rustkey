//! User abbreviations through the C ABI.

use std::ffi::{CStr, CString};
use std::sync::{Mutex, MutexGuard};

use rustkey_ffi::{
    VietkeyAction, vietkey_builtin_abbreviations, vietkey_init, vietkey_process_key,
    vietkey_set_abbreviations,
};

const B: u16 = 11;
const C: u16 = 8;
const V: u16 = 9;
const N: u16 = 45;
const SPACE: u16 = 49;

static TEST_LOCK: Mutex<()> = Mutex::new(());

fn lock() -> MutexGuard<'static, ()> {
    TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner())
}

/// The text a word end injects, or `None` when the word stands.
fn word_end(keys: &[u16]) -> Option<String> {
    for &key in keys {
        vietkey_process_key(key, 0, 0);
    }
    let result = vietkey_process_key(SPACE, 0, 0);
    if result.action == VietkeyAction::PassThrough {
        return None;
    }
    let text = unsafe { CStr::from_ptr(result.text) };
    Some(text.to_str().expect("UTF-8").to_owned())
}

fn set(text: &str) -> i32 {
    let text = CString::new(text).expect("no NUL");
    unsafe { vietkey_set_abbreviations(text.as_ptr()) }
}

#[test]
fn ac_003_set_and_builtin() {
    let _guard = lock();
    vietkey_init(0);
    assert_eq!(word_end(&[V, N]).as_deref(), Some("Việt Nam"), "built-ins before any list");

    assert_eq!(set("bc\tbáo cáo\n"), 0);
    assert_eq!(word_end(&[B, C]).as_deref(), Some("báo cáo"));
    assert_eq!(word_end(&[V, N]), None, "vn was left out of the list");

    assert_eq!(set("vn\tViệt Nam\nb c\tbad\n"), 2, "the bad line's number");
    assert_eq!(word_end(&[B, C]).as_deref(), Some("báo cáo"), "a refused list keeps the old one");
    assert_eq!(word_end(&[V, N]), None);

    assert_eq!(unsafe { vietkey_set_abbreviations(std::ptr::null()) }, -1);
    assert_eq!(word_end(&[B, C]).as_deref(), Some("báo cáo"));

    let builtin = unsafe { CStr::from_ptr(vietkey_builtin_abbreviations()) }
        .to_str()
        .expect("UTF-8")
        .to_owned();
    assert!(builtin.lines().any(|line| line == "vn\tViệt Nam"), "{builtin}");
    assert_eq!(set(&builtin), 0, "the built-in text is a valid list");
    assert_eq!(word_end(&[V, N]).as_deref(), Some("Việt Nam"));

    assert_eq!(set("bc\tbáo cáo\n"), 0);
    vietkey_init(0);
    assert_eq!(word_end(&[V, N]).as_deref(), Some("Việt Nam"), "init starts from the built-ins");
}
