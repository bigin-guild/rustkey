//! Capitals at a sentence start, through the C ABI, against a model of the text field.

use std::ffi::{CStr, CString};
use std::fs;
use std::sync::{Mutex, MutexGuard};

use rustkey_ffi::{
    VietkeyAction, vietkey_add_learned_word, vietkey_escaped_keys, vietkey_init, vietkey_process_key, vietkey_reset, vietkey_set_capitalize_sentences,
    vietkey_set_mode,
};

const SHIFT: u64 = 1 << 17;
const RETURN: u16 = 36;
const SPACE: u16 = 49;
const BACKSPACE: u16 = 51;
const ESCAPE: u16 = 53;
const RIGHT_ARROW: u16 = 124;
const KEYPAD_DECIMAL: u16 = 65;

static TEST_LOCK: Mutex<()> = Mutex::new(());

fn lock() -> MutexGuard<'static, ()> {
    TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner())
}

/// The US keycode and Shift for a character the corpus types.
fn key(ch: char) -> (u16, bool) {
    let lower = ch.to_ascii_lowercase();
    let code = match lower {
        'a' => 0, 's' => 1, 'd' => 2, 'f' => 3, 'h' => 4, 'g' => 5, 'z' => 6, 'x' => 7, 'c' => 8,
        'v' => 9, 'b' => 11, 'q' => 12, 'w' => 13, 'e' => 14, 'r' => 15, 'y' => 16, 't' => 17,
        'o' => 31, 'u' => 32, 'i' => 34, 'p' => 35, 'l' => 37, 'j' => 38, 'k' => 40, 'n' => 45,
        'm' => 46, '1' => 18, '3' => 20, '5' => 23, '.' => 47, ',' => 43, ' ' => SPACE,
        '!' => return (18, true),
        '?' => return (44, true),
        _ => panic!("the corpus types {ch:?}, which this test has no key for"),
    };
    (code, ch.is_ascii_uppercase())
}

struct Screen {
    text: String,
    last_passed: bool,
}

impl Screen {
    fn press(&mut self, keycode: u16, shift: bool, typed: Option<char>) {
        let result = vietkey_process_key(keycode, if shift { SHIFT } else { 0 }, 0);
        if result.action != VietkeyAction::PassThrough {
            let keep = self.text.chars().count().saturating_sub(result.backspaces);
            self.text = self.text.chars().take(keep).collect();
            if !result.text.is_null() {
                let text = unsafe { CStr::from_ptr(result.text) }.to_str().expect("UTF-8");
                self.text.push_str(text);
            }
        }
        self.last_passed = result.action != VietkeyAction::Replace;
        if self.last_passed {
            if keycode == BACKSPACE {
                self.text.pop();
            } else if let Some(ch) = typed {
                self.text.push(ch);
            }
        }
    }

    fn type_keys(&mut self, keys: &str) {
        for ch in keys.chars() {
            match ch {
                '⏎' => self.press(RETURN, false, Some('⏎')),
                '⌫' => self.press(BACKSPACE, false, None),
                '⎋' => self.press(ESCAPE, false, None),
                '→' => self.press(RIGHT_ARROW, false, None),
                '↻' => vietkey_reset(),
                _ => {
                    let (code, shift) = key(ch);
                    self.press(code, shift, Some(ch));
                }
            }
        }
    }
}

fn run(setting: &str, keys: &str) -> Screen {
    vietkey_init(0);
    vietkey_set_capitalize_sentences(i32::from(setting != "off"));
    vietkey_set_mode(i32::from(setting == "en"));
    let mut screen = Screen { text: String::new(), last_passed: true };
    screen.type_keys(keys);
    vietkey_set_mode(0);
    vietkey_set_capitalize_sentences(0);
    screen
}

fn check(ac: &str) {
    let _guard = lock();
    let path = format!("{}/tests/corpus/capitalize_cases.tsv", env!("CARGO_MANIFEST_DIR"));
    let text = fs::read_to_string(&path).expect("the capitalize corpus is readable");
    let mut failures = Vec::new();
    let mut count = 0;
    for line in text.lines().filter(|line| !line.starts_with('#') && !line.trim().is_empty()) {
        let fields: Vec<&str> = line.split('\t').collect();
        let [row_ac, setting, keys, expected] = fields[..] else {
            panic!("a corpus row needs four columns: {line:?}");
        };
        if row_ac != ac {
            continue;
        }
        count += 1;
        let screen = run(setting, keys);
        if screen.text != expected {
            failures.push(format!("{setting} {keys:?}: got {:?}, expected {expected:?}", screen.text));
        }
    }
    assert!(count > 0, "no {ac} rows");
    assert!(failures.is_empty(), "{}", failures.join("\n"));
}

#[test]
fn ac_002_sentence_start_capitalizes() {
    check("ac_002");
}

#[test]
fn ac_003_no_capital_elsewhere() {
    check("ac_003");
}

#[test]
fn ac_004_capital_follows_the_word() {
    check("ac_004");
    let _guard = lock();
    let screen = run("on", "ddi. ok⎋");
    assert!(screen.last_passed, "Escape with nothing to restore was consumed");
}

#[test]
fn ac_004_escape_learns_the_keys_typed() {
    let _guard = lock();
    vietkey_init(0);
    vietkey_set_capitalize_sentences(1);
    let mut screen = Screen { text: String::new(), last_passed: true };
    screen.type_keys("ddi. vieetj⎋");
    assert_eq!(screen.text, "đi. Vieetj");
    let keys = vietkey_escaped_keys();
    assert!(!keys.is_null(), "no keys to learn after Escape");
    let keys = unsafe { CStr::from_ptr(keys) }.to_str().unwrap().to_owned();
    assert_eq!(keys, "vieetj", "the word to learn keeps the sentence capital");
    // A relaunch: a fresh engine, then the saved list.
    vietkey_init(0);
    vietkey_set_capitalize_sentences(1);
    assert!(vietkey_escaped_keys().is_null(), "a fresh engine has keys to learn");
    let learned = CString::new(keys).unwrap();
    unsafe { vietkey_add_learned_word(learned.as_ptr()) };
    let mut screen = Screen { text: String::new(), last_passed: true };
    screen.type_keys("vaf vieetj ");
    vietkey_set_capitalize_sentences(0);
    assert_eq!(screen.text, "và vieetj ", "the learned word didn't match mid-sentence");
}

#[test]
fn ac_002_keypad_period_ends_a_sentence() {
    let _guard = lock();
    vietkey_init(0);
    vietkey_set_capitalize_sentences(1);
    let mut screen = Screen { text: String::new(), last_passed: true };
    screen.type_keys("ddi");
    screen.press(KEYPAD_DECIMAL, false, Some('.'));
    screen.type_keys(" banj");
    vietkey_set_capitalize_sentences(0);
    assert_eq!(screen.text, "đi. Bạn");
}
