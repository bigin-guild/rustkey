mod common;

use rustkey_engine::{Engine, ToneStyle};

fn check(ac: &str) {
    common::check_word_ends("auto_restore_cases.tsv", ac);
}

#[test]
fn ac_001_known_english_words() {
    check("AC-001");
}

#[test]
fn ac_002_invalid_vietnamese_syllables() {
    check("AC-002");
}

#[test]
fn ac_003_vietnamese_words_stay() {
    check("AC-003");
}

#[test]
fn ac_001_uy_takes_a_t_or_p_final() {
    check("UYT");
}

#[test]
fn ac_004_unchanged_words_pass() {
    for [keys, expected] in common::rows("auto_restore_cases.tsv", "AC-004") {
        let mut engine = Engine::new(ToneStyle::Old);
        assert_eq!(common::type_keys(&mut engine, &keys), expected, "AC-004: typing {keys}");
        assert!(engine.end_word().is_none(), "AC-004: {keys} asked for a replacement");
    }
}

#[test]
fn syl_001_a_rendering_that_is_no_real_syllable_comes_back_as_typed() {
    check("SYL-001");
}
