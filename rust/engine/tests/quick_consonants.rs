mod common;

use rustkey_engine::{Engine, InputMethod, Key, ToneStyle};

fn engine(setting: &str) -> Engine {
    let method = if setting == "vni-cons" { InputMethod::Vni } else { InputMethod::Telex };
    let mut engine = Engine::with_method(ToneStyle::Old, method);
    engine.set_quick_consonants(setting != "off");
    engine.set_quick_telex(setting == "both");
    engine
}

fn check(ac: &str, end_word: bool) {
    let results = common::rows("quick_consonants_cases.tsv", ac).into_iter().map(|[setting, keys, expected]| {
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
fn ac_001_a_start_key_types_its_consonant() {
    check("AC-001", false);
}

#[test]
fn ac_002_an_end_key_types_its_consonant() {
    check("AC-002", false);
}

#[test]
fn ac_002_backspace_and_escape() {
    let mut engine = engine("cons");
    for ch in "ag".chars() {
        engine.press(Key::Char(ch));
    }
    assert_eq!(engine.press(Key::Backspace), "a");
    assert_eq!(engine.raw(), "a");

    engine.press(Key::Backspace);
    assert_eq!(engine.press(Key::Char('f')), "ph");
    assert_eq!(engine.press(Key::Backspace), "");
    assert_eq!(engine.raw(), "");

    for ch in "fag".chars() {
        engine.press(Key::Char(ch));
    }
    assert_eq!(engine.word(), "phang");
    assert_eq!(engine.press(Key::Escape), "fag");

    // A pair's Backspace takes its tone too, and an undone pair leaves none.
    for ch in "jf".chars() {
        engine.press(Key::Char(ch));
    }
    assert_eq!(engine.word(), "gì");
    assert_eq!(engine.press(Key::Backspace), "");
    assert_eq!(engine.raw(), "");
    for ch in "jfj".chars() {
        engine.press(Key::Char(ch));
    }
    assert_eq!(engine.press(Key::Backspace), "");
    assert_eq!(engine.raw(), "");
}

#[test]
fn ac_003_word_ends() {
    check("AC-003", true);
}

#[test]
fn ac_004_off_and_vni_are_unchanged() {
    check("AC-004", false);
}
