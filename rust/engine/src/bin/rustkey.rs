//! Tiny CLI for trying the engine by hand before the macOS shell exists.

use rustkey_engine::{Engine, Key, ToneStyle, VERSION};

fn main() {
    let mut args = std::env::args().skip(1);
    match (args.next().as_deref(), args.next()) {
        (Some("type"), Some(keys)) => println!("{}", type_keys(&keys)),
        _ => println!("rustkey-engine {VERSION}"),
    }
}

fn type_keys(keys: &str) -> String {
    let mut engine = Engine::new(ToneStyle::Old);
    let mut words = Vec::new();
    let mut current = String::new();
    for key in keys.chars() {
        if key == ' ' {
            engine.press(Key::Space);
            words.push(std::mem::take(&mut current));
        } else {
            current = engine.press(Key::Char(key));
        }
    }
    words.push(current);
    words.join(" ")
}
