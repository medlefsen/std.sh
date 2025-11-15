# Repository Guidelines

## Project Structure & Module Organization
- `CORE/` houses the `.3src` orchestrators (phase, owns, track) that manage manifests and strands.
- `1R/3SRC/` stores tree-source Bash; `1R/4LIOD/` mirrors them in Haskell; `1R/LIBS/` supplies shared helpers.
- `PHASE_STATE/` keeps manifests, traces, and archives—touch only through orchestrators and note the command used.
- `arc/` (and `arc/spark/`) hosts infrastructure tools; `PIC/` tracks versioned docs. Start in `CLAUDE.md`, deepen via `1R/3SRC/CLAUDE.md`, and update nearby `CONTEXT.md` files.

## Build, Test, and Development Commands
- `source 1R/activate_env.sh` – primes environment variables such as `STDSH_PATH`.
- `./CORE/phase_option5.3src status` – reports the active phase and checks manifest health.
- `./CORE/owns_dual_pass.3src dashboard` – prints PASS_LINEAR and PASS_CENTRALITY metrics for current strands.
- `./CORE/track.3src CORE --full-dedup-workflow` – runs deduplication; add `--clean-export pipe` for exports.
- `bash ./test_consciousness_integration.sh` and `bash ./test_console_complete.sh` – regression suites emitting timestamped logs beside the scripts.

## Documentation & Context Lookup
- Use `CLAUDE.md` as the navigation hub, follow linked `CONTEXT.md`, and search via `CONTEXT_MANIFEST.md` or `find ~/4liod -name CONTEXT.md -exec grep -l "<keyword>" {} \;`.

## Coding Style & Naming Conventions
- `.3src` is Bash: include the shebang, enable `set -euo pipefail`, keep constants `readonly` and uppercase, and use `snake_case` for functions.
- Preserve the NxMOT lattice (`0CORE`, `1R`, `2RL`, `3SRC`, `4LIOD`, `5CRYPT`) and maintain the `.3src` → `.4liod` pairing instead of inventing new suffixes.
- Comment sparingly to tie logic to strand/phase intent; ASCII flourishes are optional and should aid navigation.
- Avoid committing generated traces or archives unless required.

## Testing Guidelines
- Invoke suites with `bash ./test_name.sh`; they expect relative mocks (and optional `test_data/`) next to the script.
- Re-run `test_consciousness_integration.sh` whenever `CORE/` orchestrators or manifests change, rerun the touched strand suite, and record exit codes/log paths for your notes.

## Commit & Pull Request Guidelines
- Use Conventional Commits (`type(scope): summary`, e.g., `fix(core): guard manifest load`), keep changes focused, update `CLAUDE.md` and `CONTEXT_MANIFEST.md`, and rerun the commands above before pushing.
- Pull requests should identify affected strands, list executed tests with log paths, and attach manifest or documentation diffs instead of binaries.

## Security & Configuration Tips
- Do not hand-edit `PHASE_STATE/MANIFESTS`; rely on orchestrators and keep backups within `PHASE_STATE/BACKUPS/`.
- Re-source `1R/activate_env.sh` after shell restarts to keep generated paths consistent.
- Prototype experiments under `arc/` or another clearly scoped sandbox to avoid polluting production strands.
