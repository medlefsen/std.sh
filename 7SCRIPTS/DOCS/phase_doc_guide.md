# phase_doc.sh Guide

## Purpose
`phase_doc.sh` is the control surface for building the ROMiii documentation navigation bundle in `DOCS/build_nav/`. It coordinates intermediate scripts (`step0_*` → `step7_*`) that copy source material, generate manifests, render HTML navigation, and validate the final tree. All commands must be executed from the repository root (or any location) with Bash 5+, since the script resolves its own directory.

## Core Workflow (`build` mode)
```
./DOCS/phase_doc.sh build [source_dir] [flags]
```
- **Step 0 – setup**: copies Markdown inputs (skipping files >10 MB) and prepares the output tree.
- **Step 1 – manifest**: creates/refreshes `build_nav/MANIFEST.json`.
- **Step 0.5 – PIC classify** (optional): tags documents as Precursor/Intermediate/Contemporary for the PIC navigation layer.
- **Step 2 – extraction**: either rewrites Markdown structure into JSON (`step2_extract_markdown_structure.sh.old`) or, with `--twin-json`, emits one JSON per markdown file (`step2_twin_json.sh`).
- **Step 3 – symlinks**: makes navigation symlinks; `--pic-classify` triggers `step3.5_create_pic_symlinks.sh`.
- **Step 4 – tree**: produces depth-aware navigation JSON from the manifest.
- **Step 5 – interface**: assembles `index.html` for local browsing.
- **Step 6 – validation**: sanity checks the generated bundle.

The script ensures a minimal `MANIFEST.json` exists before running steps 4–6.

## Modes
- `build` (default): full pipeline with optional depth, twin-JSON, PIC-classification, and conflict skipping.
- `measure`: runs step 4 in measurement mode (`--measure`) to report tree depth without rebuilding.
- `analyze`: executes `step7_analyze_trends.sh` against the manifest.
- `serve`: starts `python3 -m http.server` on `build_nav/` for local preview (http://localhost:8000).

## Flags
- `--depth N` (1–99): limit header depth processed in steps 2 and 4.
- `--twin-json`: produce one JSON file per Markdown source (skips standard extraction).
- `--pic-classify`: enable PIC heuristics (age/reference/path analysis) and symlink layout.
- `--measure`: shortcut measurement flow during `build`.
- `--skip-conflict-check`: bypass automated process termination.

Flags may appear in any order after the source directory. Combining `--depth` with `--twin-json` is supported.

## Conflict Management
Before building, the script scans for other `phase_doc.sh` or `step[0-7]_*.sh` processes. Unless `--skip-conflict-check` is supplied, it prompts to terminate them and optionally removes stale `build_nav/structure_upstream.json`. Declining aborts the build to protect shared artifacts.

## Outputs & Artefacts
- `build_nav/` (HTML, JSON, symlinks) – regenerated per build.
- `build_nav/MANIFEST.json` – central manifest; auto-created if missing.
- `build_nav/index.html` – entry point for the documentation navigator.
- Optional PIC directories (`build_nav/pic_*`) when `--pic-classify` is active.

Re-run the regression/security checks listed in `AGENTS.md` after modifying any step script or the orchestration logic.
