use crate::telex;
use crate::{Key, ToneStyle};

/// Holds the word being typed and renders it after each key.
pub struct Engine {
    raw: Vec<char>,
    rendered: String,
    style: ToneStyle,
}

impl Engine {
    /// Starts a word-less engine using `style` for tone placement.
    pub fn new(style: ToneStyle) -> Self {
        Self {
            raw: Vec::new(),
            rendered: String::new(),
            style,
        }
    }

    /// Applies one key and returns the word as it should now be displayed.
    pub fn press(&mut self, key: Key) -> String {
        match key {
            Key::Char(ch) => {
                self.raw.push(ch);
                self.rendered = telex::render(&self.raw, self.style);
            }
            Key::Backspace => {
                self.raw.pop();
                self.rendered = telex::render(&self.raw, self.style);
            }
            Key::Escape => {
                let restored = self.raw.iter().collect();
                self.raw.clear();
                self.rendered.clear();
                return restored;
            }
            Key::Space | Key::Enter => {
                self.raw.clear();
                self.rendered.clear();
            }
        }
        self.rendered.clone()
    }

    /// The word as it should currently be displayed.
    pub fn word(&self) -> &str {
        &self.rendered
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn retains_only_the_current_word() {
        let mut engine = Engine::new(ToneStyle::Old);
        for _ in 0..10_000 {
            for ch in "vieejt".chars() {
                engine.press(Key::Char(ch));
            }
            engine.press(Key::Space);
        }
        for ch in "vieejt".chars() {
            engine.press(Key::Char(ch));
        }
        assert!(engine.raw.len() <= 6, "raw keys retained: {}", engine.raw.len());
        assert!(
            engine.rendered.len() <= 12,
            "rendered bytes retained: {}",
            engine.rendered.len()
        );
    }
}
