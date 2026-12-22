mod common;

use rustkey_engine::{Engine, InputMethod, Key, ToneStyle};

fn engine(setting: &str) -> Engine {
    let method = if setting == "vni-quick" { InputMethod::Vni } else { InputMethod::Telex };
    let mut engine = Engine::with_method(ToneStyle::Old, method);
    engine.set_quick_telex(setting != "off");
    engine
}

fn check(ac: &str, end_word: bool) {
    let results = common::rows("quick_telex_cases.tsv", ac).into_iter().map(|[setting, keys, expected]| {
        let mut engine = engine(&setting);
        let got = if end_word {
            common::finish(&mut engine, &keys)
        } else {
            common::type_keys(&mut engine, &keys)
        };
        (format!("{setting} {keys}"), expected, got)
    });
    common::assert_rows(ac, results);
}

#[test]
fn ac_001_a_doubled_consonant_types_its_pair() {
    check("AC-001", false);
}

#[test]
fn ac_001_backspace_and_escape() {
    let mut engine = engine("quick");
    for ch in "ccos".chars() {
        engine.press(Key::Char(ch));
    }
    assert_eq!(engine.press(Key::Backspace), "ch");
    assert_eq!(engine.press(Key::Backspace), "c");
    assert_eq!(engine.press(Key::Backspace), "");

    for ch in "ccos".chars() {
        engine.press(Key::Char(ch));
    }
    assert_eq!(engine.press(Key::Escape), "ccos");

    // An undone pair's stranded tone goes with the Backspace that follows.
    for ch in "ggfg".chars() {
        engine.press(Key::Char(ch));
    }
    assert_eq!(engine.press(Key::Backspace), "g");
    assert_eq!(engine.press(Key::Backspace), "");
    assert_eq!(engine.raw(), "");

    // The setting outlives the word.
    for ch in "ttooi".chars() {
        engine.press(Key::Char(ch));
    }
    assert_eq!(engine.word(), "thôi");
}

#[test]
fn ac_002_english_words_come_back() {
    check("AC-002", true);
}

#[test]
fn ac_003_off_and_vni_are_unchanged() {
    check("AC-003", false);
}
