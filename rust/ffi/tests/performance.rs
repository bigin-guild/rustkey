//! The FFI wrapper is the shell's key-handling hot path; keep its per-key
//! budget measured (constitution § IV).

use std::time::Instant;

use rustkey_ffi::{vietkey_init, vietkey_process_key};

const OLD_STYLE: i32 = 0;
const SPACE: u16 = 49;

#[test]
fn processes_a_hundred_thousand_keys_within_budget() {
    vietkey_init(OLD_STYLE);
    let keys = [9u16, 34, 14, 14, 38, 17]; // v i e e j t
    let count = 100_000;

    let start = Instant::now();
    for i in 0..count {
        if i % keys.len() == 0 {
            vietkey_process_key(SPACE, 0, 0);
        }
        vietkey_process_key(keys[i % keys.len()], 0, 0);
    }
    let per_key_ms = start.elapsed().as_secs_f64() * 1000.0 / count as f64;
    assert!(per_key_ms < 1.0, "{per_key_ms:.4} ms per key");
}
