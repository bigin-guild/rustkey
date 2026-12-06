//! The engine benchmark binary: CSV out, and no timing for an engine that
//! types the check sample wrong.

use std::path::PathBuf;
use std::process::{Command, Output};

const HEADER: &str = "engine,scenario,keys,iterations,ns_per_key_p50,ns_per_key_p99";

fn corpus(test: &str, name: &str, body: &str) -> PathBuf {
    let dir = std::env::temp_dir().join(format!("rustkey-bench-{}-{test}", std::process::id()));
    std::fs::create_dir_all(&dir).unwrap();
    let path = dir.join(name);
    std::fs::write(&path, body).unwrap();
    path
}

fn run(args: &[&str]) -> Output {
    Command::new(env!("CARGO_BIN_EXE_rustkey-bench"))
        .args(args)
        .output()
        .expect("the benchmark binary runs")
}

#[test]
fn prints_csv_rows_for_every_scenario() {
    let words = corpus("rows", "words.tsv", "# keys\texpected\nvieejt\tviệt\ndduwowngf\tđường\nawn\tăn\n");
    let prose = corpus("rows", "prose.tsv", "tooi\ttôi\nddi\tđi\nhocj\thọc\n");
    let out = run(&[
        "--iterations",
        "20",
        "--corpus",
        words.to_str().unwrap(),
        "--corpus",
        prose.to_str().unwrap(),
    ]);
    let stdout = String::from_utf8_lossy(&out.stdout);
    assert!(out.status.success(), "exit {:?}: {}", out.status, String::from_utf8_lossy(&out.stderr));

    let lines: Vec<&str> = stdout.lines().collect();
    assert_eq!(lines.first(), Some(&HEADER), "{stdout}");
    assert_eq!(lines.len(), 3, "a header and one row per scenario: {stdout}");

    // Each row's keys are typed, then Space: 6+9+3 keys plus 3 spaces, and 4+3+4 plus 3.
    for (line, scenario, keys) in [(lines[1], "words", 21), (lines[2], "prose", 14)] {
        let cells: Vec<&str> = line.split(',').collect();
        assert_eq!(cells.len(), 6, "{line}");
        assert_eq!(cells[0], "rustkey", "{line}");
        assert_eq!(cells[1], scenario, "{line}");
        assert_eq!(cells[2].parse::<usize>().unwrap(), keys, "{line}");
        assert_eq!(cells[3], "20", "{line}");
        let p50: f64 = cells[4].parse().unwrap();
        let p99: f64 = cells[5].parse().unwrap();
        assert!(p50 > 0.0, "{line}");
        assert!(p99 >= p50, "{line}");
    }
}

#[test]
fn refuses_to_time_an_engine_that_fails_the_check() {
    // `awn` is ă, not â: the engine is right and the expectation wrong, which is
    // exactly the mismatch the check must catch before any timing.
    let words = corpus("check", "words.tsv", "vieejt\tviệt\nawn\tân\nddi\tđi\n");
    let out = run(&["--iterations", "5", "--corpus", words.to_str().unwrap()]);
    let stdout = String::from_utf8_lossy(&out.stdout);
    let stderr = String::from_utf8_lossy(&out.stderr);

    assert!(!out.status.success(), "a failed check must exit non-zero");
    assert!(stderr.contains("awn"), "names the first mismatching word: {stderr}");
    assert!(!stdout.contains("rustkey,"), "times nothing: {stdout}");
}
