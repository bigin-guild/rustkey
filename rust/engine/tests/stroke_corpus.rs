mod common;

use rustkey_engine::{Engine, Key, ToneStyle};

fn check(ac: &str) {
    common::check_word_ends("stroke_cases.tsv", ac);
}

#[test]
fn ac_001_a_late_d_strokes_the_initial() {
    check("AC-001");
}

#[test]
fn english_words_keep_their_d() {
    check("KEEP");
}

#[test]
fn escape_returns_the_keys_typed() {
    let mut engine = Engine::new(ToneStyle::Old);
    for ch in "doand".chars() {
        engine.press(Key::Char(ch));
    }
    assert_eq!(engine.press(Key::Escape), "doand");
}
