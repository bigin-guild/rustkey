mod common;

use rustkey_engine::{Engine, ToneStyle};

fn check(ac: &str) {
    let results = common::rows("telex_cases.tsv", ac).into_iter().map(|[style, keys, expected]| {
        let style = if style == "new" { ToneStyle::New } else { ToneStyle::Old };
        let got = common::type_keys(&mut Engine::new(style), &keys);
        (keys, expected, got)
    });
    common::assert_rows(ac, results);
}

#[test]
fn ac_001_vowel_modifiers() {
    check("AC-001");
}

#[test]
fn ac_002_d_stroke() {
    check("AC-002");
}

#[test]
fn ac_003_tone_keys() {
    check("AC-003");
}

#[test]
fn ac_004_repeated_key_undoes() {
    check("AC-004");
}

#[test]
fn ac_005_tone_after_letters() {
    check("AC-005");
}

#[test]
fn ac_006_tone_style() {
    check("AC-006");
}
