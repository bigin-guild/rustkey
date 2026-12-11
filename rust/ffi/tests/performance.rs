//! The FFI wrapper is the shell's key-handling hot path; keep its per-key
//! budget measured (constitution § IV).

use std::sync::{Mutex, MutexGuard};
use std::time::Instant;

use rustkey_ffi::{vietkey_add_learned_word, vietkey_init, vietkey_keys_type, vietkey_process_key};

static TEST_LOCK: Mutex<()> = Mutex::new(());

fn lock() -> MutexGuard<'static, ()> {
    TEST_LOCK
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner())
}

const OLD_STYLE: i32 = 0;
const SPACE: u16 = 49;

#[test]
fn processes_a_hundred_thousand_keys_within_budget() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);
    let keys = [9u16, 34, 14, 14, 38, 17]; // v i e e j t
    let count = 100_000;

    let start = Instant::now();
    for i in 0..count {
        if i % keys.len() == 0 {
            vietkey_process_key(SPACE, 0, 0);
        }
        vietkey_process_key(keys[i % keys.len()], 0, 0);
    }
    let per_key_ms = start.elapsed().as_secs_f64() * 1000.0 / count as f64;
    assert!(per_key_ms < 1.0, "{per_key_ms:.4} ms per key");
}

#[test]
fn learned_words_stay_within_budget() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);
    for index in 0..1_000 {
        let word = format!("learned{index}\0");
        unsafe { vietkey_add_learned_word(word.as_ptr().cast()) };
    }

    let count = 50_000;
    let start = Instant::now();
    for _ in 0..count {
        for keycode in [9u16, 34, 14, 14, 38] {
            vietkey_process_key(keycode, 0, 0);
        }
        vietkey_process_key(SPACE, 0, 0);
    }
    let per_word_ms = start.elapsed().as_secs_f64() * 1000.0 / count as f64;
    assert!(per_word_ms < 1.0, "learned scan: {per_word_ms:.4} ms per word");
}

// A list holding a word with marks renders the typed word at each word end to
// match it, work an all-keys list skips.
#[test]
fn learned_words_with_marks_stay_within_budget() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);
    for index in 0..1_000 {
        let word = if index % 10 == 0 { format!("việt{index}\0") } else { format!("learned{index}\0") };
        unsafe { vietkey_add_learned_word(word.as_ptr().cast()) };
    }

    let count = 50_000;
    let start = Instant::now();
    for _ in 0..count {
        for keycode in [9u16, 34, 14, 14, 38] {
            vietkey_process_key(keycode, 0, 0);
        }
        vietkey_process_key(SPACE, 0, 0);
    }
    let per_word_ms = start.elapsed().as_secs_f64() * 1000.0 / count as f64;
    eprintln!("learned scan with marked words: {per_word_ms:.5} ms per word");
    assert!(per_word_ms < 1.0, "learned scan with marked words: {per_word_ms:.4} ms per word");
}

// A second Escape learns its keys on the key path, and Add checks them against
// every kept word in both tone styles and both input methods.
#[test]
fn checking_keys_against_kept_words_stays_within_budget() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);
    let kept: Vec<String> = (0..1_000).map(|index| format!("việt{index}\0")).collect();
    let start = Instant::now();
    let matches = kept
        .iter()
        .filter(|word| unsafe { vietkey_keys_type(c"vieetj".as_ptr(), word.as_ptr().cast()) } != 0)
        .count();
    let ms = start.elapsed().as_secs_f64() * 1000.0;
    eprintln!("keys against 1,000 kept words: {ms:.4} ms");
    assert_eq!(matches, 0);
    assert!(ms < 1.0, "keys against 1,000 kept words: {ms:.4} ms");
}
