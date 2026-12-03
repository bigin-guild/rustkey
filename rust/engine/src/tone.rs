use crate::telex::{Letter, Modifier};
use crate::ToneStyle;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum Tone {
    Sac,
    Huyen,
    Hoi,
    Nga,
    Nang,
}

impl Tone {
    pub(crate) fn of_key(key: char) -> Option<Tone> {
        match key {
            's' => Some(Tone::Sac),
            'f' => Some(Tone::Huyen),
            'r' => Some(Tone::Hoi),
            'x' => Some(Tone::Nga),
            'j' => Some(Tone::Nang),
            _ => None,
        }
    }
}

/// Index of the letter that carries the tone, or None when the word has no vowel.
pub(crate) fn tone_index(letters: &[Letter], style: ToneStyle) -> Option<usize> {
    let mut vowels: Vec<usize> = letters
        .iter()
        .enumerate()
        .filter(|(_, letter)| letter.is_vowel())
        .map(|(index, _)| index)
        .collect();
    if vowels.is_empty() {
        return None;
    }

    // In `qu` and `gi` the u and i belong to the initial consonant. `gi` keeps
    // its i when no other vowel follows (gì); a lone `qu` has no vowel to mark.
    if letters.len() >= 2
        && letters[0].base == 'q'
        && letters[1].base == 'u'
        && letters[1].modifier == Modifier::None
    {
        vowels.retain(|&index| index != 1);
    }
    if letters.len() >= 2 && letters[0].base == 'g' && letters[1].base == 'i' && vowels.len() > 1 {
        vowels.retain(|&index| index != 1);
    }
    if vowels.is_empty() {
        return None;
    }

    for marked in ['ê', 'ơ'] {
        if let Some(&index) = vowels.iter().find(|&&i| letters[i].marked() == marked) {
            return Some(index);
        }
    }
    for marked in ['â', 'ă', 'ô'] {
        if let Some(&index) = vowels.iter().find(|&&i| letters[i].marked() == marked) {
            return Some(index);
        }
    }
    if let Some(&index) = vowels.iter().find(|&&i| letters[i].marked() == 'ư') {
        return Some(index);
    }

    if vowels.len() == 3 {
        return Some(vowels[1]);
    }
    // A closed syllable takes the tone on its last vowel in both styles
    // (hoàng, huỳnh); old and new style differ only in open oa/oe/uy.
    let ends_in_consonant = letters.last().is_some_and(|letter| !letter.is_vowel());
    if ends_in_consonant {
        return vowels.last().copied();
    }
    if vowels.len() == 2 {
        let pair = (letters[vowels[0]].marked(), letters[vowels[1]].marked());
        if matches!(pair, ('o', 'a') | ('o', 'e') | ('u', 'y')) && vowels[1] == vowels[0] + 1 {
            return Some(match style {
                ToneStyle::Old => vowels[0],
                ToneStyle::New => vowels[1],
            });
        }
    }
    Some(vowels[0])
}

/// The vowel with its modifier and `tone` written on it.
pub(crate) fn accented(letter: &Letter, tone: Tone) -> char {
    match (letter.marked(), tone) {
        ('a', Tone::Sac) => 'á',
        ('a', Tone::Huyen) => 'à',
        ('a', Tone::Hoi) => 'ả',
        ('a', Tone::Nga) => 'ã',
        ('a', Tone::Nang) => 'ạ',
        ('â', Tone::Sac) => 'ấ',
        ('â', Tone::Huyen) => 'ầ',
        ('â', Tone::Hoi) => 'ẩ',
        ('â', Tone::Nga) => 'ẫ',
        ('â', Tone::Nang) => 'ậ',
        ('ă', Tone::Sac) => 'ắ',
        ('ă', Tone::Huyen) => 'ằ',
        ('ă', Tone::Hoi) => 'ẳ',
        ('ă', Tone::Nga) => 'ẵ',
        ('ă', Tone::Nang) => 'ặ',
        ('e', Tone::Sac) => 'é',
        ('e', Tone::Huyen) => 'è',
        ('e', Tone::Hoi) => 'ẻ',
        ('e', Tone::Nga) => 'ẽ',
        ('e', Tone::Nang) => 'ẹ',
        ('ê', Tone::Sac) => 'ế',
        ('ê', Tone::Huyen) => 'ề',
        ('ê', Tone::Hoi) => 'ể',
        ('ê', Tone::Nga) => 'ễ',
        ('ê', Tone::Nang) => 'ệ',
        ('i', Tone::Sac) => 'í',
        ('i', Tone::Huyen) => 'ì',
        ('i', Tone::Hoi) => 'ỉ',
        ('i', Tone::Nga) => 'ĩ',
        ('i', Tone::Nang) => 'ị',
        ('o', Tone::Sac) => 'ó',
        ('o', Tone::Huyen) => 'ò',
        ('o', Tone::Hoi) => 'ỏ',
        ('o', Tone::Nga) => 'õ',
        ('o', Tone::Nang) => 'ọ',
        ('ô', Tone::Sac) => 'ố',
        ('ô', Tone::Huyen) => 'ồ',
        ('ô', Tone::Hoi) => 'ổ',
        ('ô', Tone::Nga) => 'ỗ',
        ('ô', Tone::Nang) => 'ộ',
        ('ơ', Tone::Sac) => 'ớ',
        ('ơ', Tone::Huyen) => 'ờ',
        ('ơ', Tone::Hoi) => 'ở',
        ('ơ', Tone::Nga) => 'ỡ',
        ('ơ', Tone::Nang) => 'ợ',
        ('u', Tone::Sac) => 'ú',
        ('u', Tone::Huyen) => 'ù',
        ('u', Tone::Hoi) => 'ủ',
        ('u', Tone::Nga) => 'ũ',
        ('u', Tone::Nang) => 'ụ',
        ('ư', Tone::Sac) => 'ứ',
        ('ư', Tone::Huyen) => 'ừ',
        ('ư', Tone::Hoi) => 'ử',
        ('ư', Tone::Nga) => 'ữ',
        ('ư', Tone::Nang) => 'ự',
        ('y', Tone::Sac) => 'ý',
        ('y', Tone::Huyen) => 'ỳ',
        ('y', Tone::Hoi) => 'ỷ',
        ('y', Tone::Nga) => 'ỹ',
        ('y', Tone::Nang) => 'ỵ',
        (other, _) => other,
    }
}
