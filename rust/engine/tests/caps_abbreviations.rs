//! Capital abbreviations with a stroke (`ĐL`, `HĐND`) keep their rendering at word end.

use std::fs;

use rustkey_engine::{Engine, InputMethod, Key, ToneStyle};

fn rows(ac: &str) -> Vec<(InputMethod, String, String)> {
    let path = format!("{}/tests/corpus/caps_abbreviations.tsv", env!("CARGO_MANIFEST_DIR"));
    let text = fs::read_to_string(&path).expect("capital-abbreviations corpus is readable");
    let rows: Vec<_> = text
        .lines()
        .filter(|line| !line.trim().is_empty() && !line.starts_with('#'))
        .filter_map(|line| {
            let mut fields = line.split('\t');
            (fields.next()? == ac).then(|| {
                let method = match fields.next().expect("method column") {
                    "vni" => InputMethod::Vni,
                    _ => InputMethod::Telex,
                };
                (
                    method,
                    fields.next().expect("keys column").to_string(),
                    fields.next().expect("expected column").to_string(),
                )
            })
        })
        .collect();
    assert!(!rows.is_empty(), "no corpus rows for {ac}");
    rows
}

fn finish(method: InputMethod, keys: &str) -> String {
    let mut engine = Engine::with_method(ToneStyle::Old, method);
    for ch in keys.chars() {
        engine.press(Key::Char(ch));
    }
    let shown = engine.word().to_string();
    engine.end_word().unwrap_or(shown)
}

fn check(ac: &str) {
    let failures: Vec<String> = rows(ac)
        .into_iter()
        .filter_map(|(method, keys, expected)| {
            let got = finish(method, &keys);
            (got != expected).then(|| format!("{method:?} {keys}: expected {expected}, got {got}"))
        })
        .collect();
    assert!(failures.is_empty(), "{ac}:\n{}", failures.join("\n"));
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
