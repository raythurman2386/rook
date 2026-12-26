# Rook Configuration Reference

Rook uses **Starship's TOML configuration format** with Starship v1.28.1 defaults.
See [`config/rook.toml`](../config/rook.toml) for the full computed default
(identical to `rook print-config --default` and to `starship print-config --default`).

## Config file location

Checked in order:

1. `$ROOK_CONFIG`
2. `$STARSHIP_CONFIG` (if set)
3. `$XDG_CONFIG_HOME/rook.toml`
4. `$HOME/.config/rook.toml`

If no file exists, code defaults are used (they match the computed default config).
A user file is layered on top key by key.

## Top-level keys

| Key | Default | Description |
|---|---|---|
| `format` | `"$all"` | Main prompt format string |
| `right_format` | `""` | Right prompt (`prompt --right`, zsh `RPROMPT`, fish `fish_right_prompt`) |
| `continuation_prompt` | `"[∙](bright-black) "` | Continuation prompt (`prompt --continuation`) |
| `scan_timeout` | `30` | Reserved for compatibility (ms) |
| `command_timeout` | `500` | Timeout for tool version / custom commands (ms) |
| `add_newline` | `true` | Blank line before main/profile prompt |
| `follow_symlinks` | `true` | Reserved for compatibility |
| `palette` | `""` | Active palette name in `[palettes.<name>]` |
| `palettes` | `{}` | Named color tables |
| `profiles` | `{}` | Profile name → format string (see below) |

## Format strings

| Syntax | Meaning |
|---|---|
| `$module`, `${module}`, `$var`, `${var}` | Variable substitution |
| `$all` | Expand to all active modules in Starship's default order |
| `[text $var](style)` | Styled group (nestable); resolves `$style` from module variables |
| `($var)` | Conditional group — hidden when every variable inside is empty |
| `$combined` | `$a$b` shortcut inside conditionals |
| `$fill` | Fills remaining terminal width with `[fill] symbol` (default `.`) |
| `\$`, `\[`, `\]`, `\(`, `\)`, `\\` | Escaped literals |

`rook prompt` wraps ANSI escapes as `\[…\]` when the shell is `bash` and `%{…%}` when
it is `zsh`, exactly like Starship. `rook module` and `rook statusline` emit plain ANSI.

## Style strings

Modifiers: `bold`, `dimmed`/`dim`, `italic`, `underline`, `blink`, `inverse`/`reversed`,
`none`/`reset`/`normal`.

Colors:

| Form | Example | ANSI output |
|---|---|---|
| Named basic | `red`, `cyan`, `purple`, `white` | `31`, `36`, `35`, `37` |
| Named bright | `bright-red`, `bright-cyan`, `bright-black` | `91`, `96`, `90` |
| Numeric 256-color (always 256 syntax) | `208`, `5`, `fg:202` | `38;5;208`, `38;5;5`, `38;5;202` |
| Hex truecolor | `#78b89b` | `38;2;120;184;155` |
| Palette name | `forest` (from `[palettes.<active>]`) | resolved recursively |

`fg:<color>` / `bg:<color>` select channels explicitly; bare colors fill foreground then background;
`on` sets background to the previous foreground.

## Modules

All 109 Starship v1.28.1 modules are supported, plus `blood` (native Blood language module).
Module option names, defaults, variables and detection rules match Starship. Run
`rook module --list` for names and `rook print-config --default <module>` for default options.

### Language and tool modules

`blood`, `buf`, `bun`, `c`, `cmake`, `cobol`, `cpp`, `crystal`, `daml`, `dart`, `deno`, `dotnet`,
`elixir`, `elm`, `erlang`, `fennel`, `fortran`, `gleam`, `golang`, `gradle`, `haskell`, `haxe`,
`helm`, `java`, `julia`, `kotlin`, `lua`, `maven`, `mojo`, `nim`, `nodejs`, `ocaml`, `odin`, `opa`,
`perl`, `php`, `pixi`, `purescript`, `python`, `quarto`, `raku`, `red`, `rlang`, `ruby`, `rust`,
`scala`, `solidity`, `swift`, `terraform`, `typst`, `vlang`, `vagrant`, `xmake`, `zig`.

Each supports `format`, `symbol`, `style`, `version_format`, `disabled`, and detection overrides
`detect_files`, `detect_extensions`, `detect_folders`, `detect_env_vars` / `detect_variables`
(prefix `!` negates). A detected module stays visible even if its version command is unavailable
(Starship behavior). Version probes run only when the module is referenced by the active format.

`ROOK_VER_<MODULE>` (e.g. `ROOK_VER_RUST=1.85.0`, `ROOK_VER_BLOOD=0.0.22`) bypasses probing.
`rust` uses the fast rustup man-page lookup first, like Starship.

### Core and VCS modules

| Module | Notes / variables |
|---|---|
| `username` | `$user`, `style_user` / `style_root`, `show_always`, `aliases`, `detect_env_vars`; shows for root/SSH unless configured |
| `hostname` | `ssh_only` (default true), `ssh_symbol`, `trim_at`, `aliases`; `$hostname` |
| `localip` | `ssh_only`, `$localipv4` (via `hostname -I` under SSH) |
| `directory` | `truncation_length`, `truncation_symbol`, `home_symbol`, `truncate_to_repo`, `substitutions`, `repo_root_style`, `before_repo_root_style`, `repo_root_format`, `read_only`; `$path`, `$read_only` |
| `git_branch` | `symbol` (` `), `truncation_length`, `truncation_symbol`, `only_attached`; `$branch`, `$remote_branch` (empty) |
| `git_commit` | `commit_hash_length`, `only_detached` (default true); `$hash`, `$tag` |
| `git_state` | Labels `rebase`, `merge`, `revert`, `cherry_pick`, `bisect`, `am`, `am_or_rebase`; `$state`, `$progress_current`, `$progress_total` (reads `.git/rebase-merge`, `.git/rebase-apply`, `MERGE_HEAD`, etc.) |
| `git_status` | Full symbol config (`conflicted`, `staged`, `modified`, `deleted`, `renamed`, `untracked`, `typechanged`, `stashed`, `ahead`, `behind`, `diverged`, `up_to_date`); in-process status scan. Ahead/behind are not computed in v0.2 |
| `git_metrics` | Placeholder (empty); disabled by default |
| `vcs` | Aggregates the configured `git_modules` / `jj_modules` / `hg_modules` / `pijul_modules` / `fossil_modules` for the detected repo |
| `hg_branch` / `hg_state` | Reads `.hg/branch`, `.hg/merge`, `.hg/rebasestate` (best effort) |
| `fossil_branch` / `fossil_metrics` | Runs `fossil branch current`; metrics empty |
| `pijul_channel` | Runs `pijul channel` |
| `jj_bookmark`, `jj_change`, `jj_metrics`, `jj_status` | Minimal jj support (`jj log` for change/bookmark); metrics/status empty |
| `vcsh` | Requires `$VCSH_REPO_NAME` |

### Cloud, environment and system modules

| Module | Notes / variables |
|---|---|
| `kubernetes` | Reads `$KUBECONFIG` or `~/.kube/config`: `current-context`, namespace, cluster, user; `context_aliases`, `user_aliases`; disabled by default |
| `aws` | `AWS_PROFILE`/`AWS_VAULT`/`AWS_DEFAULT_REGION`/`AWS_REGION`, falls back to `~/.aws/config` region; `region_aliases`, `profile_aliases` |
| `gcloud` | `$CLOUDSDK_CONFIG`, `active_config`, `configurations/config_<name>` (`[core]` account/project, `[compute]` region); `CLOUDSDK_CORE_PROJECT`, `CLOUDSDK_COMPUTE_REGION`; `account`, `domain`, `project`, `region`, `active` |
| `openstack` | `OS_CLOUD`, `OS_PROJECT_NAME`, `OS_REGION_NAME` |
| `azure` | `~/.azure/azureProfile.json` subscription whose `isDefault` is true (or `AZURE_CONFIG_DIR`); `subscription_aliases`; disabled by default |
| `scaleway` | `~/.config/scw/config.yaml` (`active_profile`, nested `profiles.<name>` keys `access_key`, `secret_key`, `default_zone`), env overrides `SCW_*`; shown only when credentials exist (or `force_display`); disabled by default |
| `docker_context` | `DOCKER_CONTEXT`, `DOCKER_HOST`, `DOCKER_MACHINE_NAME`, else `~/.docker/config.json` `currentContext` (ignores `default` / `desktop-linux`); `only_with_files` gating |
| `nats` | `$NATS_CONTEXT` or first `~/.config/nats/context/*.json`; disabled by default |
| `direnv` | Runs `direnv status --json`; maps `foundRC.allowed` 0/1/2 → `allowed`/`not allowed`/`denied` and `loadedRC` → loaded/not loaded; disabled by default |
| `conda` | `$CONDA_DEFAULT_ENV`, `ignore_base`, path-aware `truncation_length`; suppressed when `$PIXI_ENVIRONMENT_NAME` is set |
| `pixi` | `pixi.toml`/`pixi.lock`, `$PIXI_ENVIRONMENT_NAME`; version + environment |
| `nix_shell` | `$IN_NIX_SHELL` (`pure`/`impure`), `$NIX_SHELL_PHRASE` |
| `guix_shell` | `$GUIX_ENVIRONMENT` |
| `spack` | `$SPACK_ENV` / `$SPACK_LOADED`, path-aware `truncation_length` |
| `mise` | `$MISE_ENV` or mise files; disabled by default |
| `meson` | `$MESON_DEVENV` + `$MESON_PROJECT_NAME` |
| `pulumi` | `Pulumi.yaml`/`Pulumi.yml`; `$username` from `~/.pulumi/credentials.json`; `$stack` empty in v0.2 |
| `terraform` | `.terraform/environment` workspace (or `default`); `$workspace` |
| `package` | Manifest version from `Cargo.toml`, `package.json`, `pyproject.toml`, `composer.json`, `mix.exs`, `pubspec.yaml`, `Project.toml`; `$version` |
| `memory_usage` | `/proc/meminfo`: `$ram` / `$swap` as `XGiB/YGiB`, `threshold` (default 75), sysinfo-style used memory; disabled by default |
| `battery` | `/sys/class/power_supply/BAT*`; `[[battery.display]]` thresholds/styles; symbols for charging/discharging/full/unknown/empty/paused |
| `container` | `/.dockerenv` (`docker`), `/run/.containerenv` (`name=`), `/run/host/container-manager`, `/run/systemd/container` |
| `netns` | Matches `/proc/self/ns/net` against `/var/run/netns/*` |
| `os` | `/etc/os-release` → symbol key; full Starship default `[os.symbols]` map built in |
| `shell` | `$indicator` from shell indicators (`bash_indicator`, `fish_indicator`, …); disabled by default |
| `shlvl` | `$SHLVL` ≥ `threshold`; disabled by default |
| `singularity` | `$SINGULARITY_NAME` or `/.singularity.d` |
| `status` | Nonzero exit status; `symbol`, `success_symbol`, `style`; disabled by default |
| `cmd_duration` | `min_time` (2000 ms), `show_milliseconds`; `$duration` |
| `time` | `time_format` (default `%T`), `use_12hr`; `$time`; disabled by default |
| `jobs` | Legacy `threshold` overrides both, else `symbol_threshold` (1) / `number_threshold` (2) |
| `line_break` | Newline |
| `character` | `success_symbol`, `error_symbol`, `vimcmd_symbol` (zsh `--keymap vicmd`), `format` (`"$symbol "`) |
| `sudo` | `$SUDO_USER`; disabled by default |
| `fill` | `symbol` (`.`), `style`; used via `$fill` |
| `claude_model`, `claude_context`, `claude_cost` | Fed by `rook statusline claude-code` stdin JSON (or `ROOK_CLAUDE_*` env); default display thresholds match Starship |
| `env_var`, `custom` | See below |

## Submodules: `env_var` and `custom`

```toml
# `$env_var` expands to every configured [env_var.<NAME>]; `$all` includes it.
[env_var.MYVAR]
variable = "MYVAR"
format = '[$symbol$env_value]($style) '
symbol = "E:"
style = "bold red"

# `$custom` expands to every configured [custom.<name>]; `$all` includes it.
[custom.foo]
command = "echo hello-custom"
when = true                 # bool or shell command string
format = '[$symbol($output )]($style)'
symbol = "X "
style = "bold green"
# optional detection: detect_files, detect_extensions, detect_folders,
# detect_env_vars, disabled
```

A single `[env_var] variable = "FOO"` (without submodules) also works.
Custom commands run through `sh -c` with `command_timeout`; their trimmed stdout is `$output`.

## Profiles

Starship syntax maps profile names directly to format strings:

```toml
[profiles]
work = "W:$directory$git_branch$character"
```

`rook prompt --profile work` renders that format (honoring `add_newline`).
The nested `[profiles.work] format = "..."` form is also accepted for convenience.

`rook statusline claude-code` uses the built-in `claude-code` profile
(`$claude_model$git_branch$claude_context$claude_cost`) unless overridden by
`[profiles] claude-code = "..."`.

## Palettes

```toml
palette = "midnight"

[palettes.midnight]
forest = "#78b89b"
rose = "#d68c9b"
accent = "5"          # numeric colors stay 256-color (38;5;5)

[directory]
style = "bold forest"
```

Palette values may reference other palette names, named ANSI colors, numeric 256 colors or
`#RRGGBB` hex.

## Shell hooks and environment

`rook init <shell>` sets `ROOK_SHELL`, `ROOK_STATUS`, `ROOK_DURATION`, `ROOK_JOBS` and emits
`rook prompt` (plus `--right`/`--continuation` where supported). Supported: bash, zsh, fish,
powershell, elvish, tcsh, xonsh, nushell, ion, cmd.

`ROOK_STATUS`, `ROOK_DURATION`, `ROOK_JOBS`, `ROOK_SHELL` can also be set manually; the equivalent
CLI flags (`--status`, `--cmd-duration`, `--jobs`, `--keymap`, `--terminal-width`, `--path`)
override them.
