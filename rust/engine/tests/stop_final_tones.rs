//! Huyền, hỏi and ngã keys on a syllable ending in c, ch, p or t are typed as
//! plain characters, so the word never shows a tone Vietnamese can't spell.

mod common;

use rustkey_engine::{Engine, InputMethod, ToneStyle};

struct Case {
    method: InputMethod,
    keys: String,
    screen: String,
    ended: String,
}

fn cases() -> Vec<Case> {
    common::corpus("stop_final_tones.tsv")
        .into_iter()
        .map(|fields| Case {
            method: common::method(&fields[0]),
            keys: fields[1].clone(),
            screen: fields[2].clone(),
            ended: fields[3].clone(),
        })
        .collect()
}

fn type_keys(case: &Case) -> (String, String) {
    let mut engine = Engine::with_method(ToneStyle::Old, case.method);
    let shown = common::type_keys(&mut engine, &case.keys);
    let ended = engine.end_word().unwrap_or_else(|| shown.clone());
    (shown, ended)
}

#[test]
fn ac_001_vni_refuses_the_tone_while_typing() {
    let results = cases()
        .into_iter()
        .filter(|case| case.method == InputMethod::Vni)
        .map(|case| (case.keys.clone(), case.screen.clone(), type_keys(&case).0));
    common::assert_rows("AC-001 (VNI, while typing)", results);
}

#[test]
fn ac_002_telex_refuses_the_tone_while_typing() {
    let results = cases()
        .into_iter()
        .filter(|case| case.method == InputMethod::Telex)
        .map(|case| (case.keys.clone(), case.screen.clone(), type_keys(&case).0));
    common::assert_rows("AC-002 (Telex, while typing)", results);
}

#[test]
fn word_end_is_unchanged() {
    let results = cases()
        .into_iter()
        .map(|case| (case.keys.clone(), case.ended.clone(), type_keys(&case).1));
    common::assert_rows("the word's end", results);
}
