//! Where a sentence starts, for the optional capital letter.

/// What a key was, as far as sentence starts go.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Boundary {
    /// `.`, `!` or `?`.
    Mark,
    Space,
    Enter,
    /// The first letter of a word.
    Letter,
    /// Any other key: a digit, other punctuation, Backspace, an arrow, a reset.
    Other,
}

/// Tracks whether the next word starts a sentence: after a mark and a space, or after Enter.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct SentenceStart {
    pending: bool,
    after_mark: bool,
}

impl SentenceStart {
    pub fn observe(&mut self, key: Boundary) {
        match key {
            Boundary::Mark => {
                self.pending = false;
                self.after_mark = true;
            }
            Boundary::Space => {
                self.pending |= self.after_mark;
                self.after_mark = false;
            }
            Boundary::Enter => {
                self.pending = true;
                self.after_mark = false;
            }
            Boundary::Letter | Boundary::Other => *self = Self::default(),
        }
    }

    /// True when the next word starts a sentence.
    pub fn pending(&self) -> bool {
        self.pending
    }

    /// Brings back a sentence start a word took, when that word is deleted.
    pub fn resume(&mut self) {
        self.pending = true;
        self.after_mark = false;
    }
}

/// `text` with a leading letter in capitals (`đi` → `Đi`); anything else is unchanged.
pub fn capitalize_first(text: &str) -> String {
    let mut chars = text.chars();
    match chars.next() {
        Some(first) if first.is_alphabetic() => first.to_uppercase().chain(chars).collect(),
        _ => text.to_owned(),
    }
}
