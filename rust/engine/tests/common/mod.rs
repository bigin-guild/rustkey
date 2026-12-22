//! Helpers the corpus tests share: reading `tests/corpus/*.tsv`, typing a
//! word and reporting every row that fails.

// Each test binary compiles this module and uses only part of it.
#![allow(dead_code)]

use std::fs;

use rustkey_engine::{Engine, InputMethod, Key, ToneStyle};

/// The data rows of `tests/corpus/<file>`, split into columns.
pub fn corpus(file: &str) -> Vec<Vec<String>> {
    let path = format!("{}/tests/corpus/{file}", env!("CARGO_MANIFEST_DIR"));
    let text = fs::read_to_string(&path).unwrap_or_else(|err| panic!("{path}: {err}"));
    text.lines()
        .filter(|line| !line.trim().is_empty() && !line.starts_with('#'))
        .map(|line| line.split('\t').map(str::to_string).collect())
        .collect()
}

/// The `N` columns after the first of the rows of `file` whose first is `ac`.
pub fn rows<const N: usize>(file: &str, ac: &str) -> Vec<[String; N]> {
    let rows: Vec<[String; N]> = corpus(file)
        .into_iter()
        .filter(|row| row[0] == ac)
        .map(|row| {
            std::array::from_fn(|column| {
                row.get(column + 1).unwrap_or_else(|| panic!("{file}: {row:?} lacks a column")).clone()
            })
        })
        .collect();
    assert!(!rows.is_empty(), "no corpus rows for {ac}");
    rows
}

pub fn method(name: &str) -> InputMethod {
    if name == "vni" { InputMethod::Vni } else { InputMethod::Telex }
}

/// Types `keys` and returns the word on screen.
pub fn type_keys(engine: &mut Engine, keys: &str) -> String {
    for ch in keys.chars() {
        engine.press(Key::Char(ch));
    }
    engine.word().to_string()
}

/// Types `keys`, ends the word and returns the text it ends as.
pub fn finish(engine: &mut Engine, keys: &str) -> String {
    let shown = type_keys(engine, keys);
    engine.end_word().unwrap_or(shown)
}

/// Fails listing every `(typed, expected, got)` whose last two differ.
pub fn assert_rows(label: &str, results: impl IntoIterator<Item = (String, String, String)>) {
    let failures: Vec<String> = results
        .into_iter()
        .filter(|(_, expected, got)| got != expected)
        .map(|(typed, expected, got)| format!("{typed}: expected {expected}, got {got}"))
        .collect();
    assert!(failures.is_empty(), "{label}: {} failed\n{}", failures.len(), failures.join("\n"));
}

/// Checks the `ac` rows of `file` (keys, expected) at the word's end, in
/// Telex with the old tone style.
pub fn check_word_ends(file: &str, ac: &str) {
    let results = rows(file, ac).into_iter().map(|[keys, expected]| {
        let got = finish(&mut Engine::new(ToneStyle::Old), &keys);
        (keys, expected, got)
    });
    assert_rows(ac, results);
}
