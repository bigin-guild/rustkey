//! The C ABI parses abbreviation text for the shell, so the shell never parses it itself.

use std::ffi::CStr;
use std::sync::{Mutex, MutexGuard};

use rustkey_ffi::{vietkey_init, vietkey_normalize_abbreviations};

static TEST_LOCK: Mutex<()> = Mutex::new(());

fn lock() -> MutexGuard<'static, ()> {
    TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner())
}

fn normalize(bytes: &[u8]) -> Result<String, i32> {
    let mut line = -7;
    let text = unsafe { vietkey_normalize_abbreviations(bytes.as_ptr(), bytes.len(), &mut line) };
    if text.is_null() {
        return Err(line);
    }
    assert_eq!(line, 0, "a parsed list reports line 0");
    Ok(unsafe { CStr::from_ptr(text) }.to_str().expect("UTF-8").to_owned())
}

#[test]
fn normalize_returns_the_parsed_list_or_the_bad_line() {
    let _guard = lock();
    vietkey_init(0);
    assert_eq!(
        normalize("# mine\r\nbc\tbáo cáo\r\n \t \r\nck\tchuyển khoản".as_bytes()).as_deref(),
        Ok("bc\tbáo cáo\nck\tchuyển khoản\n")
    );
    assert_eq!(normalize(b""), Ok(String::new()));
    assert_eq!(normalize("bc\tx\n\0zz z\tbad\n".as_bytes()), Err(2), "text after a NUL is read");
    assert_eq!(normalize("bc\tx\nbc\ty\n".as_bytes()), Err(2));
    assert_eq!(normalize(&[0xFF, 0xFE, 0x41]), Err(0), "not UTF-8");
    let mut line = -7;
    assert!(unsafe { vietkey_normalize_abbreviations(std::ptr::null(), 0, &mut line) }.is_null());
    assert_eq!(line, 0);
}
