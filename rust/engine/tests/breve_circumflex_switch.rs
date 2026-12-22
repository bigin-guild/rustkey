//! In Telex, a later `a` turns ă into â and a later `w` turns â back; the same
//! for ơ and ô with `o` and `w`, as VNI's 6, 7 and 8 already do.

mod common;

fn check(ac: &str) {
    common::check_word_ends("breve_circumflex_switch.tsv", ac);
}

#[test]
fn ac_001_a_turns_breve_into_circumflex() {
    check("AC-001");
}

#[test]
fn ac_002_w_turns_circumflex_into_breve() {
    check("AC-002");
}

#[test]
fn ac_003_o_turns_horn_into_circumflex() {
    check("AC-003");
}

#[test]
fn ac_004_w_turns_circumflex_into_horn() {
    check("AC-004");
}

#[test]
fn english_words_end_as_before() {
    check("KEEP");
}
