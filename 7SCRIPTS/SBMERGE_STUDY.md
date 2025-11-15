# sbmerge.sh - Comprehensive Study Document

**File**: `/var/www/3src/src/vendor/4liod/sbmerge.sh`
**Size**: 4,944 lines
**Type**: Bash script (advanced archive extraction and Git repository merger)
**Date**: 2025-11-11
**Study Status**: ✅ Complete architectural analysis

---

## Table of Contents

1. [Overview](#overview)
2. [Core Purpose](#core-purpose)
3. [Architecture](#architecture)
4. [Key Features](#key-features)
5. [Session Management](#session-management)
6. [DCPR Transformation System](#dcpr-transformation-system)
7. [Phase System](#phase-system)
8. [Key Functions](#key-functions)
9. [Integration Points](#integration-points)
10. [Usage Patterns](#usage-patterns)
11. [Advanced Features](#advanced-features)

---

## Overview

`sbmerge.sh` is a sophisticated bash script designed to extract archives into a temporary sandbox environment, merge them into a private Git repository, and manage complex multi-session workflows. It implements a geometric merge strategy with intelligent conflict resolution.

**Primary Use Case**: Extract `.tar.gz` archives (from `smcompress.sh` or other sources), organize them hierarchically, and push to a private Git repository with full session state preservation.

---

## Core Purpose

### What It Does

1. **Extract Archives**: Supports 30+ archive formats (tar, zip, 7z, rar, etc.)
2. **Hierarchical Organization**:
   - First archive → Sandbox root
   - Second archive → `SPOKES/` directory (primary payload)
   - Additional archives → `SPOKES/<archive-name>/` subdirectories
3. **Git Integration**: Clone/create private Git repository, merge changes, commit, push
4. **Session Management**: Save/resume work sessions across multiple invocations
5. **Conflict Resolution**: Three-way geometric triangulation for merge conflicts
6. **Intelligent Filtering**: Prune patterns to exclude unwanted files

### Key Innovation

**Geometric Merge Strategy**: Uses triangulation to resolve conflicts by analyzing:
- Current repository state (point A)
- New archive content (point B)
- Common ancestor or baseline (point C)

This creates a "cone" of possibilities and selects the optimal merge path.

---

## Architecture

### High-Level Flow

```
┌─────────────────────────────────────────────────────────────┐
│ 1. ARGUMENT CLASSIFICATION (Phase 8)                        │
│    - Detect archives (.tar.gz, .zip, etc.)                  │
│    - Detect Git URLs (https://, git@, ssh://)               │
│    - Detect local paths                                     │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│ 2. SESSION MANAGEMENT (Ready → Set → Go)                    │
│    - Check for existing sessions                            │
│    - Load session state or create new                       │
│    - Resume with preserved context                          │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│ 3. SANDBOX CREATION & EXTRACTION (Set)                      │
│    - Create temporary sandbox: /tmp/sandbox_extract.XXXXXX  │
│    - Extract first archive → SANDBOX/                       │
│    - Extract second archive → SANDBOX/SPOKES/               │
│    - Extract additional → SANDBOX/SPOKES/<name>/            │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│ 4. GIT REPOSITORY SETUP                                     │
│    - Clone existing repository OR                           │
│    - Initialize new repository                              │
│    - Configure authentication (SSH/HTTPS)                   │
│    - Set up deploy keys if needed                           │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│ 5. DCPR TRANSFORMATION (Disk → Cone → Pliage → Roulement)  │
│    D: Collect files (2D disk projection)                    │
│    C: Select merge candidates (cone elevation)              │
│    P: Fold metadata into layers (stratified manifest)       │
│    R: Execute merge (helicoidal compression)                │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│ 6. CONFLICT DETECTION & RESOLUTION                          │
│    - Three-way diff: repository ↔ sandbox ↔ ancestor        │
│    - Geometric triangulation for optimal merge              │
│    - Interactive conflict resolution                        │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│ 7. RDPATH SYNCHRONIZATION (Phase 7)                         │
│    - Bidirectional sync with external paths                 │
│    - Smart file addition (both directions)                  │
│    - Prune pattern management                               │
│    - Manual deletion detection                              │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│ 8. COMMIT & PUSH (Go)                                       │
│    - Create transition proof tarball                        │
│    - Commit with PASS-coordinated metadata                  │
│    - Push to remote repository                              │
│    - Update session state                                   │
└─────────────────────────────────────────────────────────────┘
```

---

## Key Features

### 1. Multi-Format Archive Support

**Supported Formats** (30+):
- **Tar variants**: `.tar`, `.tar.gz`, `.tgz`, `.tar.bz2`, `.tbz`, `.tar.xz`, `.txz`, `.tar.lz`, `.tar.lzma`, `.tar.zst`
- **Compressed**: `.gz`, `.bz2`, `.xz`, `.lz`, `.lzma`, `.zst`, `.Z`
- **Archives**: `.zip`, `.7z`, `.rar`, `.arj`, `.lha`, `.lzh`, `.cab`
- **Packages**: `.deb`, `.rpm`, `.apk`, `.jar`, `.war`, `.ear`
- **Images**: `.iso`, `.squashfs`, `.cpio`, `.shar`

**Detection**:
- Extension-based (fast)
- Magic byte analysis (robust, using `file` command)

### 2. Intelligent Argument Classification

**Phase 8**: Automatically detects argument types:

```bash
./sbmerge.sh \
  archive1.tar.gz \                      # 📦 Archive
  https://github.com/user/repo.git \     # 🌳 Git URL
  path:/some/local/dir \                 # 📁 Path
  git:user/repo \                        # 🌳 Git (short form)
```

**Classification Logic**:
- Archives: By extension + magic bytes
- Git URLs: Regex patterns for `https://`, `git@`, `git://`
- Local paths: `path:` prefix or filesystem existence check
- Relative paths: `./` or `../` prefixes

### 3. Session Management System

**Session State Includes**:
- Session name and identity (user@hostname)
- Clone configuration (path mode, base path, Git remote)
- Repository registry (unique repo ID)
- Processed archives list
- Pending archives list
- Prune patterns array

**Session Operations**:
```bash
save_session()           # Serialize state to .conf file
load_session()           # Restore state from .conf file
list_sessions()          # Show all available sessions
session_manager()        # Interactive session browser
```

**Session Files**: `.sbmerge_sessions/session_<name>.conf`

**Example Session**:
```bash
# Sandbox Merge Session: default
# Created: 2025-11-11 08:00:00
# Last Modified: 2025-11-11 08:15:30
# State: [active]
# Identity: 3src@4liod.3src.com → main-spectrum

SESSION_NAME='default'
SESSION_STATE='active'
CLONE_PATH_MODE='tmp'
GIT_CLONE_DIR='/tmp/sandbox_clone_001.main.000'
GIT_REMOTE='git@github.com:private/repo.git'

PROCESSED_ARCHIVES=(archive1.tar.gz archive2.tar.gz)
PENDING_ARCHIVES=(archive3.tar.gz)
PRUNE_PATTERNS=('*.log' '*.tmp' 'build/*')
```

### 4. Git Authentication Modes

**Supported Methods**:
1. **SSH with existing keys** (`~/.ssh/id_rsa`, `id_ed25519`)
2. **HTTPS with credentials** (username/password or token)
3. **Deploy keys** (session-scoped or persistent)
4. **Fallback generation** (creates temporary deploy key)

**SSH Key Management**:
- Automatic permission fixing (`chmod 700 ~/.ssh`, `chmod 600 keys`)
- Deploy key generation with `ssh-keygen`
- Instructions for adding keys to GitHub/GitLab

### 5. Conflict Resolution: Geometric Triangulation

**Three-Way Merge Strategy**:
```
Point A: Current repository state
Point B: New archive content
Point C: Common ancestor (or baseline)

Triangulate: Find optimal path A→B considering C
```

**Implementation**:
```bash
detect_three_way_conflicts()   # Identify A, B, C states
resolve_three_way_file()       # Interactive resolution per file
triangulate_merge()            # Execute geometric merge
```

**Conflict Types**:
- **Both modified**: User chooses A, B, or manual merge
- **Added in both**: Keep both or choose one
- **Deleted vs modified**: Keep modification or honor deletion

### 6. RDPATH Bidirectional Synchronization

**Phase 7**: Intelligent sync between external paths and Git repository

**Features**:
- **Smart additions**: New files from RDPATH → Git, new files from Git → RDPATH
- **Prune patterns**: Exclude files matching glob patterns
- **Manual deletion detection**: Suggest patterns for intentionally deleted files
- **Session restart workflow**: Re-extract with prune patterns applied visually

**Prune Pattern Management**:
```bash
matches_any_prune_pattern()      # Check if file matches pattern
suggest_prune_pattern()          # Auto-suggest pattern for deleted file
add_single_prune_pattern()       # Add pattern with user confirmation
rollback_patterns()              # Undo pattern additions
restart_session_with_pruning()   # Re-extract with visual pruning
```

**Pattern Strategies**:
1. Directory-based: `dir/*` (if file in directory)
2. Extension-based: `*.ext` (if file has extension)
3. Basename: `filename` (if specific filename)
4. Exact path: `path/to/file` (fallback)

---

## DCPR Transformation System

**DCPR**: Disk → Cone → Pliage → Roulement

Geometric transformation model for merge operations.

### Phase D: Disk (Collection)

**Purpose**: 2D disk projection - flatten 3D filesystem into manifests

**Operations**:
- Collect all files from sandbox
- Generate file listings
- Create initial manifests

**Visual**:
```
[Phase D] Collecting sources (2D disk projection)...
[Phase D] Flattening 3D file system into manifests...
```

### Phase C: Cone (Selection)

**Purpose**: Add temporal dimension - elevate to 3D cone

**Operations**:
- Add temporal/priority axis
- Prioritize merge candidates by conflict count
- Create conflict hierarchy

**Visual**:
```
[Phase C] Adding temporal dimension (cone elevation)...
[Phase C] Prioritizing merge candidates by conflict count...
```

### Phase P: Pliage (Manifest)

**Purpose**: Folding & stratification - create layered structure

**Operations**:
- Fold metadata into layers
- Create stratified merge manifest
- Organize by importance/conflict density

**Visual**:
```
[Phase P] Folding metadata into layers...
[Phase P] Creating stratified merge manifest...
```

### Phase R: Roulement (Execution)

**Purpose**: Rolling compression - helicoidal execution

**Operations**:
- Execute merge with geometric intelligence
- Roll files into archive structure
- Apply final transformations

**Visual**:
```
[Phase R] Rolling files into helicoidal archive...
[Phase R] Executing merge with geometric intelligence...
```

### DCPR Status Display

```
==========================================
DCPR TRANSFORMATION STATUS
==========================================
Current Phase: R

  Phase D - Disk (Collection)     ✓ COMPLETE  2025-11-11 08:00:15
  Phase C - Cone (Selection)      ✓ COMPLETE  2025-11-11 08:01:30
  Phase P - Pliage (Manifest)     ✓ COMPLETE  2025-11-11 08:02:45
  Phase R - Roulement (Execution) ✓ COMPLETE  2025-11-11 08:05:20
==========================================
```

---

## Phase System

### Phase 7: RDPATH Bidirectional Synchronization

**Purpose**: Sync external paths with repository

**Key Functions**:
- `matches_any_prune_pattern()` - Check file against patterns
- `suggest_prune_pattern()` - Auto-suggest pattern for file
- `add_single_prune_pattern()` - Add pattern interactively
- `restart_session_with_pruning()` - Re-extract with patterns

**Workflow**:
1. Detect files in RDPATH not in Git → Add to Git
2. Detect files in Git not in RDPATH → Add to RDPATH (or flag as deleted)
3. Detect manual deletions → Suggest prune patterns
4. Apply prune patterns → Visual feedback
5. Offer session restart → Re-extract without pruned files

### Phase 8: Intelligent Argument Interpretation

**Purpose**: Automatically classify and handle mixed arguments

**Supported Types**:
1. **Archives**: Auto-detect 30+ formats
2. **Git URLs**: `https://`, `git@`, `git://`, short form `user/repo`
3. **Local paths**: `path:` prefix or filesystem check
4. **Relative paths**: `./` or `../` prefix

**Functions**:
- `is_archive()` - Detect if file is archive (extension + magic bytes)
- `extract_universal()` - Extract any supported format
- `is_git_url()` - Detect Git URLs (various patterns)
- `normalize_git_url()` - Standardize Git URL format
- `classify_argument()` - Main classification dispatcher

**Early Classification** (line 3285):
- Runs BEFORE session selection
- Separates archives from Git URLs
- Sets `GIT_URL` if detected
- Populates `ARCHIVE_ARGS[]` and `GIT_URL_ARGS[]`

---

## Key Functions

### Session Management

```bash
save_session(name)
  # Serializes current state to .conf file
  # Includes: identity, clone config, repo registry, archives, patterns

load_session(file)
  # Restores state from .conf file
  # Sets all global variables

list_sessions()
  # Shows all available sessions with metadata
  # Displays: name, state, identity, last modified

session_manager()
  # Interactive TUI for session management
  # Operations: resume, rename, delete, merge, new
```

### Repository Registry

```bash
registry_init(dir)
  # Creates .registry directory in clone
  # Initializes repository metadata storage

registry_add_repo(id, path, type, metadata)
  # Adds repository entry to registry
  # Returns: repo_id

registry_get_repo(id)
  # Retrieves repository metadata by ID

registry_update_repo(id, field, value)
  # Updates specific field in registry

registry_update_access(id)
  # Updates last_accessed timestamp

registry_list_repos()
  # Lists all registered repositories

registry_remove_repo(id)
  # Removes repository from registry
```

### Clone Path Management

```bash
select_clone_path()
  # Interactive selection of clone location
  # Options: tmp (temporary), persist (permanent), custom

generate_clone_path(mode, base, session_name)
  # Generates clone directory path
  # Formats:
  #   tmp: /tmp/sandbox_clone_<id>.<session>.<seq>
  #   persist: <base>/sandbox/<session>-<timestamp>
  #   custom: user-specified path
```

### Conflict Resolution

```bash
detect_three_way_conflicts(repo_dir, sandbox_dir)
  # Identifies files in conflict
  # Returns: conflict_list[]

resolve_three_way_file(file, repo_path, sandbox_path, ancestor_path)
  # Interactive resolution for single file
  # Options: keep repo, keep sandbox, manual merge

triangulate_merge(repo_dir, sandbox_dir)
  # Executes full geometric merge
  # Uses triangulation algorithm
```

### Transition Proofs & PASS Coordination

```bash
locate_owns_script()
  # Finds owns.3src script in system
  # Searches: PATH, common locations, 1R/3SRC/

read_current_pass()
  # Reads current PASS value from owns.3src
  # Returns: PASS_LINEAR number

increment_pass()
  # Increments PASS value in owns.3src
  # Updates: owns.3src --increment

create_pass_coordinated_proof(from, to, operation)
  # Creates transition proof with PASS coordination
  # Format: proof_<from>_<to>_<timestamp>_PASS<n>.tar.gz

create_transition_proof(from, to, source, operation)
  # Creates tarball proof of state transition
  # Includes: before/after checksums, diff, metadata

calculate_state_checksum(dir)
  # Generates checksum of directory state
  # Uses: find + sort + md5sum

reconstruct_state_from_proofs(proof_dir)
  # Reconstructs state by applying proofs sequentially
  # Validates: checksums, continuity

list_transition_proofs()
  # Lists all available transition proofs
  # Shows: from→to, timestamp, size, status

pass_status()
  # Displays current PASS tracking status
  # Shows: current PASS, transition count, proofs
```

### Permutation Analysis

```bash
permutation_init()
  # Initializes permutation tracking
  # Creates .permutations directory

record_permutation(before_tree, after_tree, operation)
  # Records file permutation (addition/deletion/move)
  # Stores: tree diff, operation metadata

analyze_permutations()
  # Analyzes all recorded permutations
  # Identifies patterns, common operations

recommend_merge_path(conflicts)
  # Uses permutation history to suggest merge strategy
  # Returns: recommended actions

list_permutations()
  # Lists all recorded permutations with stats
```

---

## Integration Points

### 1. Integration with `smcompress.sh`

**Use Case**: Extract archives created by `smcompress.sh` and merge into Git

**Workflow**:
```bash
# Step 1: Create archive with smcompress.sh
./smcompress.sh --identity 3src --compress 56HR
# Output: 3src@4liod.3src.com_3src_3src_1_SM_SMART_20251111-035513.tar.gz

# Step 2: Extract and merge with sbmerge.sh
./sbmerge.sh \
  3src@4liod.3src.com_3src_3src_1_SM_SMART_20251111-035513.tar.gz \
  https://github.com/private/repo.git
```

**Archive Placement**:
- First archive (smcompress output) → Sandbox root
- Subsequent archives → `SPOKES/` hierarchy

**Identity Preservation**:
- smcompress identity (`3src`) → Git branch name
- Timestamp → Commit metadata
- PASS value → Transition proof naming

### 2. Integration with `owns.3src` (PASS Tracking)

**Purpose**: Coordinate PASS_LINEAR evolution with merge operations

**Functions**:
- `locate_owns_script()` - Find owns.3src in system
- `read_current_pass()` - Get current PASS value
- `increment_pass()` - Increment PASS after merge
- `create_pass_coordinated_proof()` - Include PASS in proof name

**PASS Coordination**:
```bash
# Before merge: PASS_LINEAR = 19
create_pass_coordinated_proof 19 20 merge

# Proof name: proof_19_20_20251111-081530_PASS20.tar.gz
# After merge: PASS_LINEAR = 20
```

### 3. Integration with `phase_option5.3src` (Temporal Orchestration)

**Potential**: Phase transition coordination with merge operations

**Current**: Not yet implemented, but designed for future integration

**Vision**:
- Map DCPR phases → 8-level hierarchy phases
- Coordinate temporal transitions with merge timing
- Use phase state for merge prioritization

### 4. Integration with RDPATH System

**Bidirectional Sync**:
- External paths (RDPATH) ↔ Git repository
- Smart addition in both directions
- Prune pattern application

**Workflow**:
```bash
# Set RDPATH environment variable
export RDPATH=/path/to/external/workspace

# Run sbmerge.sh
./sbmerge.sh archive.tar.gz

# Automatic sync:
# - New files in RDPATH → Added to Git
# - New files in Git → Copied to RDPATH
# - Deleted files → Prune pattern suggestion
```

---

## Usage Patterns

### Pattern 1: Single Archive Merge

```bash
# Extract archive and push to new repository
./sbmerge.sh my_project.tar.gz

# Prompts:
# 1. Git remote URL
# 2. Authentication method (SSH/HTTPS)
# 3. Conflict resolution (if any)
# 4. Confirmation before push
```

### Pattern 2: Multiple Archives (Hierarchical)

```bash
# First archive → root, others → SPOKES/
./sbmerge.sh \
  main_project.tar.gz \
  dependencies.tar.gz \
  documentation.tar.gz

# Result:
# SANDBOX/
# ├── (main_project contents)
# └── SPOKES/
#     ├── (dependencies contents)  # Second archive
#     └── documentation.tar.gz/
#         └── (documentation contents)  # Third+ archives
```

### Pattern 3: Session Resume

```bash
# First invocation - creates session
SESSION_NAME=mywork ./sbmerge.sh archive1.tar.gz
# ... work interrupted ...

# Resume session
SESSION_NAME=mywork ./sbmerge.sh --resume
# Session state restored, can add more archives
```

### Pattern 4: Git URL Direct Clone

```bash
# Clone Git repository without archive
./sbmerge.sh https://github.com/user/repo.git

# Creates local clone, ready for manual work
# Can add archives later with --resume
```

### Pattern 5: Mixed Arguments (Phase 8)

```bash
# Intelligent classification of multiple argument types
./sbmerge.sh \
  project.tar.gz \
  https://github.com/user/repo.git \
  path:/local/workspace \
  git:private/backups

# Auto-detects:
# - project.tar.gz → Archive (extract)
# - https://... → Git URL (clone)
# - path:/... → Local path (sync via RDPATH)
# - git:... → Git short form (normalize to full URL)
```

### Pattern 6: Prune Mode (Phase 7)

```bash
# Extract with visual pruning
./sbmerge.sh --prune-mode archive.tar.gz

# Workflow:
# 1. Shows files to be excluded by prune patterns
# 2. Visual feedback (crossed out or highlighted)
# 3. Confirmation before applying patterns
# 4. Session restart with cleaned extraction
```

### Pattern 7: Session Manager

```bash
# Open interactive session manager
SESSION_DIR=~/.sandbox_sessions ./sbmerge.sh

# Operations:
# - List all sessions
# - Resume selected session
# - Rename session
# - Delete session
# - Merge two sessions
# - Create new session
```

---

## Advanced Features

### 1. Permutation Tracking

**Purpose**: Analyze file movement patterns across merges

**Data Collected**:
- File additions: path, size, timestamp
- File deletions: path, last_seen
- File moves: old_path → new_path
- File renames: old_name → new_name

**Analysis**:
- Pattern detection (common move operations)
- Merge path recommendations (based on history)
- Conflict prediction (likely conflicts)

### 2. Transition Proof System

**Purpose**: Create verifiable audit trail of state transitions

**Proof Contents**:
- Before state checksum
- After state checksum
- Full diff (unified format)
- Operation metadata (source, operation type)
- PASS coordination (if owns.3src available)
- Timestamp and identity

**Proof Naming**: `proof_<from>_<to>_<timestamp>_PASS<n>.tar.gz`

**Reconstruction**: Can rebuild state by replaying proofs in sequence

### 3. Clone Path Modes

**Three modes for repository location**:

**Mode 1: `tmp` (Temporary)**
- Location: `/tmp/sandbox_clone_<id>.<session>.<seq>`
- Lifespan: Deleted after script exit (unless --keep-repo)
- Use case: One-time merges, testing

**Mode 2: `persist` (Permanent)**
- Location: `<base>/sandbox/<session>-<timestamp>`
- Lifespan: Permanent (user must delete manually)
- Use case: Long-term projects, multiple sessions

**Mode 3: `custom` (User-specified)**
- Location: User provides full path
- Lifespan: User-controlled
- Use case: Integration with existing workflows

### 4. Repository Registry

**Purpose**: Track multiple repositories per session

**Registry Structure**:
```
.registry/
├── repos.list          # List of repo IDs
└── <repo_id>.meta      # Metadata per repository
```

**Metadata Fields**:
- `repo_id`: Unique identifier
- `path`: Repository filesystem path
- `remote`: Git remote URL
- `type`: Repository type (git, archive, path)
- `created`: Creation timestamp
- `last_accessed`: Last access timestamp
- `state`: Current state (active, archived, etc.)

**Operations**:
- Add repository
- Update repository metadata
- List all repositories
- Remove repository
- Update last accessed time

### 5. Authentication Fallback Chain

**Strategy**: Try multiple auth methods until one succeeds

**Chain Order**:
1. **SSH with existing keys** (highest preference)
   - Check for `~/.ssh/id_rsa`, `id_ed25519`, etc.
   - Fix permissions if needed
   - Test Git connection

2. **Deploy key (persistent)**
   - Check for saved deploy keys
   - Offer to reuse existing key
   - Test Git connection

3. **Deploy key (session-scoped)**
   - Generate temporary key in sandbox
   - Provide instructions for adding to Git provider
   - Wait for user confirmation
   - Test Git connection

4. **HTTPS with credentials**
   - Prompt for username/password or token
   - Store in `.git-credentials` (session-scoped)
   - Test Git connection

5. **Manual setup**
   - User handles auth outside script
   - Script waits for confirmation
   - Test Git connection

**Fallback Trigger**: Each method tries 3 times before falling back

---

## Potential Improvements / Future Work

Based on the code analysis, here are areas for potential enhancement:

### 1. Integration with Tag-Based Scope System

**Opportunity**: Coordinate sbmerge.sh with smcompress.sh tag system

**Vision**:
```bash
# smcompress.sh creates archive with scope tags
./smcompress.sh --identity 3src --scope not-hidden:scripts/ --compress 56HR

# sbmerge.sh reads scope tags from archive manifest
./sbmerge.sh archive.tar.gz
# Auto-applies: scripts/ marked as not-hidden
# Respects: hidden paths excluded from merge
```

**Benefits**:
- Consistent scope configuration across archive creation and extraction
- Automatic prune pattern generation from scope tags
- Identity-bound configuration preserved through merge workflow

### 2. Enhanced DCPR Phase Integration

**Current**: DCPR phases are mostly visual (display only)

**Enhancement**: Make phases functional with specific operations

**Phase D (Disk)**:
- Generate manifest files
- Calculate file statistics
- Create baseline checksums

**Phase C (Cone)**:
- Build conflict priority queue
- Assign merge weights
- Create temporal ordering

**Phase P (Pliage)**:
- Generate stratified merge plan
- Create layer metadata
- Fold annotations into manifest

**Phase R (Roulement)**:
- Execute helicoidal compression
- Apply geometric transformations
- Generate transition proofs

### 3. PASS Coordination Enhancements

**Current**: Basic PASS reading and increment

**Enhancement**: Full PASS synchronization with owns.3src

**Features**:
- Automatic PASS increment after successful merge
- PASS validation before merge (prevent out-of-order operations)
- Dual PASS tracking (LINEAR + EPOCH) integration
- Transition proof naming with both PASS values

### 4. Session Merge Strategy

**Current**: Basic session listing and selection

**Enhancement**: Intelligent session merging

**Features**:
- Merge two sessions into one
- Conflict resolution between session states
- Combined prune patterns (union or intersection)
- Merged archive history

### 5. RDPATH Synchronization Improvements

**Current**: Basic bidirectional sync with prune patterns

**Enhancement**: Intelligent sync with conflict detection

**Features**:
- Three-way sync (RDPATH ↔ Sandbox ↔ Git)
- Automatic conflict resolution (based on timestamps)
- Selective sync (choose directories)
- Sync exclusion patterns (separate from prune patterns)

---

## Technical Notes

### Script Size & Complexity

- **Total lines**: 4,944
- **Functions**: 80+ distinct functions
- **Phases**: 2 main phases (7 and 8) + DCPR system
- **Dependencies**: bash 4.0+, git, tar, gzip, optional: tree, file, 7z, unzip, etc.

### Performance Characteristics

- **Archive extraction**: O(n) where n = archive size
- **Conflict detection**: O(m × n) where m = repo files, n = sandbox files
- **Session save/load**: O(k) where k = state size (small, fast)
- **Prune pattern matching**: O(p × f) where p = patterns, f = files

### Security Considerations

- **SSH keys**: Automatic permission fixing (700/600)
- **Deploy keys**: Session-scoped by default (deleted after use)
- **Credentials**: Stored in temporary `.git-credentials` (deleted after use)
- **Sandbox**: Temporary directory (cleaned up on exit)

### Error Handling

- `set -euo pipefail`: Fail fast on errors
- Trap cleanup on EXIT
- Validation at each stage
- User confirmation before destructive operations

---

## Conclusion

`sbmerge.sh` is a sophisticated tool for managing archive extraction, Git integration, and multi-session workflows. Its key strengths are:

1. **Flexibility**: Supports 30+ archive formats, multiple Git auth methods, various clone modes
2. **Session Management**: Full state preservation across invocations
3. **Conflict Resolution**: Geometric triangulation for intelligent merging
4. **RDPATH Integration**: Bidirectional sync with external paths
5. **Audit Trail**: Transition proofs for state reconstruction
6. **Extensibility**: Modular design with clear integration points

**Integration with 4liod Ecosystem**:
- Works seamlessly with smcompress.sh archives
- Coordinates with owns.3src for PASS tracking
- Designed for phase_option5.3src temporal orchestration (future)
- Supports dual SIACA classification (via manifest metadata)

**Recommended Use Cases**:
- Extracting and versioning smcompress.sh archives
- Managing multiple project versions in private repositories
- Coordinating workspace synchronization across machines
- Creating audit trails for file transitions
- Experimenting with merge strategies before committing

---

**Study Document Version**: 1.0
**Analyzed File**: `/var/www/3src/src/vendor/4liod/sbmerge.sh`
**Date**: 2025-11-11
**Analyst**: Claude (via engineering study request)
**Status**: ✅ Complete architectural analysis
