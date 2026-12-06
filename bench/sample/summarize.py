"""Turns rusage samples into the metrics bench/run-apps.sh records.

    summarize.py idle <samples.csv>
    summarize.py load <prefix> <rkbench-summary.csv> <ime.csv|->
    summarize.py machine <machine.json> [<app> <version> <settings>]

`idle` and `load` print `metric,value` lines; a value that couldn't be
measured is printed as "not measured: <reason>". `machine` writes the Mac's
details into machine.json once, and the app's version, settings and power
source each time.
"""

import csv
import datetime
import json
import os
import platform
import statistics
import subprocess
import sys

MB = 1024 * 1024
EXITED = "not measured: the process exited during the run"


def _samples(path):
    """Complete rows, and whether the sampler stopped because its process exited."""
    rows = []
    incomplete = False
    with open(path, newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            if row.get("t_s") == "incomplete":
                incomplete = True
                continue
            try:
                rows.append({key: float(value) for key, value in row.items()})
            except (TypeError, ValueError):
                continue
    return rows, incomplete


def idle(path):
    names = ["idle_footprint_mb", "idle_cpu_ms_per_min", "idle_wakeups_per_min"]
    rows, incomplete = _samples(path)
    if incomplete or len(rows) < 2:
        return [(name, EXITED) for name in names]
    minutes = (rows[-1]["t_s"] - rows[0]["t_s"]) / 60
    cpu = rows[-1]["cpu_ms"] - rows[0]["cpu_ms"]
    wakeups = sum(rows[-1][k] - rows[0][k] for k in ("pkg_idle_wkups", "interrupt_wkups"))
    values = [statistics.median(r["phys_footprint_bytes"] for r in rows) / MB, cpu / minutes, wakeups / minutes]
    return list(zip(names, values))


def _summary(path):
    with open(path, encoding="utf-8") as f:
        return {k: float(v) for k, v in (line.strip().split(",", 1) for line in f if "," in line)}


def load(prefix, summary_path, ime_path):
    """CPU per 1,000 keys over RKBench's typing span only, launch and countdown left out.

    RKBench reads its own CPU time around the span. For the IME the samples
    bracketing the span are used: rusage's t_s and RKBench's span share the
    mach clock.
    """
    summary = _summary(summary_path)
    keys = summary["keys"]
    start, end = summary["span_start"], summary["span_end"]
    out = [(f"{prefix}_cpu_ms_per_1k_client", summary["client_cpu_ms"] / keys * 1000)]
    if ime_path == "-":
        return out
    rows, incomplete = _samples(ime_path)
    names = [f"{prefix}_cpu_ms_per_1k_ime"] + (["typing_footprint_mb"] if prefix == "human" else [])
    before = [r for r in rows if r["t_s"] <= start]
    # The sampler is stopped by run-apps.sh, not by the process exiting: with
    # no sample after the span, the last one is the closest.
    after = [r for r in rows if r["t_s"] >= end] or rows[-1:]
    if incomplete or not before or not after:
        return out + [(name, EXITED) for name in names]
    first, last = before[-1], after[0]
    out.append((names[0], (last["cpu_ms"] - first["cpu_ms"]) / keys * 1000))
    if prefix == "human":
        inside = [r for r in rows if first["t_s"] <= r["t_s"] <= last["t_s"]]
        out.append(("typing_footprint_mb", max(r["phys_footprint_bytes"] for r in inside) / MB))
    return out


def _run(args):
    try:
        return subprocess.run(args, capture_output=True, text=True, check=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return ""


def _power():
    lines = _run(["pmset", "-g", "batt"]).splitlines()
    return lines[0].replace("Now drawing from ", "").strip("'") if lines else ""


def machine(path, app=None, version="", settings=""):
    data = {}
    if os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    if "model" not in data:
        data.update({
            "model": _run(["sysctl", "-n", "hw.model"]),
            "chip": _run(["sysctl", "-n", "machdep.cpu.brand_string"]) or platform.machine(),
            "macos": _run(["sw_vers", "-productVersion"]),
            "power": _power(),
            "date": datetime.date.today().isoformat(),
            "commit": _run(["git", "rev-parse", "--short", "HEAD"]),
        })
    apps = data.setdefault("apps", {})
    if app:
        apps[app] = {"version": version, "settings": settings, "power": _power()}
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)
        f.write("\n")
    return []


def main(argv):
    commands = {"idle": idle, "load": load, "machine": machine}
    if not argv or argv[0] not in commands:
        print(__doc__, file=sys.stderr)
        return 2
    try:
        rows = commands[argv[0]](*argv[1:])
    except (OSError, ValueError, TypeError, KeyError) as error:
        print(f"summarize.py {argv[0]}: {error}", file=sys.stderr)
        return 1
    for metric, value in rows:
        print(f"{metric},{value:.2f}" if isinstance(value, float) else f"{metric},{value}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
