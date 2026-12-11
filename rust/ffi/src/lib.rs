//! C ABI bridge from the Swift shell to the pure Rust engine.
//!
//! The shell sends one macOS keycode at a time and gets back PASS_THROUGH
//! (forward the original event), REPLACE (delete `backspaces` characters and
//! type `text`, both the whole word, whose first `kept` characters both replace
//! actions leave as they were; every count is in Unicode scalars), or REPLACE_AND_PASS (do the replacement, then forward the key,
//! so a restored word keeps the user's own Space or Enter). All key mapping and
//! pass/replace decisions live here, so the shell holds no input logic.

mod keycode;

use std::ffi::{CStr, CString, c_char};
use std::panic::{AssertUnwindSafe, catch_unwind};
use std::sync::{Mutex, OnceLock};

use rustkey_engine::sentence::{Boundary, SentenceStart, capitalize_first, capitalize_first_into};
use rustkey_engine::{Abbreviations, BUILTIN_TSV, Engine, InputMethod, Key, ToneStyle};

/// A chord's modifier bit, from `CGEventFlags`.
const SHIFT: u64 = 1 << 17;
const CONTROL: u64 = 1 << 18;
const OPTION: u64 = 1 << 19;
const COMMAND: u64 = 1 << 20;
const CAPS_LOCK: u64 = 1 << 16;

/// What the shell should do with the key it just captured.
#[repr(C)]
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum VietkeyAction {
    PassThrough = 0,
    Replace = 1,
    /// Replace the word, then let the captured key reach the app.
    ReplaceAndPass = 2,
}

/// The action plus what to type. `text` is valid until the next FFI call.
#[repr(C)]
#[derive(Clone, Copy, Debug)]
pub struct VietkeyResult {
    pub action: VietkeyAction,
    pub text: *const c_char,
    pub text_len: usize,
    pub backspaces: usize,
    /// Leading characters of the word the replacement leaves as they were.
    pub kept: usize,
}

/// The bytes kept between words for what the field shows, the reply text and the
/// keys Escape gave back: an ordinary word fits, a very long one gives the rest back.
const KEPT_BYTES: usize = 256;

struct State {
    style: ToneStyle,
    method: InputMethod,
    english: bool,
    engine: Engine,
    // Learned words (rolled back twice with Escape, or added in Settings):
    // keys are restored at word end (prd.md § 6.1), a word with marks keeps
    // its rendering.
    learned: Vec<String>,
    // The user's shortcuts; the built-in list until the shell sets its own.
    abbreviations: Abbreviations,
    // The "Capitalize sentences" setting, where the next sentence starts, and
    // whether the word being typed starts one.
    capitalize: bool,
    sentence: SentenceStart,
    // The "Quick Telex" and "Quick consonants" settings, given to each word's engine.
    quick_telex: bool,
    quick_consonants: bool,
    capital_word: bool,
    // The word follows a domain, path or email character with no space
    // (`google.vn`): a shortcut there is part of a name, not a word.
    joined: bool,
    // A shortcut ended by a joining character (`vn.`), as its expansion with
    // that character and the characters it replaces: Space or Return next
    // expands it, any other key leaves the name (`vn.com`).
    waiting: Option<(String, usize)>,
    // "Escape gives back the typed keys": off, Escape only ends the word.
    escape_restores: bool,
    // The keys the last restoring Escape gave back, NUL-terminated: learned
    // words match the keys typed, not the sentence capital shown.
    escaped: Vec<u8>,
    // What the focused field currently shows for this word.
    shown: String,
    // The word with its sentence capital, kept so a letter key allocates nothing.
    capped: String,
    // NUL-terminated UTF-8 for `VietkeyResult::text`.
    text: Vec<u8>,
    // NUL-terminated UTF-8 for `vietkey_render_keys`.
    rendered: Vec<u8>,
    // The keys `vietkey_keys_type` last rendered, with the Quick settings then and
    // their words in both tone styles and both methods: Add checks one key
    // sequence against every kept word, on the key path when Escape learns it.
    typed_by: Option<(String, bool, bool, [String; 4])>,
}

impl State {
    fn new(style: ToneStyle) -> Self {
        Self {
            style,
            method: InputMethod::Telex,
            english: false,
            engine: Engine::new(style),
            learned: Vec::new(),
            abbreviations: Abbreviations::builtin(),
            capitalize: false,
            sentence: SentenceStart::default(),
            quick_telex: false,
            quick_consonants: false,
            capital_word: false,
            joined: false,
            waiting: None,
            escape_restores: true,
            escaped: Vec::new(),
            shown: String::new(),
            capped: String::new(),
            text: Vec::new(),
            rendered: Vec::new(),
            typed_by: None,
        }
    }

    fn end_word(&mut self) {
        self.engine.reset(self.style, self.method);
        self.engine.set_quick_telex(self.quick_telex);
        self.engine.set_quick_consonants(self.quick_consonants);
        self.shown.clear();
        self.shown.shrink_to(KEPT_BYTES);
        self.capped.clear();
        self.capped.shrink_to(KEPT_BYTES);
        self.text.clear();
        self.capital_word = false;
        self.joined = false;
        self.waiting = None;
    }

    /// The word `keys` type in `style` with the current method and Quick settings.
    fn render(&self, style: ToneStyle, keys: &str) -> String {
        self.render_in(style, self.method, keys)
    }

    fn render_in(&self, style: ToneStyle, method: InputMethod, keys: &str) -> String {
        let mut engine = Engine::with_method(style, method);
        engine.set_quick_telex(self.quick_telex);
        engine.set_quick_consonants(self.quick_consonants);
        for key in keys.chars() {
            engine.press(Key::Char(key));
        }
        engine.word().to_owned()
    }

    /// Whether a learned word with marks is this word, in either tone style, so
    /// switching the style keeps it.
    fn keeps(&self, raw: &str) -> bool {
        let mut marked = self.learned.iter().filter(|word| !word.is_ascii()).peekable();
        if marked.peek().is_none() {
            return false;
        }
        let other = match self.style {
            ToneStyle::Old => ToneStyle::New,
            ToneStyle::New => ToneStyle::Old,
        };
        let shown = self.engine.word();
        let mut other_shown = None;
        marked.any(|word| word == shown || word == other_shown.get_or_insert_with(|| self.render(other, raw)))
    }

    /// The word's output, with its first letter in capitals when it starts a sentence.
    fn with_capital(&self, text: String) -> String {
        if self.capital_word {
            capitalize_first(&text)
        } else {
            text
        }
    }
}

static STATE: Mutex<Option<State>> = Mutex::new(None);

fn pass_through() -> VietkeyResult {
    VietkeyResult {
        action: VietkeyAction::PassThrough,
        text: std::ptr::null(),
        text_len: 0,
        backspaces: 0,
        kept: 0,
    }
}

// A panic unwinding out of an `extern "C"` function aborts the process, and
// with it the user's keyboard: drop the word and give the harmless answer.
fn guarded<T>(fallback: T, body: impl FnOnce() -> T) -> T {
    catch_unwind(AssertUnwindSafe(body)).unwrap_or_else(|_| {
        let mut guard = STATE
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        if let Some(state) = guard.as_mut() {
            state.end_word();
        }
        fallback
    })
}

// Characters at the start of `shown` that `word` repeats.
fn kept_chars(shown: &str, word: &str) -> usize {
    shown.chars().zip(word.chars()).take_while(|(a, b)| a == b).count()
}

fn replace_with(state: &mut State, text: &str, backspaces: usize, kept: usize) -> VietkeyResult {
    state.text.clear();
    state.text.extend_from_slice(text.as_bytes());
    state.text.push(0);
    VietkeyResult {
        action: VietkeyAction::Replace,
        text: state.text.as_ptr().cast(),
        text_len: text.len(),
        backspaces,
        kept,
    }
}

fn replace_word(state: &mut State, backspaces: usize, kept: usize) -> VietkeyResult {
    let State { text, shown, .. } = state;
    text.clear();
    text.extend_from_slice(shown.as_bytes());
    text.push(0);
    VietkeyResult {
        action: VietkeyAction::Replace,
        text: text.as_ptr().cast(),
        text_len: shown.len(),
        backspaces,
        kept,
    }
}

fn replace_and_pass(state: &mut State, text: &str, backspaces: usize, kept: usize) -> VietkeyResult {
    let mut result = replace_with(state, text, backspaces, kept);
    result.action = VietkeyAction::ReplaceAndPass;
    result
}

/// Starts a word-less engine. `tone_style` is 0 for old, 1 for new.
#[unsafe(no_mangle)]
pub extern "C" fn vietkey_init(tone_style: i32) {
    guarded((), || init(tone_style))
}

fn init(tone_style: i32) {
    let style = if tone_style == 1 {
        ToneStyle::New
    } else {
        ToneStyle::Old
    };
    let mut guard = STATE
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    *guard = Some(State::new(style));
}

/// Ends the current word without injecting anything.
#[unsafe(no_mangle)]
pub extern "C" fn vietkey_reset() {
    guarded((), reset)
}

fn reset() {
    let mut guard = STATE
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    if let Some(state) = guard.as_mut() {
        // The caret moved or the app changed: what precedes it is unknown.
        state.sentence = SentenceStart::default();
        state.end_word();
    }
}

/// Turns Escape's roll-back of the word to its typed keys on (1) or off (0).
#[unsafe(no_mangle)]
pub extern "C" fn vietkey_set_escape_restores(on: i32) {
    guarded((), || {
        let mut guard = STATE
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        if let Some(state) = guard.as_mut() {
            state.escape_restores = on != 0;
        }
    })
}

/// Turns the capital letter at a sentence start on (1) or off (0).
#[unsafe(no_mangle)]
pub extern "C" fn vietkey_set_capitalize_sentences(on: i32) {
    guarded((), || {
        let mut guard = STATE
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        if let Some(state) = guard.as_mut() {
            state.capitalize = on != 0;
        }
    })
}

/// Turns Quick Telex on (1) or off (0): `cc` → ch, `nn` → ng and the other pairs.
#[unsafe(no_mangle)]
pub extern "C" fn vietkey_set_quick_telex(on: i32) {
    guarded((), || {
        let mut guard = STATE
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        if let Some(state) = guard.as_mut() {
            state.quick_telex = on != 0;
            state.end_word();
        }
    })
}

/// Turns quick consonants on (1) or off (0): `f` → ph to start a word, `g` → ng to end one.
#[unsafe(no_mangle)]
pub extern "C" fn vietkey_set_quick_consonants(on: i32) {
    guarded((), || {
        let mut guard = STATE
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        if let Some(state) = guard.as_mut() {
            state.quick_consonants = on != 0;
            state.end_word();
        }
    })
}

/// Types Telex (0) or VNI (1).
#[unsafe(no_mangle)]
pub extern "C" fn vietkey_set_input_method(method: i32) {
    guarded((), || set_input_method(method))
}

fn set_input_method(method: i32) {
    let mut guard = STATE
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    if let Some(state) = guard.as_mut() {
        state.method = if method == 1 { InputMethod::Vni } else { InputMethod::Telex };
        state.end_word();
    }
}

/// Passes every key through while `english` is non-zero, dropping the word.
#[unsafe(no_mangle)]
pub extern "C" fn vietkey_set_mode(english: i32) {
    guarded((), || set_mode(english))
}

fn set_mode(english: i32) {
    let mut guard = STATE
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    if let Some(state) = guard.as_mut() {
        state.english = english != 0;
        state.end_word();
    }
}

/// Sets the tone style and starts a new word. `tone_style` is 0 for old, 1 for new.
#[unsafe(no_mangle)]
pub extern "C" fn vietkey_set_tone_style(tone_style: i32) {
    guarded((), || set_tone_style(tone_style))
}

fn set_tone_style(tone_style: i32) {
    let mut guard = STATE
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    if let Some(state) = guard.as_mut() {
        state.style = if tone_style == 1 {
            ToneStyle::New
        } else {
            ToneStyle::Old
        };
        state.end_word();
    }
}

/// Adds a learned word (rolled back twice with Escape, or added in Settings);
/// it is restored at word end.
///
/// # Safety
/// `word` must be a valid NUL-terminated UTF-8 string or null.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn vietkey_add_learned_word(word: *const c_char) {
    if word.is_null() {
        return;
    }
    let Ok(text) = unsafe { CStr::from_ptr(word) }.to_str() else {
        return;
    };
    guarded((), || add_learned_word(text))
}

fn add_learned_word(text: &str) {
    let text = text.trim();
    if text.is_empty() {
        return;
    }
    let mut guard = STATE
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    let Some(state) = guard.as_mut() else {
        return;
    };
    if !state.learned.iter().any(|known| known == text) {
        state.learned.push(text.to_owned());
    }
}

/// The keys the last restoring Escape gave back, as typed: the word to learn,
/// without a sentence capital. Valid until the next key; null before any Escape.
#[unsafe(no_mangle)]
pub extern "C" fn vietkey_escaped_keys() -> *const c_char {
    guarded(std::ptr::null(), || {
        let guard = STATE
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        match guard.as_ref() {
            Some(state) if !state.escaped.is_empty() => state.escaped.as_ptr().cast(),
            _ => std::ptr::null(),
        }
    })
}

/// The word `keys` type with the current method, tone style and Quick
/// settings, for Settings to learn as shown. Valid until the next call; null
/// for null or invalid UTF-8.
///
/// # Safety
/// `keys` must be a valid NUL-terminated string or null.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn vietkey_render_keys(keys: *const c_char) -> *const c_char {
    if keys.is_null() {
        return std::ptr::null();
    }
    let Ok(keys) = unsafe { CStr::from_ptr(keys) }.to_str() else {
        return std::ptr::null();
    };
    guarded(std::ptr::null(), || render_keys(keys))
}

fn render_keys(keys: &str) -> *const c_char {
    let mut guard = STATE
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    let Some(state) = guard.as_mut() else {
        return std::ptr::null();
    };
    let word = state.render(state.style, keys);
    state.rendered.clear();
    state.rendered.extend_from_slice(word.as_bytes());
    state.rendered.push(0);
    state.rendered.as_ptr().cast()
}

/// Whether `keys` type `word` in either tone style and either input method,
/// with the current Quick settings, so Settings can drop the older of a learned
/// pair whatever the settings were when it was learned. 0 for null or invalid UTF-8.
///
/// # Safety
/// `keys` and `word` must be valid NUL-terminated strings or null.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn vietkey_keys_type(keys: *const c_char, word: *const c_char) -> i32 {
    if keys.is_null() || word.is_null() {
        return 0;
    }
    let Ok(keys) = unsafe { CStr::from_ptr(keys) }.to_str() else {
        return 0;
    };
    let Ok(word) = unsafe { CStr::from_ptr(word) }.to_str() else {
        return 0;
    };
    guarded(0, || i32::from(keys_type(keys, word)))
}

fn keys_type(keys: &str, word: &str) -> bool {
    let mut guard = STATE
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    let Some(state) = guard.as_mut() else {
        return false;
    };
    let fresh = matches!(&state.typed_by, Some((typed, telex, consonants, _))
        if typed == keys && *telex == state.quick_telex && *consonants == state.quick_consonants);
    if !fresh {
        let words = [
            state.render_in(ToneStyle::Old, InputMethod::Telex, keys),
            state.render_in(ToneStyle::New, InputMethod::Telex, keys),
            state.render_in(ToneStyle::Old, InputMethod::Vni, keys),
            state.render_in(ToneStyle::New, InputMethod::Vni, keys),
        ];
        state.typed_by = Some((keys.to_owned(), state.quick_telex, state.quick_consonants, words));
    }
    state.typed_by.as_ref().is_some_and(|(_, _, _, words)| words.iter().any(|typed| typed == word))
}

/// Forgets every learned word.
#[unsafe(no_mangle)]
pub extern "C" fn vietkey_clear_learned_words() {
    guarded((), clear_learned_words)
}

fn clear_learned_words() {
    let mut guard = STATE
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    if let Some(state) = guard.as_mut() {
        state.learned.clear();
    }
}

/// Replaces the shortcut list with `tsv` (`shortcut<TAB>expansion` lines).
/// Returns 0 when applied, the 1-based number of the first bad line when
/// refused (the list is unchanged), or -1 for null or non-UTF-8 text.
///
/// # Safety
/// `tsv` must be a valid NUL-terminated string or null.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn vietkey_set_abbreviations(tsv: *const c_char) -> i32 {
    if tsv.is_null() {
        return -1;
    }
    let Ok(text) = unsafe { CStr::from_ptr(tsv) }.to_str() else {
        return -1;
    };
    guarded(-1, || set_abbreviations(text))
}

fn set_abbreviations(text: &str) -> i32 {
    let list = match Abbreviations::parse(text) {
        Ok(list) => list,
        Err(error) => return i32::try_from(error.line).unwrap_or(i32::MAX),
    };
    let mut guard = STATE
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    match guard.as_mut() {
        Some(state) => {
            state.abbreviations = list;
            0
        }
        None => -1,
    }
}

/// Parses `len` bytes of abbreviation text without applying it. Returns the list
/// as LF-only `shortcut<TAB>expansion` lines (comments and blank lines dropped),
/// valid until the next call, and sets `*line` to 0. Returns null when refused,
/// with `*line` the 1-based bad line, or 0 for null or non-UTF-8 bytes.
/// Call it from one thread (the shell's main thread): the next call frees the
/// returned text.
///
/// # Safety
/// `bytes` must point to `len` readable bytes or be null; `line` must be writable or null.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn vietkey_normalize_abbreviations(bytes: *const u8, len: usize, line: *mut i32) -> *const c_char {
    let report = |value: i32| {
        if !line.is_null() {
            unsafe { *line = value };
        }
    };
    if bytes.is_null() {
        report(0);
        return std::ptr::null();
    }
    let slice = unsafe { std::slice::from_raw_parts(bytes, len) };
    let Ok(text) = std::str::from_utf8(slice) else {
        report(0);
        return std::ptr::null();
    };
    match guarded(Err(0), || normalize_abbreviations(text)) {
        Ok(pointer) => {
            report(0);
            pointer
        }
        Err(bad) => {
            report(bad);
            std::ptr::null()
        }
    }
}

fn normalize_abbreviations(text: &str) -> Result<*const c_char, i32> {
    static NORMALIZED: Mutex<Option<CString>> = Mutex::new(None);
    let list = Abbreviations::parse(text).map_err(|error| i32::try_from(error.line).unwrap_or(i32::MAX))?;
    // The parsed list holds no control characters, so no NUL.
    let normalized = CString::new(list.to_tsv()).map_err(|_| 0)?;
    let mut slot = NORMALIZED
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    Ok(slot.insert(normalized).as_ptr())
}

/// The built-in shortcut list as `vietkey_set_abbreviations` reads it; static, never freed.
#[unsafe(no_mangle)]
pub extern "C" fn vietkey_builtin_abbreviations() -> *const c_char {
    static TEXT: OnceLock<CString> = OnceLock::new();
    TEXT.get_or_init(|| CString::new(BUILTIN_TSV).unwrap_or_default())
        .as_ptr()
}

/// Processes one key and returns what the shell should do.
#[unsafe(no_mangle)]
pub extern "C" fn vietkey_process_key(keycode: u16, flags: u64, secure_input: i32) -> VietkeyResult {
    guarded(pass_through(), || process_key(keycode, flags, secure_input))
}

fn process_key(keycode: u16, flags: u64, secure_input: i32) -> VietkeyResult {
    let shifted = flags & SHIFT != 0;
    let mark = keycode::is_sentence_mark(keycode, 0, shifted);
    let joins = keycode::joining_char(keycode, 0, shifted);
    process(keycode::input_for(keycode, shifted), mark, joins, flags, secure_input)
}

fn process(input: keycode::Input, mark: bool, joins: Option<char>, flags: u64, secure_input: i32) -> VietkeyResult {
    let mut guard = STATE
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    let Some(state) = guard.as_mut() else {
        return pass_through();
    };

    // `text` and `escaped` are only valid until this call; never keep the last word's bytes.
    state.text.clear();
    state.text.shrink_to(KEPT_BYTES);
    state.escaped.clear();
    state.escaped.shrink_to(KEPT_BYTES);
    let waiting = state.waiting.take();

    // Secure Input must never be read: the key passes untouched and the word is
    // dropped, not kept for later (Constitution § III).
    if secure_input != 0 || flags & (CONTROL | OPTION | COMMAND) != 0 {
        state.sentence.observe(Boundary::Other);
        state.end_word();
        return pass_through();
    }

    // English mode is a pass-through like Secure Input, but it is a setting,
    // not a privacy rule: no key is transformed and no word is kept.
    if state.english {
        state.sentence.observe(Boundary::Other);
        state.end_word();
        return pass_through();
    }

    let key = match input {
        keycode::Input::Key(key) => key,
        keycode::Input::Digit(digit) if state.method == InputMethod::Vni => Key::Char(digit),
        keycode::Input::Digit(_) | keycode::Input::EndsWord => {
            let result = finish_word(state, joins);
            state.sentence.observe(if mark { Boundary::Mark } else { Boundary::Other });
            state.joined = joins.is_some();
            return result;
        }
        keycode::Input::Other => {
            state.sentence.observe(if mark { Boundary::Mark } else { Boundary::Other });
            state.end_word();
            state.joined = joins.is_some();
            return pass_through();
        }
    };
    let key = match key {
        Key::Char(ch) if flags & (SHIFT | CAPS_LOCK) != 0 => Key::Char(ch.to_ascii_uppercase()),
        other => other,
    };

    match key {
        Key::Char(ch) => {
            if state.shown.is_empty() {
                state.capital_word = state.capitalize && state.sentence.pending() && ch.is_alphabetic();
                state.sentence.observe(Boundary::Letter);
            }
            let word = state.engine.press_char(ch);
            let word = if state.capital_word {
                capitalize_first_into(word, &mut state.capped);
                state.capped.as_str()
            } else {
                word
            };
            // The key passed when the word is what was shown plus `ch`.
            let passed = word.strip_suffix(ch) == Some(state.shown.as_str());
            let backspaces = if passed { 0 } else { state.shown.chars().count() };
            let kept = kept_chars(&state.shown, word);
            state.shown.clear();
            state.shown.push_str(word);
            if passed {
                return pass_through();
            }
            replace_word(state, backspaces, kept)
        }
        Key::Backspace => {
            if state.shown.is_empty() {
                // Deleting text before the caret: what precedes it is unknown.
                state.sentence.observe(Boundary::Other);
                state.joined = false;
            }
            let word = state.engine.press(Key::Backspace);
            if word.is_empty() && state.capital_word {
                state.sentence.resume();
                state.capital_word = false;
            }
            let word = state.with_capital(word);
            // The key passed when the word is what was shown less its last char.
            let last = state.shown.char_indices().next_back().map_or(0, |(index, _)| index);
            let passed = word == state.shown[..last];
            let backspaces = state.shown.chars().count();
            let kept = kept_chars(&state.shown, &word);
            state.shown.clear();
            state.shown.push_str(&word);
            if passed {
                return pass_through();
            }
            replace_word(state, backspaces, kept)
        }
        Key::Escape => {
            // Escape is an undo, not a key to own: with nothing transformed there
            // is nothing to restore, and with the switch off it only ends the word,
            // so either way it passes through to the app.
            if !state.escape_restores || state.with_capital(state.engine.raw()) == state.shown {
                state.end_word();
                return pass_through();
            }
            let typed = state.engine.press(Key::Escape);
            let raw = state.with_capital(typed.clone());
            state.escaped.clear();
            state.escaped.extend_from_slice(typed.as_bytes());
            state.escaped.push(0);
            let backspaces = state.shown.chars().count();
            let kept = kept_chars(&state.shown, &raw);
            state.end_word();
            replace_with(state, &raw, backspaces, kept)
        }
        Key::Space | Key::Enter => {
            let result = match waiting {
                Some((text, backspaces)) => replace_and_pass(state, &text, backspaces, 0),
                None => finish_word(state, None),
            };
            state.sentence.observe(if key == Key::Enter { Boundary::Enter } else { Boundary::Space });
            result
        }
    }
}

/// Like `vietkey_process_key`, with `ch`, the character the active layout
/// types on the key for the held Shift and Caps Lock (0 when unknown: the US layout).
#[unsafe(no_mangle)]
pub extern "C" fn vietkey_process_char(keycode: u16, ch: u32, flags: u64, secure_input: i32) -> VietkeyResult {
    guarded(pass_through(), || {
        let shifted = flags & SHIFT != 0;
        let mark = keycode::is_sentence_mark(keycode, ch, shifted);
        let joins = keycode::joining_char(keycode, ch, shifted);
        process(keycode::input_for_char(keycode, ch, shifted), mark, joins, flags, secure_input)
    })
}

// Ends the word on a key that still reaches the app: a learned word, then an
// abbreviation or English restore, replaces the rendering first. A shortcut
// ended by `joiner` waits instead (`State::waiting`).
fn finish_word(state: &mut State, joiner: Option<char>) -> VietkeyResult {
    let backspaces = state.shown.chars().count();
    // The raw keys are only copied out when there are learned words to match.
    let raw = (!state.learned.is_empty()).then(|| state.engine.raw());
    let learned = raw.as_ref().is_some_and(|raw| state.learned.iter().any(|word| word == raw));
    let no_shortcuts = Abbreviations::default();
    let abbreviations = if state.joined { &no_shortcuts } else { &state.abbreviations };
    // A learned word with marks is what the user wants shown, never keys; a
    // shortcut on the same keys still expands.
    let kept = !learned
        && raw
            .as_deref()
            .is_some_and(|raw| abbreviations.expand(raw).is_none() && state.keeps(raw));
    let waiting = match joiner {
        Some(joiner) if !learned && !kept => abbreviations.expand(&state.engine.raw()).map(|expansion| {
            let mut text = state.with_capital(expansion.to_owned());
            text.push(joiner);
            text
        }),
        _ => None,
    };
    let restored = match raw {
        Some(raw) if learned => Some(raw),
        _ if kept => None,
        _ if waiting.is_some() => state.engine.end_word_with(&no_shortcuts),
        _ => state.engine.end_word_with(abbreviations),
    };
    let restored = restored.map(|text| state.with_capital(text));
    let shown = restored.as_deref().unwrap_or(&state.shown).chars().count();
    let kept = restored.as_deref().map_or(0, |raw| kept_chars(&state.shown, raw));
    state.end_word();
    state.waiting = waiting.map(|text| (text, shown + 1));
    match restored {
        Some(raw) if backspaces > 0 => replace_and_pass(state, &raw, backspaces, kept),
        _ => pass_through(),
    }
}

#[cfg(test)]
mod panic_guard_tests;

#[cfg(test)]
mod tests {
    use super::*;
    use std::sync::{Mutex, MutexGuard};

    static TEST_LOCK: Mutex<()> = Mutex::new(());

    // Every unit test that touches `STATE` takes this one lock.
    pub(crate) fn lock() -> MutexGuard<'static, ()> {
        TEST_LOCK.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
    }

    #[test]
    fn a_very_long_word_gives_its_memory_back_when_it_ends() {
        let _guard = lock();
        vietkey_init(0);
        vietkey_set_capitalize_sentences(1);
        for keycode in [0u16, 47, 49] {
            vietkey_process_key(keycode, 0, 0); // "a. ": the long word starts a sentence
        }
        for _ in 0..10_000 {
            vietkey_process_key(11, 0, 0); // b
        }
        vietkey_process_key(0, 0, 0);
        vietkey_process_key(0, 0, 0); // aa: the reply carries the whole word
        vietkey_process_key(49, 0, 0); // Space's reply restores the keys, and stays valid until the next key
        vietkey_process_key(49, 0, 0);
        vietkey_set_capitalize_sentences(0);
        let guard = STATE
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        let state = guard.as_ref().expect("initialized");
        assert!(
            state.shown.capacity() <= KEPT_BYTES
                && state.text.capacity() <= KEPT_BYTES
                && state.capped.capacity() <= KEPT_BYTES,
            "kept {} shown, {} text and {} capitalized bytes",
            state.shown.capacity(),
            state.text.capacity(),
            state.capped.capacity()
        );
    }

    #[test]
    fn a_passing_key_after_escape_drops_the_restored_word() {
        let _guard = lock();
        vietkey_init(0);
        for keycode in [9u16, 34, 14, 14, 38] {
            vietkey_process_key(keycode, 0, 0);
        }
        vietkey_process_key(53, 0, 0); // Escape restores `vieej`
        vietkey_process_key(7, 0, 0); // x starts a new word and passes through

        let guard = STATE
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        let state = guard.as_ref().expect("initialized");
        assert!(
            state.text.is_empty() && state.escaped.is_empty(),
            "the restored word outlived its word"
        );
    }

    // Backspace over a multi-byte last letter passes through when it only deletes it.
    #[test]
    fn backspace_over_a_marked_letter_passes_through() {
        let _guard = lock();
        vietkey_init(0);
        for keycode in [9u16, 34, 14, 14] {
            vietkey_process_key(keycode, 0, 0); // `viee` shows `viê`
        }
        let result = vietkey_process_key(51, 0, 0);
        assert!(matches!(result.action, VietkeyAction::PassThrough), "viê less ê is vi");

        vietkey_init(0);
        vietkey_process_key(2, 0, 0);
        vietkey_process_key(2, 0, 0); // `dd` shows `đ`
        let result = vietkey_process_key(51, 0, 0);
        assert!(matches!(result.action, VietkeyAction::PassThrough), "đ less đ is empty");
    }

    #[test]
    fn ending_a_word_drops_the_result_text() {
        let _guard = lock();
        vietkey_init(0);
        for keycode in [9u16, 34, 14, 14, 38] {
            vietkey_process_key(keycode, 0, 0);
        }
        {
            let guard = STATE
                .lock()
                .unwrap_or_else(|poisoned| poisoned.into_inner());
            let state = guard.as_ref().expect("initialized");
            assert!(
                !state.text.is_empty(),
                "a REPLACE should have written the word"
            );
        }

        vietkey_process_key(49, 0, 0); // Space ends the word

        let guard = STATE
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        let state = guard.as_ref().expect("initialized");
        assert!(
            state.text.is_empty(),
            "the ended word's bytes outlived the word"
        );
    }
}
