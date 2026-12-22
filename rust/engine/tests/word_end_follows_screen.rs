//! An undo key that isn't part of an English word, and a capital abbreviation
//! with a marked letter, end as the screen shows them.

use std::fs;

use rustkey_engine::{Engine, InputMethod, ToneStyle};

fn rows(ac: &str) -> Vec<(String, String, String)> {
    let path = format!("{}/tests/corpus/word_end_follows_screen.tsv", env!("CARGO_MANIFEST_DIR"));
    let text = fs::read_to_string(&path).expect("word-end corpus is readable");
    let rows: Vec<_> = text
        .lines()
        .filter(|line| !line.trim().is_empty() && !line.starts_with('#'))
        .filter_map(|line| {
            let mut fields = line.split('\t');
            (fields.next()? == ac).then(|| {
                (
                    fields.next().expect("mode column").to_string(),
                    fields.next().expect("keys column").to_string(),
                    fields.next().expect("expected column").to_string(),
                )
            })
        })
        .collect();
    assert!(!rows.is_empty(), "no corpus rows for {ac}");
    rows
}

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
    let failures: Vec<String> = rows(ac)
        .into_iter()
        .filter_map(|(mode, keys, expected)| {
            let got = finish(&mode, &keys);
            (got != expected).then(|| format!("{mode} {keys}: expected {expected}, got {got}"))
        })
        .collect();
    assert!(failures.is_empty(), "{ac}:\n{}", failures.join("\n"));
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
