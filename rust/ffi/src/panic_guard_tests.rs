use super::*;
use std::sync::{Mutex, MutexGuard};

static TEST_LOCK: Mutex<()> = Mutex::new(());

fn lock() -> MutexGuard<'static, ()> {
    TEST_LOCK.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
}

#[test]
fn a_panic_passes_the_key_through_and_drops_the_word() {
    let _guard = lock();
    vietkey_init(0);
    for keycode in [9u16, 34, 14] {
        vietkey_process_key(keycode, 0, 0); // vie
    }

    let result = guarded(pass_through(), || -> VietkeyResult {
        let _state = STATE.lock();
        panic!("engine bug")
    });
    assert_eq!(result.action, VietkeyAction::PassThrough);
    assert!(result.text.is_null());

    {
        let guard = STATE
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        let state = guard.as_ref().expect("initialized");
        assert!(state.shown.is_empty(), "the word survived the panic");
    }

    assert_eq!(vietkey_process_key(0, 0, 0).action, VietkeyAction::PassThrough);
    let result = vietkey_process_key(0, 0, 0);
    assert_eq!(result.action, VietkeyAction::Replace);
    let text = unsafe { CStr::from_ptr(result.text) }.to_str().unwrap();
    assert_eq!(text, "â");
}
