//! Capital abbreviations with a stroke (`ĐL`, `HĐND`) keep their rendering at word end.

mod common;

use rustkey_engine::{Engine, Key, ToneStyle};

fn check(ac: &str) {
    let results = common::rows("caps_abbreviations.tsv", ac).into_iter().map(|[method, keys, expected]| {
        let method = common::method(&method);
        let got = common::finish(&mut Engine::with_method(ToneStyle::Old, method), &keys);
        (format!("{method:?} {keys}"), expected, got)
    });
    common::assert_rows(ac, results);
}

#[test]
fn ac_001_telex_capital_abbreviations_keep_the_stroke() {
    check("AC-001");
}

#[test]
fn ac_002_vni_capital_abbreviations_keep_the_stroke() {
    check("AC-002");
}

#[test]
fn a_third_d_gives_the_plain_letters() {
    check("UNDO");
}

#[test]
fn other_words_end_as_before() {
    check("KEEP");
}

#[test]
fn escape_still_returns_the_typed_keys() {
    let mut engine = Engine::new(ToneStyle::Old);
    for ch in "DDL".chars() {
        engine.press(Key::Char(ch));
    }
    assert_eq!(engine.press(Key::Escape), "DDL");
}
