//! Engine micro-benchmark: times the shell's per-key FFI call on a corpus of
//! `keys<TAB>expected` rows and prints CSV. Before timing, every row must type
//! its expected word, so a misconfigured engine is never timed.

use std::hint::black_box;
use std::path::{Path, PathBuf};
use std::process::ExitCode;
use std::time::Instant;

use rustkey_ffi::{VietkeyAction, VietkeyResult, vietkey_init, vietkey_process_char};

const HEADER: &str = "engine,scenario,keys,iterations,ns_per_key_p50,ns_per_key_p99";
const OLD_STYLE: i32 = 0;
const SHIFT: u64 = 1 << 17;
const WARMUP: usize = 3;

struct Scenario {
    name: String,
    rows: Vec<(String, String)>,
}

fn main() -> ExitCode {
    match run(std::env::args().skip(1).collect()) {
        Ok(()) => ExitCode::SUCCESS,
        Err(message) => {
            eprintln!("rustkey-bench: {message}");
            ExitCode::FAILURE
        }
    }
}

fn run(args: Vec<String>) -> Result<(), String> {
    let (iterations, corpora) = parse_args(args)?;
    let scenarios = corpora.iter().map(|path| load(path)).collect::<Result<Vec<_>, _>>()?;

    vietkey_init(OLD_STYLE);
    for scenario in &scenarios {
        check(scenario)?;
    }

    println!("{HEADER}");
    for scenario in &scenarios {
        vietkey_init(OLD_STYLE);
        let keys = key_count(scenario);
        let mut samples = Vec::with_capacity(iterations);
        for round in 0..WARMUP + iterations {
            let start = Instant::now();
            for (typed, _) in &scenario.rows {
                for ch in typed.chars().chain(std::iter::once(' ')) {
                    let (code, flags) = keycode(ch).expect("checked before timing");
                    black_box(vietkey_process_char(code, ch as u32, flags, 0));
                }
            }
            if round >= WARMUP {
                samples.push(start.elapsed().as_nanos() as f64 / keys as f64);
            }
        }
        samples.sort_by(f64::total_cmp);
        println!(
            "rustkey,{},{keys},{iterations},{:.1},{:.1}",
            scenario.name,
            nearest_rank(&samples, 50.0),
            nearest_rank(&samples, 99.0)
        );
    }
    Ok(())
}

fn parse_args(args: Vec<String>) -> Result<(usize, Vec<PathBuf>), String> {
    let mut iterations = 200;
    let mut corpora = Vec::new();
    let mut args = args.into_iter();
    while let Some(arg) = args.next() {
        let value = args.next().ok_or_else(|| format!("{arg} needs a value"))?;
        match arg.as_str() {
            "--iterations" => {
                iterations = value
                    .parse()
                    .ok()
                    .filter(|n| *n > 0)
                    .ok_or_else(|| format!("--iterations must be a positive number, got {value}"))?
            }
            "--corpus" => corpora.push(PathBuf::from(value)),
            _ => return Err(format!("unknown argument {arg}")),
        }
    }
    if corpora.is_empty() {
        return Err("give at least one --corpus <file.tsv>".into());
    }
    Ok((iterations, corpora))
}

fn load(path: &Path) -> Result<Scenario, String> {
    let text = std::fs::read_to_string(path).map_err(|e| format!("cannot read {}: {e}", path.display()))?;
    let mut rows = Vec::new();
    for (index, line) in text.lines().enumerate() {
        if line.trim().is_empty() || line.starts_with('#') {
            continue;
        }
        let (keys, expected) = line
            .split_once('\t')
            .ok_or_else(|| format!("{}:{}: expected keys<TAB>expected", path.display(), index + 1))?;
        if let Some(bad) = keys.chars().find(|c| keycode(*c).is_none()) {
            return Err(format!("{}:{}: no key for {bad:?}", path.display(), index + 1));
        }
        rows.push((keys.to_string(), expected.to_string()));
    }
    if rows.is_empty() {
        return Err(format!("{} has no rows", path.display()));
    }
    let name = path
        .file_stem()
        .map(|s| s.to_string_lossy().into_owned())
        .unwrap_or_else(|| "corpus".into());
    Ok(Scenario { name, rows })
}

fn key_count(scenario: &Scenario) -> usize {
    scenario.rows.iter().map(|(keys, _)| keys.chars().count() + 1).sum()
}

// Types each row then Space into a text buffer the way the shell applies the
// FFI's answers, and compares the word with its expected text.
fn check(scenario: &Scenario) -> Result<(), String> {
    for (typed, expected) in &scenario.rows {
        let mut text = String::new();
        for ch in typed.chars().chain(std::iter::once(' ')) {
            let (code, flags) = keycode(ch).expect("loaded rows have keys");
            apply(&mut text, vietkey_process_char(code, ch as u32, flags, 0), ch);
        }
        let word = text.trim_end_matches(' ');
        if word != expected {
            return Err(format!(
                "check failed in {}: {typed} gave {word:?}, expected {expected:?}",
                scenario.name
            ));
        }
    }
    Ok(())
}

fn apply(text: &mut String, result: VietkeyResult, key: char) {
    let replacement = || {
        if result.text.is_null() {
            String::new()
        } else {
            // Valid until the next FFI call: copied at once.
            let bytes = unsafe { std::slice::from_raw_parts(result.text.cast::<u8>(), result.text_len) };
            String::from_utf8_lossy(bytes).into_owned()
        }
    };
    let erase = |text: &mut String, count: usize| {
        for _ in 0..count {
            text.pop();
        }
    };
    match result.action {
        VietkeyAction::PassThrough => text.push(key),
        VietkeyAction::Replace => {
            erase(text, result.backspaces);
            text.push_str(&replacement());
        }
        VietkeyAction::ReplaceAndPass => {
            erase(text, result.backspaces);
            text.push_str(&replacement());
            text.push(key);
        }
    }
}

fn nearest_rank(sorted: &[f64], percentile: f64) -> f64 {
    let rank = ((percentile / 100.0) * sorted.len() as f64).ceil() as usize;
    sorted[rank.clamp(1, sorted.len()) - 1]
}

// US ANSI virtual keycodes (Carbon `kVK_ANSI_*`), with Shift for capitals.
fn keycode(ch: char) -> Option<(u16, u64)> {
    let lower = ch.to_ascii_lowercase();
    let code = match lower {
        'a' => 0, 's' => 1, 'd' => 2, 'f' => 3, 'h' => 4, 'g' => 5, 'z' => 6, 'x' => 7,
        'c' => 8, 'v' => 9, 'b' => 11, 'q' => 12, 'w' => 13, 'e' => 14, 'r' => 15,
        'y' => 16, 't' => 17, '1' => 18, '2' => 19, '3' => 20, '4' => 21, '6' => 22,
        '5' => 23, '9' => 25, '7' => 26, '8' => 28, '0' => 29, 'o' => 31, 'u' => 32,
        'i' => 34, 'p' => 35, 'l' => 37, 'j' => 38, 'k' => 40, ',' => 43, 'n' => 45,
        'm' => 46, '.' => 47, ' ' => 49,
        _ => return None,
    };
    let flags = if ch.is_ascii_uppercase() { SHIFT } else { 0 };
    Some((code, flags))
}
