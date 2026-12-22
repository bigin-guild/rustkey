mod common;

use rustkey_engine::{Engine, Key, ToneStyle};

fn check(ac: &str) {
    common::check_word_ends("circumflex_cases.tsv", ac);
}

#[test]
fn ac_001_a_repeated_vowel_reaches_the_group() {
    check("AC-001");
}

#[test]
fn english_words_and_adjacent_doubling_are_kept() {
    check("KEEP");
}

#[test]
fn escape_returns_the_keys_typed() {
    let mut engine = Engine::new(ToneStyle::Old);
    for ch in "tienges".chars() {
        engine.press(Key::Char(ch));
    }
    assert_eq!(engine.press(Key::Escape), "tienges");
}

// The screen already shows the word these keys end as.
#[test]
fn a_repeated_vowel_undoes_a_circumflex_it_reaches_back_to() {
    let failures: Vec<String> = common::rows("circumflex_cases.tsv", "UNDO")
        .into_iter()
        .filter_map(|[keys, expected]| {
            let mut engine = Engine::new(ToneStyle::Old);
            let shown = common::type_keys(&mut engine, &keys);
            let ended = engine.end_word().unwrap_or_else(|| shown.clone());
            (shown != expected || ended != expected)
                .then(|| format!("{keys}: expected {expected}, got {shown} then {ended}"))
        })
        .collect();
    assert!(failures.is_empty(), "{}", failures.join("\n"));
}
