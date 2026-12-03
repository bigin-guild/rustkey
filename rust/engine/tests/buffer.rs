use rustkey_engine::{Engine, Key, ToneStyle};

fn type_keys(engine: &mut Engine, keys: &str) {
    for ch in keys.chars() {
        engine.press(Key::Char(ch));
    }
}

#[test]
fn space_and_enter_end_the_word() {
    let mut engine = Engine::new(ToneStyle::Old);
    type_keys(&mut engine, "vieejt");
    assert_eq!(engine.word(), "việt");

    assert_eq!(engine.press(Key::Space), "");
    assert_eq!(engine.word(), "");

    engine.press(Key::Char('v'));
    assert_eq!(engine.word(), "v");

    assert_eq!(engine.press(Key::Enter), "");
    assert_eq!(engine.word(), "");

    engine.press(Key::Char('a'));
    assert_eq!(engine.word(), "a");
}

#[test]
fn escape_restores_the_raw_keys() {
    let mut engine = Engine::new(ToneStyle::Old);
    type_keys(&mut engine, "vieejt");
    assert_eq!(engine.word(), "việt");

    assert_eq!(engine.press(Key::Escape), "vieejt");
    assert_eq!(engine.word(), "");

    engine.press(Key::Char('v'));
    assert_eq!(engine.word(), "v");
}

#[test]
fn backspace_recomputes_the_word() {
    let mut engine = Engine::new(ToneStyle::Old);
    type_keys(&mut engine, "vieejt");
    assert_eq!(engine.word(), "việt");

    assert_eq!(engine.press(Key::Backspace), "việ");
    assert_eq!(engine.press(Key::Backspace), "viê");
}
