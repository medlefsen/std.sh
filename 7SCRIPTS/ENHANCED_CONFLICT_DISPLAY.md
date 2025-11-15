# Enhanced Conflict Display with SB Classification

## Date: 2025-11-13
## Version: 1.0.0

## Overview

The conflict display in `sbmerge.sh` has been enhanced with:
1. **File metadata**: Human-readable sizes, byte counts, modification dates
2. **SB classification integration**: Shows classification types and resolution hints
3. **Automated suggestions**: Quadrilate resolution system suggests which version to keep
4. **Archival notices**: Warns about SBATA files needing archival before overwrite

---

## Changes Made

### 1. Source SB Classification System
**Location**: Lines 1-11

**Added**:
```bash
source "$SCRIPT_DIR/sb_classification.sh"
```

### 2. File Metadata Formatting Function
**Location**: Lines 5196-5254

**New Function**: `format_file_metadata()`
```bash
format_file_metadata() {
  local file_path="$1"      # Relative path (e.g., "scripts/file.sh")
  local source_label="$2"    # "sandbox" or "repo"
  local base_dir="$3"        # Full path to base directory

  # Extracts:
  # - File size (bytes + human-readable: B/K/M/G)
  # - Modification date (format: "13 November 2025 14:23")
  # - Base directory name

  # Output format:
  #   sandbox: 1.2M (1231230b) - 13 November 2025 14:23 [sandbox_extract.QAtno2]
}
```

**Features**:
- **Cross-platform**: Works on Linux, macOS, BSD
- **Human-readable sizes**: Automatic B/K/M/G conversion
- **Mid-short date format**: Day, full month name, year, time (no seconds)
- **Directory context**: Shows source directory in brackets

### 3. Enhanced Conflict Display Loop
**Location**: Lines 5268-5304

**Before**:
```
[error] Conflicts detected (same path, different content):
  - build_nav/smcompress.sh
      sandbox: /tmp/sandbox_extract.QAtno2/build_nav/smcompress.sh
      repo:    claude/sandbox/session-default/repo-007.main.000/build_nav/smcompress.sh
```

**After**:
```
[error] Conflicts detected (same path, different content):

  - build_nav/smcompress.sh [SBATA vs SBAIA]
      sandbox:   1.2M (1231230b) - 13 November 2025 14:23 [sandbox_extract.QAtno2]
      repo:      1.1M (1156890b) - 12 November 2025 18:45 [repo-007.main.000]
      → Classification suggests: Keep sandbox version (SBATA > SBAIA)
      → Note: Archive SBATA files before overwriting (use: ./smcompress.sh --sb-cycle)

  - scripts/live_directory_safety.sh [SBAIA vs SBAIA]
      sandbox:  11.5K (11784b) - 13 November 2025 10:15 [sandbox_extract.QAtno2]
      repo:     11.5K (11784b) - 12 November 2025 22:30 [repo-007.main.000]
      → Classification suggests: Manual review required (both SBAIA)

[prompt] How do you want to handle these conflicts?
```

---

## SB Classification Integration

### Default Classifications

When SB manifests don't exist yet, the system uses smart defaults:

| File Location | Context | Default Classification |
|---------------|---------|----------------------|
| Sandbox | Conflict | **SBATA** (pending archival) |
| Repository | Existing | **SBAIA** (already archived) |
| Sandbox | New file | **SBATA** (needs archival) |
| Repository | Modified | Check manifest or default **SBAIA** |

### Resolution Hints

The quadrilate system provides automated suggestions:

```bash
# Higher priority wins
SBDTA (authoritative) > SBATA (pending) → Keep sandbox
SBATA (pending) > SBAIA (archived) → Keep sandbox
SBAIA (archived) > SBNIA (prohibited) → Keep repo

# Equal priority
SBAIA vs SBAIA → Manual review required
SBDTA vs SBDTA → Manual review required (both authoritative)
```

### Archival Warnings

When **SBATA** (Should Be Add To Archive) files are detected:
```
→ Note: Archive SBATA files before overwriting (use: ./smcompress.sh --sb-cycle)
```

This prevents data loss by ensuring pending files are archived before any overwrite.

---

## Example Scenarios

### Scenario 1: Modified Script (SBATA vs SBAIA)

```
  - scripts/sbmerge.sh [SBATA vs SBAIA]
      sandbox:   5.4M (5654321b) - 13 November 2025 16:45 [sandbox_extract.QAtno2]
      repo:      5.2M (5452123b) - 10 November 2025 09:30 [repo-007.main.000]
      → Classification suggests: Keep sandbox version (SBATA > SBAIA)
      → Note: Archive SBATA files before overwriting (use: ./smcompress.sh --sb-cycle)
```

**Interpretation**:
- **Sandbox version**: Recently modified (SBATA), larger size, newer date
- **Repo version**: Older archive state (SBAIA)
- **Suggestion**: Keep sandbox, but archive repo version first (prevent data loss)

### Scenario 2: Authoritative File (SBDTA vs SBAIA)

```
  - CORE/owns.3src [SBDTA vs SBAIA]
      sandbox:  12.3K (12588b) - 13 November 2025 11:00 [sandbox_extract.QAtno2]
      repo:     12.1K (12389b) - 11 November 2025 14:20 [repo-007.main.000]
      → Classification suggests: Keep sandbox version (SBDTA > SBAIA)
```

**Interpretation**:
- **Sandbox version**: Marked as authoritative (SBDTA)
- **Repo version**: Archived state (SBAIA)
- **Suggestion**: Always keep SBDTA (authoritative source of truth)

### Scenario 3: Both Archived (SBAIA vs SBAIA)

```
  - docs/README.md [SBAIA vs SBAIA]
      sandbox:  45.2K (46285b) - 13 November 2025 08:15 [sandbox_extract.QAtno2]
      repo:     44.8K (45875b) - 12 November 2025 20:45 [repo-007.main.000]
      → Classification suggests: Manual review required (both SBAIA)
```

**Interpretation**:
- **Both versions**: Already archived (safe to overwrite either)
- **Similar sizes**: Minor differences (likely small edits)
- **Suggestion**: User should review content differences manually

### Scenario 4: Prohibited File (SBATA vs SBNIA)

```
  - config/.env [SBATA vs SBNIA]
      sandbox:   0.5K (512b) - 13 November 2025 12:00 [sandbox_extract.QAtno2]
      repo:      0.0B (0b) - N/A (file doesn't exist)
      → Classification suggests: Keep sandbox version (SBATA > SBNIA)
      → Note: Archive SBATA files before overwriting (use: ./smcompress.sh --sb-cycle)
```

**Interpretation**:
- **Sandbox version**: New file marked for archival (SBATA)
- **Repo version**: Marked as prohibited (SBNIA - shouldn't be in repo)
- **Suggestion**: Keep sandbox, but this should trigger a warning about archiving sensitive data

---

## Date Format Details

### Mid-Short Format: `13 November 2025 14:23`

**Components**:
- **Day**: 01-31 (zero-padded)
- **Month**: Full English name (January, February, ..., December)
- **Year**: 4-digit year
- **Time**: HH:MM (24-hour format, no seconds)

**Why This Format?**:
1. **Human-readable**: Easy to understand at a glance
2. **Unambiguous**: No confusion about DD/MM vs MM/DD
3. **Compact**: Fits in one line without excessive length
4. **International**: Month names are language-specific but format is clear
5. **Sortable**: Year-month-day order allows chronological comparison

**Cross-Platform Implementation**:
```bash
# macOS
stat -f%Sm -t "%d %B %Y %H:%M" "$file"

# Linux
stat -c%y "$file" | awk '{print $1, $2}' | xargs -I {} date -d {} "+%d %B %Y %H:%M"
```

---

## Size Format Details

### Human-Readable + Bytes: `1.2M (1231230b)`

**Format**: `<human> (<bytes>b)`

**Human-Readable Conversion**:
- **< 1 KB**: Show exact bytes (e.g., `512B`)
- **< 1 MB**: Show kilobytes with 1 decimal (e.g., `45.3K`)
- **< 1 GB**: Show megabytes with 1 decimal (e.g., `5.4M`)
- **≥ 1 GB**: Show gigabytes with 1 decimal (e.g., `2.1G`)

**Why Include Both?**:
1. **Human-readable**: Quick size comparison ("1.2M vs 1.1M")
2. **Exact bytes**: Precise information for scripts/tools
3. **Debugging**: Byte count helps identify file corruption (size = 0, etc.)

**Implementation**:
```bash
if [[ $size_bytes -lt 1024 ]]; then
  size_human="${size_bytes}B"
elif [[ $size_bytes -lt 1048576 ]]; then
  size_human="$(awk "BEGIN {printf \"%.1f\", $size_bytes/1024}")K"
elif [[ $size_bytes -lt 1073741824 ]]; then
  size_human="$(awk "BEGIN {printf \"%.1f\", $size_bytes/1048576}")M"
else
  size_human="$(awk "BEGIN {printf \"%.1f\", $size_bytes/1073741824}")G"
fi
```

---

## Directory Context: `[sandbox_extract.QAtno2]`

Shows the base directory name in brackets to provide context about file origin.

**Examples**:
- `[sandbox_extract.QAtno2]` - Temporary extraction directory
- `[repo-007.main.000]` - Repository clone directory
- `[session-default]` - Session-specific directory

**Why Include?**:
1. **Traceability**: Know where file came from
2. **Session identification**: Match files to specific extraction sessions
3. **Debugging**: Helps identify if files are from wrong source

---

## Integration with smcompress.sh

### Archival Workflow

When user sees SBATA files in conflict display:

```bash
# 1. User sees conflict with SBATA file
  - scripts/file.sh [SBATA vs SBAIA]
      → Note: Archive SBATA files before overwriting (use: ./smcompress.sh --sb-cycle)

# 2. User archives SBATA files
./smcompress.sh --identity user@machine --sb-cycle archive.tar.gz

# 3. smcompress.sh automatically transitions SBATA → SBAAIA
sb_classification.sh update scripts/file.sh SBAAIA /repo user@machine

# 4. User re-runs merge (no more archival warning)
./sbmerge.sh --session default archive.tar.gz
```

---

## Workflow Comparison

### Before Enhancement

```
[error] Conflicts detected (same path, different content):
  - build_nav/smcompress.sh
      sandbox: /tmp/sandbox_extract.QAtno2/build_nav/smcompress.sh
      repo:    claude/sandbox/session-default/repo-007.main.000/build_nav/smcompress.sh
  - scripts/live_directory_safety.sh
      sandbox: /tmp/sandbox_extract.QAtno2/scripts/live_directory_safety.sh
      repo:    claude/sandbox/session-default/repo-007.main.000/scripts/live_directory_safety.sh

[prompt] How do you want to handle these conflicts?
  1) Keep repository versions for ALL conflicts
  2) Keep sandbox/archive versions for ALL conflicts
  3) Quit now and save session
Choice [1-3]:
```

**Problems**:
- No size information (can't compare versions)
- No date information (can't determine which is newer)
- No classification guidance (user guesses)
- No archival warnings (risk of data loss)

### After Enhancement

```
[error] Conflicts detected (same path, different content):

  - build_nav/smcompress.sh [SBATA vs SBAIA]
      sandbox:   1.2M (1231230b) - 13 November 2025 14:23 [sandbox_extract.QAtno2]
      repo:      1.1M (1156890b) - 12 November 2025 18:45 [repo-007.main.000]
      → Classification suggests: Keep sandbox version (SBATA > SBAIA)
      → Note: Archive SBATA files before overwriting (use: ./smcompress.sh --sb-cycle)

  - scripts/live_directory_safety.sh [SBAIA vs SBAIA]
      sandbox:  11.5K (11784b) - 13 November 2025 10:15 [sandbox_extract.QAtno2]
      repo:     11.5K (11784b) - 12 November 2025 22:30 [repo-007.main.000]
      → Classification suggests: Manual review required (both SBAIA)

[prompt] How do you want to handle these conflicts?
  1) Keep repository versions for ALL conflicts
  2) Keep sandbox/archive versions for ALL conflicts
  3) Quit now and save session
Choice [1-3]:
```

**Benefits**:
- ✅ Size comparison (1.2M vs 1.1M → sandbox newer/larger)
- ✅ Date comparison (13 Nov vs 12 Nov → sandbox more recent)
- ✅ Classification guidance (SBATA > SBAIA → keep sandbox)
- ✅ Archival warnings (archive before overwrite → prevent data loss)
- ✅ Manual review alerts (both SBAIA → user should compare content)

---

## Technical Implementation Details

### Cross-Platform Compatibility

**stat Command Differences**:
```bash
# macOS (BSD stat)
stat -f%z "$file"    # Size in bytes
stat -f%Sm "$file"   # Modification time

# Linux (GNU stat)
stat -c%s "$file"    # Size in bytes
stat -c%y "$file"    # Modification time
```

**Date Formatting**:
```bash
# macOS
stat -f%Sm -t "%d %B %Y %H:%M" "$file"

# Linux (requires conversion through date)
stat -c%y "$file" | awk '{print $1, $2}' | xargs -I {} date -d {} "+%d %B %Y %H:%M"
```

### Performance Considerations

**Optimized Classification Lookup**:
- Checks manifest files only if they exist
- Uses grep for fast searches (not full parsing)
- Caches identity string (`${SESSION_IDENTITY_USER}@${SESSION_IDENTITY_SERVER}`)

**Lazy Loading**:
- SB classifications loaded only during conflict detection
- Metadata formatting only for conflicting files
- Stamp deduplication deferred until actual archival

---

## Future Enhancements

### Phase 2 Features

1. **Auto-Resolution Mode**
   ```bash
   ./sbmerge.sh --session default --sb-auto-resolve archive.tar.gz
   ```
   - Automatically resolves conflicts based on SB classification priority
   - User only prompted for equal-priority conflicts (SBAIA vs SBAIA, SBDTA vs SBDTA)

2. **Per-File Resolution**
   ```
   [prompt] Resolve conflict for: scripts/file.sh [SBATA vs SBAIA]
     1) Keep sandbox (SBATA)
     2) Keep repo (SBAIA)
     3) Compare (diff)
     4) Skip (ask later)
   Choice [1-4]:
   ```

3. **Diff Integration**
   - Show inline diff for manual review conflicts
   - Highlight significant changes (size > 10% difference)

4. **Classification Override**
   ```bash
   # Mark file as authoritative before merge
   ./sb_classification.sh update scripts/critical.sh SBDTA /repo
   ```

---

## Status

✅ **Phase 1 Complete**: Core SB classification system
✅ **Phase 2 Complete**: Enhanced conflict display with metadata
✅ **Phase 3 Complete**: SB classification integration
⏳ **Phase 4 Pending**: smcompress.sh integration (--sb-cycle)
⏳ **Phase 5 Pending**: Auto-resolution mode
⏳ **Phase 6 Pending**: Per-file resolution UI

---

## Related Files

- `scripts/sb_classification.sh` - Core SB system
- `scripts/sbmerge.sh` - Main workflow (lines 5196-5304)
- `SB_CLASSIFICATION_SYSTEM.md` - Full SB system documentation
- `DIRECTORY_CLEANUP_RACE_FIX.md` - Recent git clone fix

---

**Date**: 2025-11-13
**Version**: 1.0.0
**Status**: Conflict Display Enhancement Complete ✅
