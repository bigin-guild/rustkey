mod common;

use rustkey_engine::{Engine, Key, ToneStyle};

fn check(ac: &str) {
    common::check_word_ends("word_end_cases.tsv", ac);
}

#[test]
fn ac_001_stop_final_tones() {
    check("AC-001");
}

#[test]
fn escape_still_returns_every_typed_key() {
    let mut engine = Engine::new(ToneStyle::Old);
    for ch in "cerrt".chars() {
        engine.press(Key::Char(ch));
    }
    assert_eq!(engine.press(Key::Escape), "cerrt");
}
