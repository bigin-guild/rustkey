//! Tiny CLI for trying the engine by hand before the macOS shell exists.

use rustkey_engine::{Engine, InputMethod, Key, ToneStyle, VERSION};

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    match args.iter().map(String::as_str).collect::<Vec<_>>().as_slice() {
        ["type", "--vni" | "--quick"] => println!(),
        ["type", "--vni", keys] => println!("{}", type_keys(keys, InputMethod::Vni, false)),
        ["type", "--quick", keys] => println!("{}", type_keys(keys, InputMethod::Telex, true)),
        ["type", keys] => println!("{}", type_keys(keys, InputMethod::Telex, false)),
        _ => println!("rustkey-engine {VERSION}"),
    }
}

fn type_keys(keys: &str, method: InputMethod, quick: bool) -> String {
    let mut engine = Engine::with_method(ToneStyle::Old, method);
    engine.set_quick_telex(quick);
    engine.set_quick_consonants(quick);
    let mut words = Vec::new();
    let mut current = String::new();
    for key in keys.chars() {
        if key == ' ' {
            let shown = std::mem::take(&mut current);
            words.push(engine.end_word().unwrap_or(shown));
        } else {
            current = engine.press(Key::Char(key));
        }
    }
    let last = std::mem::take(&mut current);
    words.push(engine.end_word().unwrap_or(last));
    words.join(" ")
}
