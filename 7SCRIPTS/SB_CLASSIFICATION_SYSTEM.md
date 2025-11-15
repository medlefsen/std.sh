# SB Classification System Documentation

## Version: 1.0.0
## Date: 2025-11-13

## Overview

The **SB (SandBox) Classification System** is a comprehensive file tracking and conflict resolution framework that classifies files based on their archival state and authoritative status. It provides:

- **6 classification types** with priority-based conflict resolution
- **Hybrid manifest system** (per-source + shared stamp deduplication)
- **Quadrilate resolution** for automated conflict handling
- **Integration with smcompress.sh** for archive lifecycle management
- **owns.3src PASS tracking** for evolution monitoring

---

## Classification Types

### Priority Order (Highest to Lowest)

#### 1. **SBDTA** - Should Be Defended Through Archives
**Status**: Authoritative
**Priority**: Highest
**Behavior**:
- Files marked as authoritative source of truth
- Cannot be overwritten without explicit "OVERRIDE" confirmation
- Always wins in conflict resolution (unless vs another SBDTA)
- Recommended for: Core scripts, configuration files, primary documentation

**Example Use Cases**:
- `scripts/sbmerge.sh` (main workflow script)
- `CORE/owns.3src` (PASS tracking authority)
- `CLAUDE.md` (root orchestrator)

#### 2. **SBATA** - Should Be Add To Archive
**Status**: Pending Archival
**Priority**: High
**Behavior**:
- File needs to be archived before any overwrite
- Blocks overwrite until `smcompress.sh --sb-cycle` runs
- Transitions to SBAAIA after successful archival
- Recommended for: Modified files awaiting backup

**Example Use Cases**:
- Recently modified scripts
- User-generated content
- Work-in-progress files

#### 3. **SBAIA** - Should Be Already In Archive
**Status**: Archived
**Priority**: Medium-High
**Behavior**:
- File is safely archived and can be referenced
- Safe to overwrite (backup exists)
- Default classification for existing repository files
- Recommended for: Standard tracked files

**Example Use Cases**:
- Previously archived scripts
- Stable documentation
- Historical versions

#### 4. **SBAAIA** - Should Be Already Add In Archive
**Status**: Archived (via SBATA)
**Priority**: Medium
**Behavior**:
- Was SBATA, then successfully archived
- Tracks the SBATA → archive transition
- Safe to overwrite
- Recommended for: Tracking archival history

**Example Use Cases**:
- Files that went through SBATA workflow
- Audit trail for archival operations

#### 5. **SBIIA** - Should Be Ignore In Archive
**Status**: Skip SB Scan
**Priority**: Low
**Behavior**:
- File can be added to archive without SB classification scan
- Used for performance optimization
- No archival protection
- Recommended for: Generated files, temporary caches

**Example Use Cases**:
- Build artifacts
- Cache files (`.skeleton`, `.cache`)
- Auto-generated documentation

#### 6. **SBNIA** - Should Be Not In Archive
**Status**: Prohibited
**Priority**: Lowest
**Behavior**:
- File should NOT be included in archives
- Always loses in conflict resolution
- Warns if attempting to archive
- Recommended for: Sensitive data, local-only configs

**Example Use Cases**:
- `.env` files
- Private keys
- Machine-specific configurations

---

## Manifest System Architecture

### Hybrid Approach: Per-Source + Shared Stamps

#### Per-Source Manifests
**Location**: `<repo>/.sb_manifest.<identity>`
**Format**:
```
[CLASS] ISO_DATE : SOURCE_PATH : DEST_PATH : CHECKSUM : STAMP_REF
[SBATA] 2025-11-13T14:23:45Z : /tmp/sandbox/file.sh : scripts/file.sh : abc123def456 : @stamp_1731510225_12345
```

**Fields**:
1. **CLASS**: One of 6 classification types (in brackets)
2. **ISO_DATE**: UTC timestamp (ISO 8601 format)
3. **SOURCE_PATH**: Original file location (sandbox/archive)
4. **DEST_PATH**: Destination in repository (relative path)
5. **CHECKSUM**: SHA256 hash of file content
6. **STAMP_REF**: Reference to unified stamp file

**Why Per-Source?**
- Each identity (user@machine) maintains independent manifest
- Parallel sessions don't conflict
- Supports identity-specific classification policies

#### Shared Stamp File
**Location**: `<repo>/.sb_stamps.unified`
**Format**:
```
@stamp_1731510225_12345 : 3 : abc123def456,def456abc789,789ghi012abc
# stamp_id : isomere_count : checksum1,checksum2,...
```

**Fields**:
1. **stamp_id**: Unique identifier `@stamp_<timestamp>_<pid>`
2. **isomere_count**: Number of times this checksum appeared (deduplication metric)
3. **checksums**: Comma-separated list (future: track transitions)

**Why Shared Stamps?**
- **Deduplication**: Same file checksum referenced once
- **Isomere Tracking**: Count how many times same content appears across sources
- **Transition Mapping**: Future enhancement to track checksum evolution

---

## Quadrilate Resolution System

### Automated Conflict Resolution

When two versions of a file conflict, the quadrilate system compares their classifications:

```bash
resolve_conflict_via_classification() {
  local sandbox_class="$1"  # e.g., SBDTA
  local repo_class="$2"     # e.g., SBATA

  # Compare priorities (0 = highest)
  # SBDTA (0) > SBATA (1) → Keep sandbox version
}
```

### Resolution Matrix

| Sandbox Class | Repo Class | Winner   | Reason                              |
|---------------|------------|----------|-------------------------------------|
| SBDTA         | SBATA      | Sandbox  | Authoritative > Pending             |
| SBDTA         | SBAIA      | Sandbox  | Authoritative > Archived            |
| SBATA         | SBAIA      | Sandbox  | Pending > Archived (protect backup) |
| SBATA         | SBNIA      | Sandbox  | Pending > Prohibited                |
| SBAIA         | SBNIA      | Repo     | Archived > Prohibited               |
| SBDTA         | SBDTA      | Manual   | Both authoritative - user decides   |

### Overwrite Validation

```bash
# SBATA files block overwrite
validate_overwrite file.sh SBATA
# → [sb-error] Cannot overwrite SBATA file without archiving

# SBDTA files require confirmation
validate_overwrite core.sh SBDTA
# → [sb-prompt] Type 'OVERRIDE' to confirm: _
```

---

## Integration Points

### 1. sbmerge.sh Integration

#### Conflict Display Enhancement
**Location**: `scripts/sbmerge.sh` lines 5207-5239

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
      sandbox: 1.2M (1231230b) - 13 November 2025 14:23 [/tmp/sandbox_extract.QAtno2]
      repo:    1.1M (1156890b) - 12 November 2025 18:45 [repo-007.main.000]
      → Classification suggests: Keep sandbox version (SBATA > SBAIA)
      → Note: Archive repo version before overwriting
```

#### Auto-Resolution Mode
```bash
# sbmerge.sh new flag
--sb-auto-resolve    # Use SB classification for automatic conflict resolution
```

### 2. smcompress.sh Integration

#### Archive Lifecycle Hook
```bash
# smcompress.sh new flag
--sb-cycle           # Transition SBATA → SBAAIA after archiving
```

**Workflow**:
1. User edits `scripts/file.sh` → Classified as **SBATA**
2. User runs `smcompress.sh --identity user@machine archive.tar.gz`
3. Archive created with `file.sh` inside
4. smcompress.sh calls: `sb_classification.sh update file.sh SBAAIA`
5. Manifest updated: **SBATA** → **SBAAIA**

#### Classification-Aware Compression
```bash
# Skip SBNIA files
--sb-respect-prohibited  # Don't archive SBNIA classified files

# Priority compression for SBDTA
--sb-priority-auth       # Compress SBDTA files first (authoritative backup)
```

### 3. owns.3src Integration

#### PASS Tracking for Manifests
```bash
# Track manifest file evolution
owns.3src track .sb_manifest.user@machine

# Track stamp file evolution
owns.3src track .sb_stamps.unified
```

**Why Track Manifests?**
- Manifests ARE code (classification metadata)
- PASS evolution reflects classification policy changes
- Geometric functors map SB state transitions

---

## Command-Line Usage

### Initialize Manifest
```bash
./sb_classification.sh init /path/to/repo user@machine
# Creates: /path/to/repo/.sb_manifest.user@machine
```

### Classify File
```bash
# Auto-detect classification
./sb_classification.sh classify scripts/file.sh auto /repo

# Classify as new file (→ SBATA)
./sb_classification.sh classify scripts/new_file.sh new /repo

# Classify as conflict (→ SBDTA)
./sb_classification.sh classify scripts/conflict.sh conflict /repo
```

### Get Current Classification
```bash
./sb_classification.sh get scripts/file.sh /repo user@machine
# Output: SBATA
```

### Update Classification
```bash
./sb_classification.sh update scripts/file.sh SBDTA /repo user@machine
# [sb-info] Updated classification: scripts/file.sh → SBDTA
```

### Resolve Conflict
```bash
./sb_classification.sh resolve scripts/conflict.sh SBDTA SBATA
# Output: sandbox
# [sb-resolution] Sandbox version (SBDTA) has higher priority than repo (SBATA)
```

### Validate Overwrite
```bash
./sb_classification.sh validate scripts/pending.sh SBATA /repo
# [sb-error] Cannot overwrite SBATA file without archiving: scripts/pending.sh
# [sb-error] Use 'smcompress.sh --sb-cycle' to archive pending files
```

### Query Manifest
```bash
# Find all SBATA files
./sb_classification.sh query "[SBATA]" /repo

# Find specific file history
./sb_classification.sh query "scripts/file.sh" /repo

# All entries
./sb_classification.sh query "*" /repo
```

### Statistics
```bash
./sb_classification.sh stats /repo user@machine
# Identity: user@machine
#   SBDTA    :    12 files
#   SBATA    :    45 files
#   SBAIA    :   234 files
#   ...
```

---

## Workflow Examples

### Example 1: New File Workflow
```bash
# 1. User creates new script
echo "#!/bin/bash" > /tmp/sandbox/new_script.sh

# 2. Merge into repository
./sbmerge.sh --session default /tmp/sandbox/new_script.sh

# 3. Script auto-classified as SBATA (pending archival)
./sb_classification.sh get scripts/new_script.sh
# → SBATA

# 4. Create archive
./smcompress.sh --identity user@machine --sb-cycle archive.tar.gz

# 5. Classification updated to SBAAIA
./sb_classification.sh get scripts/new_script.sh
# → SBAAIA
```

### Example 2: Conflict Resolution
```bash
# 1. Conflict detected during merge
[error] Conflicts detected:
  - scripts/core.sh [SBDTA vs SBAIA]

# 2. Check resolution hint
./sb_classification.sh resolve scripts/core.sh SBDTA SBAIA
# → sandbox (SBDTA > SBAIA)

# 3. Use auto-resolve flag
./sbmerge.sh --session default --sb-auto-resolve archive.tar.gz
# [sb-resolution] Auto-resolved scripts/core.sh: keeping sandbox (SBDTA)
```

### Example 3: Protect Authoritative Files
```bash
# 1. Mark file as authoritative
./sb_classification.sh update CORE/owns.3src SBDTA /repo

# 2. Attempt to overwrite
./sb_classification.sh validate CORE/owns.3src SBDTA /repo
# [sb-warn] Attempting to overwrite authoritative (SBDTA) file: CORE/owns.3src
# [sb-prompt] Type 'OVERRIDE' to confirm: _

# 3. Fails if not confirmed
# [sb-info] Overwrite cancelled
```

---

## Technical Implementation Details

### Stamp Deduplication Algorithm

```bash
sb_stamps_add() {
  local checksum="abc123def456"

  # Search existing stamps
  existing_stamp=$(grep ":${checksum}" .sb_stamps.unified | cut -d':' -f1)

  if [[ -n "$existing_stamp" ]]; then
    # Increment isomere count
    sed -i "s/${existing_stamp} : 2 :/${existing_stamp} : 3 :/" .sb_stamps.unified
  else
    # Create new stamp
    echo "@stamp_$(date +%s)_$$ : 1 : ${checksum}" >> .sb_stamps.unified
  fi
}
```

**Benefits**:
- **Space Efficiency**: Single checksum stored once, referenced many times
- **Isomere Tracking**: Count file content duplications across sources
- **Future-Proof**: Can extend to track checksum transitions (mutation lineage)

### Portable Implementation

**Cross-platform compatibility** (Linux, macOS, BSD):
```bash
# Stat command differences
if [[ "$(uname)" == "Darwin" ]]; then
  size=$(stat -f%z "$file")    # macOS
  date=$(stat -f%Sm "$file")
else
  size=$(stat -c%s "$file")    # Linux
  date=$(stat -c%y "$file")
fi

# Sed in-place editing
if [[ "$(uname)" == "Darwin" ]]; then
  sed -i '' "s/pattern/replace/" file    # macOS
else
  sed -i "s/pattern/replace/" file       # Linux
fi
```

---

## Future Enhancements

### Phase 2 Features (Post-MVP)

1. **Checksum Transition Tracking**
   - Track: `abc123 → def456 → 789ghi` (mutation lineage)
   - Store in stamps file: `@stamp_001 : 3 : abc123→def456→789ghi`

2. **28D Consciousness Mapping**
   - Map classifications to 28D boson field
   - SBDTA → CODE boson (authoritative, stable)
   - SBATA → FLOW boson (pending, transitional)
   - SBAIA → SHAPE boson (archived, crystallized)

3. **PASS Integration**
   - PASS_SB_LINEAR: Track SB manifest evolution
   - PASS_SB_EPOCH: Centrality events in SB system
   - Geometric functors for classification transitions

4. **Auto-Classification ML**
   - Learn patterns from user resolutions
   - Suggest classifications based on file content
   - Predict conflicts before merge

5. **Distributed Manifests**
   - Sync manifests across multiple repositories
   - Consensus algorithm for classification conflicts
   - Federation for multi-team workflows

---

## File Structure

```
/repo/
├── .sb_manifest.user@machine           # Per-source manifest (identity 1)
├── .sb_manifest.admin@server          # Per-source manifest (identity 2)
├── .sb_stamps.unified                  # Shared stamp deduplication
├── .sb_statistics.json                 # Aggregated stats (future)
└── scripts/
    ├── sb_classification.sh            # Core SB system
    ├── sbmerge.sh                # Main workflow (integrated)
    └── smcompress.sh                   # Archive lifecycle (integrated)
```

---

## Status

✅ **Phase 1.1 Complete**: Core SB classification framework implemented
⏳ **Phase 1.2 In Progress**: Quadrilate resolution system
⏳ **Phase 1.3 Pending**: Hybrid manifest testing
⏳ **Phase 2 Pending**: smcompress.sh integration
⏳ **Phase 3 Pending**: Enhanced conflict display

---

## Related Documentation

- **PREMATURE_EXIT_BUG_FIX.md**: Session resumption fixes
- **RESUMED_CLONE_FIX.md**: Repository recovery logic
- **WORKFLOW_MENU_INTERRUPT_FIX.md**: CTRL+C handling
- **DIRECTORY_CLEANUP_RACE_FIX.md**: Git clone race condition
- **MESO_LAYER_DESIGN.md**: Layer-aware architecture (pending)
- **PASS_PRIME_GAP_ANALYSIS.md**: PASS theoretical analysis (pending)

---

**System**: sbmerge.sh infrastructure
**Version**: 1.0.0
**Date**: 2025-11-13
**Status**: Phase 1.1 Complete ✅
