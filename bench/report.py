"""Turns a benchmark results folder into docs/benchmarks.md.

    python3 bench/report.py bench/results/<run> [-o docs/benchmarks.md]
    python3 bench/report.py accuracy <expected.txt> <typed.txt>

A results folder holds machine.json, apps.csv (app,metric,run,value) and
engine.csv (from bench/engine.sh). Every app gets a row in every table, and a
value nobody measured reads "not measured", never 0 or blank.
"""

import argparse
import csv
import difflib
import json
import os
import statistics
import sys

APPS = [
    ("rustkey", "Rustkey"),
    ("builtin", "macOS Telex"),
    ("evkey", "EVKey"),
    ("openkey", "OpenKey"),
]

TABLES = [
    (
        "Footprint",
        "Bundle size on disk; memory (`phys_footprint`, as `footprint <pid>` prints it), CPU time and wakeups over 60 s idle in the menu bar.",
        [
            ("size_mb", "On disk (MB)"),
            ("idle_footprint_mb", "Idle memory (MB)"),
            ("idle_cpu_ms_per_min", "Idle CPU (ms/min)"),
            ("idle_wakeups_per_min", "Idle wakeups (/min)"),
        ],
    ),
    (
        "Typing load",
        "The corpus typed into RKBench at human speed (a key every 120 ms) and burst speed (every 15 ms). CPU is counted in the input app's own process and in the app being typed into, because an input method built on InputMethodKit does part of its work inside that app.",
        [
            ("typing_footprint_mb", "Memory while typing (MB)"),
            ("human_cpu_ms_per_1k_ime", "Human: CPU in IME (ms/1k keys)"),
            ("human_cpu_ms_per_1k_client", "Human: CPU in app (ms/1k keys)"),
            ("burst_cpu_ms_per_1k_ime", "Burst: CPU in IME (ms/1k keys)"),
            ("burst_cpu_ms_per_1k_client", "Burst: CPU in app (ms/1k keys)"),
        ],
    ),
    (
        "Keystroke latency",
        "From RKBench posting a key at the HID level to the last change of the visible text (marked text included), one key at a time. A key with no change within 300 ms is a timeout, counted apart.",
        [
            ("latency_p50_ms", "p50 (ms)"),
            ("latency_p90_ms", "p90 (ms)"),
            ("latency_p99_ms", "p99 (ms)"),
            ("latency_max_ms", "max (ms)"),
            ("latency_timeouts", "Timeouts"),
        ],
    ),
    (
        "Accuracy",
        "Words typed correctly, exact match only, after aligning the typed words with the expected ones. Vietnamese words are the headline, at human and at burst speed; English words typed in Vietnamese mode are a separate column, since only some apps restore them.",
        [
            ("accuracy_vi_pct", "Vietnamese words, human speed (%)"),
            ("accuracy_vi_burst_pct", "Vietnamese words, burst speed (%)"),
            ("accuracy_en_pct", "English words (%)"),
        ],
    ),
]

ENGINES = [("rustkey", "Rustkey"), ("openkey", "OpenKey")]
NOT_MEASURED = "not measured"


def accuracy(expected, typed):
    """Words-correct percentage and the misses as (expected, typed) pairs.

    Only an exact match counts. The two word lists are aligned first, so one
    dropped or extra word costs that word, not every word after it. A dropped
    word is a miss typed as ""; an extra typed word is listed as ("", typed).
    """
    if not expected:
        return 0.0, []
    misses = []
    correct = 0
    matcher = difflib.SequenceMatcher(a=expected, b=typed, autojunk=False)
    for op, a0, a1, b0, b1 in matcher.get_opcodes():
        if op == "equal":
            correct += a1 - a0
            continue
        wants, gots = expected[a0:a1], typed[b0:b1]
        for index in range(max(len(wants), len(gots))):
            misses.append((wants[index] if index < len(wants) else "", gots[index] if index < len(gots) else ""))
    pct = 100.0 * correct / len(expected)
    return round(pct, 2), misses


def _number(text):
    try:
        return float(text)
    except (TypeError, ValueError):
        return None


def _cell(values):
    """Median of the runs, with min–max beside it when there is more than one."""
    if not values:
        return NOT_MEASURED
    numbers = [n for n in (_number(v) for v in values) if n is not None]
    if not numbers:
        return values[0]  # a reason such as "not measured: …" or "part of macOS"
    if len(numbers) == 1:
        cell = f"{numbers[0]:.1f}"
    else:
        cell = f"{statistics.median(numbers):.1f} ({min(numbers):.1f}–{max(numbers):.1f})"
    if len(numbers) < len(values):
        cell += f" [{len(numbers)} of {len(values)} runs measured]"
    return cell


def _read_apps(results_dir):
    data = {}
    path = os.path.join(results_dir, "apps.csv")
    if not os.path.exists(path):
        return data
    with open(path, newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            app, metric, value = row.get("app"), row.get("metric"), row.get("value")
            if app and metric and value not in (None, ""):
                data.setdefault((app, metric), []).append(value)
    return data


def _read_engine(results_dir):
    rows = {}
    scenarios = []
    path = os.path.join(results_dir, "engine.csv")
    if not os.path.exists(path):
        return rows, scenarios
    with open(path, newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            scenario = row["scenario"]
            if scenario not in scenarios:
                scenarios.append(scenario)
            rows[(row["engine"], scenario)] = row
    return rows, scenarios


def _table(headers, body):
    lines = ["| " + " | ".join(headers) + " |", "|" + "---|" * len(headers)]
    lines += ["| " + " | ".join(cells) + " |" for cells in body]
    return lines


INTRO_ONE = (
    "Rustkey measured against macOS's built-in Vietnamese Telex, EVKey and OpenKey on one Mac, "
    "with one corpus and one method."
)
INTRO_MANY = (
    "Rustkey measured against macOS's built-in Vietnamese Telex, EVKey and OpenKey, with one corpus "
    "and one method, on each Mac below."
)
INTRO_REST = (
    " Each app value is the median of the runs, with the lowest and "
    "highest in brackets; \"not measured\" carries its reason when the run recorded one. Lower is better, "
    "except accuracy."
)
ENGINE_NOTE = (
    "Nanoseconds per key through each engine's own entry point (Rustkey's FFI, OpenKey's `vKeyHandleEvent`), "
    "same corpus, same iterations, after each engine typed the corpus correctly. One run of `make bench`: "
    "each pass times the whole corpus and divides by its keys, and the columns are the p50 and p99 of those "
    "passes, not a per-key tail. Built-in Telex and EVKey have no engine to call on its own."
)


def _run_name(results_dir):
    return os.path.basename(os.path.normpath(results_dir))


def _raw_link(run):
    return f"[`bench/results/{run}/`](../bench/results/{run}/)"


def _machine_body(results_dir, h, several):
    """The machine facts, the app tables (if any app ran) and the engine table, headed at level h."""
    with open(os.path.join(results_dir, "machine.json"), encoding="utf-8") as f:
        machine = json.load(f)
    apps = _read_apps(results_dir)
    engine, scenarios = _read_engine(results_dir)
    run = _run_name(results_dir)

    out = []
    if several:
        out += [f"Raw data: {_raw_link(run)}.", ""]
    else:
        out += [f"{h} Machine", ""]
    for key, label in [("model", "Model"), ("chip", "Chip"), ("macos", "macOS"), ("power", "Power"),
                       ("date", "Date"), ("commit", "Harness commit")]:
        if machine.get(key):
            out.append(f"- **{label}:** {machine[key]}")

    if apps or not several:
        out += ["", f"{h} Apps and settings", ""]
        app_info = machine.get("apps", {})
        out += _table(
            ["App", "Version", "Settings", "Power"],
            [[name] + [app_info.get(key, {}).get(field) or NOT_MEASURED for field in ("version", "settings", "power")]
             for key, name in APPS],
        )
        for title, note, metrics in TABLES:
            out += ["", f"{h} {title}", "", note, ""]
            out += _table(
                ["App"] + [label for _, label in metrics],
                [[name] + [_cell(apps.get((key, metric), [])) for metric, _ in metrics] for key, name in APPS],
            )
    else:
        out += ["", "No app runs on this machine: only the engine was timed."]

    out += ["", f"{h} Engine", "", ENGINE_NOTE, ""]
    headers = ["Engine"]
    for scenario in scenarios:
        headers += [f"{scenario} p50 of passes (ns/key)", f"{scenario} p99 of passes (ns/key)"]
    body = []
    for key, name in ENGINES:
        cells = [name]
        for scenario in scenarios:
            row = engine.get((key, scenario))
            cells += [row["ns_per_key_p50"], row["ns_per_key_p99"]] if row else [NOT_MEASURED, NOT_MEASURED]
        if not scenarios:
            cells.append(NOT_MEASURED)
        body.append(cells)
    out += _table(headers if scenarios else ["Engine", "ns per key"], body)
    return out


def _machine_title(results_dir):
    with open(os.path.join(results_dir, "machine.json"), encoding="utf-8") as f:
        machine = json.load(f)
    model, chip = machine.get("model") or _run_name(results_dir), machine.get("chip")
    return f"{model} ({chip})" if chip else model


def render(results):
    """docs/benchmarks.md from one results folder, or from several with one section per machine."""
    dirs = [results] if isinstance(results, str) else list(results)
    runs = [_run_name(d) for d in dirs]
    sources = ", ".join(f"bench/results/{run}" for run in runs)
    out = [
        "# Benchmarks",
        "",
        f"<!-- Generated by bench/report.py from {sources}. Edit the data or the script, not this file. -->",
        "",
    ]
    if len(dirs) == 1:
        out += [
            INTRO_ONE + INTRO_REST + f" The raw data is in {_raw_link(runs[0])}; "
            "the method is in [`bench/README.md`](../bench/README.md).",
            "",
        ]
        out += _machine_body(dirs[0], "##", several=False)
    else:
        out += [INTRO_MANY + INTRO_REST + " The method is in [`bench/README.md`](../bench/README.md)."]
        for d in dirs:
            out += ["", f"## {_machine_title(d)}", ""]
            out += _machine_body(d, "###", several=True)
    out.append("")
    return "\n".join(out)


def _words(path):
    with open(path, encoding="utf-8") as f:
        return f.read().split()


def main(argv):
    if argv and argv[0] == "accuracy":
        parser = argparse.ArgumentParser(prog="report.py accuracy")
        parser.add_argument("expected")
        parser.add_argument("typed")
        args = parser.parse_args(argv[1:])
        pct, misses = accuracy(_words(args.expected), _words(args.typed))
        print(f"{pct:.2f}")
        for want, got in misses:
            print(f"miss\t{want}\t{got}", file=sys.stderr)
        return 0
    parser = argparse.ArgumentParser(prog="report.py")
    parser.add_argument("results", nargs="+", help="one or more results folders, one section each")
    parser.add_argument("-o", "--out", default="docs/benchmarks.md")
    args = parser.parse_args(argv)
    try:
        text = render(args.results)
    except (OSError, ValueError, KeyError) as error:
        print(f"report.py: cannot read {args.results}: {error}", file=sys.stderr)
        return 1
    with open(args.out, "w", encoding="utf-8") as f:
        f.write(text)
    print(f"wrote {args.out}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
