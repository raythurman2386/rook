# Research Notes: Blood Lang × Starship → Rook v0.2

## 1. Blood Lang (`anomalyco/blood`)

Source: <https://blood-lang.org/>, <https://github.com/anomalyco/blood> (tag `v0.0.22`, compiler `22a8a91f`).

**What it is:** a pre-alpha systems programming language by anomaly ("a stupidly fast language for
building anything"). Compiles to native machine code (via Clang 16+) and WebAssembly. No GC.

**Features and how Rook uses them:**

| Feature | How Rook uses it |
|---|---|
| Compile-time ownership, no lifetime annotations | Pure render path borrows strings; `move`/`mut` conventions at module boundaries |
| Typed effects (`needs`, `fails`, `provide`) | Pure renderer/config/format engine has no `needs`; `detect.blood`, `gather.blood`, `main.blood` own filesystem, clock, env and process effects; tests need no host setup |
| `Result`/`Option` with `?`, `??`, `try`/`catch` | Missing files/commands quietly hide modules, never crash the prompt |
| `std.Tape` property tests with shrinking | Random UTF-8 format inputs, version parser cleanliness, visible width bounds |
| First-party packages (`toml`, `git`, `ansi`, `diff`, `walk`) | Vendored under `vendor/` (offline `.Path` deps), giving TOML 1.1 parsing/CST editing and pure-Blood `.git` reading |

Language details worth remembering:

- `let` is mutable (`let mut` is rejected). Methods are `pub fn Type.name(...)` free functions.
- `$name` interpolates in every non-raw string; Starship `$var` literals use `r#"$var"#`.
- Raw `r#"..."#` ends at `"#`, so hex colors need normal strings or `r##"..."##`.
- `std.os.args()` already omits the program name.
- `std.sys.Clock.now()` is monotonic nanoseconds; wall time is `std.sys.Clock.wall()`.
- `std.time.format_civil` supports `%Y %m %d %H %M %S %T %F …` (not `%I`/`%p`).
- `std.sys.EnvMap` = env snapshot; `std.sys.Fs.exists/read_text/list/read_link/lstat` cover file facts.

## 2. Starship (`starship/starship`, v1.28.1)

- **Invocation:** shell hooks (`PROMPT_COMMAND`/DEBUG trap in bash, `precmd`/`preexec` in zsh,
  `fish_prompt` in fish) spawn `starship prompt` each render, passing status/duration/jobs/keymap.
- **Modules:** 109 registered modules plus `env_var`/`custom` submodule machinery. Each module
  gates on `disabled`, `detect_files`/`detect_extensions`/`detect_folders`/`detect_env_vars`
  (with `!` negatives), then renders its own format string.
- **Format language:** `$var`/`${var}`, `$all`, `$combined`, `$fill`, `[text](style)` groups,
  `(conditionals)`, escapes, palettes, profiles.
- **Styles:** named ANSI basic colors, 256-color **numeric only** (`38;5;N`), truecolor hex,
  modifiers. Named colors use 30–37 / 90–97.
- **Shell wrapping:** prompt escapes are wrapped in `\[…\]` (bash) or `%{…%}` (zsh); `module`
  and `statusline` output raw ANSI.
- **Performance details discovered by profiling:**
  - Starship only computes modules referenced by the active format.
  - Rust's version is read from the rustup man page (`rustc.1`) instead of spawning the rustc shim.
  - `memory_usage` (sysinfo) computes used = total − free − buffers − cached − SReclaimable.
  - `direnv` runs `direnv status --json`; `gcloud` reads `[compute] region`;
    `meson` uses `MESON_DEVENV`/`MESON_PROJECT_NAME`; `vcsh` uses `VCSH_REPO_NAME`;
    `azure` requires a subscription with `isDefault: true`; `scaleway` requires configured keys;
    `pulumi` username comes from `~/.pulumi/credentials.json`.

## 3. Rook v0.2 architecture

| Starship concept | Rook implementation | Files |
|---|---|---|
| Context + CLI properties | Pure `Context` (env snapshot, cwd, status, duration, jobs, versions, facts) | `context.blood`, `main.blood` |
| Module registry | `MODULE_NAMES` (112), `ALL_ORDER` (103), `module_active`, `module_segment` | `modules.blood`, `module_vars.blood` |
| Language/tool modules | 54 tool specs (commands, detection, symbol/style/format) | `tools.blood`, `gather.blood` |
| Special modules | Defaults + pure parsers (kubeconfig, AWS, gcloud, Azure, Scaleway, direnv JSON, OS release, meminfo, manifests, …) | `specials.blood`, `gather.blood` |
| Format/style engines | Recursive-descent format renderer; style parser; `wrap_escapes` | `format.blood`, `style.blood` |
| Config | TOML parse/overlay, runtime defaults + Starship computed default for printing | `config.blood` |
| Presets | 12 Starship preset TOMLs (byte-for-byte) + `grok-day` and `grok-night` | `presets.blood` |
| CLI | `prompt`, `init` (10 shells), `module`, `print-config`, `explain`, `timings`, `preset`, `config`, `toggle`, `session`, `completions`, `statusline`, `bug-report`, `time` | `cli.blood`, `init_scripts.blood`, `main.blood` |
| Performance | Needed-module analysis, lazy git status scan, rust man-page fast path, minimal runtime config | `modules.blood`, `gather.blood`, `config.blood` |

Measured against Starship v1.28.1 (median of 50 process runs): 1.45 ms vs 2.26 ms in a plain
directory, 1.55 ms vs 4.30 ms directory-only in a Git repo, 3.32 ms vs 6.32 ms with Git status,
and byte-identical output across the parity suites (except the intentional extra `$blood` module).
