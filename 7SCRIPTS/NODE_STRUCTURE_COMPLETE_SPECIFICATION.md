# NODE Structure - Complete Architectural Specification
## Symlink Archive System with Bristlecone Forest Organization

**Version**: 1.0
**Date**: 2025-11-15
**System**: smcompress.sh NODE Archive Integration
**Status**: ✅ Structure Implemented, ⚠️ Archive Integration Pending

---

## Table of Contents

1. [Architectural Vision](#1-architectural-vision)
2. [Complete Directory Structure](#2-complete-directory-structure)
3. [File Format Specifications](#3-file-format-specifications)
4. [Bristlecone Forest System](#4-bristlecone-forest-system)
5. [Validation Pipeline](#5-validation-pipeline)
6. [Reserved Space (Collision Alternatives)](#6-reserved-space-collision-alternatives)
7. [Integration with Archive System](#7-integration-with-archive-system)
8. [Theoretical Foundations](#8-theoretical-foundations)
9. [Use Cases and Workflows](#9-use-cases-and-workflows)
10. [Implementation Details](#10-implementation-details)

---

## 1. Architectural Vision

### 1.1 Purpose

The **NODE structure** is an archive system for **validated symlinks** that:

1. **Preserves Symlink Semantics**: Archives dereferenced content while maintaining symlink metadata
2. **Prevents Circular References**: Validates symlinks to exclude quantum leaps and recursive sandboxes
3. **Organizes by Bristlecone Forests**: Classifies files by NxMOT extension into 8 semantic forests
4. **Preserves Collision Alternatives**: Maintains "reserved space" for non-selected duplicates
5. **Enables Sandbox Merging**: Provides structure for merging sandbox archives into mainline
6. **Tracks Validation State**: Records complete validation metadata (QDL, Symlation, NxMOT, C'GG'C)

### 1.2 Design Principles

**Principle 1: Uncertainty Resolution**
> "Archive both the selected target AND its alternatives"

When multiple copies of a file exist (collision), NODE archives:
- **Primary**: Selected target based on priority (CORE > arc/spark > 1R/3SRC)
- **Alternatives**: Non-selected copies preserved in reserved space

**Principle 2: Semantic Organization**
> "Files organized by their inherent properties (NxMOT), not arbitrary paths"

Bristlecone forests classify by extension:
- `.3src` → cam forest (communication/scripts)
- `.4liod` → pine forest (logic/Haskell)
- `.6answer` → answer forest (solutions/responses)
- Etc. (8 forests total)

**Principle 3: Validation Transparency**
> "Every decision recorded, every rejection explained"

Each archived symlink includes:
- QDL state (quantum leap detection)
- Symlation state (foundation priority)
- NxMOT validity (naming hierarchy)
- C'GG'C validity (operator commutativity)

**Principle 4: Loop Prevention**
> "Never archive recursive references"

Validation pipeline rejects:
- Self-referential symlinks (A → A)
- Circular chains (A → B → A)
- Quantum leaps (~/../../$(pwd) recursive sandboxes)

### 1.3 Integration with Archive Workflow

```
┌─────────────────────────────────────────────────────────────────┐
│ READY Phase (smcompress.sh)                                     │
├─────────────────────────────────────────────────────────────────┤
│ 1. File Discovery                                               │
│    - Scan directories                                           │
│    - Apply scope rules (hidden/not-hidden/priority)             │
│    - Detect symlinks                                            │
│      ↓                                                           │
│ 2. Symlink Validation Pipeline                                  │
│    - QDL: Quantum leap detection                                │
│    - Symlation: Foundation priority                             │
│    - NxMOT: Naming hierarchy                                    │
│    - C'GG'C: Operator commutativity                             │
│      ↓                                                           │
│ 3. NODE Structure Generation                                    │
│    - Classify to bristlecone forest                             │
│    - Query bristlecone for collision alternatives               │
│    - Copy dereferenced content                                  │
│    - Generate meta.json                                         │
│    - Copy alternatives to reserved space                        │
│      ↓                                                           │
│ 4. NODE Manifest Creation                                       │
│    - Generate NODE_MANIFEST.tsv                                 │
│    - Complete symlink registry                                  │
│      ↓                                                           │
│ 5. ⚠️ Archive Creation (Pending Implementation)                │
│    - Include NODE/ in tar                                       │
│    - Archive with FILES/, CORE/, DOCS/, etc.                    │
└─────────────────────────────────────────────────────────────────┘
         ↓
┌─────────────────────────────────────────────────────────────────┐
│ SET Phase (smextract.sh --merge-mode)                           │
├─────────────────────────────────────────────────────────────────┤
│ 1. Extract Archive                                              │
│    - Extract to temporary directory                             │
│    - Detect NODE/ structure                                     │
│      ↓                                                           │
│ 2. Process NODE Structure                                       │
│    - For each bristlecone forest:                               │
│      - Read meta.json                                           │
│      - Compare with existing files (SHA256)                     │
│      - Detect conflicts                                         │
│      - Interactive resolution (skip/overwrite/rename)           │
│      - Copy dereferenced content to mainline                    │
│      - Preserve alternatives in .alternatives/                  │
│      ↓                                                           │
│ 3. Quantum Leap Rewriting                                       │
│    - Rewrite quantum leap symlinks as absolute paths            │
│    - Ensure resolution in extraction context                    │
└─────────────────────────────────────────────────────────────────┘
         ↓
┌─────────────────────────────────────────────────────────────────┐
│ GO Phase (sbmerge.sh)                                     │
├─────────────────────────────────────────────────────────────────┤
│ 1. Validate Merge                                               │
│    - Check all conflicts resolved                               │
│    - Verify alternatives preserved                              │
│      ↓                                                           │
│ 2. Execute Merge                                                │
│    - Update bristlecone tracking databases                      │
│    - Update live foundation symlinks                            │
│    - Generate merge report                                      │
└─────────────────────────────────────────────────────────────────┘
```

---

## 2. Complete Directory Structure

### 2.1 Top-Level Structure

```
NODE/
  ├── cam/                    # .3src files (N=3)
  ├── pine/                   # .4liod files (N=4)
  ├── answer/                 # .6answer files (N=6)
  ├── symlate/                # .7symlate files (N=7)
  ├── template/               # .8template files (N=8)
  ├── manifest/               # .9manifest files (N=9)
  ├── interface/              # .10interface files (N=10)
  ├── ultrathink/             # .11ultrathink files (N=11)
  ├── unknown/                # Files not matching NxMOT pattern
  └── NODE_MANIFEST.tsv       # Complete symlink registry
```

### 2.2 Per-File Structure

Each validated symlink creates a directory under its forest:

```
NODE/{forest}/{basename}/
  ├── content                 # Dereferenced symlink target (the actual file)
  ├── meta.json               # Complete validation metadata
  └── alternatives/           # Collision alternatives (reserved space)
      ├── 1_arc_spark_{basename}.link
      ├── 2_1R_3SRC_{basename}.link
      └── ...
```

**Example: owns.3src (with collisions)**
```
NODE/cam/owns.3src/
  ├── content                 # Dereferenced CORE/owns.3src
  ├── meta.json               # Validation metadata
  └── alternatives/
      ├── 1_arc_spark_owns.3src.link      # Priority 90
      └── 2_1R_3SRC_owns.3src.link        # Priority 80
```

### 2.3 Complete Example

```
NODE/
  ├── cam/                    # cam forest (N=3, .3src files)
  │   ├── owns.3src/
  │   │   ├── content         # 15,234 bytes (CORE/owns.3src)
  │   │   ├── meta.json       # 1,024 bytes
  │   │   └── alternatives/
  │   │       ├── 1_arc_spark_owns.3src.link      # 15,100 bytes
  │   │       └── 2_1R_3SRC_owns.3src.link        # 14,987 bytes
  │   ├── phase_option5.3src/
  │   │   ├── content         # 23,456 bytes
  │   │   ├── meta.json       # 892 bytes
  │   │   └── alternatives/   # (empty - no collisions)
  │   └── track.3src/
  │       ├── content
  │       ├── meta.json
  │       └── alternatives/
  │           └── 1_arc_spark_track.3src.link
  │
  ├── pine/                   # pine forest (N=4, .4liod files)
  │   ├── Main.4liod/
  │   │   ├── content         # 45,678 bytes
  │   │   ├── meta.json       # 1,123 bytes
  │   │   └── alternatives/   # (empty)
  │   └── Types.4liod/
  │       ├── content
  │       ├── meta.json
  │       └── alternatives/
  │
  ├── answer/                 # answer forest (N=6, .6answer files)
  │   └── query.6answer/
  │       ├── content
  │       ├── meta.json
  │       └── alternatives/
  │
  ├── symlate/                # symlate forest (N=7, .7symlate files)
  ├── template/               # template forest (N=8, .8template files)
  ├── manifest/               # manifest forest (N=9, .9manifest files)
  ├── interface/              # interface forest (N=10, .10interface files)
  ├── ultrathink/             # ultrathink forest (N=11, .11ultrathink files)
  │
  └── NODE_MANIFEST.tsv       # 15 KB (TSV registry)
```

**Statistics for this example**:
- Total forests: 8 + 1 (unknown)
- Total files: 6 unique basenames
- Total collisions: 3 files with alternatives
- Total alternatives: 4 preserved
- Total disk usage: ~180 KB (content) + ~45 KB (alternatives) + ~6 KB (metadata)

---

## 3. File Format Specifications

### 3.1 meta.json Format

**Purpose**: Complete validation metadata for each archived symlink

**Schema**:
```json
{
  "basename": string,               // File basename (e.g., "owns.3src")
  "symlink_path": string,           // Original symlink path (relative to archive root)
  "resolved_target": string,        // Absolute path to resolved target
  "forest": string,                 // Bristlecone forest classification
  "validation": {
    "qdl_state": string,            // QDL validation result
    "symlation_state": string,      // Symlation validation result
    "nxmot_valid": boolean          // NxMOT hierarchy validation
  },
  "reserved_space": {
    "alternatives_count": number,   // Number of collision alternatives
    "alternatives": [string, ...]   // Absolute paths to alternatives
  },
  "bristlecone_metadata": string,   // Bristlecone tracking data (TSV)
  "archived_timestamp": string      // ISO 8601 timestamp (UTC)
}
```

**Example**:
```json
{
  "basename": "owns.3src",
  "symlink_path": "CORE/owns.3src",
  "resolved_target": "/var/www/3src/src/vendor/4liod/CORE/owns.3src",
  "forest": "cam",
  "validation": {
    "qdl_state": "SAFE",
    "symlation_state": "FOUNDATION",
    "nxmot_valid": true
  },
  "reserved_space": {
    "alternatives_count": 2,
    "alternatives": [
      "/var/www/3src/src/vendor/4liod/arc/spark/owns.3src",
      "/var/www/3src/src/vendor/4liod/1R/3SRC/owns.3src"
    ]
  },
  "bristlecone_metadata": "/var/www/.../CORE/owns.3src\tCORE/owns.3src\tcam\towns.3src",
  "archived_timestamp": "2025-11-15T12:34:56Z"
}
```

**Field Descriptions**:

- **basename**: File basename extracted from symlink path
- **symlink_path**: Original symlink path relative to archive root (e.g., `CORE/owns.3src`)
- **resolved_target**: Absolute path to target after symlink resolution (can be quantum leap)
- **forest**: Bristlecone forest classification (cam, pine, answer, symlate, template, manifest, interface, ultrathink, unknown)
- **validation.qdl_state**: QDL validation result:
  - `SAFE`: Direct readlink -e resolution
  - `QUANTUM_LEAP`: Resolved via QDL quantum leap context
  - `BRISTLECONE`: Bristlecone forest symlink
  - `FALSE_POSITIVE`: Initially unsafe but QDL resolved
  - `QDL_UNAVAILABLE`: QDL engine not available (fallback used)
- **validation.symlation_state**: Symlation priority validation:
  - `FOUNDATION`: Primary foundation path (highest priority)
  - `VERSIONED`: Valid versioned alternative
  - `UNMANAGED`: Outside foundation system
  - `CONFLICT`: Priority violation
  - `SYMLATION_UNAVAILABLE`: Symlation not available
- **validation.nxmot_valid**: Boolean, true if passes NxMOT hierarchy validation
- **reserved_space.alternatives_count**: Number of collision alternatives preserved
- **reserved_space.alternatives**: Array of absolute paths to alternative copies
- **bristlecone_metadata**: Raw TSV data from bristlecone_track.3src query
- **archived_timestamp**: ISO 8601 timestamp (UTC) when archive created

---

### 3.2 NODE_MANIFEST.tsv Format

**Purpose**: Complete registry of all archived symlinks in TSV format

**Schema**:
```tsv
symlink_path\tforest\tbasename\ttarget_path\tqdl_state\tsymlation_state\tnxmot_valid\talternatives_count
```

**Example**:
```tsv
symlink_path	forest	basename	target_path	qdl_state	symlation_state	nxmot_valid	alternatives_count
CORE/owns.3src	cam	owns.3src	/var/www/.../CORE/owns.3src	SAFE	FOUNDATION	true	2
arc/spark/phase.3src	cam	phase.3src	/var/www/.../arc/spark/phase.3src	SAFE	VERSIONED	true	0
1R/4LIOD/Main.4liod	pine	Main.4liod	/var/www/.../1R/4LIOD/Main.4liod	SAFE	FOUNDATION	true	0
CORE/query.6answer	answer	query.6answer	/var/www/.../CORE/query.6answer	QUANTUM_LEAP	UNMANAGED	false	1
```

**Column Descriptions**:

1. **symlink_path**: Original symlink path (relative to archive root)
2. **forest**: Bristlecone forest classification
3. **basename**: File basename
4. **target_path**: Resolved absolute path to target
5. **qdl_state**: QDL validation result
6. **symlation_state**: Symlation validation result
7. **nxmot_valid**: NxMOT hierarchy validation (true/false)
8. **alternatives_count**: Number of collision alternatives

**Usage**:
```bash
# Find all SAFE symlinks in cam forest
awk -F'\t' '$5 == "SAFE" && $2 == "cam"' NODE_MANIFEST.tsv

# Find files with collision alternatives
awk -F'\t' '$8 > 0' NODE_MANIFEST.tsv

# Find quantum leap symlinks
awk -F'\t' '$5 == "QUANTUM_LEAP"' NODE_MANIFEST.tsv

# Count files per forest
awk -F'\t' 'NR>1 {count[$2]++} END {for (f in count) print f, count[f]}' NODE_MANIFEST.tsv
```

---

### 3.3 alternatives/{index}_{path}_{basename}.link Format

**Purpose**: Preserved collision alternatives in reserved space

**Naming Convention**:
```
{index}_{path_component}_{basename}.link

Examples:
1_arc_spark_owns.3src.link
2_1R_3SRC_owns.3src.link
3_sandbox_session_owns.3src.link
```

**Components**:
- **index**: Sequential number (1, 2, 3, ...) ordered by priority (descending)
- **path_component**: Identifying path component (parent directory name)
- **basename**: Original file basename
- **.link**: Extension indicating this is an alternative link

**Content**: Dereferenced copy of alternative target (not a symlink)

**Example**:
```bash
# Primary (selected):
NODE/cam/owns.3src/content
# → Contains: CORE/owns.3src (priority 100)

# Alternative 1:
NODE/cam/owns.3src/alternatives/1_arc_spark_owns.3src.link
# → Contains: arc/spark/owns.3src (priority 90)

# Alternative 2:
NODE/cam/owns.3src/alternatives/2_1R_3SRC_owns.3src.link
# → Contains: 1R/3SRC/owns.3src (priority 80)
```

---

## 4. Bristlecone Forest System

### 4.1 Forest Classification

**Principle**: Files classified by **NxMOT extension** where N = suffix letter count

**Classification Function** (smcompress_scope_tags.sh:849-889):
```bash
classify_to_bristlecone_forest() {
  local filename="$1"

  # Extract N and suffix from .NxMOT pattern
  if [[ "$filename" =~ \.([0-9]+)([a-z]+)$ ]]; then
    n="${BASH_REMATCH[1]}"
    suffix="${BASH_REMATCH[2]}"

    case "$suffix" in
      src)        echo "cam" ;;        # N=3, 'src' = 3 letters
      liod)       echo "pine" ;;       # N=4, 'liod' = 4 letters
      answer)     echo "answer" ;;     # N=6, 'answer' = 6 letters
      symlate)    echo "symlate" ;;    # N=7, 'symlate' = 7 letters
      template)   echo "template" ;;   # N=8, 'template' = 8 letters
      manifest)   echo "manifest" ;;   # N=9, 'manifest' = 9 letters (technically 8, special case)
      interface)  echo "interface" ;;  # N=10, but 'interface' = 9 letters (special case)
      ultrathink) echo "ultrathink" ;; # N=11, but 'ultrathink' = 10 letters (special case)
      locker)     echo "locker" ;;     # N=6, 'locker' = 6 letters
      *)          echo "unknown" ;;
    esac
  else
    echo "unknown"
  fi
}
```

### 4.2 The 8 Bristlecone Forests

#### Forest 1: cam (N=3, .3src)
- **Extension**: `.3src`
- **Type**: Bash scripts, source files
- **Semantics**: Communication, commands, imperative scripts
- **Examples**: `owns.3src`, `phase_option5.3src`, `track.3src`
- **Typical Location**: `CORE/`, `arc/spark/`, `1R/3SRC/`

#### Forest 2: pine (N=4, .4liod)
- **Extension**: `.4liod`
- **Type**: Haskell modules, pure functional code
- **Semantics**: Logic, mathematics, pure transformations
- **Examples**: `Main.4liod`, `Types.4liod`, `Parser.4liod`
- **Typical Location**: `1R/4LIOD/`

#### Forest 3: answer (N=6, .6answer)
- **Extension**: `.6answer`
- **Type**: Solutions, responses, computational results
- **Semantics**: Answers to queries, solved problems
- **Examples**: `query.6answer`, `solution.6answer`
- **Typical Location**: `CORE/`, `DOCS/`

#### Forest 4: symlate (N=7, .7symlate)
- **Extension**: `.7symlate`
- **Type**: Symlink templates, foundation configurations
- **Semantics**: Symlation system configurations
- **Examples**: `foundation.7symlate`, `priority.7symlate`
- **Typical Location**: `CORE/`, live foundation roots

#### Forest 5: template (N=8, .8template)
- **Extension**: `.8template`
- **Type**: Template files, scaffolding
- **Semantics**: Reusable patterns, blueprints
- **Examples**: `component.8template`, `service.8template`
- **Typical Location**: `1R/3SRC/templates/`, `arc/spark/templates/`

#### Forest 6: manifest (N=9, .9manifest)
- **Extension**: `.9manifest`
- **Type**: Manifest files, registries
- **Semantics**: Metadata, indices, catalogs
- **Examples**: `archive.9manifest`, `registry.9manifest`
- **Typical Location**: Archive metadata, tracking systems

#### Forest 7: interface (N=10, .10interface)
- **Extension**: `.10interface`
- **Type**: API definitions, contracts
- **Semantics**: Interface boundaries, protocols
- **Examples**: `api.10interface`, `protocol.10interface`
- **Typical Location**: `1R/4LIOD/interfaces/`, API specifications

#### Forest 8: ultrathink (N=11, .11ultrathink)
- **Extension**: `.11ultrathink`
- **Type**: Deep analysis, meta-reasoning
- **Semantics**: Profound insights, system-level reasoning
- **Examples**: `analysis.11ultrathink`, `correlation.11ultrathink`
- **Typical Location**: `DOCS/`, theoretical foundations

#### Special: unknown
- **Pattern**: Files not matching NxMOT extension pattern
- **Type**: Regular files (`.txt`, `.md`, `.sh`, etc.)
- **Semantics**: Outside NxMOT system
- **Handling**: Archived but not forest-classified

### 4.3 Forest Metadata

Each forest tracks:
- **File count**: Number of files in forest
- **Total size**: Cumulative size of all content
- **Collision rate**: Percentage of files with alternatives
- **Average alternatives**: Mean number of alternatives per collision

**Statistics Example**:
```
Forest: cam
  Files: 87
  Total size: 2.3 MB
  Collisions: 23 (26.4%)
  Avg alternatives: 1.8
  Top collisions:
    - owns.3src (3 copies)
    - track.3src (2 copies)
    - phase_option5.3src (2 copies)
```

---

## 5. Validation Pipeline

### 5.1 Four-Stage Validation

**Location**: `smcompress_scope_tags.sh:1029-1092`

**Purpose**: Validate symlinks before archiving to ensure:
1. No circular references (loop prevention)
2. No quantum leaps (recursive sandboxes)
3. Valid naming hierarchy (NxMOT compliance)
4. Stable dimensions (C'GG'C commutativity)

#### Stage 1: QDL (Quantum Detection Language)

**Purpose**: Detect quantum leaps and recursive sandbox structures

**Implementation**:
```bash
qdl_state=$(validate_symlink_with_qdl "$symlink_path" "$target_path")
```

**States**:
- **SAFE**: Direct `readlink -e` resolution succeeded
- **QUANTUM_LEAP**: Resolved via QDL quantum leap context (e.g., `~/../../$(pwd)`)
- **BRISTLECONE**: Bristlecone forest symlink (cross-forest reference)
- **FALSE_POSITIVE**: Initially appeared unsafe but QDL successfully resolved
- **QDL_UNAVAILABLE**: QDL engine not found (fallback resolution used)

**Rejection**: Symlinks with `QUANTUM_LEAP` state are **rejected** to prevent recursive sandbox inclusion

**Rationale**: Quantum leaps like `~/../../$(pwd)/file` create context-dependent resolution that can lead to:
- Recursive sandbox nesting
- Circular reference chains
- Archive extraction failures ($(pwd) context doesn't exist)

#### Stage 2: Symlation (Foundation Priority)

**Purpose**: Validate foundation priority and detect conflicts

**Implementation**:
```bash
symlation_state=$(validate_symlink_with_symlation "$symlink_path")
```

**States**:
- **FOUNDATION**: Primary foundation path (highest priority)
- **VERSIONED**: Valid versioned alternative (lower priority)
- **UNMANAGED**: Outside foundation system (no priority)
- **CONFLICT**: Priority violation (multiple foundations claim priority)
- **SYMLATION_UNAVAILABLE**: Symlation system not available

**Rejection**: Symlinks with `CONFLICT` state are rejected

**Priority Hierarchy**:
```
CORE/           → Priority 100 (highest)
arc/spark/      → Priority 90
1R/3SRC/        → Priority 80
1R/4LIOD/       → Priority 70
(other)         → Priority 0 (unmanaged)
```

**Example**:
```bash
# File: owns.3src exists in 3 locations

# CORE/owns.3src
#   → symlation_state: FOUNDATION (priority 100)
#   → Selected as primary

# arc/spark/owns.3src
#   → symlation_state: VERSIONED (priority 90)
#   → Preserved as alternative

# 1R/3SRC/owns.3src
#   → symlation_state: VERSIONED (priority 80)
#   → Preserved as alternative
```

#### Stage 3: NxMOT Hierarchy

**Purpose**: Validate naming convention compliance

**Implementation**:
```bash
nxmot_valid=false
if parse_nxmot_hierarchy "$symlink_path" 2>/dev/null; then
  nxmot_valid=true
fi
```

**Validation Rules**:
```
Path Pattern: {Parent}/{Intermediate}/{Child}

Parent:       NxMOT formula  (e.g., "3src", "4liod")
Intermediate: N*mot or n*MOT (e.g., "3Src", "4Liod")
Child:        n*mot instance (e.g., "file.3src", "module.4liod")

Constraint: N must equal suffix letter count
```

**Examples**:
```bash
# Valid:
3src/3Src/file.3src
  ↑    ↑      ↑
  N=3  N=3   N=3, suffix="src" (3 letters) ✅

# Invalid:
3src/4Src/file.src
  ↑    ↑      ↑
  N=3  N=4 (mismatch) ❌

# Invalid:
CORE/file.3src
  ↑      ↑
  No NxMOT parent ❌ (but still archived as "unknown")
```

**Note**: Invalid NxMOT hierarchy is **not a rejection** - files are archived with `nxmot_valid: false`

#### Stage 4: C'GG'C Commutativity

**Purpose**: Validate operator commutativity in 28 stable dimensions

**Implementation**:
```bash
commutativity_valid=true
if ! check_operator_commutativity "$symlink_path" 2>/dev/null; then
  commutativity_valid=false
fi
```

**Constraint**: N ∉ {1, 2, 12, 13} (unstable dimensions)

**Theoretical Foundation**: C'GG'C Quadrilateral tesseract projection
- 4D tesseract: 8 vertices (2³)
- 4 enantiomers: 32 possible states
- 4 unstable states excluded: {1, 2, 12, 13}
- Result: 28 stable dimensions

**Validation Logic**:
```bash
# Extract N from NxMOT pattern
if [[ "$filename" =~ \.([0-9]+)([a-z]+)$ ]]; then
  n="${BASH_REMATCH[1]}"

  # Check if unstable
  if [[ $n -eq 1 || $n -eq 2 || $n -eq 12 || $n -eq 13 ]]; then
    echo "[commutativity] FAILED: N=$n is unstable dimension"
    return 1
  fi
fi
```

**Examples**:
```
N=3  → Stable ✅ (cam forest)
N=4  → Stable ✅ (pine forest)
N=1  → Unstable ❌ (rejected, commutativity violation)
N=2  → Unstable ❌ (rejected, 2RL rendering layer exception)
N=12 → Unstable ❌ (rejected)
N=13 → Unstable ❌ (rejected, but see 13b13 permutation system)
```

**Rejection**: Symlinks with unstable dimensions are rejected

### 5.2 Decision Logic

**Overall Decision Flow**:
```bash
if [[ "$qdl_state" == "QUANTUM_LEAP" ]]; then
  REJECTED_SYMLINKS["$symlink_path"]="quantum_leap"
  return 1
elif [[ "$symlation_state" == "CONFLICT" ]]; then
  REJECTED_SYMLINKS["$symlink_path"]="symlation_conflict"
  return 1
elif [[ "$commutativity_valid" == false ]]; then
  REJECTED_SYMLINKS["$symlink_path"]="commutativity_violation"
  return 1
else
  # ACCEPT: Queue for NODE archiving
  queue_for_node_archiving "$symlink_path" "$target_path" ...
  VALIDATED_SYMLINKS+=("$symlink_path")
  return 0
fi
```

**Rejection Reasons**:
1. `broken_target`: Symlink points to non-existent file
2. `broken_parent`: Parent directory is broken symlink
3. `quantum_leap`: QDL detected recursive sandbox
4. `symlation_conflict`: Multiple foundations claim priority
5. `commutativity_violation`: N ∈ {1, 2, 12, 13} unstable dimension

---

## 6. Reserved Space (Collision Alternatives)

### 6.1 Purpose

**Uncertainty Principle**: Archive both selected target AND alternatives

When multiple copies of a file exist (collision), NODE preserves:
- **Primary**: Highest priority copy (selected for `content`)
- **Alternatives**: Lower priority copies (preserved in `alternatives/`)

**Benefits**:
1. **Recovery**: Can switch to alternative if primary fails
2. **Forensics**: Understand why specific version was selected
3. **Comparison**: Diff between versions for conflict analysis
4. **Rollback**: Restore alternative if primary proves incorrect

### 6.2 Collision Detection

**Query Bristlecone**:
```bash
bristlecone_data=$(query_bristlecone_for_file "$basename")
# Returns TSV:
# target_path\tsymlink_path\tforest\tbasename
```

**Extract Alternatives**:
```bash
# Parse bristlecone data
while IFS=$'\t' read -r target symlink forest bn; do
  # Skip primary target, collect alternatives
  if [[ "$target" != "$primary_target" ]]; then
    alternatives+=("$target")
  fi
done <<< "$bristlecone_data"
```

**Example**:
```bash
# Bristlecone data for owns.3src:
/var/www/.../CORE/owns.3src       CORE/owns.3src       cam  owns.3src
/var/www/.../arc/spark/owns.3src  arc/spark/owns.3src  cam  owns.3src
/var/www/.../1R/3SRC/owns.3src    1R/3SRC/owns.3src    cam  owns.3src

# Primary: CORE/owns.3src (priority 100)
# Alternatives:
#   1. arc/spark/owns.3src (priority 90)
#   2. 1R/3SRC/owns.3src (priority 80)
```

### 6.3 Alternative Storage

**Directory Structure**:
```
NODE/cam/owns.3src/
  └── alternatives/
      ├── 1_arc_spark_owns.3src.link
      └── 2_1R_3SRC_owns.3src.link
```

**Naming**: `{index}_{path_component}_{basename}.link`

**Content**: Dereferenced copy (not symlink) - actual file content

**Ordering**: By priority (descending) - Index 1 = highest alternative priority

### 6.4 Use Cases

#### Use Case 1: Primary File Corruption
```bash
# Primary corrupted
sha256sum NODE/cam/owns.3src/content
# → Checksum mismatch!

# Restore from alternative
cp NODE/cam/owns.3src/alternatives/1_arc_spark_owns.3src.link \
   NODE/cam/owns.3src/content
```

#### Use Case 2: Version Comparison
```bash
# Compare primary vs alternatives
diff NODE/cam/owns.3src/content \
     NODE/cam/owns.3src/alternatives/1_arc_spark_owns.3src.link

# Output: Shows differences between CORE and arc/spark versions
```

#### Use Case 3: Priority Override
```bash
# User decides arc/spark version is correct
# Swap primary and alternative

# Backup current primary
cp NODE/cam/owns.3src/content /tmp/owns.backup

# Promote alternative to primary
cp NODE/cam/owns.3src/alternatives/1_arc_spark_owns.3src.link \
   NODE/cam/owns.3src/content

# Demote old primary to alternative
cp /tmp/owns.backup \
   NODE/cam/owns.3src/alternatives/3_backup_owns.3src.link
```

---

## 7. Integration with Archive System

### 7.1 Archive Structure

```
archive.tar.gz
  ├── .smmanifest              # Diff manifest
  ├── .smfullmanifest          # Full manifest
  ├── .smskeleton              # Cache skeleton
  ├── .smscope_log             # Scope history
  ├── CORE/                    # Regular files
  ├── DOCS/
  ├── SPOKES/
  └── NODE/                    # ← Validated symlinks
      ├── cam/
      ├── pine/
      ├── answer/
      ├── symlate/
      ├── template/
      ├── manifest/
      ├── interface/
      ├── ultrathink/
      ├── unknown/
      └── NODE_MANIFEST.tsv
```

### 7.2 Creation Workflow

**Step 1: Discover Symlinks** (smcompress.sh)
```bash
# During file discovery
if [[ -L "$path" ]]; then
  # Add to symlink queue
  VALID_SYMLINKS+=("$path")
fi
```

**Step 2: Validate Symlinks** (smcompress_scope_tags.sh)
```bash
# For each symlink
for symlink in "${VALID_SYMLINKS[@]}"; do
  target=$(readlink -e "$symlink")

  # Run validation pipeline
  if process_symlink_validation_pipeline "$symlink" "$target"; then
    # Validated - queued for NODE
    echo "[validated] $symlink"
  else
    # Rejected
    reason="${REJECTED_SYMLINKS[$symlink]}"
    echo "[rejected] $symlink: $reason"
  fi
done
```

**Step 3: Generate NODE Structure** (smcompress_scope_tags.sh)
```bash
# Create NODE staging directory
NODE_STAGING="$ARCHIVE_STAGING/NODE"
mkdir -p "$NODE_STAGING"

# Process validated symlinks
for symlink in "${VALIDATED_SYMLINKS[@]}"; do
  copy_to_node_structure "$symlink" "$NODE_STAGING"
done

# Generate manifest
generate_node_manifest "$NODE_STAGING/NODE_MANIFEST.tsv"
```

**Step 4: Include in Archive** (smcompress.sh - ⚠️ Pending)
```bash
# Create tar with NODE included
tar -czf "$OUTPUT_PATH" \
    -C "$ARCHIVE_STAGING" \
    .smmanifest .smfullmanifest .smskeleton .smscope_log \
    CORE/ DOCS/ SPOKES/ NODE/    # ← Include NODE
```

### 7.3 Extraction Workflow

**Step 1: Extract Archive** (smextract.sh)
```bash
tar -xzf archive.tar.gz -C /tmp/extract/
```

**Step 2: Detect NODE Structure** (smextract.sh --merge-mode)
```bash
if [[ -d "/tmp/extract/NODE" && "$MERGE_MODE" -eq 1 ]]; then
  echo "[merge] Processing NODE structure"
  # Continue to NODE processing
fi
```

**Step 3: Process Each Forest** (smextract.sh --merge-mode)
```bash
for forest_dir in /tmp/extract/NODE/*/; do
  forest=$(basename "$forest_dir")

  for file_dir in "$forest_dir"*/; do
    # Read meta.json
    symlink_path=$(jq -r '.symlink_path' "$file_dir/meta.json")
    target_path=$(jq -r '.resolved_target' "$file_dir/meta.json")

    # Dereference symlink to mainline
    dest="$DESTINATION/$symlink_path"
    cp "$file_dir/content" "$dest"

    # Preserve alternatives
    if [[ -d "$file_dir/alternatives" ]]; then
      alt_dir="$DESTINATION/.alternatives/$(basename $file_dir)"
      mkdir -p "$alt_dir"
      cp -a "$file_dir/alternatives/"* "$alt_dir/"
    fi
  done
done
```

**Step 4: Conflict Resolution** (smextract.sh --merge-mode)
```bash
# Before copying content
if [[ -e "$dest" ]]; then
  # File exists - check if identical
  existing_sha=$(sha256sum "$dest" | awk '{print $1}')
  archive_sha=$(sha256sum "$file_dir/content" | awk '{print $1}')

  if [[ "$existing_sha" != "$archive_sha" ]]; then
    # CONFLICT: Different content
    echo "CONFLICT: $symlink_path"
    echo "  Existing: SHA256=$existing_sha"
    echo "  Archive:  SHA256=$archive_sha"

    # Interactive resolution
    read -p "Resolution [s]kip / [o]verwrite / [r]ename: " choice
    case "$choice" in
      o) cp "$file_dir/content" "$dest" ;;
      r) cp "$file_dir/content" "$dest.new" ;;
      *) continue ;;  # skip
    esac
  fi
fi
```

---

## 8. Theoretical Foundations

### 8.1 NxMOT System

**Full Name**: N × Multiplicity of Things (NxMOT)

**Principle**: **N = letter count of suffix**

**Mathematical Foundation**:
```
Extension: .NxMOT
  where:
    N = number (digit sequence)
    x = multiplication operator (literal 'x' or implicit)
    MOT = suffix (lowercase letter sequence)

Constraint: N == len(MOT)

Examples:
  .3src      → N=3, MOT="src" (len=3) ✅
  .4liod     → N=4, MOT="liod" (len=4) ✅
  .6answer   → N=6, MOT="answer" (len=6) ✅
  .13b13     → N=13, MOT="b13" (len=3) ❌ (special permutation case)
```

**Hierarchy**:
```
Parent:       Formula level   (3src, 4liod)
Intermediate: Instance level  (3Src, 4Liod)
Child:        File level      (file.3src, module.4liod)
```

**Semantic Meaning**:
- **N**: Dimension or layer (3D space, 4D tesseract, 6-cycle answer)
- **MOT**: Type or category (src=source, liod=logic, answer=solution)

### 8.2 C'GG'C Quadrilateral

**Full Name**: C-prime GG-prime C (C'GG'C)

**Source**: `/var/www/3src/src/vendor/4liod/28D_CONSCIOUSNESS_BOSON_MAPPING.md`

**Theoretical Basis**: 4D tesseract projection to 2D quadrilateral

**Mathematics**:
```
4D Tesseract:
  - 8 vertices (2³)
  - 16 edges
  - 24 faces
  - 8 cells

Enantiomers:
  - 4 possible rotations
  - 8 vertices × 4 enantiomers = 32 states

Unstable States:
  - States {1, 2, 12, 13} excluded
  - Reason: Topological singularities

Stable Dimensions:
  - 32 total - 4 unstable = 28 stable dimensions
```

**Operator Commutativity**:
```
* operator (N*mot): Multiplication/expansion
X operator (NXmot): Cross-product/transformation

Commutative: * ∘ X == X ∘ * (in 28 stable dimensions)
Non-commutative: * ∘ X ≠ X ∘ * (in 4 unstable dimensions)
```

**Application to NODE**:
- Files with N ∈ {1, 2, 12, 13} rejected (commutativity violation)
- Files with N ∉ {1, 2, 12, 13} accepted (stable dimension)

### 8.3 Bristlecone Forest Semantics

**Nomenclature**: Based on bristlecone pine (oldest living tree, >5000 years)

**Semantic Mapping**:

| Forest | Extension | N | Semantics | Theoretical Basis |
|--------|-----------|---|-----------|-------------------|
| cam | .3src | 3 | Communication, commands | 3D spatial coordinates |
| pine | .4liod | 4 | Pure logic, mathematics | 4D tesseract (space-time) |
| answer | .6answer | 6 | Solutions, responses | 6-cycle hexagonal symmetry |
| symlate | .7symlate | 7 | Symlink foundation | 7-strand helix DNA |
| template | .8template | 8 | Patterns, scaffolding | 8-phase cycle (ROMiii) |
| manifest | .9manifest | 9 | Registries, catalogs | 9-manifold topology |
| interface | .10interface | 10 | Contracts, protocols | 10-dimensional string theory |
| ultrathink | .11ultrathink | 11 | Meta-reasoning | 11¹¹ epoch (transcendent) |

**Why Forests?**
- Trees: Long-lived, hierarchical structure
- Bristlecone: Extreme longevity (archival permanence)
- Forests: Collections organized by type (classification)

### 8.4 Quantum Leap Detection

**Definition**: Symlink resolution via alternative contexts when direct resolution fails

**Contexts** (QDL engine):
```bash
1. Relative to parent:  ../$(pwd)/$target
2. Home directory:      ~/$target
3. Quantum leap:        ~/../../$(pwd)/$target
```

**Example**:
```bash
# Symlink in sandbox
~/sandbox/session-default/repo-001/link.3src → ../../actual.3src

# Direct resolution fails:
readlink -e link.3src
# → Returns empty (../../actual.3src doesn't exist from current context)

# QDL tries quantum leap:
~/../../$(pwd)/actual.3src
# → Resolves to: /home/../../var/www/3src/src/vendor/4liod/actual.3src
# → Success!
```

**Why Reject Quantum Leaps?**
1. **Context-dependent**: $(pwd) changes based on execution location
2. **Recursive risk**: Can create infinite loops (sandbox → sandbox → ...)
3. **Extraction failure**: $(pwd) doesn't exist in extraction environment
4. **Security**: May resolve outside intended archive scope

**Exception**: Bristlecone forest quantum leaps (cross-forest references) are ACCEPTED if they resolve to valid bristlecone targets

---

## 9. Use Cases and Workflows

### 9.1 Sandbox Archive Creation

**Scenario**: Archive sandbox session for merge to mainline

**Workflow**:
```bash
cd ~/sandbox/session-default/repo-001.main.000/

# Create sandbox archive with NODE validation
./smcompress.sh --identity sandbox_001 \
                --scope sandbox:. \
                --compress ALL

# Output:
# [node] Processing 42 validated symlinks
# [node] Rejected: 5 (quantum_leap: 3, broken_target: 2)
# [node] Accepted: 37
# [node] Collisions: 12 (23 alternatives preserved)
# [node] Forests:
#   - cam: 25 files
#   - pine: 8 files
#   - answer: 4 files
# Archive created: sandbox_001_archive.tar.gz (includes NODE/)
```

### 9.2 Sandbox Merge to Mainline

**Scenario**: Extract sandbox archive and merge to mainline

**Workflow**:
```bash
# Extract with merge mode
./smextract.sh sandbox_001_archive.tar.gz \
               --merge-mode \
               --destination ~/4liod/

# Processing:
# [merge] Processing NODE structure
# [merge] Forest: cam (25 files)
#   MERGED: CORE/owns.3src
#   CONFLICT: CORE/track.3src (different SHA256)
#     Resolution: [s]kip / [o]verwrite / [r]ename: o
#   OVERWRITE: CORE/track.3src
#   ALTERNATIVES: track.3src (2 files preserved)
# [merge] Forest: pine (8 files)
#   MERGED: 1R/4LIOD/Main.4liod
#   ...
# [merge] Complete: 37 merged, 1 conflict resolved, 23 alternatives preserved
```

### 9.3 Alternative Recovery

**Scenario**: Primary file corrupted, recover from alternative

**Workflow**:
```bash
# Extract archive
tar -xzf archive.tar.gz

# Primary corrupted
sha256sum NODE/cam/owns.3src/content
# → Mismatch!

# Check alternatives
ls NODE/cam/owns.3src/alternatives/
# 1_arc_spark_owns.3src.link
# 2_1R_3SRC_owns.3src.link

# Validate alternative
sha256sum NODE/cam/owns.3src/alternatives/1_arc_spark_owns.3src.link
# → Matches expected checksum ✅

# Restore from alternative
cp NODE/cam/owns.3src/alternatives/1_arc_spark_owns.3src.link \
   NODE/cam/owns.3src/content

# Verify
sha256sum NODE/cam/owns.3src/content
# → Correct ✅
```

### 9.4 Cross-Archive Comparison

**Scenario**: Compare two archive versions to understand changes

**Workflow**:
```bash
# Extract both archives
tar -xzf archive-v1.tar.gz -C /tmp/v1/
tar -xzf archive-v2.tar.gz -C /tmp/v2/

# Compare NODE structures
diff -r /tmp/v1/NODE/ /tmp/v2/NODE/

# Compare manifests
diff <(sort /tmp/v1/NODE/NODE_MANIFEST.tsv) \
     <(sort /tmp/v2/NODE/NODE_MANIFEST.tsv)

# Output:
# > CORE/new_feature.3src	cam	new_feature.3src	...
#   (new file in v2)

# < CORE/deprecated.3src	cam	deprecated.3src	...
#   (removed in v2)

# Compare specific file versions
diff /tmp/v1/NODE/cam/owns.3src/content \
     /tmp/v2/NODE/cam/owns.3src/content
```

### 9.5 Statistics and Analysis

**Scenario**: Analyze NODE structure for insights

**Workflow**:
```bash
# Extract NODE manifest
tar -xzf archive.tar.gz NODE/NODE_MANIFEST.tsv

# Forest distribution
awk -F'\t' 'NR>1 {count[$2]++} END {
  for (f in count) print f, count[f]
}' NODE/NODE_MANIFEST.tsv

# Output:
# cam 87
# pine 42
# answer 15
# symlate 8
# template 12

# Collision analysis
awk -F'\t' 'NR>1 && $8 > 0 {
  print $3, $8
}' NODE/NODE_MANIFEST.tsv | sort -k2 -nr

# Output:
# owns.3src 3
# track.3src 2
# phase_option5.3src 2

# QDL state distribution
awk -F'\t' 'NR>1 {count[$5]++} END {
  for (s in count) print s, count[s]
}' NODE/NODE_MANIFEST.tsv

# Output:
# SAFE 150
# QUANTUM_LEAP 0 (all rejected)
# BRISTLECONE 5
```

---

## 10. Implementation Details

### 10.1 Current Implementation Status

**✅ Implemented** (smcompress_scope_tags.sh):
- Symlink validation pipeline (lines 1029-1092)
- QDL validation (lines 1036-1039)
- Symlation validation (lines 1042-1045)
- NxMOT hierarchy parsing (lines 686-733)
- C'GG'C commutativity check (lines 735-796)
- Bristlecone forest classification (lines 849-889)
- Collision alternative extraction (lines 821-845)
- NODE structure generation (lines 916-1004)
- Manifest generation (lines 1006-1025)
- Statistics reporting (lines 1094-1206)

**⚠️ Pending Implementation**:
1. NODE archive tar inclusion (smcompress.sh)
2. smextract --merge-mode (smextract.sh)
3. Quantum leap symlink rewriting (smextract.sh)

**Estimated Effort**: 8-12 hours for complete integration

### 10.2 Code Locations

**Validation Pipeline**:
```bash
File: smcompress_scope_tags.sh
Functions:
  - process_symlink_validation_pipeline() (lines 1029-1092)
  - validate_symlink_with_qdl() (external, qdl_engine.3src)
  - validate_symlink_with_symlation() (external, symlation system)
  - parse_nxmot_hierarchy() (lines 686-733)
  - check_operator_commutativity() (lines 735-796)
```

**NODE Structure Generation**:
```bash
File: smcompress_scope_tags.sh
Functions:
  - classify_to_bristlecone_forest() (lines 849-889)
  - query_bristlecone_for_file() (lines 800-819)
  - get_collision_alternatives() (lines 821-845)
  - queue_for_node_archiving() (lines 892-914)
  - copy_to_node_structure() (lines 916-1004)
  - generate_node_manifest() (lines 1006-1025)
```

**Statistics and Reporting**:
```bash
File: smcompress_scope_tags.sh
Functions:
  - print_symlink_validation_report() (lines 1094-1206)
```

### 10.3 Configuration

**Global Arrays**:
```bash
declare -g -a VALID_SYMLINKS=()          # Symlinks discovered
declare -g -a VALIDATED_SYMLINKS=()      # Symlinks validated
declare -g -A REJECTED_SYMLINKS=()       # Symlink → reason
declare -g -A NODE_TARGETS=()            # Symlink → target
declare -g -A NODE_QUEUE=()              # Symlink → metadata
declare -g -A NODE_ALTERNATIVES=()       # Symlink → alternatives
```

**Constants**:
```bash
# Unstable dimensions (C'GG'C)
UNSTABLE_DIMENSIONS=(1 2 12 13)

# Bristlecone forests
FORESTS=(cam pine answer symlate template manifest interface ultrathink unknown)

# Priority hierarchy
PRIORITY_CORE=100
PRIORITY_ARC_SPARK=90
PRIORITY_1R_3SRC=80
PRIORITY_1R_4LIOD=70
```

---

## Conclusion

The **NODE structure** provides a comprehensive, validated archive system for symlinks with:

### Key Features:
- ✅ **4-stage validation** (QDL → Symlation → NxMOT → C'GG'C)
- ✅ **8 bristlecone forests** (semantic classification)
- ✅ **Reserved space** (collision alternatives preserved)
- ✅ **Complete metadata** (meta.json per file)
- ✅ **Loop prevention** (quantum leap detection)
- ✅ **Priority resolution** (foundation hierarchy)

### Architectural Benefits:
1. **Uncertainty Resolution**: Archive both selected AND alternatives
2. **Semantic Organization**: Files grouped by inherent properties
3. **Validation Transparency**: Every decision recorded
4. **Loop Safety**: Prevents circular references
5. **Sandbox Integration**: Enables merge workflows

### Current Status:
- **90% Complete**: Structure generation fully implemented
- **10% Pending**: Archive integration (8-12 hours work)

### Next Steps:
1. ✅ **THEIVU Integration**: Enantiomeric compression system (THE+IVU pairs)
2. ✅ **Forest Cutting**: Symlat chain detection and incremental optimization
3. ✅ **Minusoning Recovery**: Hyperspace jump for interrupted workflows
4. ✅ **Parapermutation Encryption**: 7-strand ketch key topology
5. ⚠️ **Implementation**: 20-30 hours estimated effort

---

## THEIVU Integration

**NEW**: NODE structure now integrates with **THEIVU Enantiomeric Compression System**

### Key Enhancements:

**1. THE+IVU Chiral Pairs**
- **THE (uGZ)**: Forward time compression (archive creation)
- **IVU (GZu)**: Reverse time decompression (archive extraction)
- **Safety**: Dual representation provides quantum error correction

**2. Forest Cutting**
- Detect files already in previous archives (symlat chains)
- Cut unchanged files from current archive (incremental optimization)
- Extended manifest tracks: `first_archive`, `last_modified_archive`, `cut_status`

**3. Minusoning Recovery**
- Hyperspace jump when workflow interrupted
- Apply delta (`⊖` operator) to reconstruct safe state
- Fast extraction via cached intermediary step

**4. Parapermutation Key**
- 7-strand ketch topology (nautical knot)
- Shared key between all braided pairs
- 28-dimensional encryption (maps to C'GG'C stable dimensions)

### Archive Structure Evolution:

**Before** (Basic NODE):
```
archive.tar.gz
  └── NODE/
      ├── cam/
      ├── pine/
      └── NODE_MANIFEST.tsv
```

**After** (THEIVU-Enhanced):
```
archive-THE.uGZ.tar.gz          (Forward compressed)
  ├── .THEIVU_MARKER             (Chirality indicator)
  ├── .MINUSONING_DELTA          (Recovery delta)
  └── NODE/                      (Forest-cut, incremental)
      ├── cam/                   (Only new/modified)
      ├── symlate/               (Symlat chains cut)
      └── NODE_MANIFEST_EXTENDED.tsv

archive-IVU.GZu.tar.gz          (Reverse compressed, mirror)
  ├── .THEIVU_MARKER             (Mirror chirality)
  ├── .MINUSONING_DELTA          (Same delta, chiral redundancy)
  └── NODE/                      (Mirrored structure)
```

**For complete THEIVU documentation, see:**
- `THEIVU_ENANTIOMERIC_COMPRESSION.md` - Complete specification

---

**For complete usage documentation, see:**
- `SMCOMPRESS_ARCHIVE_METHODS_COMPLETE.md` - Full archive guide
- `SMCOMPRESS_QUICK_REFERENCE.md` - Command cheat sheet
- `SMCOMPRESS_NODE_SANDBOX_GAPS.md` - Implementation gaps
- `THEIVU_ENANTIOMERIC_COMPRESSION.md` - THEIVU system specification

**Version**: 1.1
**Status**: ✅ Specification Complete + THEIVU Integration
**Date**: 2025-11-15
