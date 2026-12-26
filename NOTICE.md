# Third-Party Notices

## Blood first-party libraries (vendored in `vendor/`)

`rook` vendors the following pure-Blood packages from `anomalyco/blood` at release tag
`v0.0.22` (`22a8a91f`):

| Directory | Package | Role in `rook` |
|---|---|---|
| `vendor/toml` | `toml` | Starship-compatible TOML parsing + comment-preserving `config`/`toggle` edits |
| `vendor/git` | `git` | In-process Git discovery, refs, state and status (no `git` subprocess) |
| `vendor/diff` | `diff` | Transitive dependency of `git` |
| `vendor/walk` | `walk` | Transitive dependency of `git` (ignore rules / traversal) |
| `vendor/ansi` | `ansi` | Control-sequence helpers |
| `vendor/verify` | `verify` | Test-only dependency of `vendor/diff`'s test suite |

Copyright (c) 2026 anomalyco and contributors. MIT licensed; see
[`vendor/BLOOD-LICENSE.txt`](vendor/BLOOD-LICENSE.txt) and per-file SPDX headers.

Local manifest-only changes for offline vendored workspace resolution:

- `vendor/diff/package.blood`: `test_deps` entry for `verify` given `.Path { path: "../verify" }`.
- `vendor/verify/package.blood`: batch paths rewritten from `pkg/verify/` to `vendor/verify/`.

## Starship (`starship/starship`)

Rook is an independent implementation inspired by [Starship](https://github.com/starship/starship)
(ISC License, Copyright (c) 2019-present Starship Contributors). No Rust source code is included.

For byte-identical configuration compatibility, the following configuration **data** (TOML
output, not source code) was captured from Starship v1.28.1 and embedded:

- `src/config.blood` `DEFAULT_PRINT_CONFIG` and `config/rook.toml` — output of
  `starship print-config --default`.
- `src/presets.blood` — outputs of `starship preset <name>` for the 12 preset names.

Starship's copyright notice and ISC permission notice are reproduced in full in
[`vendor/STARSHIP-LICENSE.txt`](vendor/STARSHIP-LICENSE.txt).
