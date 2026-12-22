mod common;

fn check(ac: &str) {
    common::check_word_ends("abbreviations.tsv", ac);
}

#[test]
fn ac_001_listed_shortcuts_expand() {
    check("AC-001");
}

#[test]
fn unlisted_words_stay() {
    check("REG-001");
}
