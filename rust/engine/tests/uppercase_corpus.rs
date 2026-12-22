mod common;

use rustkey_engine::{Engine, Key, ToneStyle};

fn check(ac: &str) {
    common::check_word_ends("uppercase_cases.tsv", ac);
}

#[test]
fn ac_001_all_caps() {
    check("AC-001");
}

#[test]
fn ac_002_mixed_case() {
    check("AC-002");
}

#[test]
fn english_words_keep_their_case() {
    check("KEEP");
}

#[test]
fn escape_returns_the_keys_with_their_case() {
    let mut engine = Engine::new(ToneStyle::Old);
    for ch in "VieEtJ".chars() {
        engine.press(Key::Char(ch));
    }
    assert_eq!(engine.press(Key::Escape), "VieEtJ");
}
