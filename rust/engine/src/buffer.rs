use crate::abbreviations::Abbreviations;
use crate::auto_restore;
use crate::telex;
use crate::tone::Tone;
use crate::{InputMethod, Key, ToneStyle};

/// The raw keys and rendering bytes kept between words: an ordinary word fits,
/// so a letter key allocates nothing, and a very long one gives the rest back.
const KEPT_KEYS: usize = 64;
const KEPT_BYTES: usize = 256;

/// Holds the word being typed and renders it after each key.
pub struct Engine {
    word: telex::Word,
    raw: Vec<char>,
    style: ToneStyle,
    method: InputMethod,
    quick: telex::Quick,
    rendered: String,
}

impl Engine {
    /// Starts a word-less engine using `style` for tone placement.
    pub fn new(style: ToneStyle) -> Self {
        Self::with_method(style, InputMethod::Telex)
    }

    /// Starts a word-less engine typing with `method`.
    pub fn with_method(style: ToneStyle, method: InputMethod) -> Self {
        auto_restore::load_dictionary();
        Self {
            word: telex::Word::new(),
            raw: Vec::new(),
            style,
            method,
            quick: telex::Quick::default(),
            rendered: String::new(),
        }
    }

    /// Turns Quick Telex on or off: a doubled consonant types its pair (`cc` → ch).
    pub fn set_quick_telex(&mut self, on: bool) {
        self.quick.telex = on;
    }

    /// Turns quick consonants on or off: `f` → ph, `j` → gi, `w` → qu to start
    /// a word, `g` → ng, `h` → nh, `k` → ch after a vowel.
    pub fn set_quick_consonants(&mut self, on: bool) {
        self.quick.consonants = on;
    }

    /// Applies one key and returns the word as it should now be displayed.
    pub fn press(&mut self, key: Key) -> String {
        match key {
            Key::Char(ch) => {
                self.press_char(ch);
            }
            Key::Backspace => {
                let removed = self.word.backspace(self.style);
                if removed.is_empty() {
                    self.forget_word();
                } else {
                    let mut sorted = removed;
                    sorted.sort_unstable();
                    for &index in sorted.iter().rev() {
                        self.raw.remove(index);
                    }
                    if self.raw.is_empty() {
                        self.forget_word();
                    } else {
                        self.word.remap(&sorted);
                        self.word.render_into(self.style, &mut self.rendered);
                    }
                }
            }
            Key::Escape => {
                let restored = self.raw.drain(..).collect();
                self.forget_word();
                return restored;
            }
            Key::Space | Key::Enter => {
                self.end_word();
            }
        }
        self.rendered.clone()
    }

    /// Like `press(Key::Char(ch))`, lending the rendered word instead of copying it.
    pub fn press_char(&mut self, ch: char) -> &str {
        self.raw.push(ch);
        match self.method {
            InputMethod::Telex => self.word.press(ch, self.raw.len() - 1, self.quick),
            InputMethod::Vni => self.word.press_vni(ch, self.raw.len() - 1),
        }
        self.word.render_into(self.style, &mut self.rendered);
        &self.rendered
    }

    /// Drops the word, keeping its buffers and the Quick settings, and types
    /// on with `style` and `method`.
    pub fn reset(&mut self, style: ToneStyle, method: InputMethod) {
        self.forget_word();
        self.style = style;
        self.method = method;
    }

    /// Ends the word: the text to type instead of the rendering (a shortcut
    /// expansion or the raw English keys), or `None` when the rendering stands.
    pub fn end_word(&mut self) -> Option<String> {
        self.end_word_with(Abbreviations::builtin_ref())
    }

    /// Like `end_word`, expanding `abbreviations` instead of the built-in list.
    pub fn end_word_with(&mut self, abbreviations: &Abbreviations) -> Option<String> {
        let replacement = if self.raw.is_empty() {
            None
        } else {
            let raw: String = self.raw.iter().collect();
            // Checked at most once per word, though three branches ask.
            let valid_cell = std::cell::OnceCell::new();
            let is_valid = || {
                *valid_cell.get_or_init(|| auto_restore::is_valid_word(self.word.letters(), self.word.tone()))
            };
            if let Some(expansion) = abbreviations.expand(&raw) {
                Some(expansion.to_string())
            } else if auto_restore::is_chat_word(&self.rendered) || self.is_capital_abbreviation(&raw, &is_valid) {
                None
            } else if auto_restore::is_english(&raw) {
                (raw != self.rendered).then_some(raw)
            } else if self.raw.len() >= 3
                && self.word.has_quick_consonant()
                && auto_restore::is_common_english(&raw)
            {
                // A quick consonant gives way to a common English word (`dog`,
                // `ask`); the consonant typed in full stays Vietnamese. Two
                // keys are the shortcut's own words (`ah` → anh, `fa` → pha).
                (raw != self.rendered).then_some(raw)
            } else if self.method == InputMethod::Telex
                && is_valid()
                && !auto_restore::is_real_syllable(self.word.letters(), self.word.tone())
                && auto_restore::is_dictionary_english(&raw)
                && self.undone_keys(&raw).0.is_empty()
            {
                // An English word whose rendering follows the spelling rules
                // but is no syllable Vietnamese uses (`more` → `mỏe`). Keys
                // that aren't English keep the rendering, so a syllable the
                // list lacks (`uwmf` → `ừm`) still types.
                (raw != self.rendered).then_some(raw)
            } else if self.method == InputMethod::Vni && !is_valid() {
                // VNI marks are digits, never letters of an English word: a
                // word that isn't Vietnamese is the keys typed. Only a doubled
                // digit (`a11`) is plainly an undo; a later one (`d9a9`) may
                // be meant.
                let cancel = self.word.cancel_keys();
                let typed: String = self
                    .raw
                    .iter()
                    .enumerate()
                    .filter(|&(index, &ch)| {
                        !(cancel.contains(&index) && index > 0 && self.raw[index - 1] == ch)
                    })
                    .map(|(_, &ch)| ch)
                    .collect();
                (typed != self.rendered).then_some(typed)
            } else if !is_valid() {
                // A real double letter (`mass`) and an undo (`worrk`) are the
                // same keys: the spelling without the undo keys wins when only
                // it is a common English word, then the typed keys when they
                // are an English word, then the spelling without the undo keys
                // (`toolbarr` → `toolbar`), and the screen text otherwise
                // (`minissforum` → `minisforum`). Of three tone
                // keys in a row one always goes (`passs` → `pass`), and so does
                // a third press that undid a mark (`aaa` → `aa`, `dddl` → `ddl`).
                // The key that goes is the one before the undo key, as on the
                // screen (`PaSss` → `Pass`).
                let cancel = self.word.cancel_keys();
                let (third, shown, quick) = self.undone_keys(&raw);
                let same = |a: usize, b: usize| self.raw[a].eq_ignore_ascii_case(&self.raw[b]);
                let tone_undone = |index: usize| {
                    cancel.contains(&(index + 1)) && same(index, index + 1) && is_tone_key(self.raw[index])
                };
                let typed: String = self
                    .raw
                    .iter()
                    .enumerate()
                    .filter(|&(index, _)| {
                        let of_three = tone_undone(index) && index + 2 < self.raw.len() && same(index, index + 2);
                        !of_three && !third.contains(&index)
                    })
                    .map(|(_, &ch)| ch)
                    .collect();
                let undone: String = self
                    .raw
                    .iter()
                    .enumerate()
                    .filter(|&(index, _)| !tone_undone(index) && !third.contains(&index))
                    .map(|(_, &ch)| ch)
                    .collect();
                let chosen = if quick && !auto_restore::is_common_english(&raw) {
                    // A Quick pair undone by its key pressed again (`ccc`
                    // shows cc): the screen shows the letters meant.
                    self.rendered.clone()
                } else if undone != typed
                    && auto_restore::is_common_english(&undone)
                    && !auto_restore::is_common_english(&typed)
                {
                    undone
                } else if !(self.word.undone_marks().is_empty() && !shown)
                    && !auto_restore::is_dictionary_english(&typed)
                {
                    // A repeat took a reached-back circumflex off (`theeme`), a
                    // second `w` a horn or breve (`tuww`), or a fourth key put
                    // the mark back (`coooongs`): the screen already shows the
                    // word meant.
                    self.rendered.clone()
                } else if undone == typed || auto_restore::is_dictionary_english(&typed) {
                    typed
                } else if auto_restore::is_dictionary_english(&undone) {
                    undone
                } else {
                    // Neither spelling is English: the cancel keys were Telex
                    // commands, so the word stays as the screen shows it.
                    self.rendered.clone()
                };
                (chosen != self.rendered).then_some(chosen)
            } else {
                None
            }
        };
        self.forget_word();
        replacement
    }

    // A word in capitals with no tone is an abbreviation when it has no vowel
    // and a stroke (`ĐL`, `HĐND`), or one vowel, marked, among consonants in
    // keys that are no English word (`ƯCLN`, `BCHTƯ`): there is no syllable to
    // check. Two letters with a vowel are left to the rules (VNI `A6B`).
    fn is_capital_abbreviation(&self, raw: &str, is_valid: &dyn Fn() -> bool) -> bool {
        let letters = self.word.letters();
        if letters.len() < 2
            || self.word.tone().is_some()
            || !self.rendered.chars().all(char::is_uppercase)
        {
            return false;
        }
        let mut vowels = letters.iter().filter(|letter| letter.is_vowel());
        match (vowels.next(), vowels.next()) {
            (None, _) => letters.iter().any(|letter| letter.modifier == telex::Modifier::Stroke),
            (Some(vowel), None) => {
                letters.len() >= 3
                    && vowel.modifier != telex::Modifier::None
                    && !is_valid()
                    && !auto_restore::is_english(raw)
                    && !auto_restore::is_common_english(raw)
                    && !auto_restore::is_dictionary_english(raw)
            }
            _ => false,
        }
    }

    // What the undo keys other than tone keys did, each undoing the key
    // before it: the keys a third `a`, `e`, `o` or `d` undid, which always go
    // (`aaa`, `ddd`), except in a common English word spelt so (`ieee`);
    // whether the screen is to stand unless the keys are an English word (a
    // second `w` after its vowel, `uww`; a Quick final consonant, `tahh`; a
    // run a further key marked again, `aaaa` shows aâ); and whether a Quick
    // Telex pair was undone by a third key (`ccc`) or `qu` by a second `w`.
    fn undone_keys(&self, raw: &str) -> (Vec<usize>, bool, bool) {
        let cancel = self.word.cancel_keys();
        let same = |a: usize, b: usize| self.raw[a].eq_ignore_ascii_case(&self.raw[b]);
        let (mut third, mut shown, mut quick) = (Vec::new(), false, false);
        for &key in cancel {
            if key == 0 || !same(key - 1, key) || is_tone_key(self.raw[key]) {
                continue;
            }
            let mut end = key;
            while end + 1 < self.raw.len() && same(end, end + 1) {
                end += 1;
            }
            if !cancel.contains(&end) {
                shown = true;
                continue;
            }
            let of_three = key > 1 && same(key - 2, key);
            if matches!(self.raw[key].to_ascii_lowercase(), 'a' | 'e' | 'o' | 'd') {
                if of_three {
                    third.push(key - 1);
                }
            } else if of_three || key == 1 {
                quick = true;
            } else {
                shown = true;
            }
        }
        if !third.is_empty() && auto_restore::is_common_english(raw) {
            third.clear();
        }
        (third, shown, quick)
    }

    /// Empties the word, keeping its buffers for the next one up to the kept sizes.
    fn forget_word(&mut self) {
        self.word.clear();
        self.raw.clear();
        self.raw.shrink_to(KEPT_KEYS);
        self.rendered.clear();
        self.rendered.shrink_to(KEPT_BYTES);
    }

    /// The word as it should currently be displayed.
    pub fn word(&self) -> &str {
        &self.rendered
    }

    /// The raw keys still in the word; Escape returns them.
    pub fn raw(&self) -> String {
        self.raw.iter().collect()
    }
}

fn is_tone_key(key: char) -> bool {
    Tone::of_key(key.to_ascii_lowercase()).is_some()
}

#[cfg(test)]
mod tests {
    use super::*;

    // A held key or a pasted URL is one very long word; ending it any way gives
    // its memory back, and an ordinary word keeps its buffers.
    #[test]
    fn a_very_long_word_gives_its_memory_back_when_it_ends() {
        for end in [Key::Space, Key::Escape, Key::Backspace] {
            let mut engine = Engine::new(ToneStyle::Old);
            for _ in 0..10_000 {
                engine.press(Key::Char('b'));
            }
            match end {
                Key::Backspace => {
                    for _ in 0..10_000 {
                        engine.press(Key::Backspace);
                    }
                }
                key => {
                    engine.press(key);
                }
            }
            assert!(
                engine.raw.capacity() <= KEPT_KEYS && engine.rendered.capacity() <= KEPT_BYTES,
                "{end:?} kept {} keys and {} bytes",
                engine.raw.capacity(),
                engine.rendered.capacity()
            );
        }
        let mut engine = Engine::new(ToneStyle::Old);
        for ch in "vieejt".chars() {
            engine.press(Key::Char(ch));
        }
        engine.press(Key::Space);
        assert!(engine.raw.capacity() > 0 && engine.rendered.capacity() > 0, "an ordinary word's buffers were dropped");
    }

    #[test]
    fn reset_gives_a_very_long_words_memory_back() {
        let mut engine = Engine::new(ToneStyle::Old);
        for _ in 0..10_000 {
            engine.press(Key::Char('b'));
        }
        engine.reset(ToneStyle::Old, InputMethod::Telex);
        assert!(engine.raw.capacity() <= KEPT_KEYS && engine.rendered.capacity() <= KEPT_BYTES);
    }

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
