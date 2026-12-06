use rustkey_engine::{Engine, Key, ToneStyle};
use std::time::Instant;

#[test]
fn processes_a_hundred_thousand_keys_within_budget() {
    let mut engine = Engine::new(ToneStyle::Old);
    let keys: Vec<char> = "vietj".chars().collect();
    let count = 100_000;

    let start = Instant::now();
    for i in 0..count {
        if i % 10 == 0 {
            engine.press(Key::Space);
        }
        engine.press(Key::Char(keys[i % keys.len()]));
    }
    let per_key_ms = start.elapsed().as_secs_f64() * 1000.0 / count as f64;
    assert!(per_key_ms < 1.0, "{per_key_ms:.4} ms per key");

    // An abandoned word of thousands of keys: no Space resets the buffer, so
    // this phase is timed on its own instead of diluted into the fast words.
    let long_word: Vec<char> = (0..5_000).map(|i| keys[i % keys.len()]).collect();
    let long_start = Instant::now();
    for &key in &long_word {
        engine.press(Key::Char(key));
    }
    engine.press(Key::Space);
    let long_per_key_ms = long_start.elapsed().as_secs_f64() * 1000.0 / long_word.len() as f64;
    assert!(long_per_key_ms < 1.0, "long word: {long_per_key_ms:.4} ms per key");
}

#[test]
fn backspace_stays_within_budget() {
    let keys: Vec<char> = "vieejt".chars().collect();
    let mut engine = Engine::new(ToneStyle::Old);

    let count = 100_000;
    let start = Instant::now();
    for _ in 0..count {
        for &key in &keys {
            engine.press(Key::Char(key));
        }
        engine.press(Key::Backspace);
        engine.press(Key::Space);
    }
    let events = count * (keys.len() + 2);
    let per_key_ms = start.elapsed().as_secs_f64() * 1000.0 / events as f64;
    assert!(per_key_ms < 1.0, "backspace: {per_key_ms:.4} ms per event");
}

// The real-syllable lookup runs when a word ends, so this times words that
// end: Vietnamese, English and non-syllables, each followed by a space.
#[test]
fn word_ends_stay_within_budget() {
    let words = ["vieetj", "more", "nguwowif", "hoaf", "window", "tieengs", "quyeenf", "text"];
    let mut engine = Engine::new(ToneStyle::Old);
    let rounds = 20_000;
    let start = Instant::now();
    let mut events = 0;
    for i in 0..rounds {
        for ch in words[i % words.len()].chars() {
            engine.press(Key::Char(ch));
            events += 1;
        }
        engine.press(Key::Space);
        events += 1;
    }
    let per_key_ms = start.elapsed().as_secs_f64() * 1000.0 / events as f64;
    eprintln!("word ends: {per_key_ms:.5} ms per key");
    assert!(per_key_ms < 1.0, "word ends: {per_key_ms:.4} ms per key");
}

// Quick Telex checks each consonant key for a pair.
#[test]
fn quick_telex_stays_within_budget() {
    let words = ["ccos", "lannf", "ttooi", "apple", "saccj", "letter", "kkoong", "ccc"];
    let mut engine = Engine::new(ToneStyle::Old);
    engine.set_quick_telex(true);
    let rounds = 20_000;
    let start = Instant::now();
    let mut events = 0;
    for i in 0..rounds {
        for ch in words[i % words.len()].chars() {
            engine.press(Key::Char(ch));
            events += 1;
        }
        engine.press(Key::Space);
        events += 1;
    }
    let per_key_ms = start.elapsed().as_secs_f64() * 1000.0 / events as f64;
    eprintln!("quick telex: {per_key_ms:.5} ms per key");
    assert!(per_key_ms < 1.0, "quick telex: {per_key_ms:.4} ms per key");
}

// Quick consonants check the start and end keys of each word.
#[test]
fn quick_consonants_stay_within_budget() {
    let words = ["fas", "sakj", "wys", "big", "tieegs", "with", "jaf", "agg"];
    let mut engine = Engine::new(ToneStyle::Old);
    engine.set_quick_consonants(true);
    let rounds = 20_000;
    let start = Instant::now();
    let mut events = 0;
    for i in 0..rounds {
        for ch in words[i % words.len()].chars() {
            engine.press(Key::Char(ch));
            events += 1;
        }
        engine.press(Key::Space);
        events += 1;
    }
    let per_key_ms = start.elapsed().as_secs_f64() * 1000.0 / events as f64;
    eprintln!("quick consonants: {per_key_ms:.5} ms per key");
    assert!(per_key_ms < 1.0, "quick consonants: {per_key_ms:.4} ms per key");
}
