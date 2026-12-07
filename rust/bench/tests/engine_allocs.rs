//! AC-003: a letter key inside a word allocates nothing, once the engine has
//! typed a word as long. Counted by a global allocator around each letter key
//! of both benchmark corpora, typed through the FFI after one warm-up pass;
//! punctuation and space end the word and aren't counted.

use std::alloc::{GlobalAlloc, Layout, System};
use std::sync::Mutex;
use std::cell::Cell;

use rustkey_ffi::{
    vietkey_init, vietkey_process_char, vietkey_process_key, vietkey_set_capitalize_sentences,
    vietkey_set_quick_consonants,
};

// The tests share the FFI state and the allocation count, so they run one at a time.
static FFI: Mutex<()> = Mutex::new(());

struct Counting;

thread_local! {
    // Per thread: the harness runs the other tests, and allocates, on threads of its own.
    static ALLOCATIONS: Cell<usize> = const { Cell::new(0) };
}

fn count() {
    ALLOCATIONS.with(|count| count.set(count.get() + 1));
}

fn allocations_so_far() -> usize {
    ALLOCATIONS.with(Cell::get)
}

unsafe impl GlobalAlloc for Counting {
    unsafe fn alloc(&self, layout: Layout) -> *mut u8 {
        count();
        unsafe { System.alloc(layout) }
    }

    unsafe fn dealloc(&self, ptr: *mut u8, layout: Layout) {
        unsafe { System.dealloc(ptr, layout) }
    }

    unsafe fn realloc(&self, ptr: *mut u8, layout: Layout, new_size: usize) -> *mut u8 {
        count();
        unsafe { System.realloc(ptr, layout, new_size) }
    }
}

#[global_allocator]
static GLOBAL: Counting = Counting;

const SHIFT: u64 = 1 << 17;

fn keycode(ch: char) -> (u16, u64) {
    let code = match ch.to_ascii_lowercase() {
        'a' => 0, 's' => 1, 'd' => 2, 'f' => 3, 'h' => 4, 'g' => 5, 'z' => 6, 'x' => 7,
        'c' => 8, 'v' => 9, 'b' => 11, 'q' => 12, 'w' => 13, 'e' => 14, 'r' => 15,
        'y' => 16, 't' => 17, 'o' => 31, 'u' => 32, 'i' => 34, 'p' => 35, 'l' => 37,
        'j' => 38, 'k' => 40, ',' => 43, 'n' => 45, 'm' => 46, '.' => 47, ' ' => 49,
        other => panic!("no key for {other:?}"),
    };
    (code, if ch.is_ascii_uppercase() { SHIFT } else { 0 })
}

fn words(corpus: &str) -> Vec<String> {
    let path = format!("{}/../../bench/corpus/{corpus}", env!("CARGO_MANIFEST_DIR"));
    let text = std::fs::read_to_string(&path).unwrap_or_else(|e| panic!("cannot read {path}: {e}"));
    text.lines()
        .filter(|line| !line.starts_with('#') && !line.trim().is_empty())
        .flat_map(|line| line.split('\t').next().unwrap_or("").split(' ').map(str::to_owned).collect::<Vec<_>>())
        .filter(|word| !word.is_empty())
        .collect()
}

fn type_key(ch: char) {
    let (code, flags) = keycode(ch);
    std::hint::black_box(vietkey_process_char(code, ch as u32, flags, 0));
}

fn allocations(keys: &str) -> usize {
    let before = allocations_so_far();
    keys.chars().for_each(type_key);
    allocations_so_far() - before
}

#[test]
fn letter_keys_allocate_nothing() {
    let _ffi = FFI.lock().unwrap_or_else(|poisoned| poisoned.into_inner());
    let mut all = words("telex.tsv");
    all.extend(words("prose.tsv"));
    vietkey_init(0);
    vietkey_set_quick_consonants(0);
    for word in &all {
        word.chars().for_each(type_key);
        type_key(' ');
    }
    let mut allocating = Vec::new();
    for word in &all {
        for ch in word.chars() {
            let before = allocations_so_far();
            type_key(ch);
            // Punctuation ends the word, which is allowed to allocate.
            if ch.is_ascii_alphabetic() && allocations_so_far() != before {
                allocating.push(word.as_str());
            }
        }
        type_key(' ');
    }
    allocating.sort_unstable();
    allocating.dedup();
    assert!(
        allocating.is_empty(),
        "{} words allocate on a letter key, e.g. {:?}",
        allocating.len(),
        &allocating[..allocating.len().min(10)]
    );
}

#[test]
fn letters_after_escape_or_a_stranded_tone_allocate_nothing() {
    let _ffi = FFI.lock().unwrap_or_else(|poisoned| poisoned.into_inner());
    vietkey_init(0);
    vietkey_set_quick_consonants(1);
    allocations("dduwowngf vieetj ");
    // Escape gives the keys back; the next word's letters reuse the buffers.
    allocations("vieet");
    vietkey_process_key(53, 0, 0);
    allocations(" ");
    assert_eq!(allocations("vieet"), 0, "letters after Escape allocated");
    allocations(" ");
    // `jfj`: gì, then the pair undone strands the tone; the next tone reuses its buffer.
    allocations("jfj ");
    assert_eq!(allocations("ans"), 0, "a tone after a stranded one allocated");
    vietkey_set_quick_consonants(0);
}

#[test]
fn a_letter_after_backspace_allocates_nothing() {
    let _ffi = FFI.lock().unwrap_or_else(|poisoned| poisoned.into_inner());
    vietkey_init(0);
    vietkey_set_quick_consonants(0);
    allocations("vieejt dduwowngf ");
    allocations("vieet");
    vietkey_process_key(51, 0, 0);
    assert_eq!(allocations("t"), 0, "a letter after Backspace allocated");
    allocations(" ");
}

#[test]
fn a_sentences_first_word_allocates_nothing() {
    let _ffi = FFI.lock().unwrap_or_else(|poisoned| poisoned.into_inner());
    vietkey_init(0);
    vietkey_set_quick_consonants(0);
    vietkey_set_capitalize_sentences(1);
    allocations("xin chaof. vieetj nam. ");
    let mut allocated = 0;
    let mut last = String::new();
    for ch in "vieetj".chars() {
        let (code, flags) = keycode(ch);
        let before = allocations_so_far();
        let result = vietkey_process_char(code, ch as u32, flags, 0);
        allocated += allocations_so_far() - before;
        if !result.text.is_null() {
            // SAFETY: the reply's text is `text_len` bytes of UTF-8, valid until the next call.
            let bytes = unsafe { std::slice::from_raw_parts(result.text.cast::<u8>(), result.text_len) };
            last = String::from_utf8(bytes.to_vec()).expect("UTF-8");
        }
    }
    allocations(" ");
    vietkey_set_capitalize_sentences(0);
    assert_eq!(last, "Việt", "the sentence's first word wasn't capitalized");
    assert_eq!(allocated, 0, "a sentence's first word allocated on its letter keys");
}
