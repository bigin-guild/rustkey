//! Punctuation and digits end a word through the C ABI, as Space does.

use std::ffi::{CStr, CString};
use std::sync::{Mutex, MutexGuard};

use rustkey_ffi::{
    VietkeyAction, vietkey_add_learned_word, vietkey_clear_learned_words, vietkey_init,
    vietkey_process_key,
};

const OLD_STYLE: i32 = 0;

// macOS virtual keycodes, US layout.
const C: u16 = 8;
const E: u16 = 14;
const J: u16 = 38;
const N: u16 = 45;
const R: u16 = 15;
const S: u16 = 1;
const T: u16 = 17;
const V: u16 = 9;
const X: u16 = 7;
const I: u16 = 34;
const ONE: u16 = 18;
const TWO: u16 = 19;
const COMMA: u16 = 43;
const PERIOD: u16 = 47;
const SLASH: u16 = 44;

const SHIFT: u64 = 1 << 17;

static TEST_LOCK: Mutex<()> = Mutex::new(());

fn lock() -> MutexGuard<'static, ()> {
    TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner())
}

// A text field: a key that passes is typed by the app as `shown`, a
// replacement deletes `backspaces` characters and types `text` first.
struct Field(String);

impl Field {
    fn press(&mut self, keycode: u16, flags: u64, shown: char) {
        let result = vietkey_process_key(keycode, flags, 0);
        if result.action != VietkeyAction::PassThrough {
            let keep = self.0.chars().count().saturating_sub(result.backspaces);
            self.0 = self.0.chars().take(keep).collect();
            if !result.text.is_null() {
                let text = unsafe { CStr::from_ptr(result.text) }
                    .to_str()
                    .expect("the FFI returns UTF-8");
                self.0.push_str(text);
            }
        }
        if result.action != VietkeyAction::Replace {
            self.0.push(shown);
        }
    }

    fn word(&mut self, keys: &[(u16, char)]) {
        for &(keycode, shown) in keys {
            self.press(keycode, 0, shown);
        }
    }
}

const CERT: [(u16, char); 4] = [(C, 'c'), (E, 'e'), (R, 'r'), (T, 't')];
const TEXT: [(u16, char); 4] = [(T, 't'), (E, 'e'), (X, 'x'), (T, 't')];

fn ended(keys: &[(u16, char)], end: (u16, u64, char)) -> String {
    vietkey_init(OLD_STYLE);
    let mut field = Field(String::new());
    field.word(keys);
    field.press(end.0, end.1, end.2);
    field.0
}

#[test]
fn ac_001_punctuation_restores_english() {
    let _guard = lock();
    let cases = [
        (&TEXT, (COMMA, 0, ','), "text,"),
        (&CERT, (PERIOD, 0, '.'), "cert."),
        (&CERT, (SLASH, SHIFT, '?'), "cert?"),
        (&CERT, (ONE, SHIFT, '!'), "cert!"),
        (&CERT, (TWO, 0, '2'), "cert2"),
    ];
    let failures: Vec<String> = cases
        .iter()
        .filter_map(|(keys, end, expected)| {
            let got = ended(*keys, *end);
            (got != *expected).then(|| format!("expected {expected}, got {got}"))
        })
        .collect();
    assert!(failures.is_empty(), "{}", failures.join("\n"));
}

#[test]
fn ac_002_learned_word_restores_on_punctuation() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);
    vietkey_clear_learned_words();
    let sees = CString::new("sees").expect("no NUL");
    unsafe { vietkey_add_learned_word(sees.as_ptr()) };
    let mut field = Field(String::new());
    field.word(&[(S, 's'), (E, 'e'), (E, 'e'), (S, 's')]);
    field.press(COMMA, 0, ',');
    vietkey_clear_learned_words();
    assert_eq!(field.0, "sees,");
}

#[test]
fn ac_003_abbreviation_expands_on_punctuation() {
    let _guard = lock();
    assert_eq!(ended(&[(V, 'v'), (N, 'n')], (COMMA, 0, ',')), "Việt Nam,");
    // `.` joins a name (`vn.com`): the shortcut waits for Space or Return.
    assert_eq!(ended(&[(V, 'v'), (N, 'n')], (PERIOD, 0, '.')), "vn.");
}

#[test]
fn vietnamese_word_keeps_its_rendering_before_punctuation() {
    let _guard = lock();
    let vieejt = [(V, 'v'), (I, 'i'), (E, 'e'), (E, 'e'), (J, 'j'), (T, 't')];
    assert_eq!(ended(&vieejt, (COMMA, 0, ',')), "việt,");
}
