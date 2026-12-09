//! User abbreviations through the C ABI.

use std::ffi::{CStr, CString};
use std::sync::{Mutex, MutexGuard};

use rustkey_ffi::{
    VietkeyAction, vietkey_builtin_abbreviations, vietkey_init, vietkey_process_key, vietkey_reset,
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

const G: u16 = 5;
const O: u16 = 31;
const L: u16 = 37;
const E: u16 = 14;
const ENTER: u16 = 36;
const PERIOD: u16 = 47;
const KEYPAD_PERIOD: u16 = 65;
const SLASH: u16 = 44;
const BACKSLASH: u16 = 42;
const MINUS: u16 = 27;
const SEMICOLON: u16 = 41;
const TWO: u16 = 19;
const NINE: u16 = 25;
const COMMA: u16 = 43;
const SHIFT: u64 = 1 << 17;

/// The text the key ending the word injects, after `keys` typed with their flags.
fn ends_with(keys: &[(u16, u64)], end: u16) -> Option<String> {
    for &(key, flags) in keys {
        vietkey_process_key(key, flags, 0);
    }
    let result = vietkey_process_key(end, 0, 0);
    if result.action == VietkeyAction::PassThrough {
        return None;
    }
    let text = unsafe { CStr::from_ptr(result.text) };
    Some(text.to_str().expect("UTF-8").to_owned())
}

#[test]
fn ac_001_no_shortcut_after_a_domain_path_or_email_character() {
    let _guard = lock();
    vietkey_init(0);
    let google: Vec<(u16, u64)> = [G, O, O, G, L, E].iter().map(|&key| (key, 0)).collect();
    let typed = [&google[..], &[(PERIOD, 0), (V, 0), (N, 0)]].concat();
    assert_eq!(ends_with(&typed, ENTER), None, "google.vn + Return in an address bar");
    assert_eq!(ends_with(&typed, SPACE), None, "google.vn + Space");
    for (glue, name) in [
        ((PERIOD, 0), "."),
        ((KEYPAD_PERIOD, 0), "keypad ."),
        ((SLASH, 0), "/"),
        ((BACKSLASH, 0), "\\"),
        ((MINUS, 0), "-"),
        ((MINUS, SHIFT), "_"),
        ((SEMICOLON, SHIFT), ":"),
        ((TWO, SHIFT), "@"),
    ] {
        assert_eq!(ends_with(&[glue, (V, 0), (N, 0)], SPACE), None, "after {name}");
    }
}

#[test]
fn a_shortcut_on_its_own_still_expands() {
    let _guard = lock();
    vietkey_init(0);
    assert_eq!(ends_with(&[(V, 0), (N, 0)], SPACE).as_deref(), Some("Việt Nam"), "first word");
    assert_eq!(ends_with(&[(V, 0), (N, 0)], ENTER).as_deref(), Some("Việt Nam"), "after a word and Space");
    assert_eq!(ends_with(&[(PERIOD, 0), (SPACE, 0), (V, 0), (N, 0)], SPACE).as_deref(), Some("Việt Nam"), "after `. `");
    assert_eq!(ends_with(&[(NINE, SHIFT), (V, 0), (N, 0)], SPACE).as_deref(), Some("Việt Nam"), "after (");
    assert_eq!(ends_with(&[(COMMA, 0), (V, 0), (N, 0)], SPACE).as_deref(), Some("Việt Nam"), "after ,");
    vietkey_process_key(PERIOD, 0, 0);
    vietkey_process_key(51, 0, 0);
    assert_eq!(ends_with(&[(V, 0), (N, 0)], SPACE).as_deref(), Some("Việt Nam"), "the . deleted");
}

/// The field's text after typing `text` on the US layout into an empty field.
fn typed(text: &str) -> String {
    let mut field = String::new();
    for ch in text.chars() {
        let (key, flags) = match ch {
            'v' => (V, 0),
            'n' => (N, 0),
            'c' => (C, 0),
            'b' => (B, 0),
            'o' => (O, 0),
            'm' => (46, 0),
            'g' => (G, 0),
            'l' => (L, 0),
            'e' => (E, 0),
            'a' => (0, 0),
            'i' => (34, 0),
            '.' => (PERIOD, 0),
            '/' => (SLASH, 0),
            '@' => (TWO, SHIFT),
            '=' => (24, 0),
            '&' => (26, SHIFT),
            '?' => (SLASH, SHIFT),
            '#' => (20, SHIFT),
            'k' => (40, 0),
            ' ' => (SPACE, 0),
            '\n' => (ENTER, 0),
            _ => panic!("no key for {ch:?}"),
        };
        let result = vietkey_process_key(key, flags, 0);
        if result.action != VietkeyAction::PassThrough {
            let keep = field.chars().count() - result.backspaces;
            field = field.chars().take(keep).collect();
            field.push_str(unsafe { CStr::from_ptr(result.text) }.to_str().expect("UTF-8"));
        }
        if result.action != VietkeyAction::Replace {
            field.push(ch);
        }
    }
    field
}

#[test]
fn a_shortcut_before_a_joining_character_waits_for_the_next_key() {
    let _guard = lock();
    vietkey_init(0);
    assert_eq!(typed("vn.com\n"), "vn.com\n", "vn.com in an address bar");
    vietkey_init(0);
    assert_eq!(typed("vn."), "vn.", "nothing changes at the .");
    vietkey_init(0);
    assert_eq!(typed("vn/b "), "vn/b ");
    vietkey_init(0);
    assert_eq!(typed("vn@gmail.com "), "vn@gmail.com ");
}

#[test]
fn a_shortcut_ending_a_sentence_expands_on_space_or_return() {
    let _guard = lock();
    vietkey_init(0);
    assert_eq!(typed("vn. "), "Việt Nam. ");
    vietkey_init(0);
    assert_eq!(typed("bc vn.\n"), "bc Việt Nam.\n", "Return after the .");
    vietkey_init(0);
    assert_eq!(typed("vn/ "), "Việt Nam/ ");
    vietkey_init(0);
    assert_eq!(typed("ko? "), "không? ", "a question");
}

#[test]
fn a_reset_drops_the_waiting_shortcut() {
    let _guard = lock();
    vietkey_init(0);
    assert_eq!(typed("vn."), "vn.");
    // The caret moved (a click, or the input method saw it jump): the text before it is unknown.
    vietkey_reset();
    assert_eq!(vietkey_process_key(SPACE, 0, 0).action, VietkeyAction::PassThrough);
}

#[test]
fn a_shortcut_in_a_query_string_or_hashtag_stays() {
    let _guard = lock();
    vietkey_init(0);
    assert_eq!(typed("?lang=vn&lang=ko "), "?lang=vn&lang=ko ", "after = and before &");
    vietkey_init(0);
    assert_eq!(typed("vn?lang=ko#vn\n"), "vn?lang=ko#vn\n", "before ? and after #");
    vietkey_init(0);
    assert_eq!(typed("#vn "), "#vn ", "a hashtag");
}
