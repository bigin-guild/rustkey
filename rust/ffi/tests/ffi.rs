//! The C ABI's behaviour, as the Swift shell sees it.
//!
//! Each test models the focused text field: a PASS_THROUGH key is inserted by the
//! app itself, a REPLACE key is injected as `backspaces` deletions plus `text`.

use std::ffi::CStr;
use std::sync::{Mutex, MutexGuard};

use rustkey_ffi::{
    VietkeyAction, VietkeyResult, vietkey_add_learned_word, vietkey_clear_learned_words, vietkey_init,
    vietkey_process_key, vietkey_set_mode, vietkey_set_tone_style,
};

mod common;
use common::{BACKSPACE, Field};

const OLD_STYLE: i32 = 0;
const NEW_STYLE: i32 = 1;

// macOS virtual keycodes, US layout.
const A: u16 = 0;
const S: u16 = 1;
const F: u16 = 3;
const H: u16 = 4;
const G: u16 = 5;
const X: u16 = 7;
const V: u16 = 9;
const E: u16 = 14;
const R: u16 = 15;
const W: u16 = 13;
const T: u16 = 17;
const O: u16 = 31;
const I: u16 = 34;
const J: u16 = 38;
const N: u16 = 45;
const M: u16 = 46;
const RETURN: u16 = 36;
const SPACE: u16 = 49;
const ESCAPE: u16 = 53;
const LEFT_ARROW: u16 = 123;

// CGEventFlags bits.
const CONTROL: u64 = 1 << 18;
const OPTION: u64 = 1 << 19;
const COMMAND: u64 = 1 << 20;

static TEST_LOCK: Mutex<()> = Mutex::new(());

fn lock() -> MutexGuard<'static, ()> {
    TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner())
}

#[derive(Debug, Clone, PartialEq, Eq)]
struct Outcome {
    replace: bool,
    pass: bool,
    text: Option<String>,
    backspaces: usize,
}

fn process(keycode: u16, flags: u64, secure: i32) -> Outcome {
    outcome(&vietkey_process_key(keycode, flags, secure))
}

fn outcome(result: &VietkeyResult) -> Outcome {
    let text = if result.text.is_null() {
        None
    } else {
        Some(
            unsafe { CStr::from_ptr(result.text) }
                .to_str()
                .expect("the FFI returns UTF-8")
                .to_owned(),
        )
    };
    Outcome {
        replace: result.action != VietkeyAction::PassThrough,
        pass: result.action != VietkeyAction::Replace,
        text,
        backspaces: result.backspaces,
    }
}

fn press(screen: &mut Field, keycode: u16, typed: Option<char>) -> Outcome {
    let result = vietkey_process_key(keycode, 0, 0);
    screen.apply(keycode, &result, typed);
    outcome(&result)
}

fn type_keys(screen: &mut Field, keys: &[(u16, char)]) -> Vec<Outcome> {
    keys.iter()
        .map(|&(keycode, ch)| press(screen, keycode, Some(ch)))
        .collect()
}

#[test]
fn ac_001_telex_word_reaches_viet() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);

    let mut screen = Field::default();
    type_keys(&mut screen, &[(V, 'v'), (I, 'i'), (E, 'e')]);

    let second_e = press(&mut screen, E, Some('e'));
    assert!(second_e.replace);
    assert_eq!(second_e.backspaces, 3);
    assert_eq!(second_e.text.as_deref(), Some("viê"));

    let tone = press(&mut screen, J, Some('j'));
    assert!(tone.replace);
    assert_eq!(tone.text.as_deref(), Some("việ"));

    let last = press(&mut screen, T, Some('t'));
    assert!(!last.replace);
    assert_eq!(screen.text, "việt");
}

#[test]
fn ac_002_plain_word_passes_through() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);

    let mut screen = Field::default();
    let outcomes = type_keys(&mut screen, &[(X, 'x'), (I, 'i'), (N, 'n')]);
    assert!(outcomes.iter().all(|outcome| !outcome.replace));
    assert_eq!(screen.text, "xin");
}

#[test]
fn ac_003_backspace_recomputes_the_word() {
    let _guard = lock();

    // The tone stays on `o` after the `a` goes, so the app's own backspace is exact.
    vietkey_init(OLD_STYLE);
    let mut screen = Field::default();
    type_keys(&mut screen, &[(H, 'h'), (O, 'o'), (A, 'a'), (F, 'f')]);
    assert_eq!(screen.text, "hòa");
    let gone = press(&mut screen, BACKSPACE, None);
    assert!(!gone.replace);
    assert_eq!(screen.text, "hò");

    // Here deleting the last character is exactly what the app would do.
    vietkey_init(OLD_STYLE);
    let mut screen = Field::default();
    type_keys(
        &mut screen,
        &[(V, 'v'), (I, 'i'), (E, 'e'), (E, 'e'), (J, 'j'), (T, 't')],
    );
    assert_eq!(screen.text, "việt");
    let gone = press(&mut screen, BACKSPACE, None);
    assert!(!gone.replace);
    assert_eq!(screen.text, "việ");
}

#[test]
fn backspace_passes_when_only_the_last_letter_goes() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);

    let mut screen = Field::default();
    type_keys(
        &mut screen,
        &[(H, 'h'), (O, 'o'), (A, 'a'), (N, 'n'), (G, 'g'), (F, 'f')],
    );
    assert_eq!(screen.text, "hoàng");

    // hoàn is the field minus its last letter, so the app deletes it.
    let first = press(&mut screen, BACKSPACE, None);
    assert!(!first.replace);
    assert_eq!(screen.text, "hoàn");

    // Old-style hòa is not hoàn minus a letter; the tone has to move.
    let second = press(&mut screen, BACKSPACE, None);
    assert!(second.replace);
    assert_eq!(second.backspaces, 4);
    assert_eq!(second.text.as_deref(), Some("hòa"));
    assert_eq!(screen.text, "hòa");
}

#[test]
fn ac_004_escape_restores_the_raw_keys() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);

    let mut screen = Field::default();
    type_keys(&mut screen, &[(V, 'v'), (I, 'i'), (E, 'e'), (E, 'e'), (J, 'j')]);
    assert_eq!(screen.text, "việ");

    let escaped = press(&mut screen, ESCAPE, None);
    assert!(escaped.replace);
    assert_eq!(escaped.backspaces, 3);
    assert_eq!(escaped.text.as_deref(), Some("vieej"));
    assert_eq!(screen.text, "vieej");

    press(&mut screen, T, Some('t'));
    assert_eq!(screen.text, "vieejt");
}

#[test]
fn ac_005_space_and_enter_end_the_word() {
    let _guard = lock();

    vietkey_init(OLD_STYLE);
    let mut screen = Field::default();
    type_keys(&mut screen, &[(V, 'v'), (I, 'i'), (E, 'e'), (E, 'e'), (J, 'j')]);
    let space = press(&mut screen, SPACE, Some(' '));
    assert!(!space.replace);
    assert_eq!(screen.text, "việ ");
    press(&mut screen, T, Some('t'));
    assert_eq!(screen.text, "việ t");

    vietkey_init(OLD_STYLE);
    let mut screen = Field::default();
    type_keys(&mut screen, &[(M, 'm'), (A, 'a')]);
    let enter = press(&mut screen, RETURN, Some('\n'));
    assert!(!enter.replace);
    press(&mut screen, S, Some('s'));
    assert_eq!(screen.text, "ma\ns");
}

#[test]
fn ac_006_bypass_keys_clear_the_word() {
    let _guard = lock();

    // Secure Input: the key passes untouched and the word is dropped, not shown.
    vietkey_init(OLD_STYLE);
    let mut screen = Field::default();
    type_keys(&mut screen, &[(M, 'm'), (A, 'a')]);
    let secure = process(S, 0, 1);
    assert!(!secure.replace);
    assert!(secure.text.is_none());
    press(&mut screen, S, Some('s'));
    assert_eq!(screen.text, "mas");

    // Command, Control and Option chords are not input.
    for flag in [COMMAND, CONTROL, OPTION] {
        vietkey_init(OLD_STYLE);
        let mut screen = Field::default();
        type_keys(&mut screen, &[(M, 'm'), (A, 'a')]);
        let chord = process(S, flag, 0);
        assert!(!chord.replace, "flag {flag:#x} was treated as input");
        press(&mut screen, S, Some('s'));
        assert_eq!(screen.text, "mas", "flag {flag:#x} kept the word");
    }

    // An unsupported key (an arrow moves the caret) ends the word.
    vietkey_init(OLD_STYLE);
    let mut screen = Field::default();
    type_keys(&mut screen, &[(M, 'm'), (A, 'a')]);
    let arrow = press(&mut screen, LEFT_ARROW, None);
    assert!(!arrow.replace);
    assert!(arrow.text.is_none());
    press(&mut screen, S, Some('s'));
    assert_eq!(screen.text, "mas");
}

#[test]
fn ac_007_tone_style_from_init() {
    let _guard = lock();

    vietkey_init(NEW_STYLE);
    let mut screen = Field::default();
    type_keys(&mut screen, &[(H, 'h'), (O, 'o'), (A, 'a'), (F, 'f')]);
    assert_eq!(screen.text, "hoà");

    vietkey_init(OLD_STYLE);
    let mut screen = Field::default();
    type_keys(&mut screen, &[(H, 'h'), (O, 'o'), (A, 'a'), (F, 'f')]);
    assert_eq!(screen.text, "hòa");
}

#[test]
fn auto_restore_keeps_the_terminator() {
    let _guard = lock();

    // `text` is on the English list: the typed keys replace the rendering and
    // the user's own Space still reaches the app.
    vietkey_init(OLD_STYLE);
    let mut screen = Field::default();
    type_keys(&mut screen, &[(T, 't'), (E, 'e'), (X, 'x'), (T, 't')]);
    assert_eq!(screen.text, "tẽt");
    let space = press(&mut screen, SPACE, Some(' '));
    assert!(space.replace);
    assert!(space.pass);
    assert_eq!(space.backspaces, 3);
    assert_eq!(space.text.as_deref(), Some("text"));
    assert_eq!(screen.text, "text ");

    // Enter ends a word the same way.
    vietkey_init(OLD_STYLE);
    let mut screen = Field::default();
    type_keys(&mut screen, &[(T, 't'), (E, 'e'), (X, 'x'), (T, 't')]);
    let enter = press(&mut screen, RETURN, Some('\n'));
    assert!(enter.replace);
    assert!(enter.pass);
    assert_eq!(enter.text.as_deref(), Some("text"));
    assert_eq!(screen.text, "text\n");

    // A Vietnamese word keeps its rendering, and the ending key still passes.
    vietkey_init(OLD_STYLE);
    let mut screen = Field::default();
    type_keys(
        &mut screen,
        &[(V, 'v'), (I, 'i'), (E, 'e'), (E, 'e'), (J, 'j'), (T, 't')],
    );
    let space = press(&mut screen, SPACE, Some(' '));
    assert!(!space.replace);
    assert!(space.pass);
    assert_eq!(screen.text, "việt ");
}

#[test]
fn abbreviation_expands_at_word_end() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);
    let mut screen = Field::default();
    type_keys(&mut screen, &[(V, 'v'), (N, 'n')]);
    assert_eq!(screen.text, "vn");
    let space = press(&mut screen, SPACE, Some(' '));
    assert!(space.replace);
    assert!(space.pass);
    assert_eq!(space.backspaces, 2);
    assert_eq!(space.text.as_deref(), Some("Việt Nam"));
    assert_eq!(screen.text, "Việt Nam ");
}

#[test]
fn learned_words_restore_at_word_end() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);

    // `rows` renders `rớ`, a real syllable, and is not in the embedded English list.
    let mut screen = Field::default();
    type_keys(&mut screen, &[(R, 'r'), (O, 'o'), (W, 'w'), (S, 's')]);
    assert_eq!(screen.text, "rớ");
    let space = press(&mut screen, SPACE, Some(' '));
    assert!(!space.replace);
    assert_eq!(screen.text, "rớ ");

    unsafe { vietkey_add_learned_word(c"rows".as_ptr()) };
    let mut screen = Field::default();
    type_keys(&mut screen, &[(R, 'r'), (O, 'o'), (W, 'w'), (S, 's')]);
    let space = press(&mut screen, SPACE, Some(' '));
    assert!(space.replace);
    assert!(space.pass);
    assert_eq!(space.text.as_deref(), Some("rows"));
    assert_eq!(screen.text, "rows ");

    // Another word is unaffected.
    let mut screen = Field::default();
    type_keys(&mut screen, &[(V, 'v'), (I, 'i'), (E, 'e'), (E, 'e'), (J, 'j'), (T, 't')]);
    assert_eq!(screen.text, "việt");
    let end = press(&mut screen, SPACE, Some(' '));
    assert!(!end.replace);
    assert_eq!(screen.text, "việt ");

    vietkey_clear_learned_words();
    let mut screen = Field::default();
    type_keys(&mut screen, &[(R, 'r'), (O, 'o'), (W, 'w'), (S, 's')]);
    let space = press(&mut screen, SPACE, Some(' '));
    assert!(!space.replace, "after clear: {space:?}");
    assert_eq!(screen.text, "rớ ");
}

#[test]
fn learned_word_inputs_are_validated() {
    let _guard = lock();
    vietkey_init(OLD_STYLE);

    unsafe {
        vietkey_add_learned_word(std::ptr::null());
        vietkey_add_learned_word(c"".as_ptr());
        vietkey_add_learned_word(c"   ".as_ptr());
        vietkey_add_learned_word(c"\xff".as_ptr());
    }
    let mut screen = Field::default();
    type_keys(&mut screen, &[(R, 'r'), (O, 'o'), (W, 'w'), (S, 's')]);
    let space = press(&mut screen, SPACE, Some(' '));
    assert!(!space.replace, "an invalid input learned a word");

    unsafe {
        vietkey_add_learned_word(c"rows".as_ptr());
        vietkey_add_learned_word(c"rows".as_ptr());
    }
    let mut screen = Field::default();
    type_keys(&mut screen, &[(R, 'r'), (O, 'o'), (W, 'w'), (S, 's')]);
    let space = press(&mut screen, SPACE, Some(' '));
    assert!(space.replace);
    assert_eq!(space.text.as_deref(), Some("rows"));
}

#[test]
fn ac_001_english_mode_passes_keys() {
    let _guard = lock();

    vietkey_init(OLD_STYLE);
    vietkey_set_mode(1);
    let mut screen = Field::default();
    type_keys(
        &mut screen,
        &[(V, 'v'), (I, 'i'), (E, 'e'), (E, 'e'), (J, 'j'), (T, 't')],
    );
    assert_eq!(screen.text, "vieejt");
    let space = press(&mut screen, SPACE, Some(' '));
    assert!(!space.replace);
    assert!(space.pass);
    assert_eq!(screen.text, "vieejt ");

    // Switching in the middle of a word drops it and does not transform on.
    vietkey_init(OLD_STYLE);
    let mut screen = Field::default();
    type_keys(&mut screen, &[(V, 'v'), (I, 'i')]);
    vietkey_set_mode(1);
    let e = press(&mut screen, E, Some('e'));
    assert!(!e.replace);
    assert_eq!(screen.text, "vie");

    // Back in Vietnamese, the same keys transform again.
    vietkey_init(OLD_STYLE);
    vietkey_set_mode(0);
    let mut screen = Field::default();
    type_keys(
        &mut screen,
        &[(V, 'v'), (I, 'i'), (E, 'e'), (E, 'e'), (J, 'j'), (T, 't')],
    );
    assert_eq!(screen.text, "việt");
}

#[test]
fn ac_004_tone_style_changes_at_runtime() {
    let _guard = lock();

    vietkey_init(OLD_STYLE);
    let mut screen = Field::default();
    type_keys(&mut screen, &[(H, 'h'), (O, 'o'), (A, 'a'), (F, 'f')]);
    assert_eq!(screen.text, "hòa");

    vietkey_init(OLD_STYLE);
    vietkey_set_tone_style(NEW_STYLE);
    let mut screen = Field::default();
    type_keys(&mut screen, &[(H, 'h'), (O, 'o'), (A, 'a'), (F, 'f')]);
    assert_eq!(screen.text, "hoà");

    vietkey_set_tone_style(OLD_STYLE);
    let mut screen = Field::default();
    type_keys(&mut screen, &[(H, 'h'), (O, 'o'), (A, 'a'), (F, 'f')]);
    assert_eq!(screen.text, "hòa");
}
