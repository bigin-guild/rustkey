mod common;

use rustkey_engine::{Engine, Key, ToneStyle};

fn check(ac: &str) {
    common::check_word_ends("horn_cases.tsv", ac);
}

#[test]
fn ac_001_w_reaches_the_vowel_group() {
    check("AC-001");
}

#[test]
fn ac_002_uo_with_a_following_letter() {
    check("AC-002");
}

#[test]
fn open_uo_spelled_horns_and_unmarkable_groups_are_kept() {
    check("KEEP");
}

#[test]
fn escape_returns_the_keys_typed() {
    let mut engine = Engine::new(ToneStyle::Old);
    for ch in "nguoiwf".chars() {
        engine.press(Key::Char(ch));
    }
    assert_eq!(engine.press(Key::Escape), "nguoiwf");
}
