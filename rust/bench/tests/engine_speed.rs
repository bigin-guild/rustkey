//! AC-001, AC-002: the per-key cost of typing the benchmark corpora through
//! the FFI, measured in-process like `rustkey-bench` (3 warm-up passes, 200
//! timed passes, nearest-rank p50 of ns per key). The bound is for the
//! benchmark Mac (an Apple M4, docs/benchmarks.md); `rust/bench` is never built
//! in CI. A debug build skips them, and a lock keeps the two off the global FFI
//! state at the same time.

use std::sync::Mutex;
use std::time::Instant;

static FFI: Mutex<()> = Mutex::new(());

use rustkey_ffi::{vietkey_init, vietkey_process_char};

const BOUND_NS: f64 = 85.0;

#[path = "../src/keycode.rs"]
mod keycode;
use keycode::keycode;

fn p50_ns_per_key(corpus: &str) -> f64 {
    let path = format!("{}/../../bench/corpus/{corpus}", env!("CARGO_MANIFEST_DIR"));
    let text = std::fs::read_to_string(&path).unwrap_or_else(|e| panic!("cannot read {path}: {e}"));
    let keys: Vec<(char, u16, u64)> = text
        .lines()
        .filter(|line| !line.starts_with('#') && !line.trim().is_empty())
        .flat_map(|line| line.split('\t').next().unwrap_or("").chars().chain([' ']).collect::<Vec<_>>())
        .map(|ch| {
            let (code, flags) = keycode(ch).unwrap_or_else(|| panic!("no key for {ch:?}"));
            (ch, code, flags)
        })
        .collect();

    let _ffi = FFI.lock().unwrap_or_else(|poisoned| poisoned.into_inner());
    vietkey_init(0);
    let mut samples = Vec::new();
    for round in 0..203 {
        let start = Instant::now();
        for &(ch, code, flags) in &keys {
            std::hint::black_box(vietkey_process_char(code, ch as u32, flags, 0));
        }
        if round >= 3 {
            samples.push(start.elapsed().as_nanos() as f64 / keys.len() as f64);
        }
    }
    samples.sort_by(f64::total_cmp);
    samples[samples.len().div_ceil(2) - 1]
}

#[test]
#[cfg_attr(debug_assertions, ignore = "a timing bound: run with --release")]
fn telex_corpus_costs_at_most_85_ns_per_key() {
    let p50 = p50_ns_per_key("telex.tsv");
    println!("telex: {p50:.1} ns/key at p50");
    assert!(p50 <= BOUND_NS, "telex corpus: {p50:.1} ns/key at p50, bound {BOUND_NS}");
}

#[test]
#[cfg_attr(debug_assertions, ignore = "a timing bound: run with --release")]
fn prose_corpus_costs_at_most_85_ns_per_key() {
    let p50 = p50_ns_per_key("prose.tsv");
    println!("prose: {p50:.1} ns/key at p50");
    assert!(p50 <= BOUND_NS, "prose corpus: {p50:.1} ns/key at p50, bound {BOUND_NS}");
}
