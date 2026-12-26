#!/usr/bin/env python3
"""Compare prompt render latency between `rook` and (optionally) `starship`.

Measures three scenarios:
  1. Default theme          (each binary's shipped/default config)
  2. Directory-only prompt  (no git worktree scan; same TOML fed to both)
  3. Git prompt             (directory + branch + status; same TOML fed to both)

Usage:
    python3 tools/bench.py --rook ./target/rook [--starship /path/to/starship] [--dir DIR] [--runs N]
"""
import argparse
import os
import statistics
import subprocess
import tempfile
import time


def measure(cmd, cwd, runs, env):
    times = []
    for _ in range(5):
        subprocess.run(cmd, cwd=cwd, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for _ in range(runs):
        t0 = time.perf_counter()
        subprocess.run(cmd, cwd=cwd, env=env, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, check=True)
        times.append((time.perf_counter() - t0) * 1000.0)
    return times


def summarize(label, times):
    print(f"{label:28s} median={statistics.median(times):6.2f} ms  "
          f"mean={statistics.mean(times):6.2f} ms  "
          f"p95={sorted(times)[max(0, int(len(times) * 0.95) - 1)]:6.2f} ms  "
          f"min={min(times):6.2f} ms")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--rook", default="./target/rook")
    ap.add_argument("--starship", default=None)
    ap.add_argument("--dir", default=os.getcwd())
    ap.add_argument("--runs", type=int, default=40)
    args = ap.parse_args()

    rook = os.path.abspath(args.rook)
    env = dict(os.environ)
    env.pop("STARSHIP_CONFIG", None)
    env["ROOK_CONFIG"] = "/nonexistent/rook-default.toml"

    print(f"Directory: {args.dir} ({args.runs} runs each)\n")
    summarize("rook (default)", measure([rook, "prompt"], args.dir, args.runs, env))

    if args.starship:
        summarize("starship (default)", measure([args.starship, "prompt"], args.dir, args.runs, env))

    scenarios = [
        ("directory-only", '$directory$line_break$character'),
        ("directory + git", '$directory$git_branch$git_status$line_break$character'),
    ]
    with tempfile.TemporaryDirectory() as td:
        for label, fmt in scenarios:
            cfg_path = os.path.join(td, "core.toml")
            with open(cfg_path, "w") as f:
                f.write(f'format = "{fmt}"\nadd_newline = false\n')
            renv = dict(env, ROOK_CONFIG=cfg_path)
            r_times = measure([rook, "prompt"], args.dir, args.runs, renv)
            summarize(f"rook ({label})", r_times)
            if args.starship:
                senv = dict(env, STARSHIP_CONFIG=cfg_path)
                s_times = measure([args.starship, "prompt"], args.dir, args.runs, senv)
                summarize(f"starship ({label})", s_times)
                speedup = statistics.median(s_times) / max(0.01, statistics.median(r_times))
                print(f"  -> rook speedup ({label}, median): {speedup:.2f}x\n")


if __name__ == "__main__":
    main()
