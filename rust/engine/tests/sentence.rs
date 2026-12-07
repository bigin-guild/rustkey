use rustkey_engine::sentence::{Boundary, SentenceStart, capitalize_first, capitalize_first_into};

fn after(keys: &[Boundary]) -> bool {
    let mut tracker = SentenceStart::default();
    for &key in keys {
        tracker.observe(key);
    }
    tracker.pending()
}

#[test]
fn ac_001_sentence_tracker() {
    use Boundary::*;
    assert!(!after(&[]), "nothing is known at the start");
    assert!(after(&[Mark, Space]));
    assert!(after(&[Enter]));
    assert!(after(&[Mark, Space, Space, Enter]), "more spaces and Enters keep it");
    assert!(!after(&[Mark]), "the mark alone isn't enough");
    assert!(!after(&[Mark, Letter]), "3.5 and e.g.x");
    assert!(!after(&[Space]), "a plain space");
    assert!(!after(&[Mark, Space, Letter]), "the letter takes it");
    assert!(!after(&[Mark, Space, Other]), "a digit, comma, Backspace or reset clears it");
    assert!(!after(&[Enter, Other]));
    assert!(!after(&[Mark, Other, Space]), "the space must follow the mark");

    let mut tracker = SentenceStart::default();
    tracker.observe(Enter);
    tracker.observe(Letter);
    tracker.resume();
    assert!(tracker.pending(), "resume brings the sentence start back");

    assert_eq!(capitalize_first("đi"), "Đi");
    assert_eq!(capitalize_first("việt nam"), "Việt nam");
    assert_eq!(capitalize_first("Bạn"), "Bạn");
    assert_eq!(capitalize_first("1a"), "1a");
    assert_eq!(capitalize_first(""), "");
}

#[test]
fn capitalize_first_into_replaces_what_the_buffer_held() {
    let mut out = String::from("xyz");
    capitalize_first_into("đi", &mut out);
    assert_eq!(out, "Đi");
    capitalize_first_into("1a", &mut out);
    assert_eq!(out, "1a");
}
