mod common;

use rustkey_engine::{Engine, Key, ToneStyle};

// Types the keys, ending each word at a space, as the CLI and the shell do.
fn typed(keys: &str) -> String {
    let mut engine = Engine::new(ToneStyle::Old);
    let mut out = Vec::new();
    for word in keys.split(' ') {
        for ch in word.chars() {
            engine.press(Key::Char(ch));
        }
        let shown = engine.word().to_string();
        out.push(engine.end_word().unwrap_or(shown));
    }
    out.join(" ")
}

fn assert_rows(label: &str, rows: Vec<(String, String)>) {
    assert!(!rows.is_empty(), "no rows for {label}");
    let results = rows.into_iter().map(|(keys, expected)| {
        let got = typed(&keys);
        (keys, expected, got)
    });
    common::assert_rows(label, results);
}

fn ac_rows(ac: &str) -> Vec<(String, String)> {
    common::rows("double_letters.tsv", ac)
        .into_iter()
        .map(|[keys, expected]| (keys, expected))
        .collect()
}

#[test]
fn ac_001_doubled_tone_keys_end_as_typed() {
    assert_rows("AC-001", ac_rows("AC-001"));
}

#[test]
fn ac_002_a_run_of_three_collapses_to_two() {
    assert_rows("AC-002", ac_rows("AC-002"));
}

#[test]
fn stop_final_rule_and_vietnamese_unchanged() {
    assert_rows("keep", ac_rows("keep"));
}

#[test]
fn ac_004_common_english_words_end_as_typed() {
    let rows = common::corpus("english_common_words.tsv")
        .into_iter()
        .map(|fields| (fields.join("\t"), fields.join("\t")))
        .collect();
    assert_rows("AC-004", rows);
}

#[test]
fn undoing_the_tone_on_as_or_of_gives_it() {
    let rows = [("ass", "as"), ("asss", "ass"), ("off", "of"), ("offf", "off"), ("less", "less"), ("pass", "pass")]
        .into_iter()
        .map(|(keys, expected)| (keys.to_string(), expected.to_string()))
        .collect();
    assert_rows("AC-001", rows);
}

#[test]
fn ac_005_goviet_english_restore_rows() {
    let rows = common::corpus("goviet_english_restore.tsv")
        .into_iter()
        .map(|fields| (fields[0].trim_end().to_string(), fields[1].trim_end().to_string()))
        .collect();
    assert_rows("AC-005", rows);
}

#[test]
fn escape_returns_every_typed_key() {
    let mut engine = Engine::new(ToneStyle::Old);
    for ch in "passs".chars() {
        engine.press(Key::Char(ch));
    }
    assert_eq!(engine.press(Key::Escape), "passs");
}
