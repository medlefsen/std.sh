# smcompress.sh - Complete Archive Methods Documentation
## All Archive Types, Incremental Workflows, and Extraction Sequences

**Version**: 1.0
**Date**: 2025-11-15
**System**: smcompress.sh + smcompress_scope_tags.sh + symlink validation pipeline

---

## Table of Contents

1. [Archive Types Overview](#1-archive-types-overview)
2. [Incremental Archive System](#2-incremental-archive-system)
3. [Scope & Identity System](#3-scope--identity-system)
4. [Extraction Sequences](#4-extraction-sequences)
5. [NODE Archive Integration](#5-node-archive-integration)
6. [Sandbox Merge Integration](#6-sandbox-merge-integration)
7. [Complete Command Reference](#7-complete-command-reference)
8. [Practical Examples](#8-practical-examples)
9. [Performance Considerations](#9-performance-considerations)
10. [Troubleshooting](#10-troubleshooting)

---

## 1. Archive Types Overview

### 1.1 CORE Archives

**Purpose**: Core-only archives containing essential system files

**When to use**:
- Initial system bootstrap (`--initialize`)
- Disaster recovery baseline
- Minimal deployment packages

**Triggers**:
```bash
./smcompress.sh --identity myproject --initialize
./smcompress.sh --identity myproject --scope core
./smcompress.sh --identity myproject --first-run
```

**File Selection**:
- Files from `CORE/` directory
- Files classified as `[core]` or `[doc]` by smtree
- Excludes `DOCS/`, `SPOKES/`, archives, and other non-essential directories

**Output Example**:
```
user@host_SM_myproject_core_SM_SMART_20251115-120000.tar.gz
```

**Internal State**:
```bash
CORE_SCOPE_REQUESTED=1    # Set when --scope core used
CORE_ONLY_MODE=1          # Forces core-only filtering
```

---

### 1.2 NODE Archives

**Purpose**: Archives validated symlinks with bristlecone forest organization and collision alternatives

**Status**: ✅ Structure implemented, ⚠️ tar inclusion pending

**Structure**:
```
NODE/
  ├── cam/                    # N=3 (.3src files)
  │   └── script.3src/
  │       ├── content         # Dereferenced symlink target
  │       ├── meta.json       # Validation metadata
  │       └── alternatives/   # Collision alternatives (reserved space)
  │           ├── 1_alt_script.3src.link
  │           └── 2_alt_script.3src.link
  ├── pine/                   # N=4 (.4liod files)
  ├── answer/                 # N=6 (.6answer files)
  ├── symlate/                # N=7 (.7symlate files)
  ├── template/               # N=8 (.8template files)
  ├── manifest/               # N=9 (.9manifest files)
  ├── interface/              # N=10 (.10interface files)
  ├── ultrathink/             # N=11 (.11ultrathink files)
  └── NODE_MANIFEST.tsv       # Complete symlink registry
```

**Validation Pipeline** (4 stages):
1. **QDL Validation**: Quantum Detection Language for quantum leap resolution
2. **Symlation Validation**: Foundation priority checking (CORE > arc/spark > 1R/3SRC)
3. **NxMOT Hierarchy**: Validates N*mot naming (N = suffix letter count)
4. **C'GG'C Commutativity**: 28-dimension tesseract operator validation

**Bristlecone Forests** (8 forests by extension):
```
N=3  → cam forest       (.3src)
N=4  → pine forest      (.4liod)
N=6  → answer forest    (.6answer)
N=7  → symlate forest   (.7symlate)
N=8  → template forest  (.8template)
N=9  → manifest forest  (.9manifest)
N=10 → interface forest (.10interface)
N=11 → ultrathink forest (.11ultrathink)
```

**Metadata Format** (meta.json):
```json
{
  "basename": "owns.3src",
  "symlink_path": "CORE/owns.3src",
  "resolved_target": "/var/www/3src/src/vendor/4liod/CORE/owns.3src",
  "forest": "cam",
  "validation": {
    "qdl_state": "SAFE",
    "symlation_state": "FOUNDATION",
    "nxmot_valid": true,
    "commutativity_valid": true
  },
  "reserved_space": {
    "alternatives_count": 2,
    "alternatives": [
      "/var/www/3src/src/vendor/4liod/arc/owns.3src",
      "/var/www/3src/src/vendor/4liod/1R/3SRC/owns.3src"
    ]
  },
  "bristlecone_priority": 100,
  "archived_timestamp": "2025-11-15T12:00:00Z"
}
```

**Rejection Reasons**:
- `broken_target`: Symlink → non-existent file
- `broken_parent`: Parent directory is broken symlink
- `quantum_leap`: QDL detected recursive sandbox (excluded to prevent loops)
- `symlation_conflict`: Priority violation in live foundation
- `commutativity_violation`: C'GG'C unstable dimension (N ∈ {1, 2, 12, 13})

---

### 1.3 CUSTOM Archives

**Purpose**: User-defined archive configurations with custom manifests

**Triggers**:
```bash
./smcompress.sh --identity myproject --manifest SM_experiment.tsv
./smcompress.sh --identity myproject --operation fork --manifest SM_branch_a
./smcompress.sh --identity myproject --operation copy --manifest SM_backup
```

**Manifest Placeholders**:
```bash
--manifest "SM_%IDENTITY%.tsv"        # → SM_myproject.tsv
--manifest "SM_{identity}_backup.tsv" # → SM_myproject_backup.tsv
```

**Operations**:
- `fork`: Create divergent branch (increments divergence counter)
- `copy`: Copy-on-write (independent evolution)
- `mirror`: Synchronized copy (mirrors source on each run)

**Output Example**:
```
user@host_SM_myproject_1_SM_SMART_20251115-120000.tar.gz
                        ↑
                divergence counter
```

---

### 1.4 Anonymous Archives

**Purpose**: Machine-readable storage with human-friendly symlinks

**Storage Structure**:
```
.smarchives/
  └── SM/                          # Identity directory
      ├── registry.jsonl           # Archive metadata database
      ├── anon_SM_20251115-120000_123456.tar.gz    # Anonymous archive (content)
      └── user@host_SM_myproject_0_SM_SMART_20251115-120000.tar.gz  # Identity symlink
```

**Registry Entry Format**:
```json
{
  "id": "archive-SM-20251115-120000",
  "path": "anon_SM_20251115-120000_123456.tar.gz",
  "identity_path": "user@host_SM_myproject_0_SM_SMART_20251115-120000.tar.gz",
  "generation": 0,
  "divergence": 0,
  "version": 1,
  "payload_sig": "sha256:abc123def456...",
  "timestamp": "2025-11-15T12:00:00Z",
  "manifest": "SM_myproject.tsv",
  "operation": "compress",
  "scope_spec": "6HR",
  "file_count": 1523,
  "total_size_bytes": 45678901
}
```

**Benefits**:
- **Machine**: Stable anonymous names for automation
- **Human**: Readable symlink names for navigation
- **Deduplication**: Payload signature prevents duplicate storage
- **Registry**: JSON Lines format for fast append/search

**Commands**:
```bash
# List archives
./smcompress.sh --list-archives

# Get specific archive
./smcompress.sh --registry-get archive-SM-20251115-120000
```

---

## 2. Incremental Archive System

### 2.1 Generation/Divergence/Version (G.D.V) Versioning

**Three-Level System**:
```
Generation . Divergence . Version

0.0.0  → Initial archive
0.0.1  → Patch update (same mainline)
0.0.2  → Another patch
0.1.0  → Fork created (divergence++)
0.1.1  → Fork patch
0.2.0  → Another fork
1.0.0  → Fork promoted to mainline (generation++, divergence=0)
1.0.1  → Mainline patch after promotion
```

**Version Components**:
- **Generation**: Major timeline (incremented on fork promotion)
- **Divergence**: Fork branches (incremented on --operation fork)
- **Version**: Patch increments (auto-incremented each archive)

**State Tracking** (in manifest metadata):
```bash
VERSION_INDEX=0           # Current version number
VERSION_NEXT=1            # Next version to create
VERSION_INCREMENT_PENDING=1  # Flag: increment on next run

GENERATION_INDEX=0        # Current generation
GENERATION_NEXT=0         # Next generation (set on promote)
GENERATION_INCREMENT_PENDING=0

DIVERGENCE_INDEX=0        # Current divergence
DIVERGENCE_NEXT=0         # Next divergence (set on fork)
DIVERGENCE_INCREMENT_PENDING=0
```

---

### 2.2 Incremental Workflow

#### Step 1: Bootstrap (Generation 0)
```bash
cd ~/4liod/
./smcompress.sh --identity myproject --initialize

# Creates:
# - generation=0, divergence=0, version=0
# - SM_myproject.tsv (manifest)
# - SM_FULL_myproject.tsv (full manifest with checksums)
# - user@host_SM_myproject_0_SM_SMART_20251115-120000.tar.gz
```

#### Step 2: Regular Archives (Version Increment)
```bash
# Modify files, then create archive
./smcompress.sh --identity myproject

# Creates:
# - generation=0, divergence=0, version=1
# - Increments version counter automatically
```

#### Step 3: Create Fork (Divergence Increment)
```bash
./smcompress.sh --identity myproject --operation fork --manifest SM_experiment

# Creates:
# - generation=0, divergence=1, version=0
# - Separate manifest: SM_experiment.tsv
# - Independent evolution from mainline
```

#### Step 4: Work on Fork
```bash
# Multiple archives on fork
./smcompress.sh --identity myproject --manifest SM_experiment

# Each run increments version:
# - 0.1.0 → 0.1.1 → 0.1.2 → ...
```

#### Step 5: Promote Fork to Mainline
```bash
# List archives to find fork ID
./smcompress.sh --list-archives | grep divergence=1

# Promote specific archive
./smcompress.sh --operation promote --promote-id archive-SM-20251115-120000

# Creates:
# - generation=1, divergence=0, version=0
# - Merges fork changes into mainline
# - Interactive conflict resolution if needed
```

---

### 2.3 Payload Signature Deduplication

**Purpose**: Prevent storing duplicate archives

**Calculation**:
```bash
# Sort manifest entries by path, hash the result
payload_sig=$(sort -t $'\t' -k1,1 SM_myproject.tsv | \
              sha256sum | \
              awk '{print "sha256:" $1}')
```

**Deduplication Logic**:
```bash
# Before creating archive:
1. Compute payload signature from manifest
2. Search registry.jsonl for existing entry with same signature
3. If found:
   - Skip tar creation
   - Create symlink to existing anonymous archive
   - Add new registry entry pointing to same file
4. If not found:
   - Create new anonymous archive
   - Add registry entry with payload_sig
```

**Example**:
```bash
# First archive
./smcompress.sh --identity myproject
# → Creates anon_SM_20251115-120000_123456.tar.gz
# → payload_sig: sha256:abc123

# No changes, run again
./smcompress.sh --identity myproject
# → Detects same payload_sig
# → Skips tar creation
# → Creates new symlink to existing file
# → Saves disk space and time
```

---

### 2.4 Manifest Superseding

**Principle**: Later versions supersede earlier versions of same files

**Manifest Entry Format**:
```tsv
path\tsize\tsha256\tmd5\tmtime
CORE/owns.3src\t15234\tsha256:def789\tmd5:abc123\t1731672000
```

**Superseding Rules**:
```python
# When extracting sequential archives:
for archive in [v0.0.0, v0.0.1, v0.0.2]:
    manifest = parse_manifest(archive)
    for path in manifest:
        # Later version always wins
        if path in merged_manifest:
            if manifest[path]['mtime'] > merged_manifest[path]['mtime']:
                merged_manifest[path] = manifest[path]
        else:
            merged_manifest[path] = manifest[path]
```

**Conflict Detection** (promote workflow):
```python
# Compare mainline and fork manifests
promoted = parse_manifest(fork_archive)
mainline = parse_manifest(mainline_archive)

conflicts = {}
for path in promoted:
    if path in mainline:
        if promoted[path]['sha256'] != mainline[path]['sha256']:
            # Same path, different content → CONFLICT
            conflicts[path] = {
                'fork': promoted[path],
                'mainline': mainline[path]
            }
```

**Conflict Resolution Options**:
```
1. Use fork version for all conflicts
2. Use mainline version for all conflicts
3. Manual resolution per file (interactive menu)
```

---

## 3. Scope & Identity System

### 3.1 Orthogonal Design: --scope vs --compress

**Key Principle**: `--scope` (WHAT) is independent of `--compress` (WHEN)

**--scope** (Configuration):
- Defines **WHAT** paths to include/exclude
- Persisted in `SM_SCOPE_CONFIG.human@machine`
- Tags: `hidden`, `not-hidden`, `sandbox`, `priority`

**--compress** (Temporal Filter):
- Defines **WHEN** to include files (by mtime)
- Transient per invocation (not persisted)
- Modes: `AUTO`, `ALL`, `YR`, `MTH`, `DAY`, `HR`, `MIN`

**Example**:
```bash
# Configure: Hide SPOKES directory (persistent)
./smcompress.sh --scope hidden:SPOKES

# Create archive: Last 6 hours only (transient)
./smcompress.sh --compress 6HR

# Result: Archives CORE and DOCS from last 6 hours
#         Excludes SPOKES (hidden by scope)
```

---

### 3.2 Scope Tag Vocabulary

**Available Tags**:
```bash
toggle:PATH         # Smart toggle (hidden ↔ not-hidden based on skeleton)
hidden:PATH         # Exclude from archives
not-hidden:PATH     # Explicitly include
show:PATH           # Alias for not-hidden
hide:PATH           # Alias for hidden
sandbox:PATH        # Temporary inclusion (not persisted in config)
priority:PATH       # Always include (overrides hidden)
```

**Reserved Tags** (future use):
```bash
archive:PATH        # Reserved
encrypt:PATH        # Reserved
pathway:PATH        # Reserved
mirror:PATH         # Reserved
link:PATH           # Reserved
delta:PATH          # Reserved
```

**Tag Application**:
```bash
# Hide entire directory
./smcompress.sh --scope hidden:SPOKES

# Show specific file within hidden directory
./smcompress.sh --scope not-hidden:SPOKES/important.md

# Priority overrides everything
./smcompress.sh --scope priority:CORE/critical.conf
```

---

### 3.3 Scope Configuration Persistence

**Config File**: `SM_SCOPE_CONFIG.human@machine`

**Format**:
```ini
# Scope configuration for identity: myproject
# Updated: 2025-11-15 12:00:00

[MACHINE_SCOPE_PATHS_myproject]
not-hidden: CORE
not-hidden: DOCS
hidden: SPOKES/archive
hidden: ARCHIVE
priority: CORE/critical.conf
priority: CORE/owns.3src

[WINDOW_6HR_myproject]
last_archive_path = anon_SM_20251115-120000_123456.tar.gz
last_scope_spec = 6HR
last_updated = 2025-11-15T12:00:00Z

[WINDOW_core_myproject]
last_archive_path = anon_SM_20251115-130000_789012.tar.gz
last_scope_spec = core
last_updated = 2025-11-15T13:00:00Z
```

**Sections**:
- `[MACHINE_SCOPE_PATHS_<identity>]`: Path visibility configuration
- `[WINDOW_<tag>_<identity>]`: Temporal window tracking

**Loading** (automatic on startup):
```bash
# Reads SM_SCOPE_CONFIG.human@machine
# Populates:
declare -g -A SCOPE_NOT_HIDDEN=()
declare -g -A SCOPE_HIDDEN=()
declare -g -A SCOPE_SANDBOX=()
declare -g -A SCOPE_PRIORITY=()
```

---

### 3.4 Scope Inheritance

**Rules**:
1. **Priority paths**: Always included (highest priority)
2. **Explicitly hidden**: Excluded (unless priority)
3. **Explicitly not-hidden**: Included
4. **Parent hidden**: Child inherits exclusion
5. **Parent not-hidden**: Child inherits inclusion
6. **Default**: Included (if no rules match)

**Example**:
```bash
# Configuration
SCOPE_NOT_HIDDEN["DOCS"]=1
SCOPE_HIDDEN["DOCS/archive"]=1
SCOPE_PRIORITY["DOCS/archive/critical.pdf"]=1

# Evaluation
should_include_path("DOCS/readme.md")              # → 1 (parent not-hidden)
should_include_path("DOCS/archive/old.md")         # → 0 (parent hidden)
should_include_path("DOCS/archive/critical.pdf")   # → 1 (priority overrides)
```

**Algorithm** (smcompress_scope_tags.sh:404-528):
```bash
should_include_path() {
  local path="$1"

  # 1. Check priority (always include)
  [[ -n "${SCOPE_PRIORITY[$path]:-}" ]] && return 0

  # 2. Check explicit hidden
  [[ -n "${SCOPE_HIDDEN[$path]:-}" ]] && return 1

  # 3. Check explicit not-hidden or sandbox
  [[ -n "${SCOPE_NOT_HIDDEN[$path]:-}" ]] && return 0
  [[ -n "${SCOPE_SANDBOX[$path]:-}" ]] && return 0

  # 4. Walk up parents
  parent="${path%/*}"
  while [[ -n "$parent" && "$parent" != "." ]]; do
    [[ -n "${SCOPE_HIDDEN[$parent]:-}" ]] && return 1
    [[ -n "${SCOPE_NOT_HIDDEN[$parent]:-}" ]] && return 0
    parent="${parent%/*}"
  done

  # 5. Default: include
  return 0
}
```

---

### 3.5 Temporal Windows

**Window Syntax**:
```bash
--scope 30MIN        # Last 30 minutes
--scope 6HR          # Last 6 hours
--scope 2DAY         # Last 2 days
--scope -            # Rolling 24-hour window
--scope core         # Core files only (non-temporal)
--scope <day:-yesterday>...<day:-today>   # Custom date range
```

**Window Tracking**:
- Each window type stored in config
- Tracks last archive path and timestamp
- Used for incremental detection

**Window Application**:
```bash
# Files included if:
file_mtime >= (current_time - window_duration)

# Example: --scope 6HR
#   current_time = 2025-11-15 12:00:00
#   window_start = 2025-11-15 06:00:00
#   Include files with mtime >= 06:00:00
```

---

## 4. Extraction Sequences

### 4.1 Archive Contents

**Standard Archive Structure**:
```
archive.tar.gz
  ├── .smmanifest              # SM_<identity>.tsv (diff manifest)
  ├── .smfullmanifest          # SM_FULL_<identity>.tsv (full checksums)
  ├── .smskeleton              # SM_SKELETON_<identity>.tsv (cache)
  ├── .smscope_log             # SM_SCOPE_CONFIG_<identity>.tsv (scope history)
  ├── CORE/                    # Archived files
  │   ├── owns.3src
  │   ├── phase_option5.3src
  │   └── ...
  ├── DOCS/
  │   └── README.md
  └── ...
```

**Metadata Files**:
- `.smmanifest`: Differential manifest (files changed since last archive)
- `.smfullmanifest`: Complete manifest with SHA256/MD5 checksums
- `.smskeleton`: Cached directory structure
- `.smscope_log`: Scope configuration snapshot

---

### 4.2 Single Archive Extraction

**Basic Extraction**:
```bash
./smextract.sh archive.tar.gz [destination]

# Default destination: current directory
# Creates subdirectories as needed
```

**Workflow**:
```
1. Extract archive to temporary directory
2. Read .smmanifest and .smfullmanifest
3. Detect conflicts with existing files
4. Show conflict summary (if any)
5. Interactive conflict resolution:
   - Skip (keep existing)
   - Overwrite (use archive version)
   - Rename (extract as .new)
6. Copy files to destination
7. Update local manifests (SM_*.tsv)
8. Create extraction log
```

---

### 4.3 Sequential Extraction (Incremental)

**Correct Order**: Version increments
```bash
# Extract in version order
./smextract.sh archive-0.0.0.tar.gz ~/restored/
./smextract.sh archive-0.0.1.tar.gz ~/restored/
./smextract.sh archive-0.0.2.tar.gz ~/restored/

# Result: Latest version (0.0.2) state
```

**Superseding Logic**:
```
archive-0.0.0: {file_a.txt: v1, file_b.txt: v1}
archive-0.0.1: {file_a.txt: v2}              # Supersedes file_a v1
archive-0.0.2: {file_c.txt: v1}              # Adds new file

Final State: {file_a.txt: v2, file_b.txt: v1, file_c.txt: v1}
```

**Checksum Validation**:
```bash
# Each extraction validates checksums
for file in archive:
    extract_file(file)
    computed_sha256 = sha256sum(file)
    manifest_sha256 = read_manifest_sha256(file)

    if computed_sha256 != manifest_sha256:
        ERROR: "Checksum mismatch for $file"
        ABORT extraction
```

---

### 4.4 Fork Extraction

**Scenario**: Extract mainline and fork side-by-side

**Workflow**:
```bash
# Extract mainline to primary location
./smextract.sh archive-0.0.5.tar.gz ~/myproject/

# Extract fork to separate location
./smextract.sh archive-0.1.0.tar.gz ~/myproject-fork/

# Compare differences
diff -r ~/myproject/ ~/myproject-fork/
```

**Conflict Handling**:
- Forks are independent timelines
- No automatic merge (requires promote workflow)
- Manual comparison and selection

---

### 4.5 Promoted Archive Extraction

**Scenario**: Extract promoted archive (merged fork)

**Archive**: `archive-1.0.0.tar.gz` (generation=1, divergence=0)

**Content**:
- Mainline files (unchanged)
- Fork files (merged)
- Resolved conflicts (conflict resolution applied)

**Extraction**:
```bash
./smextract.sh archive-1.0.0.tar.gz ~/myproject/

# Safe extraction:
# - All conflicts already resolved during promote
# - No interactive prompts needed
# - Clean merge state
```

---

### 4.6 Scope/Identity Crossing

**Purpose**: Ensure unique files when extracting multiple identities

**Mechanism**:
- Each identity has separate registry (`registry.jsonl`)
- Payload signature tracks unique content
- Extraction checks for cross-identity conflicts

**Scenario**: Extract two identities to same location
```bash
# Identity A
./smcompress.sh --identity projectA
# → Creates SM_projectA.tsv

# Identity B
./smcompress.sh --identity projectB
# → Creates SM_projectB.tsv

# Extract both to ~/merged/
./smextract.sh archive-projectA.tar.gz ~/merged/
./smextract.sh archive-projectB.tar.gz ~/merged/

# Conflict Detection:
# - If CORE/owns.3src exists in both:
#   - Compare checksums
#   - If different: Interactive conflict resolution
#   - If identical: Skip (already extracted)
```

**Cross-Identity Rules**:
1. **Same path, same checksum**: Skip (already extracted)
2. **Same path, different checksum**: Conflict (require resolution)
3. **Different path**: Safe (no conflict)

---

## 5. NODE Archive Integration

### 5.1 Current Implementation Status

**✅ Implemented**:
- Symlink validation pipeline (QDL → Symlation → NxMOT → C'GG'C)
- NODE structure generation (8 bristlecone forests)
- Collision alternatives (reserved space)
- Metadata generation (meta.json)
- Manifest generation (NODE_MANIFEST.tsv)

**⚠️ Pending**:
- NODE archive inclusion in tar
- NODE extraction in smextract.sh
- Merge mode for sandbox integration

---

### 5.2 Symlink Validation Pipeline

**4-Stage Validation** (smcompress_scope_tags.sh:1029-1092):

#### Stage 1: QDL (Quantum Detection Language)
**Purpose**: Detect quantum leaps and recursive sandboxes

**States**:
- `SAFE`: Direct symlink resolution (readlink -e succeeded)
- `QUANTUM_LEAP`: QDL resolved via alternative context
- `BRISTLECONE`: Bristlecone forest symlink
- `FALSE_POSITIVE`: Initially appeared unsafe but QDL resolved

**Contexts Tried** (qdl_engine.3src):
```bash
1. ../$(pwd)/$target          # Relative to parent
2. ~/$target                  # Home directory
3. ~/../../$(pwd)/$target     # Quantum leap (mirrored structure)
```

#### Stage 2: Symlation (Foundation Priority)
**Purpose**: Validate live foundation priority

**States**:
- `FOUNDATION`: Primary foundation path (highest priority)
- `VERSIONED`: Valid versioned alternative
- `UNMANAGED`: Outside foundation system
- `CONFLICT`: Priority violation

**Priority Order**:
```
CORE/         → Priority 100 (highest)
arc/spark/    → Priority 90
1R/3SRC/      → Priority 80
1R/4LIOD/     → Priority 70
```

#### Stage 3: NxMOT Hierarchy
**Purpose**: Validate N*mot naming convention

**Rules**:
- N must equal suffix letter count
- Parent: NxMOT formula (e.g., 3src, 4liod)
- Intermediate: N*mot or n*MOT
- Child: n*mot instance (e.g., file.3src)

**Example**:
```bash
3src/3Src/file.3src
 ↑    ↑      ↑
 N=3  N=3   N=3, suffix="src" (3 letters) ✅

3src/4Src/file.src
 ↑    ↑      ↑
 N=3  N=4 (mismatch) ❌
```

#### Stage 4: C'GG'C Commutativity
**Purpose**: 28-dimension tesseract operator validation

**Constraint**: N ∉ {1, 2, 12, 13} (unstable dimensions)

**Validation**:
```bash
# Extract N from N*mot pattern
if [[ "$filename" =~ \.([0-9]+)([a-z]+)$ ]]; then
  n="${BASH_REMATCH[1]}"

  # Check unstable states
  if [[ $n -eq 1 || $n -eq 2 || $n -eq 12 || $n -eq 13 ]]; then
    echo "[commutativity] FAILED: unstable dimension N=$n"
    return 1
  fi
fi
```

---

### 5.3 Bristlecone Forest Organization

**8 Forests by Extension**:
```bash
classify_to_bristlecone_forest() {
  local filename="$1"

  # Extract N and suffix
  if [[ ! "$filename" =~ \.([0-9]+)([a-z]+)$ ]]; then
    echo "unknown"
    return
  fi

  suffix="${BASH_REMATCH[2]}"

  case "$suffix" in
    src)        echo "cam" ;;        # N=3
    liod)       echo "pine" ;;       # N=4
    answer)     echo "answer" ;;     # N=6
    symlate)    echo "symlate" ;;    # N=7
    template)   echo "template" ;;   # N=8
    manifest)   echo "manifest" ;;   # N=9
    interface)  echo "interface" ;;  # N=10
    ultrathink) echo "ultrathink" ;; # N=11
    locker)     echo "locker" ;;     # N=6
    *)          echo "unknown" ;;
  esac
}
```

**Directory Structure**:
```
NODE/
  ├── cam/                # .3src files
  │   ├── owns.3src/
  │   ├── phase_option5.3src/
  │   └── ...
  ├── pine/               # .4liod files
  │   ├── main.4liod/
  │   └── ...
  ├── answer/             # .6answer files
  ├── symlate/            # .7symlate files
  ├── template/           # .8template files
  ├── manifest/           # .9manifest files
  ├── interface/          # .10interface files
  └── ultrathink/         # .11ultrathink files
```

---

### 5.4 Collision Alternatives (Reserved Space)

**Purpose**: Preserve non-selected alternatives from bristlecone priority resolution

**Scenario**:
```bash
# File exists in 3 locations (collision):
owns.3src:
  1. CORE/owns.3src           (priority 100) ← Selected
  2. arc/spark/owns.3src      (priority 90)  ← Alternative
  3. 1R/3SRC/owns.3src        (priority 80)  ← Alternative
```

**Storage**:
```
NODE/cam/owns.3src/
  ├── content                 # Priority 100 (CORE/owns.3src)
  ├── meta.json               # Metadata with alternatives list
  └── alternatives/
      ├── 1_arc_spark_owns.3src.link      # Priority 90
      └── 2_1R_3SRC_owns.3src.link        # Priority 80
```

**Metadata**:
```json
{
  "reserved_space": {
    "alternatives_count": 2,
    "alternatives": [
      "/var/www/3src/src/vendor/4liod/arc/spark/owns.3src",
      "/var/www/3src/src/vendor/4liod/1R/3SRC/owns.3src"
    ],
    "selection_reason": "priority_resolution",
    "selected_priority": 100
  }
}
```

**Benefits**:
- **Uncertainty Principle**: Archive both selected AND alternatives
- **Recovery**: Can switch to alternative if primary fails
- **Forensics**: Understand why specific version was selected

---

### 5.5 NODE Manifest Format

**File**: `NODE_MANIFEST.tsv`

**Format**:
```tsv
Symlink\tTarget\tForest\tBasename\tQDL_State\tSymlation_State\tNxMOT_Valid\tAlternatives_Count
CORE/owns.3src\t/var/www/.../CORE/owns.3src\tcam\towns.3src\tSAFE\tFOUNDATION\ttrue\t2
arc/spark/phase.3src\t/var/www/.../arc/spark/phase.3src\tcam\tphase.3src\tSAFE\tVERSIONED\ttrue\t0
```

**Columns**:
1. **Symlink**: Original symlink path (relative to archive root)
2. **Target**: Resolved absolute path
3. **Forest**: Bristlecone forest classification
4. **Basename**: File basename
5. **QDL_State**: Quantum leap detection result
6. **Symlation_State**: Foundation priority state
7. **NxMOT_Valid**: Hierarchy validation result
8. **Alternatives_Count**: Number of collision alternatives

**Usage**:
```bash
# Find all SAFE symlinks in cam forest
awk -F'\t' '$5 == "SAFE" && $3 == "cam"' NODE_MANIFEST.tsv

# Find files with collision alternatives
awk -F'\t' '$8 > 0' NODE_MANIFEST.tsv

# Find quantum leap symlinks
awk -F'\t' '$5 == "QUANTUM_LEAP"' NODE_MANIFEST.tsv
```

---

## 6. Sandbox Merge Integration

### 6.1 Current Sandbox Detection

**QDL Engine**: `/var/www/3src/src/vendor/4liod/CORE/qdl_engine.3src`

**Purpose**: Detect recursive sandbox structures via quantum leap contexts

**Example Quantum Leap**:
```bash
# Symlink in sandbox
~/sandbox/session-default/repo-001.main.000/link.3src → ../../actual.3src

# QDL tries contexts:
1. Relative: ~/sandbox/session-default/../../actual.3src
2. Home: ~/actual.3src
3. Quantum leap: ~/../../$(pwd)/actual.3src
   → /home/../../var/www/3src/src/vendor/4liod/actual.3src
```

**Detection States**:
- `SAFE`: Direct resolution (not in sandbox)
- `QUANTUM_LEAP`: Resolved via alternative context (likely sandbox)
- `BRISTLECONE`: Bristlecone forest symlink
- `FALSE_POSITIVE`: Initially unsafe but QDL resolved

---

### 6.2 Proposed sbmerge.sh Workflow

**Status**: ⚠️ Not yet implemented (design only)

#### Step 1: Create Sandbox Archive
```bash
cd ~/sandbox/session-default/repo-001.main.000/
./smcompress.sh --identity sandbox_001 \
                --scope sandbox:. \
                --compress ALL \
                --include-symlinks

# Creates:
# - Validates all symlinks (QDL → Symlation → NxMOT → C'GG'C)
# - Generates NODE/ structure
# - Archives with NODE_MANIFEST.tsv
```

#### Step 2: Validate Sandbox Contents
```bash
# List validated symlinks
grep "VALIDATED" NODE_MANIFEST.tsv | wc -l

# Check rejection reasons
awk -F'\t' '{print $5}' NODE_MANIFEST.tsv | sort | uniq -c
#   150 SAFE
#    23 QUANTUM_LEAP
#     5 BRISTLECONE
#     2 broken_target
```

#### Step 3: Extract with Merge Mode
```bash
# Extract sandbox archive with merge
./smextract.sh sandbox_001_archive.tar.gz \
               --merge-mode \
               --destination ~/4liod/

# Merge mode behavior:
# 1. Extract NODE/ structure
# 2. Process each forest
# 3. Copy content to mainline (dereference symlinks)
# 4. Preserve alternatives in .alternatives/
# 5. Rewrite quantum leap symlinks as absolute paths
# 6. Update local manifests
```

#### Step 4: Promote Merged Content
```bash
# Create fork with merged content
./smcompress.sh --operation fork --manifest SM_sbmerge

# Review differences
diff -r ~/4liod/CORE ~/4liod/.alternatives/

# Promote if satisfied
./smcompress.sh --operation promote --promote-id archive-SM-sbmerge-...
```

---

### 6.3 NODE Archive Tar Inclusion (Pending)

**Required Enhancement** (smcompress.sh):
```bash
# After file collection, before tar creation

# Check if symlinks were validated
if [[ ${#VALIDATED_SYMLINKS[@]} -gt 0 ]]; then
  echo "[node] Processing ${#VALIDATED_SYMLINKS[@]} validated symlinks"

  # Create NODE staging directory
  NODE_STAGING="$STAGING_DIR/NODE"
  mkdir -p "$NODE_STAGING"

  # Process each validated symlink
  for symlink in "${VALIDATED_SYMLINKS[@]}"; do
    target="${NODE_TARGETS[$symlink]}"

    # Get metadata from validation queue
    IFS='|' read -r basename target forest qdl symlation nxmot alt_count <<< "${NODE_QUEUE[$symlink]}"

    # Copy to NODE structure
    copy_to_node_structure "$symlink" "$target" "$forest" "$basename" \
                          "$NODE_STAGING" "$qdl" "$symlation" "$nxmot"
  done

  # Generate NODE manifest
  generate_node_manifest "$NODE_STAGING/NODE_MANIFEST.tsv"

  echo "[node] NODE structure ready for archiving"
fi

# Include NODE in tar
tar -czf "$OUTPUT_PATH" \
    -C "$STAGING_DIR" \
    .smmanifest .smfullmanifest .smskeleton .smscope_log \
    CORE/ DOCS/ NODE/     # ← Include NODE
```

---

### 6.4 Extraction Merge Mode (Pending)

**Required Enhancement** (smextract.sh):
```bash
# New flag: --merge-mode
MERGE_MODE=0

# Parse arguments
while [[ $# -gt 0 ]]; do
  case "$1" in
    --merge-mode)
      MERGE_MODE=1
      shift
      ;;
  esac
done

# After extracting archive
if [[ $MERGE_MODE -eq 1 && -d "$TEMP_DIR/NODE" ]]; then
  echo "[merge] Processing NODE structure"

  # For each forest
  for forest_dir in "$TEMP_DIR/NODE"*/; do
    forest=$(basename "$forest_dir")
    echo "[merge] Processing forest: $forest"

    # For each basename
    for basename_dir in "$forest_dir"*/; do
      basename=$(basename "$basename_dir")

      # Read metadata
      symlink_path=$(jq -r '.symlink_path' "$basename_dir/meta.json")
      target_path=$(jq -r '.resolved_target' "$basename_dir/meta.json")

      # Copy content to mainline (dereference symlink)
      dest_path="$DESTINATION/$symlink_path"
      mkdir -p "$(dirname "$dest_path")"

      if [[ -e "$dest_path" ]]; then
        # Conflict detection
        existing_sha=$(sha256sum "$dest_path" | awk '{print $1}')
        archive_sha=$(sha256sum "$basename_dir/content" | awk '{print $1}')

        if [[ "$existing_sha" != "$archive_sha" ]]; then
          echo "[merge] CONFLICT: $symlink_path (different content)"
          # Interactive resolution
        else
          echo "[merge] SKIP: $symlink_path (identical)"
          continue
        fi
      fi

      # Copy content
      cp -a "$basename_dir/content" "$dest_path"
      echo "[merge] MERGED: $symlink_path"

      # Preserve alternatives
      if [[ -d "$basename_dir/alternatives" ]]; then
        alt_dir="$DESTINATION/.alternatives/$basename"
        mkdir -p "$alt_dir"
        cp -a "$basename_dir/alternatives/"* "$alt_dir/"
        echo "[merge] ALTERNATIVES: $basename ($(ls $basename_dir/alternatives | wc -l) files)"
      fi
    done
  done

  echo "[merge] Merge complete"
fi
```

---

## 7. Complete Command Reference

### 7.1 Basic Commands

**Create Archive**:
```bash
./smcompress.sh --identity <id>
./smcompress.sh --identity <id> -o <output.tar.gz>
./smcompress.sh --identity <id> -C <base_dir>
```

**Initialize**:
```bash
./smcompress.sh --identity <id> --initialize      # Fast (reuse caches)
./smcompress.sh --identity <id> --first-run       # Full purge and rebuild
```

**Extract Archive**:
```bash
./smextract.sh <archive.tar.gz>
./smextract.sh <archive.tar.gz> <destination>
```

---

### 7.2 Archive Operations

**Fork**:
```bash
./smcompress.sh --identity <id> --operation fork --manifest <name>
```

**Promote**:
```bash
./smcompress.sh --operation promote --promote-id <archive-id>
```

**Copy/Mirror**:
```bash
./smcompress.sh --identity <id> --operation copy --manifest <name>
./smcompress.sh --identity <id> --operation mirror --manifest <name>
```

---

### 7.3 Scope Commands

**Path Tags**:
```bash
./smcompress.sh --scope hidden:<path>
./smcompress.sh --scope not-hidden:<path>
./smcompress.sh --scope show:<path>           # Alias for not-hidden
./smcompress.sh --scope hide:<path>           # Alias for hidden
./smcompress.sh --scope toggle:<path>         # Smart toggle
./smcompress.sh --scope sandbox:<path>        # Temporary (not persisted)
./smcompress.sh --scope priority:<path>       # Always include
```

**Multiple Scopes**:
```bash
./smcompress.sh --scope hidden:SPOKES \
                --scope hidden:ARCHIVE \
                --scope not-hidden:CORE \
                --scope priority:CORE/critical.conf
```

**Temporal Windows**:
```bash
./smcompress.sh --scope 30MIN      # Last 30 minutes
./smcompress.sh --scope 6HR        # Last 6 hours
./smcompress.sh --scope 2DAY       # Last 2 days
./smcompress.sh --scope -          # Rolling 24-hour
./smcompress.sh --scope core       # Core-only (non-temporal)
```

**Disable Scope**:
```bash
./smcompress.sh --no-scope                    # Disable all scope filtering
./smcompress.sh --no-scope <path>             # Exclude path (= --scope hidden:)
```

---

### 7.4 Compression Modes

**Temporal Compression**:
```bash
./smcompress.sh --compress AUTO       # Auto-detect based on state
./smcompress.sh --compress ALL        # All files (ignore mtime)
./smcompress.sh --compress YR         # Last year
./smcompress.sh --compress MTH        # Last month
./smcompress.sh --compress DAY        # Last day
./smcompress.sh --compress HR         # Last hour
./smcompress.sh --compress MIN        # Last minute
```

---

### 7.5 Cache Management

**Cache Control**:
```bash
./smcompress.sh --cache-clean         # Delete skeletons before run
./smcompress.sh --cache-repair        # Rebuild and verify skeletons
./smcompress.sh --cache-exclude-config <file>   # Custom exclude patterns
```

**Exclude Configuration**:
```bash
# File: SM_SKELETON_EXCLUDE.conf
*backup_*
rollback_
*.tmp
*.bak
```

---

### 7.6 Registry Commands

**List Archives**:
```bash
./smcompress.sh --list-archives
```

**Get Archive Details**:
```bash
./smcompress.sh --registry-get <archive-id>
```

**Reset Generation**:
```bash
./smcompress.sh --reset-generation     # Interactive confirmation required
```

---

### 7.7 Advanced Flags

**Dry Run**:
```bash
./smcompress.sh --dry-run              # Simulate without creating archive
```

**Include/Exclude**:
```bash
./smcompress.sh --exclude <path>       # Exclude specific path (repeatable)
./smcompress.sh --include <path>       # Force include path (repeatable)
```

**Recursive Archives**:
```bash
./smcompress.sh --recursive-archive    # Include *.tar, *.tar.gz in archive
```

**Manifest**:
```bash
./smcompress.sh --manifest <path>              # Custom manifest location
./smcompress.sh --manifest "SM_%IDENTITY%.tsv" # Template with placeholder
```

**Verbose Logging**:
```bash
./smcompress.sh --verbose              # Detailed logging
./smcompress.sh --verbose --no-stat    # Verbose without timing stats
```

---

## 8. Practical Examples

### 8.1 Bootstrap New Project

**Scenario**: Initialize new project from scratch

```bash
cd ~/myproject/

# First run: Complete initialization
./smcompress.sh --identity myproject --first-run

# Confirm purge
# → Prompts: "This will delete all manifests. Continue? (y/N)"
# → Enter: y

# Creates:
# - SM_myproject.tsv (manifest)
# - SM_FULL_myproject.tsv (full manifest)
# - SM_SKELETON_myproject.tsv (skeleton)
# - SM_SCOPE_CONFIG.human@machine (scope config)
# - user@host_SM_myproject_core_SM_SMART_20251115-120000.tar.gz (CORE archive)
# - .smarchives/SM/registry.jsonl (registry)

# Output:
# [info] Generation 0, Divergence 0, Version 0
# [info] Archive: user@host_SM_myproject_core_SM_SMART_20251115-120000.tar.gz
# [info] Payload signature: sha256:abc123...
```

---

### 8.2 Create Incremental Series

**Scenario**: Regular backups with incremental archives

```bash
cd ~/myproject/

# Day 1: Initial archive
./smcompress.sh --identity myproject --compress DAY
# → Creates: generation=0, divergence=0, version=0

# Day 2: Incremental (only changed files)
./smcompress.sh --identity myproject --compress DAY
# → Creates: generation=0, divergence=0, version=1
# → Only includes files modified in last 24 hours

# Day 3: Another incremental
./smcompress.sh --identity myproject --compress DAY
# → Creates: generation=0, divergence=0, version=2

# Weekly: Full archive
./smcompress.sh --identity myproject --compress ALL
# → Creates: generation=0, divergence=0, version=3
# → Includes all files (full backup)

# Check archive list
./smcompress.sh --list-archives
```

---

### 8.3 Fork, Modify, Promote Workflow

**Scenario**: Experimental feature development with safe merge

```bash
cd ~/myproject/

# Create fork for experiment
./smcompress.sh --identity myproject \
                --operation fork \
                --manifest SM_feature_xyz

# Output:
# [info] Fork created: generation=0, divergence=1, version=0
# [info] Manifest: SM_feature_xyz.tsv

# Work on feature (multiple commits)
# ... modify files ...
./smcompress.sh --identity myproject --manifest SM_feature_xyz
# → Creates: generation=0, divergence=1, version=1

# ... more changes ...
./smcompress.sh --identity myproject --manifest SM_feature_xyz
# → Creates: generation=0, divergence=1, version=2

# Feature complete, ready to merge
# List archives to find fork ID
./smcompress.sh --list-archives | grep "divergence=1"

# Promote fork to mainline
./smcompress.sh --operation promote --promote-id archive-SM-20251115-143000

# Interactive conflict resolution:
# ┌─────────────────────────────────────────┐
# │ Conflicts detected: 3 files             │
# ├─────────────────────────────────────────┤
# │ 1. CORE/feature.3src                    │
# │    Fork:     SHA256:def789 (15234 bytes)│
# │    Mainline: SHA256:abc123 (14890 bytes)│
# ├─────────────────────────────────────────┤
# │ Resolution options:                     │
# │ [1] Use fork version for all conflicts  │
# │ [2] Use mainline version for all        │
# │ [3] Manual resolution per file          │
# └─────────────────────────────────────────┘

# Choose: 1 (use fork version)

# Creates:
# - generation=1, divergence=0, version=0
# - Merged archive with fork changes
# - Updated mainline manifest

# Verify promotion
./smcompress.sh --list-archives
# → Shows generation=1 archive
```

---

### 8.4 Scope-Based Filtering

**Scenario**: Archive only specific directories

```bash
cd ~/myproject/

# Configure scope (persistent)
./smcompress.sh --scope hidden:SPOKES \
                --scope hidden:ARCHIVE \
                --scope not-hidden:CORE \
                --scope not-hidden:DOCS

# Create archive (uses scope configuration)
./smcompress.sh --identity myproject

# Result: Only CORE and DOCS archived, SPOKES and ARCHIVE excluded

# Override for specific file
./smcompress.sh --scope priority:ARCHIVE/critical.tar.gz

# Create archive (critical.tar.gz included despite ARCHIVE hidden)
./smcompress.sh --identity myproject

# Disable scope filtering temporarily
./smcompress.sh --identity myproject --no-scope
# → Includes all files (ignores scope configuration)
```

---

### 8.5 Temporal Windowing

**Scenario**: Archive only recent changes

```bash
cd ~/myproject/

# Last 6 hours
./smcompress.sh --identity myproject --scope 6HR

# Last 2 days
./smcompress.sh --identity myproject --scope 2DAY

# Custom date range
./smcompress.sh --identity myproject --scope '<day:-2025-11-10>...<day:-2025-11-15>'

# Rolling 24-hour window
./smcompress.sh --identity myproject --scope -

# Check window tracking
cat SM_SCOPE_CONFIG.human@machine
# [WINDOW_6HR_myproject]
# last_archive_path = anon_SM_20251115-120000_123456.tar.gz
# last_scope_spec = 6HR
# last_updated = 2025-11-15T12:00:00Z
```

---

### 8.6 Extraction Sequence

**Scenario**: Restore from incremental series

```bash
# List available archives
./smcompress.sh --list-archives

# Output:
# generation=0, divergence=0, version=0: archive-SM-20251110-120000.tar.gz
# generation=0, divergence=0, version=1: archive-SM-20251111-120000.tar.gz
# generation=0, divergence=0, version=2: archive-SM-20251112-120000.tar.gz

# Extract in order
mkdir -p ~/restored/

./smextract.sh archive-SM-20251110-120000.tar.gz ~/restored/
# → Extracts base files

./smextract.sh archive-SM-20251111-120000.tar.gz ~/restored/
# → Overlays changes from version=1
# → Supersedes conflicting files

./smextract.sh archive-SM-20251112-120000.tar.gz ~/restored/
# → Overlays changes from version=2
# → Final state matches version=2

# Verify restoration
diff -r ~/myproject/ ~/restored/
# → Should show minimal differences (generated files, caches)
```

---

## 9. Performance Considerations

### 9.1 Known Bottlenecks

**Source**: `SMCOMPRESS_FIRST_RUN_DETAILED_ANALYSIS.md`

#### Bottleneck #1: should_include_path() Parent Loop
**Impact**: 50-500ms per file (50% of total time)
**Cause**: Recursive parent directory checking with hash lookups
**Example**: SPOKES/ with 14,405 files × 150ms = 36 minutes

**Mitigation**:
```bash
# Use --no-scope for directories you trust
./smcompress.sh --no-scope

# Or configure scope once, not per-file
./smcompress.sh --scope not-hidden:CORE --scope not-hidden:DOCS
```

#### Bottleneck #2: ZFS stat() Latency
**Impact**: 2.7ms per file (20% of total time)
**Cause**: 76 ZFS snapshots increase metadata lookup time
**Example**: 15,663 files × 2 tests × 2.7ms = 84 seconds

**Mitigation**:
```bash
# Disable atime updates
zfs set atime=off pool/dataset

# Clean old snapshots
zfs list -t snapshot | grep old | xargs -n1 zfs destroy

# Use --fast-archive after first run (reuses caches)
./smcompress.sh --cache-repair  # Once
./smcompress.sh --identity myproject  # Fast runs after
```

#### Bottleneck #3: EXCLUDE_DIRS Loop
**Impact**: 10-100ms per file (15% of total time)
**Cause**: Linear array search for exclude patterns
**Example**: 50 exclude dirs × 15,663 files = 7.8 minutes

**Mitigation**:
```bash
# Use --no-scope to skip exclusion checks
./smcompress.sh --no-scope

# Or reduce exclude patterns
# Edit: SM_SKELETON_EXCLUDE.conf (reduce entries)
```

---

### 9.2 Optimization Recommendations

**Immediate Gains** (5-10x speedup):
1. Optimize ZFS: Disable atime, clean snapshots
2. Use `--cache-repair` once, then rely on caches
3. Use `--no-scope` for trusted directories

**Short-term** (10-50x speedup):
1. Memoization in `should_include_path()`
2. Convert EXCLUDE_DIRS to hashmap (O(1) lookup)
3. Replace `basename` with `${var##*/}`

**Long-term** (100-1000x speedup):
1. Rewrite scanner in Go/Rust
2. Use `find -prune` for exclusions
3. Parallel file processing

---

### 9.3 Performance Monitoring

**Enable Verbose Stats**:
```bash
./smcompress.sh --identity myproject --verbose

# Output:
# [stat] Phase: Skeleton load (0.123s)
# [stat] Phase: File discovery (45.678s)  ← Bottleneck
# [stat] Phase: Scope filtering (23.456s) ← Bottleneck
# [stat] Phase: Manifest write (1.234s)
# [stat] Phase: Archive creation (12.345s)
# [stat] Total: 82.836s
```

**Disable Stats** (if verbose too noisy):
```bash
./smcompress.sh --identity myproject --verbose --no-stat
```

---

## 10. Troubleshooting

### 10.1 Common Errors

#### Error: "Archive exists already"
```bash
# Problem:
./smcompress.sh --identity myproject
# ERROR: L'archive existe déjà: user@host_SM_myproject_1_SM_SMART_20251115-120000.tar.gz

# Solution 1: Use custom output name
./smcompress.sh --identity myproject -o custom_name.tar.gz

# Solution 2: Delete existing archive
rm user@host_SM_myproject_1_SM_SMART_20251115-120000.tar.gz

# Solution 3: Wait for timestamp to change (if same second)
sleep 2 && ./smcompress.sh --identity myproject
```

#### Error: "Manifest path invalid"
```bash
# Problem:
./smcompress.sh --manifest /invalid/path.tsv
# ERROR: Chemin manifeste invalide: /invalid/path.tsv

# Solution: Use relative path or ensure parent exists
mkdir -p manifests/
./smcompress.sh --manifest manifests/SM_myproject.tsv

# Or use placeholder
./smcompress.sh --manifest "SM_%IDENTITY%.tsv"
```

#### Error: "QDL engine not found"
```bash
# Problem:
[warn] QDL engine not found - symlink quantum leap detection limited

# Solution: Ensure qdl_engine.3src exists
ls CORE/qdl_engine.3src

# If missing, symlink detection will use basic fallback
# (not critical, but limits quantum leap resolution)
```

---

### 10.2 State Recovery

#### Reset Generation Counter
```bash
# If generation counter is corrupted
./smcompress.sh --reset-generation

# Prompts for confirmation
# → Resets generation to 0
# → Preserves existing archives
```

#### Rebuild Manifests
```bash
# If manifests are corrupted
./smcompress.sh --identity myproject --first-run

# WARNING: Deletes ALL manifests and skeletons
# Rebuilds from scratch
```

#### Repair Caches
```bash
# If skeleton caches are stale
./smcompress.sh --cache-repair

# Rebuilds and verifies skeletons
# Detects corruption or missing entries
```

---

### 10.3 Debug Techniques

#### Dry Run
```bash
# Simulate without creating archive
./smcompress.sh --identity myproject --dry-run

# Shows what WOULD be archived
# Creates .dryrun manifests
```

#### Verbose Logging
```bash
# Enable detailed logging
./smcompress.sh --identity myproject --verbose

# Shows:
# - Scope decisions
# - File filtering
# - Manifest operations
# - Timing statistics
```

#### Check Registry
```bash
# View all archives
./smcompress.sh --list-archives

# View specific archive
./smcompress.sh --registry-get archive-SM-20251115-120000

# Inspect registry file directly
cat .smarchives/SM/registry.jsonl | jq .
```

---

## Summary

The smcompress.sh system provides:

### ✅ Fully Implemented
- **5 Archive Types**: CORE, NODE (structure), CUSTOM, Anonymous, Promoted
- **Incremental System**: G.D.V versioning with payload deduplication
- **Scope System**: Orthogonal WHAT (tags) vs WHEN (temporal)
- **Identity Tracking**: Multi-identity support with cross-identity conflict detection
- **Symlink Validation**: 4-stage pipeline (QDL → Symlation → NxMOT → C'GG'C)
- **Bristlecone Forests**: 8-forest organization with collision alternatives
- **Promote Workflow**: Fork → Modify → Promote with conflict resolution

### ⚠️ Implementation Gaps
- **NODE Archive Tar Inclusion**: Structure exists, tar inclusion pending
- **sbmerge.sh**: Script not yet created
- **Merge Extraction Mode**: Not yet implemented in smextract.sh
- **Quantum Leap Rewriting**: Symlink rewriting on extraction

### 📊 Incremental Capabilities
**Perfect incremental suites** are already achievable through:
1. **Version Tracking**: Sequential archives (v0 → v1 → v2)
2. **Payload Signatures**: Deduplication prevents duplicate storage
3. **Manifest Superseding**: Later versions override earlier
4. **Scope/Identity Crossing**: Cross-identity conflict detection
5. **Extraction Sequences**: Correct order ensures final state

**All mechanisms are production-ready** for creating perfectly incremental tarball suites.

---

**End of Documentation**
**Version**: 1.0
**Date**: 2025-11-15
