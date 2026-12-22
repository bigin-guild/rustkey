//! Shift and Caps Lock typing through the C ABI, modelled on a text field.

use std::sync::{Mutex, MutexGuard};

use rustkey_ffi::{VietkeyAction, vietkey_init, vietkey_process_key};

mod common;
use common::Field;

const OLD_STYLE: i32 = 0;

const V: u16 = 9;
const I: u16 = 34;
const E: u16 = 14;
const J: u16 = 38;
const T: u16 = 17;
const SPACE: u16 = 49;

const CAPS_LOCK: u64 = 1 << 16;
const SHIFT: u64 = 1 << 17;
const CONTROL: u64 = 1 << 18;
const OPTION: u64 = 1 << 19;
const COMMAND: u64 = 1 << 20;

static TEST_LOCK: Mutex<()> = Mutex::new(());

fn lock() -> MutexGuard<'static, ()> {
    TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner())
}

// Applies each key as the shell would: a pass-through key is typed by the app
// itself (in capitals while `flags` asks for them), a replacement is injected.
fn type_word(keys: &[(u16, char)], flags: u64) -> (String, Vec<VietkeyAction>) {
    let mut field = Field::default();
    let mut actions = Vec::new();
    for &(keycode, letter) in keys {
        actions.push(field.press(keycode, flags, Some(letter.to_ascii_uppercase())));
    }
    (field.text, actions)
}

const VIEEJT: [(u16, char); 6] = [(V, 'v'), (I, 'i'), (E, 'e'), (E, 'e'), (J, 'j'), (T, 't')];

#[test]
fn ac_003_shift_and_caps_lock_transform() {
    let _guard = lock();
    for flags in [SHIFT, CAPS_LOCK, SHIFT | CAPS_LOCK] {
        vietkey_init(OLD_STYLE);
        let (field, _) = type_word(&VIEEJT, flags);
        assert_eq!(field, "VIỆT", "flags {flags:#x}");
    }
}

#[test]
fn ac_003_shortcut_modifiers_still_pass_through() {
    let _guard = lock();
    for flags in [CONTROL, OPTION, COMMAND, SHIFT | COMMAND] {
        vietkey_init(OLD_STYLE);
        let (_, actions) = type_word(&VIEEJT, flags);
        assert!(
            actions.iter().all(|&action| action == VietkeyAction::PassThrough),
            "flags {flags:#x}: {actions:?}"
        );
    }
}

#[test]
fn shift_space_still_ends_the_word() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);
    type_word(&VIEEJT, SHIFT);
    let space = vietkey_process_key(SPACE, SHIFT, 0);
    assert_eq!(space.action, VietkeyAction::PassThrough);
    let next = vietkey_process_key(V, SHIFT, 0);
    assert_eq!(next.action, VietkeyAction::PassThrough, "a new word starts after Space");
}
