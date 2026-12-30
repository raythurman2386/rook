<p align="center">
  <img src="docs/assets/banner.svg" alt="rook — a Starship-compatible cross-shell prompt in pure Blood" width="100%">
</p>

<h1 align="center">Rook</h1>

<p align="center">
  A full <a href="https://starship.rs/">Starship</a>-compatible, cross-shell prompt —
  written from scratch in <strong>pure Blood</strong> (<a href="https://blood-lang.org/">Blood Lang</a> by anomaly).
</p>

---

## What this is

**Rook** is a drop-in-style reimplementation of [Starship](https://github.com/starship/starship) v1.28.1
in Blood 0.0.28. It keeps Starship's module set, format-string language, TOML configuration,
presets, profiles, shell integration and CLI surface, but every piece of it is implemented in
Blood: no Rust code, no C code, no `git` subprocesses.

- **112 modules** — all 109 Starship modules plus `blood` (a native Blood language module),
  `env_var` and `custom` submodule machinery.
- **Starship-compatible config** — `[module]` tables, `[[array.of.tables]]`, `[palettes.*]`,
  `[profiles]` string entries, `[custom.<name>]`, `[env_var.<NAME>]`, nested option tables.
- **Full format language** — `$var` / `${var}`, `$all`, `$combined`, `$fill`,
  `[...](style)` groups, `(...)` conditionals, escapes, palette colors, named/basic/256/truecolor.
- **CLI parity** — `prompt`, `init`, `module`, `print-config`, `explain`, `timings`, `preset`,
  `config`, `toggle`, `session`, `completions`, `statusline`, `bug-report`, `time`.
- **Shell parity** — init hooks for bash, zsh, fish, PowerShell, elvish, tcsh, xonsh, nushell,
  ion and cmd; prompt escapes wrapped as `\[…\]` (bash) / `%{…%}` (zsh) like Starship.
- **Presets** — 14 built-in presets: all 12 Starship presets (byte-for-byte identical to `starship preset <name>`) plus `grok-day` and `grok-night`.
- **Computed default config** — `rook print-config --default` is byte-identical to
  `starship print-config --default`.

> **Blood status:** Blood is pre-alpha (`0.0.28`). Rook uses neither Blood's cryptography nor TLS.

## Preview

Default theme (Starship defaults) in a Rust project:

```text
dropet-rs on  main [!?] is 📦 v0.1.0 via 🦀 v1.100.1
❯
```

With `--status 1 --cmd-duration 2500 --jobs 2`:

```text
✗ 1  dropet-rs on  main [!?] is 📦 v0.1.0 via 🦀 v1.100.1 took 2s
✦2 ❯
```

Rook also understands Blood projects via its one intentional addition, the `$blood` language module:

```text
~/Projects/blood-app on  main  via 🩸 v0.0.22
❯
```

(`$blood` is active only in directories with `package.blood`, `workspace.blood`, or `.blood` files.
Disable it with `[blood] disabled = true` for strict Starship parity.)

## Parity results (vs Starship v1.28.1)

Verified against the downloaded Starship v1.28.1 release binary on this machine:

- **Default prompt** byte-identical (including ANSI and bash/zsh escape wrappers) in a plain
  directory, a non-Git project, a Rust Git repo, and a nested Blood workspace package.
- **Flags** `--status`, `--cmd-duration`, `--jobs`, `--keymap`, `--right`, `--continuation`,
  `--profile`, `--terminal-width` produce identical output.
- **48 / 48 special + language module outputs identical** in a synthetic fixture covering
  Kubernetes (`~/.kube/config`), AWS, gcloud, Azure, Scaleway, direnv (`direnv status --json`),
  conda, nix, guix, spack, shlvl, time, os, shell, username, package, meson, pulumi, terraform,
  rust, python, c, cpp, perl and more.
- **Profiles** (`[profiles] name = "format"`) and **`statusline claude-code`** (stdin JSON)
  byte-identical.
- **`print-config --default`** byte-identical; all **12 Starship presets** byte-identical (plus `grok-day` and `grok-night`).
- **Git state** (`MERGING`, `REBASING 2/5`, …), git branch/commit/status byte-identical.

Known deliberate differences:

- The extra `$blood` module above.
- Rook always applies each module's configured style faithfully; Starship v1.28.1 has an
  ANSI-state quirk where the module right after `os` can lose its `bold` attribute. Rook does
  not replicate that quirk.
- `git_metrics`, `fossil_metrics`, `jj_metrics` and git ahead/behind counters are not computed
  in v0.2 (empty); `hg_branch`/`hg_state`, `fossil_branch`, `pijul_channel` and `jj_*` are
  best-effort via repository files/commands; Pulumi `$stack` requires a workspace file not parsed
  in v0.2 (`$username` from `~/.pulumi/credentials.json` works).

## Benchmarks

Measured on this machine (Linux x86-64, Blood 0.0.22 `--release`, Starship `v1.28.1`,
50 runs per scenario, median wall-clock process time including Python `subprocess` overhead;
lower is better):

| Scenario | `rook` | `starship` | Speedup |
|---|---:|---:|---:|
| `dropet-rs` Git repo, default configs | **3.38 ms** | 6.52 ms | **1.93×** |
| `dropet-rs`, directory-only format | **1.55 ms** | 4.30 ms | **2.78×** |
| `dropet-rs`, directory + branch + status | **3.32 ms** | 6.32 ms | **1.90×** |
| Non-Git directory, default configs | **1.45 ms** | 2.26 ms | **1.56×** |
| Non-Git directory, directory-only | **1.36 ms** | 2.06 ms | **1.52×** |

Reproduce:

```bash
./tools/verify.sh
python3 tools/bench.py --rook ./target/rook --starship /path/to/starship \
  --dir /home/freya/Projects/dropet-rs --runs 50
```

Why Rook is fast:
- In-process `.git` reading via Blood's pure-Blood `git` package (no `git` subprocess).
- Only modules referenced by the active format are probed or gathered; worktree `git status`
  runs only when `git_status` (or `$all` / `vcs`) is used.
- Minimal runtime config parse; Rust version read from the rustup man page like Starship.
- Named colors use basic ANSI codes, numeric colors use 256-color codes directly, and no
  unnecessary allocations happen in the render path.

## Install & setup

```bash
./install.sh                  # builds release binary, installs ~/.local/bin/rook + config
./install.sh --force-config   # also overwrite an existing ~/.config/rook.toml
./install.sh --no-config      # binary only
```

Or manually:

```bash
blood build rook.main --release -o ./target/rook
cp ./target/rook ~/.local/bin/rook
```

Prerequisites: Blood 0.0.28 and Clang 16+ (`lld` recommended). Dependencies are vendored under
`vendor/`, so builds need **no network and no `git` binary**.

> **This machine's toolchain:** Blood 0.0.22 is at `~/.blood/bin/blood`, and Clang 18 is
> unpacked (rootless) at `~/.local/llvm-18`. `install.sh` and `tools/verify.sh` auto-detect
> `~/.local/llvm-*` when `clang` is not on `PATH`.

### Enable in your shell

```bash
# ~/.bashrc
eval "$(rook init bash)"

# ~/.zshrc
eval "$(rook init zsh)"

# ~/.config/fish/config.fish
rook init fish | source
```

Other shells: `rook init powershell|elvish|tcsh|xonsh|nushell|ion|cmd`. Static copies live in `shell/`.

## Configuration

Full reference: **[`docs/CONFIGURATION.md`](docs/CONFIGURATION.md)**. Shipped config:
[`config/rook.toml`](config/rook.toml) (same content as `rook print-config --default`).

Rook reads `$ROOK_CONFIG`, else `$STARSHIP_CONFIG` if set, else `$XDG_CONFIG_HOME/rook.toml`,
else `~/.config/rook.toml`. The TOML format is Starship's, so Starship configs work, and
Starship can load `config/rook.toml` directly.

```bash
rook print-config --default               # Starship-identical computed defaults
rook preset --list                        # 14 built-in presets (12 Starship + grok-day/grok-night)
rook preset grok-night -o ~/.config/rook.toml --force
rook config directory.truncation_length 4 # comment-preserving TOML edit
rook toggle kubernetes                    # flips [kubernetes].disabled in place
rook explain                              # modules rendered right now + descriptions
rook timings                              # per-module render timings
```

### Format-string example (identical to Starship)

```toml
format = """
$status$username$hostname$directory$git_branch$git_status\
$rust$python$nodejs$package$cmd_duration$line_break$character"""

right_format = "$time"

[character]
success_symbol = "[❯](bold green)"
error_symbol = "[❯](bold red)"
```

## Environment variables

| Variable | Effect |
|---|---|
| `ROOK_CONFIG` / `STARSHIP_CONFIG` | Config TOML path (Rook reads `ROOK_CONFIG` first) |
| `ROOK_SHELL` / `STARSHIP_SHELL` | Shell name for prompt escaping (`bash`, `zsh`, `fish`, …) |
| `ROOK_STATUS`, `ROOK_DURATION`, `ROOK_JOBS` | Set by shell hooks; overridable for testing |
| `ROOK_VER_<MODULE>` (e.g. `ROOK_VER_RUST=1.85.0`) | Skip `--version` probing for a tool module |
| `ROOK_CLAUDE_CONTEXT`, `ROOK_CLAUDE_COST`, `ROOK_CLAUDE_MODEL` | Feed `claude_*` modules directly |
| `COLUMNS` / `--terminal-width` | Width used by `$fill` |
| `NO_COLOR` | Disable ANSI colors |

## CLI

| Command | Description |
|---|---|
| `rook prompt [flags]` | Render prompt (default subcommand). Flags: `--right`, `--continuation`, `--profile NAME`, `--status/-s N`, `--cmd-duration/-d MS`, `--jobs/-j N`, `--path/-p DIR`, `--terminal-width/-w N`, `--keymap/-k NAME`, `--shell NAME`, `--no-color` |
| `rook init <shell>` | Print shell integration script |
| `rook module <name> [--path DIR]` / `--list` | Render one module or list all modules |
| `rook print-config [--default] [key…]` | Print active or shipped TOML (sections or top-level keys) |
| `rook explain` / `rook timings` | Active modules with descriptions / timings |
| `rook preset [name]` (`--list`, `-o FILE`, `--force`) | Print/write a preset TOML |
| `rook config [KEY [VALUE]]` | Print config path, show config, or edit a key preserving comments |
| `rook toggle <module> [key]` | Toggle `[module].disabled` (or set another key) |
| `rook session` / `rook time` / `rook bug-report` | Session key / Unix ms / diagnostics |
| `rook completions <shell>` | bash, zsh, fish, powershell, elvish, nushell |
| `rook statusline claude-code [--profile NAME]` | Claude Code statusline with JSON on stdin |

## Development

```bash
blood lint src          # 0 findings
blood check src         # type + ownership + effects check
blood test src          # 53 tests (unit + std.Tape property tests with shrinking)
blood build rook.main --release -o ./target/rook
./tools/verify.sh       # lint + check + tests + release build + CLI/shell smoke tests
```

### Layout

```text
src/
  context.blood       pure prompt inputs (Context, Target)
  style.blood         pure Starship style strings -> ANSI SGR + shell escape wrapping
  format.blood        pure format-string renderer ($vars, [..](..), (..), escapes)
  config.blood        pure TOML config parse/overlay + Starship default configs
  detect.blood        Fs + Git/VCS detection (no subprocesses)
  tools.blood         language/tool module registry (54 tool modules, pure)
  specials.blood      special-module defaults + cloud/OS/direnv JSON/YAML parsers (pure)
  module_vars.blood   per-module variable tables (pure)
  modules.blood       module registry, activity gating, rendering, aggregates (pure)
  prompt.blood        top-level prompt assembly, $all expansion, $fill (pure)
  presets.blood       14 built-in presets (12 Starship + grok-day & grok-night)
  cli.blood           pure CLI parser (all Starship subcommands/flags)
  init_scripts.blood  init/completions scripts for 10 shells
  util.blood          pure truncation, version parsing, duration/float/width helpers
  gather.blood        host fact gathering: tool versions, cloud configs, VCS, custom commands
  main.blood          host entry point (std.sys.Host) — all I/O & subprocesses
  *_tests.blood       unit + property tests
vendor/               Blood first-party packages (MIT, see NOTICE.md)
config/rook.toml      default config (identical to `rook print-config --default`)
shell/                generated init scripts for bash/zsh/fish
docs/                 RESEARCH.md, CONFIGURATION.md, banner.svg
```

## Documentation

- [Research notes on Blood & Starship](docs/RESEARCH.md)
- [Configuration reference](docs/CONFIGURATION.md)

## Credits & licenses

- Inspired by [Starship](https://github.com/starship/starship) (ISC). Rook is an independent
  Blood implementation; no Rust source code is included. The computed default config and the
  preset configs are captured from Starship v1.28.1 output for byte-identical parity. See
  [`vendor/STARSHIP-LICENSE.txt`](vendor/STARSHIP-LICENSE.txt) for Starship's ISC license.
- Built on [Blood](https://github.com/anomalyco/blood) and its first-party packages (`toml`, `git`,
  `diff`, `walk`, `ansi`), MIT licensed. See [`NOTICE.md`](NOTICE.md) and
  [`vendor/BLOOD-LICENSE.txt`](vendor/BLOOD-LICENSE.txt).
- Rook is released under the [MIT license](LICENSE) — Copyright (c) 2026 Raymond Thurman.
