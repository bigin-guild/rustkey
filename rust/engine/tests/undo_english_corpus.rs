mod common;

use std::time::Instant;

use rustkey_engine::{Engine, Key, ToneStyle};

fn check(ac: &str) {
    common::check_word_ends("undo_english.tsv", ac);
}

#[test]
fn ac_001_an_undo_ends_as_the_english_word() {
    check("AC-001");
}

#[test]
fn ac_001_a_cancelled_tone_keeps_the_screen() {
    check("SCREEN");
}

#[test]
fn real_double_letters_are_kept() {
    check("KEEP");
}

// A third vowel undoes the circumflex the second made: the word ends as the English
// word the screen showed, and keeps the keys typed when there is none.
#[test]
fn a_third_vowel_undoing_the_circumflex_ends_as_the_english_word() {
    check("TRIPLE");
}

#[test]
fn ac_002_undo_restore_within_budget() {
    let ended = common::finish(&mut Engine::new(ToneStyle::Old), "worrk");
    assert_eq!(ended, "work", "the timed path must be the undo restore");
    let count = 100_000;
    let start = Instant::now();
    for _ in 0..count {
        let mut engine = Engine::new(ToneStyle::Old);
        for ch in "worrk".chars() {
            engine.press(Key::Char(ch));
        }
        std::hint::black_box(engine.end_word());
    }
    let per_word_ms = start.elapsed().as_secs_f64() * 1000.0 / count as f64;
    assert!(per_word_ms < 1.0, "{per_word_ms:.4} ms per word end");
}

#[test]
fn escape_returns_the_keys_typed() {
    let mut engine = Engine::new(ToneStyle::Old);
    for ch in "worrk".chars() {
        engine.press(Key::Char(ch));
    }
    assert_eq!(engine.press(Key::Escape), "worrk");
}
