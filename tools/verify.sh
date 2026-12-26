#!/usr/bin/env bash
# Rook verification gate: format, lint, check, tests (src only) and release build.
# Vendor tests are intentionally not run here: some require a `git` CLI binary or C toolchain.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
export PATH="$HOME/.blood/bin:$PATH"

# If clang is not on PATH, fall back to an unpacked LLVM under ~/.local/llvm-*
if [[ -z "${BLOOD_CC:-}" ]] && ! command -v clang >/dev/null 2>&1; then
    for d in "$HOME"/.local/llvm-*; do
        [[ -d "$d/usr/bin" ]] || continue
        cc="$(ls "$d"/usr/bin/clang-* 2>/dev/null | grep -E '/clang-[0-9]+$' | sort -V | tail -1 || true)"
        [[ -n "$cc" ]] || continue
        export BLOOD_CC="$cc"
        export LD_LIBRARY_PATH="$d/usr/lib/x86_64-linux-gnu${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
        export BLOOD_LLVM_BIN="${BLOOD_LLVM_BIN:-$d/usr/bin}"
        break
    done
fi

echo "==> blood lint src"
blood lint src

echo "==> blood check src"
blood check src

echo "==> blood test src"
blood test src

echo "==> blood build rook.main --release"
mkdir -p target
blood build rook.main --release -o ./target/rook

echo "==> Smoke test"
./target/rook --version >/dev/null
./target/rook print-config --default >/dev/null
./target/rook preset --list | grep -q plain-text-symbols
./target/rook init bash | bash -n
./target/rook init zsh >/dev/null
./target/rook init fish >/dev/null

echo "All rook checks passed."
