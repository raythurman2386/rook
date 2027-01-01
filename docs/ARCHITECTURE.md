# Rook Architecture

Rook is a Starship-compatible prompt written in pure Blood 0.0.30. The source is organized
around a strict split between a deterministic pure core and a thin host layer that owns
filesystem reads, environment snapshots, clocks and subprocesses. This keeps rendering and
gating testable without a host and keeps the prompt fast by gathering only needed modules.

## Source map

```text
src/
  main.blood                  thin host entry point
  core/                       pure core (no `needs`)
    context.blood             Context, Target, gathered fact accessors
    style.blood               style strings -> ANSI SGR + shell escape wrapping
    format.blood              recursive format renderer ($vars, [..](..), (..), escapes)
    prompt.blood              top-level prompt assembly, $all/$fill expansion
    util.blood                pure truncation, version, duration, width helpers
  config/
    config.blood              TOML parsing, overlay merging, accessors, text edit helpers
  modules/                    pure module system
    descriptor.blood          ModuleCategory + ModuleDescriptor metadata seam
    modules.blood             registry, activity gating, segment rendering, $all/usage analysis
    module_vars.blood         category-split per-module variable tables
    specials.blood            pure cloud/OS/VCS/Claude parsers
    tools.blood               tool-module registry predicate
  data/                       static data isolated from logic
    default_config.blood      embedded default TOML strings
    module_metadata.blood     special-module defaults and descriptions
    tool_metadata.blood       tool commands/files/extensions/env/symbol/style tables
    presets.blood             preset registry + preset_text lookup
    presets/*.blood           one static TOML preset body per file
  cli/                        pure parsing + host command handlers
    cli.blood                 CliCommand + argument parsers
    execute.blood             command dispatcher, help text, module command
    commands_prompt.blood     prompt/explain/timings/statusline handlers
    commands_config.blood     print-config/preset/config/toggle/bug-report handlers
  shell/
    init_scripts.blood        init hooks + completions for all shells
  host/                       side effects (`Fs`, `Env`, `Stdio`, `Process`, `Clock`)
    detect.blood              directory/Git/VCS detection (pure-Blood git package)
    gather.blood              version/fact gathering by source, guarded by need_module
    runtime.blood             config loading, context construction, gather orchestration
    io.blood                  stdout/stderr helpers
  tests/                      unit, property, golden and MemFs host tests
```

## Dependency direction

```text
data/  ──┐
core/  ──┼──> modules/ ──> cli/ ──> host/runtime ──> main
config/┘        │            │
                └────────────┴──> host/detect, host/gather (only host may touch I/O)
```

- `core/`, `config/`, `modules/`, `data/`, `shell/` and `cli/cli.blood` are pure Blood:
  no `needs { std.sys.Fs | Process | Clock | Env | Stdio }`. They operate on `Context`,
  `Config`, `Detection` and `Map` facts supplied by callers/tests.
- `host/detect.blood` owns directory listings and Git `.git` reads (via the vendored
  pure-Blood `git` package, never a subprocess).
- `host/gather.blood` owns subprocess probes and config-file reads for versions/facts.
  Each source helper is guarded by `need_module`, preserving “gather only needed modules”.
- `host/runtime.blood` loads config and builds/completes `Context`; `cli/commands_*` and
  `cli/execute.blood` are the only command handlers that call stdout/file effects.
- `main.blood` only parses CLI args, dispatches, and provides `std.sys.Host`.

## Module model and extension recipe

Each module has one authority per concern:

| Concern | Location |
|---|---|
| Registration/order | `MODULE_NAMES`, `ALL_ORDER` in `modules/modules.blood` |
| Category + metadata snapshot | `module_category`, `module_descriptor` in `modules/descriptor.blood` |
| Static defaults + description | `data/module_metadata.blood` (special) or `data/tool_metadata.blood` (tool) |
| Activity gating | category helper in `modules/modules.blood` |
| Format variables | category helper in `modules/module_vars.blood` |
| Host gathering | per-source helper in `host/gather.blood`, gated by `need_module` |
| Pure parsing helpers | `modules/specials.blood` (or `modules/tools.blood` for tool detection) |
| Tests | `tests/module_extra_tests.blood` + focused parser/host tests |

### Adding a new module

1. **Register it**: add the name to `MODULE_NAMES` in `modules/modules.blood`; add it to
   `ALL_ORDER` if `$all` should include it. For a tool module, also add it to
   `TOOL_MODULES` in `modules/tools.blood` and its static tables in
   `data/tool_metadata.blood`.
2. **Add static metadata**: add default format/symbol/style/disabled and description in
   `data/module_metadata.blood` (or the tool tables). Do not put logic in `data/`.
3. **Classify it**: return its `ModuleCategory` from `module_category` in
   `modules/descriptor.blood`. Specialised dispatch names are matched before the tool
   registry (as with `pixi`), so a tool with custom gating gets its explicit category.
4. **Gate activity**: add the condition to the matching category helper in
   `modules/modules.blood` (`prompt_state_active`, `identity_active`, `vcs_active`,
   `cloud_active`, `environments_active`, `system_active`, `aggregate_active`, or
   `claude_active`). `module_active` stays a thin dispatcher.
5. **Expose variables**: fill the module's names in the matching helper in
   `modules/module_vars.blood`; add pure parsing in `specials.blood` if needed.
6. **Gather facts (if host-backed)**: add a focused helper in `host/gather.blood` and call
   it from the relevant `gather_*` orchestrator only when `need_module(...)` is true.
   Version probes belong in `resolve_tool_version`; never add per-module subprocess work to
   the pure render path.
7. **Test it**: add gating/rendering assertions to `tests/module_extra_tests.blood` and
   parser/gather tests as appropriate. The descriptor completeness test checks that every
   registered name has a category and non-empty description.

The same seam makes `explain` descriptions come from `module_descriptor`, while defaults
remain queryable through `module_default_format/symbol/style/disabled`.

## CLI, shell and static data

- `cli/cli.blood` parses subcommands into per-command helpers (`parse_module_cmd`,
  `parse_preset_cmd`, ...) and splits prompt flags into bool/numeric/string/passthrough
  helpers around `PromptOptions`. It has no I/O.
- `cli/execute.blood` dispatches `CliCommand`; `commands_prompt.blood` and
  `commands_config.blood` own their command effects and small pure seams
  (`config_value_raw`, `toggle_edit`, `bug_report_lines`, `merge_statusline_extra`).
- `shell/init_scripts.blood` returns the exact shell hook scripts; bash timing stays
  PS0-based so completion/history UI does not inflate `cmd_duration`. Static copies under
  `shell/` mirror the generated scripts.
- `data/` holds the byte-exact Starship default config and the 14 presets split one file
  per preset, so data edits never risk mixing parser logic; preset and config bytes are
  parity-gated.

## Verification and parity

- `./tools/verify.sh` runs `blood lint src`, `blood check src`, `blood test src`, a release
  build and CLI/shell smoke tests.
- `blood test src` currently runs 93 tests: pure unit tests, `std.Tape` property tests,
  virtual-filesystem (`std.sys.MemFs` / `Process.Test`) host tests and committed golden
  prompt outputs.
- `src/tests/golden_tests.blood` pins representative plain/ANSI/status/continuation/right
  prompt bytes. Full CLI/preset/config/shell parity fixtures were also compared against a
  saved pre-refactor binary during the split (`prompt`, `print-config --default`, all
  presets, `init` for 10 shells, `completions`, `module`, `explain`, `timings`, statusline).
- `python3 tools/bench.py --rook ./target/rook --dir <fixture> --runs 50` measures prompt
  latency. The refactor keeps release medians near baseline on plain, git-dirty and Blood
  workspace fixtures; no per-module subprocesses or eager gathering were introduced.
