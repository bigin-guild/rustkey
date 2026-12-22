//! An undo key that isn't part of an English word, and a capital abbreviation
//! with a marked letter, end as the screen shows them.

mod common;

use rustkey_engine::{Engine, InputMethod, ToneStyle};

fn finish(mode: &str, keys: &str) -> String {
    let method = if mode == "vni" { InputMethod::Vni } else { InputMethod::Telex };
    let mut engine = Engine::with_method(ToneStyle::Old, method);
    engine.set_quick_telex(mode == "quick");
    engine.set_quick_consonants(mode == "quick");
    for ch in keys.chars() {
        engine.press_char(ch);
    }
    let shown = engine.word().to_string();
    engine.end_word().unwrap_or(shown)
}

fn check(ac: &str) {
    let results = common::rows("word_end_follows_screen.tsv", ac).into_iter().map(|[mode, keys, expected]| {
        let got = finish(&mode, &keys);
        (format!("{mode} {keys}"), expected, got)
    });
    common::assert_rows(ac, results);
}

#[test]
fn ac_001_an_undone_w_ends_as_shown() {
    check("AC-001");
}

#[test]
fn ac_002_long_runs_and_mixed_case_end_as_keys_or_as_shown() {
    check("AC-002");
}

#[test]
fn ac_003_a_capital_abbreviation_keeps_its_marked_letter() {
    check("AC-003");
}

#[test]
fn a_quick_key_pressed_again_ends_as_shown() {
    check("QUICK");
}

#[test]
fn other_words_end_as_before() {
    check("KEEP");
}
