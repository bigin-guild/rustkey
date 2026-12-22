//! Chat words (`đc`, `ể`) keep their rendering at word end, in Telex and VNI.

mod common;

use std::fs;

use rustkey_engine::{Engine, ToneStyle};

fn check(ac: &str) {
    let results = common::rows("chat_words.tsv", ac).into_iter().map(|[method, keys, expected]| {
        let method = common::method(&method);
        let got = common::finish(&mut Engine::with_method(ToneStyle::Old, method), &keys);
        (format!("{method:?} {keys}"), expected, got)
    });
    common::assert_rows(ac, results);
}

#[test]
fn ac_001_telex_chat_words_keep_their_rendering() {
    check("AC-001");
}

#[test]
fn ac_002_vni_chat_words_keep_their_rendering() {
    check("AC-002");
}

#[test]
fn other_words_end_as_before() {
    check("KEEP");
}

#[test]
fn ac_003_the_list_is_clean() {
    let path = format!("{}/data/chat_words.txt", env!("CARGO_MANIFEST_DIR"));
    let text = fs::read_to_string(&path).expect("chat_words.txt is readable");
    let words: Vec<&str> = text.lines().collect();
    assert!(!words.is_empty(), "the list is empty");
    for word in &words {
        assert!(!word.trim().is_empty(), "blank line");
        assert_eq!(*word, word.to_lowercase(), "{word} is not lowercase");
        assert!(!word.is_ascii(), "{word} has no Vietnamese letter");
    }
    let mut sorted = words.clone();
    sorted.sort_unstable();
    sorted.dedup();
    assert_eq!(words, sorted, "the list is not sorted and unique");
}
