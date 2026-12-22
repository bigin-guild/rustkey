//! The focused text field, as the shell applies the FFI's answers to it.

// Each test binary compiles its own copy and uses part of it.
#![allow(dead_code)]

use std::ffi::CStr;

use rustkey_ffi::{VietkeyAction, VietkeyResult, vietkey_process_key};

pub const BACKSPACE: u16 = 51;

#[derive(Default)]
pub struct Field {
    pub text: String,
}

impl Field {
    /// Sends the key with `flags` and applies the answer; `typed` is as in `apply`.
    pub fn press(&mut self, keycode: u16, flags: u64, typed: Option<char>) -> VietkeyAction {
        let result = vietkey_process_key(keycode, flags, 0);
        self.apply(keycode, &result, typed);
        result.action
    }

    /// A replacement is `backspaces` deletions plus `text`. A key that passes
    /// is the app's own: Backspace deletes a character, any other key inserts
    /// `typed` (`None` for a key that types nothing).
    pub fn apply(&mut self, keycode: u16, result: &VietkeyResult, typed: Option<char>) {
        if result.action != VietkeyAction::PassThrough {
            let keep = self
                .text
                .chars()
                .count()
                .checked_sub(result.backspaces)
                .expect("more backspaces than the field holds");
            self.text = self.text.chars().take(keep).collect();
            if !result.text.is_null() {
                let text = unsafe { CStr::from_ptr(result.text) }
                    .to_str()
                    .expect("the FFI returns UTF-8");
                self.text.push_str(text);
            }
        }
        if result.action != VietkeyAction::Replace {
            if keycode == BACKSPACE {
                self.text.pop();
            } else if let Some(ch) = typed {
                self.text.push(ch);
            }
        }
    }
}
