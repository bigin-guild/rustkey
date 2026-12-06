//! Decides whether a finished word keeps its typed keys instead of the Telex
//! rendering: an English word from the embedded list, a rendering that is not
//! a valid Vietnamese syllable, or an English word whose rendering is no
//! syllable Vietnamese uses (prd.md § 6.1).

use std::sync::OnceLock;

use crate::telex::Letter;
use crate::tone::Tone;

const ENGLISH_WORDS: &str = include_str!("../data/english_words.txt");

// The 10,000 most frequent English words (Gõ Nhanh's english_100k.txt, BSD
// 3-Clause; ATTRIBUTION.md). Read to tell a Telex undo from a real double
// letter, and to let a common word of three letters or more win over a quick
// consonant (`dog`, not dong).
const COMMON_ENGLISH: &str = include_str!("../data/english_common_10k.txt");
static COMMON: OnceLock<Vec<&'static str>> = OnceLock::new();

fn common() -> &'static [&'static str] {
    COMMON.get_or_init(|| {
        let mut words: Vec<&'static str> = COMMON_ENGLISH.lines().collect();
        // The file is in frequency order; binary search needs it sorted.
        words.sort_unstable();
        words
    })
}

// The letters-only words of Gõ Nhanh's english_100k.txt, sorted (BSD 3-Clause;
// ATTRIBUTION.md). Only read to keep a real double letter (`berry`) after a
// cancelled tone key, so it never decides a word that has no undo key.
const DICTIONARY_ENGLISH: &str = include_str!("../data/english_100k.txt");
static DICTIONARY: OnceLock<Vec<&'static str>> = OnceLock::new();

fn dictionary() -> &'static [&'static str] {
    DICTIONARY.get_or_init(|| DICTIONARY_ENGLISH.lines().collect())
}

// The syllables of Hồ Ngọc Đức's Viet74K word list (GNU GPL; ATTRIBUTION.md)
// and a few it lacks, written by scripts/gen-syllables.py: the letters with
// their vowel marks, then the tone as a digit, sorted. A rendering not on it is
// likely no Vietnamese word, so only English keys are restored for it.
const SYLLABLES: &str = include_str!("../data/vietnamese_syllables.txt");
static SYLLABLE_LIST: OnceLock<Vec<&'static str>> = OnceLock::new();

fn syllables() -> &'static [&'static str] {
    SYLLABLE_LIST.get_or_init(|| SYLLABLES.lines().collect())
}

/// Whether Vietnamese uses this syllable, by the Viet74K list.
pub(crate) fn is_real_syllable(letters: &[Letter], tone: Option<Tone>) -> bool {
    let mut key: String = letters.iter().map(Letter::marked).collect();
    key.push(match tone {
        None => '0',
        Some(Tone::Sac) => '1',
        Some(Tone::Huyen) => '2',
        Some(Tone::Hoi) => '3',
        Some(Tone::Nga) => '4',
        Some(Tone::Nang) => '5',
    });
    syllables().binary_search(&key.as_str()).is_ok()
}

/// Splits the word lists up front, so no key pays for it.
pub(crate) fn load_dictionary() {
    dictionary();
    common();
    syllables();
}

pub(crate) fn is_dictionary_english(word: &str) -> bool {
    dictionary().binary_search(&word.to_lowercase().as_str()).is_ok()
}

const INITIALS: &[&str] = &[
    "", "b", "c", "ch", "d", "đ", "g", "gh", "gi", "h", "k", "kh", "l", "m", "n", "ng", "ngh",
    "nh", "p", "ph", "q", "qu", "r", "s", "t", "th", "tr", "v", "x",
];

const VOWELS: &[&str] = &[
    "a", "ă", "â", "e", "ê", "i", "o", "ô", "ơ", "u", "ư", "y", "ai", "ao", "au", "ay", "âu",
    "ây", "eo", "êu", "ia", "iê", "iu", "oa", "oă", "oe", "oi", "ôi", "ơi", "oo", "ua", "uâ",
    "uê", "ui", "uô", "uơ", "uy", "ưa", "ưi", "ưu", "ươ", "yê", "iêu", "oai", "oao", "oay",
    "oeo", "uây", "uôi", "uya", "uyê", "uyu", "ươi", "ươu", "yêu",
];

const FINALS: &[&str] = &["", "c", "ch", "m", "n", "ng", "nh", "p", "t"];

pub(crate) fn is_english(raw: &str) -> bool {
    ENGLISH_WORDS
        .lines()
        .any(|word| word.eq_ignore_ascii_case(raw))
}

pub(crate) fn is_common_english(word: &str) -> bool {
    common().binary_search(&word.to_lowercase().as_str()).is_ok()
}

/// A syllable ending in a stop (`c`, `ch`, `p`, `t`) takes only sắc or nặng.
pub(crate) fn is_valid_word(letters: &[Letter], tone: Option<Tone>) -> bool {
    if !is_valid_syllable(letters) {
        return false;
    }
    let stop_final = letters
        .iter()
        .rposition(Letter::is_vowel)
        .map(|last_vowel| {
            let tail: String = letters[last_vowel + 1..].iter().map(Letter::marked).collect();
            matches!(tail.as_str(), "c" | "ch" | "p" | "t")
        })
        .unwrap_or(false);
    !(stop_final && matches!(tone, Some(Tone::Huyen | Tone::Hoi | Tone::Nga)))
}

fn is_vowel(c: char) -> bool {
    matches!(c, 'a' | 'ă' | 'â' | 'e' | 'ê' | 'i' | 'o' | 'ô' | 'ơ' | 'u' | 'ư' | 'y')
}

// A multi-vowel rhyme ending in a glide (i, o, u, y) is open in Vietnamese, so
// it takes no final consonant; `uynh`, `uych`, `uyt` (buýt), `uyp` (tuýp) and
// the Telex `oo` escape are the exceptions.
fn takes_no_final(vowel: &str, final_consonant: &str) -> bool {
    let multi = vowel.chars().count() > 1;
    let glide = matches!(vowel.chars().next_back(), Some('i' | 'o' | 'u' | 'y'));
    multi
        && glide
        && vowel != "oo"
        && !final_consonant.is_empty()
        && !(vowel == "uy" && matches!(final_consonant, "nh" | "ch" | "t" | "p"))
}

// A word is valid when it is `initial + vowel cluster + final`, each from the
// Vietnamese tables. The tone mark does not change that structure.
fn is_valid_syllable(letters: &[Letter]) -> bool {
    let chars: Vec<char> = letters.iter().map(Letter::marked).collect();
    let Some(first_vowel) = chars.iter().position(|&c| is_vowel(c)) else {
        return false;
    };
    let last_vowel = chars
        .iter()
        .rposition(|&c| is_vowel(c))
        .expect("the first vowel exists");

    // `gi` and `qu` are initials, so the vowel after them starts the rhyme.
    let mut initial_end = first_vowel;
    let mut vowel_start = first_vowel;
    if first_vowel == 1
        && chars.len() > 2
        && chars[2..=last_vowel].iter().any(|&c| is_vowel(c))
        && ((chars[0] == 'g' && chars[1] == 'i') || (chars[0] == 'q' && chars[1] == 'u'))
    {
        initial_end = 2;
        vowel_start = 2;
    }

    // A consonant between the first and last vowel means there is no single rhyme.
    if chars[vowel_start..=last_vowel].iter().any(|&c| !is_vowel(c)) {
        return false;
    }

    let initial: String = chars[..initial_end].iter().collect();
    let vowel: String = chars[vowel_start..=last_vowel].iter().collect();
    let final_consonant: String = chars[last_vowel + 1..].iter().collect();
    INITIALS.contains(&initial.as_str())
        && VOWELS.contains(&vowel.as_str())
        && FINALS.contains(&final_consonant.as_str())
        && !takes_no_final(&vowel, &final_consonant)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::ToneStyle;
    use crate::telex;

    #[test]
    fn common_english_matches_the_list() {
        for word in COMMON_ENGLISH.lines() {
            assert!(is_common_english(word), "{word} is on the list");
            assert!(is_common_english(&word.to_uppercase()), "{word} in capitals");
        }
        for word in ["worrk", "vieejt", "zzzz", ""] {
            assert!(!is_common_english(word), "{word} is not on the list");
        }
    }

    fn letters_of(keys: &str) -> telex::Word {
        let mut word = telex::Word::new();
        for (index, ch) in keys.chars().enumerate() {
            word.press(ch, index, crate::telex::Quick::default());
        }
        word
    }

    #[test]
    fn real_syllables() {
        for keys in ["hoaf", "vieetj", "nguwowif", "khuya", "giuwx", "xawng", "quyeenf", "ror", "roo", "uwmf", "owmf"] {
            let word = letters_of(keys);
            assert!(is_real_syllable(word.letters(), word.tone()), "{keys} is a real syllable");
        }
        // Each follows the spelling rules, but Vietnamese has no such syllable.
        for keys in ["more", "moer", "boer"] {
            let word = letters_of(keys);
            assert!(is_valid_word(word.letters(), word.tone()), "{keys} follows the spelling rules");
            assert!(!is_real_syllable(word.letters(), word.tone()), "{keys} is not a real syllable");
        }
        // Only a consonant that takes either spelling gets the other one.
        let list: Vec<&str> = SYLLABLES.lines().collect();
        for absent in ["chy0", "try0", "nhy2", "gy0"] {
            assert!(!list.contains(&absent), "{absent} is not Vietnamese");
        }
    }

    #[test]
    fn syllable_list_is_sorted_lowercase() {
        let lines: Vec<&str> = SYLLABLES.lines().collect();
        assert!(lines.len() > 8_000, "{} syllables", lines.len());
        assert!(lines.windows(2).all(|pair| pair[0] < pair[1]), "sorted and unique");
        for line in lines {
            let (letters, tone) = line.split_at(line.len() - 1);
            assert!(matches!(tone, "0" | "1" | "2" | "3" | "4" | "5"), "{line} ends in a tone digit");
            assert!(
                !letters.is_empty() && letters.chars().all(|c| "abcdeghiklmnopqrstuvxyăâđêôơư".contains(c)),
                "{line} is lowercase Vietnamese letters"
            );
        }
    }

    // Entries whose rendering is a valid syllable but whose English reading is
    // the likely one (prd.md § 6.3). Each was checked against Vietnamese: the
    // rendering is not a lexical word, or (`is`, `us`, `test`, `texts`) the
    // English reading deliberately wins. Every other entry that renders a
    // valid syllable must be dropped instead, or a Vietnamese word is corrupted.
    const ALLOWED_VALID_SYLLABLES: &[&str] = &[
        "dad", "data", "deed", "deeds", "defend", "dense", "did", "does", "donor", "error",
        "gene", "genes", "genre", "ghana", "her", "is", "meters", "metres", "next", "papa", "per", "pest", "photo", "photos", "piece",
        "pieces", "port", "post", "refuse", "sense", "sort", "tense", "term", "test", "text",
        "texts", "those", "us",
    ];

    #[test]
    fn every_list_entry_is_triaged() {
        for raw in ENGLISH_WORDS.lines() {
            let mut word = telex::Word::new();
            for (index, ch) in raw.chars().enumerate() {
                word.press(ch, index, crate::telex::Quick::default());
            }
            if word.render(ToneStyle::Old) != raw && is_valid_syllable(word.letters()) {
                assert!(
                    ALLOWED_VALID_SYLLABLES.contains(&raw),
                    "{raw} renders as a valid Vietnamese syllable; drop it or allow it explicitly"
                );
            }
        }
    }
}
