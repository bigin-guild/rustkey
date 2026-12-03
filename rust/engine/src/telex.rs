use crate::tone::{self, Tone};
use crate::ToneStyle;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum Modifier {
    None,
    Circumflex,
    Breve,
    Horn,
    Stroke,
}

#[derive(Clone, Copy, Debug)]
pub(crate) struct Letter {
    pub base: char,
    pub modifier: Modifier,
}

impl Letter {
    fn plain(base: char) -> Self {
        Self {
            base,
            modifier: Modifier::None,
        }
    }

    pub(crate) fn is_vowel(&self) -> bool {
        matches!(self.base, 'a' | 'e' | 'i' | 'o' | 'u' | 'y')
    }

    /// The letter with its vowel modifier applied and no tone mark.
    pub(crate) fn marked(&self) -> char {
        match (self.base, self.modifier) {
            ('a', Modifier::Circumflex) => 'â',
            ('a', Modifier::Breve) => 'ă',
            ('e', Modifier::Circumflex) => 'ê',
            ('o', Modifier::Circumflex) => 'ô',
            ('o', Modifier::Horn) => 'ơ',
            ('u', Modifier::Horn) => 'ư',
            ('d', Modifier::Stroke) => 'đ',
            (base, _) => base,
        }
    }
}

struct Word {
    letters: Vec<Letter>,
    tone: Option<Tone>,
}

pub(crate) fn render(keys: &[char], style: ToneStyle) -> String {
    let mut word = Word {
        letters: Vec::new(),
        tone: None,
    };
    for &key in keys {
        word.press(key);
    }
    word.render(style)
}

impl Word {
    fn press(&mut self, key: char) {
        match key {
            's' | 'f' | 'r' | 'x' | 'j' => self.press_tone(key),
            'w' => self.press_w(),
            'a' => self.press_doubling('a', Modifier::Circumflex),
            'e' => self.press_doubling('e', Modifier::Circumflex),
            'o' => self.press_doubling('o', Modifier::Circumflex),
            'd' => self.press_doubling('d', Modifier::Stroke),
            _ => self.letters.push(Letter::plain(key)),
        }
    }

    fn press_tone(&mut self, key: char) {
        if !self.letters.iter().any(Letter::is_vowel) {
            self.letters.push(Letter::plain(key));
            return;
        }
        let tone = Tone::of_key(key).expect("a tone key maps to a tone");
        if self.tone == Some(tone) {
            self.tone = None;
            self.letters.push(Letter::plain(key));
        } else {
            self.tone = Some(tone);
        }
    }

    fn press_doubling(&mut self, base: char, modifier: Modifier) {
        match self.letters.last_mut() {
            Some(last) if last.base == base && last.modifier == Modifier::None => {
                last.modifier = modifier;
            }
            Some(last) if last.base == base && last.modifier == modifier => {
                last.modifier = Modifier::None;
                self.letters.push(Letter::plain(base));
            }
            _ => self.letters.push(Letter::plain(base)),
        }
    }

    fn press_w(&mut self) {
        let Some(index) = self.letters.len().checked_sub(1) else {
            self.letters.push(Letter::plain('w'));
            return;
        };
        let last = &mut self.letters[index];
        match (last.base, last.modifier) {
            ('a', Modifier::None) => last.modifier = Modifier::Breve,
            ('o' | 'u', Modifier::None) => last.modifier = Modifier::Horn,
            ('a', Modifier::Breve) | ('o' | 'u', Modifier::Horn) => {
                last.modifier = Modifier::None;
                self.letters.push(Letter::plain('w'));
            }
            _ => self.letters.push(Letter::plain('w')),
        }
    }

    fn render(&self, style: ToneStyle) -> String {
        let target = self
            .tone
            .and_then(|tone| tone::tone_index(&self.letters, style).map(|index| (index, tone)));
        self.letters
            .iter()
            .enumerate()
            .map(|(index, letter)| match target {
                Some((target_index, tone)) if target_index == index => tone::accented(letter, tone),
                _ => letter.marked(),
            })
            .collect()
    }
}
