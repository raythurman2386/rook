#!/usr/bin/env bash
# Install `rook` (Starship-compatible prompt in pure Blood) into ~/.local/bin.
# Usage: ./install.sh [--prefix DIR] [--no-config] [--force-config] [--release|--dev]
set -euo pipefail

PREFIX="$HOME/.local"
INSTALL_CONFIG=1
FORCE_CONFIG=0
BUILD_MODE="--release"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --prefix) PREFIX="$2"; shift 2 ;;
        --no-config) INSTALL_CONFIG=0; shift ;;
        --force-config) FORCE_CONFIG=1; shift ;;
        --release) BUILD_MODE="--release"; shift ;;
        --dev) BUILD_MODE="--dev"; shift ;;
        -h|--help)
            sed -n '2,3p' "$0" | sed 's/^# //'
            exit 0 ;;
        *) echo "install.sh: unknown argument $1" >&2; exit 2 ;;
    esac
done

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$HOME/.blood/bin:$PATH"

if ! command -v blood >/dev/null 2>&1; then
    echo "install.sh: 'blood' not found on PATH. Install Blood 0.0.22 first:" >&2
    echo "  https://github.com/anomalyco/blood#install" >&2
    exit 1
fi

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

echo "==> Building rook (Blood $(blood --version | awk '{print $2}'))"
mkdir -p "$ROOT/target"
(cd "$ROOT" && blood build rook.main $BUILD_MODE -o "$ROOT/target/rook")

mkdir -p "$PREFIX/bin"
install -m 0755 "$ROOT/target/rook" "$PREFIX/bin/rook"
echo "==> Installed $PREFIX/bin/rook"

if [[ "$INSTALL_CONFIG" == "1" ]]; then
    XDG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
    mkdir -p "$XDG_DIR"
    target="$XDG_DIR/rook.toml"
    if [[ -e "$target" ]]; then
        if [[ "$FORCE_CONFIG" == "1" ]]; then
            cp -p "$target" "$target.bak"
            install -m 0644 "$ROOT/config/rook.toml" "$target"
            echo "==> Replaced $target (previous saved as rook.toml.bak)"
        else
            echo "==> Kept existing config $target (use --force-config to replace it)"
        fi
    else
        install -m 0644 "$ROOT/config/rook.toml" "$target"
        echo "==> Installed default config to $target"
    fi
fi

if [[ ":$PATH:" != *":$PREFIX/bin:"* ]]; then
    echo "NOTE: $PREFIX/bin is not on your PATH yet; add it to your shell rc."
fi

cat <<EOF

Enable the prompt in your shell rc:

  bash:        eval "\$(rook init bash)"                  # ~/.bashrc
  zsh:         eval "\$(rook init zsh)"                   # ~/.zshrc
  fish:        rook init fish | source                    # ~/.config/fish/config.fish
  powershell:  rook init powershell | Out-String | Invoke-Expression

Other shells: elvish, tcsh, xonsh, nushell, ion, cmd.
Config file: $XDG_DIR/rook.toml (Starship-compatible TOML).
EOF
