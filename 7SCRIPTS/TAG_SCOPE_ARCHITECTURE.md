# Tag-Based Scope Architecture for smcompress.sh

**Date**: 2025-11-11
**Status**: 🎯 **DESIGN PHASE**
**Principle**: Orthogonal --scope (WHAT) and --compress (WHEN)

---

## Problem Statement

### Current Limitations

1. **Conflated Semantics**: `--scope` is temporal (time windows), not configurational
2. **No Path Management**: Cannot mark directories as hidden/not-hidden per identity
3. **No Persistence**: Must specify paths repeatedly
4. **Limited Expressiveness**: Only time-based filtering, no semantic tags

### Example Problem

```bash
# Want to include scripts/ for identity "3src"
./smcompress.sh --first-run --identity 3src

# scripts/ NOT in skeleton! Must specify:
./smcompress.sh --first-run --identity 3src scripts/

# But then EVERY compress needs it:
./smcompress.sh --compress 56HR --identity 3src scripts/
# ↑ Tedious, error-prone
```

---

## Proposed Architecture

### Core Principle: Orthogonality

```
--scope      = WHAT to archive  (configuration, selection, topology)
--compress   = WHEN to archive  (temporal window, execution)
```

**Invariant**: `c² = constant` where `c` is scope configuration
- Scope remains stable (J=1/C solver)
- Compress varies temporally
- Orthogonal axes allow independent reasoning

### Three-Phase Workflow

```
1. Ready:  --initialize          (prepare skeleton, baseline)
2. Set:    --scope [tag:]/path   (configure inclusion/exclusion)
3. Go:     --compress 56HR       (execute with temporal filter)
```

---

## Tag System Design

### Tag Syntax

**Format**: `--scope <tag>:<path>`

**Special Cases**:
1. `--scope [tag:]` → Error (invalid, no path)
2. `--scope tag:` → Valid after date validation fails (empty path = root)
3. `--scope /path` → Error (no tag, ambiguous)
4. `--scope toggle:/path` → Valid (toggle hidden state)

### Tag Vocabulary

#### Core Tags (Phase 1)

| Tag | Purpose | Example |
|-----|---------|---------|
| `toggle:` | Toggle hidden/not-hidden state | `--scope toggle:scripts/` |
| `hidden:` | Mark as hidden (exclude from skeleton) | `--scope hidden:backups/` |
| `not-hidden:` | Mark as not-hidden (include in skeleton) | `--scope not-hidden:scripts/` |
| `show:` | Alias for `not-hidden:` | `--scope show:scripts/` |
| `hide:` | Alias for `hidden:` | `--scope hide:backups/` |

#### Extended Tags (Phase 2)

| Tag | Purpose | Example |
|-----|---------|---------|
| `sandbox:` | Temporary inclusion (this run only) | `--scope sandbox:test/` |
| `archive:` | Pre-archive validation | `--scope archive:release.tar.gz` |
| `encrypt:` | Mark for encryption | `--scope encrypt:secrets/` |
| `priority:` | Compression priority | `--scope priority:critical/` |

#### Future Tags (Phase 3)

| Tag | Purpose | Example |
|-----|---------|---------|
| `pathway:` | Braid archives across identities | `--scope pathway:shared/` |
| `mirror:` | Multi-identity mirroring | `--scope mirror:3src,4liod` |
| `link:` | Symbolic linking strategy | `--scope link:reference/` |
| `delta:` | Delta compression | `--scope delta:incremental/` |

### Parsing Logic

```bash
parse_scope_tag() {
  local arg="$1"

  # Check for tag separator
  if [[ ! "$arg" =~ : ]]; then
    # No tag, try date validation
    if is_valid_time_scope "$arg"; then
      echo "time:$arg"
      return 0
    else
      echo "[error] Invalid scope (no tag, not time): $arg"
      return 1
    fi
  fi

  # Extract tag and path
  local tag="${arg%%:*}"
  local path="${arg#*:}"

  # Validate tag
  if [[ "$tag" == "[tag]" ]]; then
    echo "[error] Literal '[tag:]' is invalid (placeholder syntax)"
    return 1
  fi

  # Check if valid tag
  case "$tag" in
    toggle|hidden|not-hidden|show|hide|sandbox|archive|encrypt|priority|pathway|mirror|link|delta)
      echo "tag:$tag:$path"
      return 0
      ;;
    *)
      # Unknown tag, try as time scope with colon
      if is_valid_time_scope "$arg"; then
        echo "time:$arg"
        return 0
      else
        echo "[error] Unknown tag: $tag (in $arg)"
        return 1
      fi
      ;;
  esac
}
```

---

## Human@Machine Configuration

### Scope Tracking Per Identity

**File**: `SM_SCOPE_CONFIG.human@machine` (identity-specific section)

```ini
# Scope configuration for identity: 3src
# Updated: 2025-11-11 03:30:00

[MACHINE_SCOPE_PATHS_3src]
not-hidden: scripts/
not-hidden: vendor/4liod/
hidden: tmp/
hidden: backups/
sandbox: test-fixtures/  # temporary, this run only
priority: CORE/          # always include

[MACHINE_SCOPE_METADATA_3src]
last_toggle: 2025-11-11 03:25:00
paths_modified: 4
scope_generation: 3

[HUMAN_SCOPE_NOTES_3src]
  - 2025-11-11: Added scripts/ as not-hidden (contains merge system)
  - 2025-11-11: Added vendor/4liod/ as not-hidden (sbmerge.sh location)
  - 2025-11-08: Hidden tmp/ and backups/ (transient data)
```

### Persistence Strategy

**Key principle**: Scope configuration is **identity-bound** and **persistent**

```bash
# First time: mark scripts/ as not-hidden
./smcompress.sh --identity 3src --scope not-hidden:scripts/

# Writes to SM_SCOPE_CONFIG.human@machine:
# [MACHINE_SCOPE_PATHS_3src]
# not-hidden: scripts/

# Future compressions: scripts/ automatically included
./smcompress.sh --identity 3src --compress 56HR
# ↑ scripts/ included without re-specifying!
```

---

## Implementation Design

### Phase 1: Core Tag System (Immediate)

#### 1.1 Parse Tag Arguments

**Function**: `parse_scope_arguments()`

```bash
parse_scope_arguments() {
  local -a scope_tags=()
  local -a scope_time=()

  for arg in "$@"; do
    local result=$(parse_scope_tag "$arg")
    local type="${result%%:*}"

    case "$type" in
      tag)
        scope_tags+=("$result")
        ;;
      time)
        local time_spec="${result#time:}"
        scope_time+=("$time_spec")
        ;;
      *)
        echo "[error] Invalid scope: $arg"
        return 1
        ;;
    esac
  done

  # Apply tag operations (configuration)
  for tag_spec in "${scope_tags[@]}"; do
    apply_scope_tag "$tag_spec"
  done

  # Apply time operations (temporal filter)
  for time_spec in "${scope_time[@]}"; do
    apply_time_scope "$time_spec"
  done
}
```

#### 1.2 Apply Tag Operations

**Function**: `apply_scope_tag()`

```bash
apply_scope_tag() {
  local tag_spec="$1"
  # Format: tag:TAGNAME:PATH

  local tag="${tag_spec#tag:}"
  local tag_name="${tag%%:*}"
  local path="${tag#*:}"

  # Normalize path
  path=$(normalize_path "$path")

  case "$tag_name" in
    toggle)
      toggle_hidden_state "$path"
      ;;
    hidden|hide)
      mark_hidden "$path"
      ;;
    not-hidden|show)
      mark_not_hidden "$path"
      ;;
    sandbox)
      mark_sandbox "$path"
      ;;
    priority)
      mark_priority "$path"
      ;;
    *)
      echo "[warn] Unimplemented tag: $tag_name"
      ;;
  esac

  # Persist to human@machine file
  persist_scope_config "$tag_name" "$path"
}
```

#### 1.3 Toggle Hidden State

**Function**: `toggle_hidden_state()`

```bash
toggle_hidden_state() {
  local path="$1"

  # Check current state in config
  if is_marked_hidden "$path"; then
    echo "[scope] Toggling $path: hidden → not-hidden"
    mark_not_hidden "$path"
  elif is_marked_not_hidden "$path"; then
    echo "[scope] Toggling $path: not-hidden → hidden"
    mark_hidden "$path"
  else
    # No explicit marking, check if in skeleton
    if is_in_skeleton "$path"; then
      echo "[scope] Toggling $path: (implicit not-hidden) → hidden"
      mark_hidden "$path"
    else
      echo "[scope] Toggling $path: (implicit hidden) → not-hidden"
      mark_not_hidden "$path"
    fi
  fi
}
```

#### 1.4 Persist Configuration

**Function**: `persist_scope_config()`

```bash
persist_scope_config() {
  local tag="$1"
  local path="$2"

  local config_file="SM_SCOPE_CONFIG.human@machine"
  local section="[MACHINE_SCOPE_PATHS_${IDENTITY_TAG}]"

  # Ensure section exists
  if ! grep -q "^${section}$" "$config_file" 2>/dev/null; then
    echo "" >> "$config_file"
    echo "$section" >> "$config_file"
  fi

  # Add or update entry
  # Remove old entries for this path
  sed -i "/^${section}$/,/^\[/{ /^[^[]*: ${path//\//\\/}$/d; }" "$config_file"

  # Add new entry
  sed -i "/^${section}$/a ${tag}: ${path}" "$config_file"

  echo "[scope] Persisted: $tag:$path (identity: $IDENTITY_TAG)"
}
```

#### 1.5 Load Scope Configuration

**Function**: `load_scope_config()`

```bash
load_scope_config() {
  local config_file="SM_SCOPE_CONFIG.human@machine"
  local section="[MACHINE_SCOPE_PATHS_${IDENTITY_TAG}]"

  [[ ! -f "$config_file" ]] && return 0

  local in_section=0
  while IFS= read -r line; do
    # Check section start
    if [[ "$line" == "$section" ]]; then
      in_section=1
      continue
    fi

    # Check section end
    if [[ "$line" =~ ^\[ ]]; then
      in_section=0
      continue
    fi

    # Parse entries in section
    if [[ $in_section -eq 1 && "$line" =~ ^([^:]+):[[:space:]]*(.+)$ ]]; then
      local tag="${BASH_REMATCH[1]}"
      local path="${BASH_REMATCH[2]}"

      # Apply configuration
      case "$tag" in
        not-hidden|show)
          declare -g -A SCOPE_NOT_HIDDEN
          SCOPE_NOT_HIDDEN["$path"]=1
          ;;
        hidden|hide)
          declare -g -A SCOPE_HIDDEN
          SCOPE_HIDDEN["$path"]=1
          ;;
        sandbox)
          declare -g -A SCOPE_SANDBOX
          SCOPE_SANDBOX["$path"]=1
          ;;
        priority)
          declare -g -A SCOPE_PRIORITY
          SCOPE_PRIORITY["$path"]=1
          ;;
      esac
    fi
  done < "$config_file"

  echo "[scope] Loaded configuration for identity: $IDENTITY_TAG"
  echo "[scope]   not-hidden: ${#SCOPE_NOT_HIDDEN[@]} paths"
  echo "[scope]   hidden: ${#SCOPE_HIDDEN[@]} paths"
  echo "[scope]   sandbox: ${#SCOPE_SANDBOX[@]} paths"
  echo "[scope]   priority: ${#SCOPE_PRIORITY[@]} paths"
}
```

---

## Usage Examples

### Example 1: Mark scripts/ as Not-Hidden

```bash
# First time: configure scope
./smcompress.sh --identity 3src --scope not-hidden:scripts/

# Output:
[scope] Toggling scripts/: (implicit hidden) → not-hidden
[scope] Persisted: not-hidden:scripts/ (identity: 3src)

# File: SM_SCOPE_CONFIG.human@machine
[MACHINE_SCOPE_PATHS_3src]
not-hidden: scripts/
```

### Example 2: Toggle Hidden State

```bash
# Toggle on
./smcompress.sh --identity 3src --scope toggle:backups/
[scope] Toggling backups/: (implicit not-hidden) → hidden

# Toggle off
./smcompress.sh --identity 3src --scope toggle:backups/
[scope] Toggling backups/: hidden → not-hidden
```

### Example 3: Compress with Persisted Configuration

```bash
# Configuration persisted from Example 1
./smcompress.sh --identity 3src --compress 56HR

# Output:
[scope] Loaded configuration for identity: 3src
[scope]   not-hidden: 1 paths (scripts/)
[info] Including scripts/ (marked as not-hidden)
[info] Archivage rapide via manifeste...
# scripts/ automatically included!
```

### Example 4: Combine Tag and Time Scopes

```bash
# Add scripts/, then compress last 6 hours
./smcompress.sh --identity 3src \
  --scope not-hidden:scripts/ \
  --scope 6HR \
  --compress

# Result:
# 1. scripts/ marked as not-hidden (persisted)
# 2. Time scope 6HR applied (files modified in last 6 hours)
# 3. Compression includes scripts/ files from last 6 hours
```

### Example 5: Sandbox (Temporary Inclusion)

```bash
# Include test/ ONLY for this run (not persisted)
./smcompress.sh --identity 3src \
  --scope sandbox:test/ \
  --compress ALL

# test/ included in this archive
# But NOT persisted to config

# Next run:
./smcompress.sh --identity 3src --compress ALL
# test/ NOT included (was sandbox-only)
```

### Example 6: Priority Paths (Always Include)

```bash
# Mark CORE/ as priority (always include, even if unchanged)
./smcompress.sh --identity 3src --scope priority:CORE/

# Future compressions:
./smcompress.sh --identity 3src --compress 56HR
# CORE/ always included, even if no changes in 56HR
```

---

## Orthogonality Verification

### Independent Axes

```
Axis 1: --scope (WHAT)
  • Configurational
  • Persistent per identity
  • Semantic (tags express intent)
  • Topology-defining (what's in the universe)

Axis 2: --compress (WHEN)
  • Temporal
  • Transient (per invocation)
  • Time-based (windows, intervals)
  • Filter-applying (subset of universe)
```

### Invariant: c² = constant

**Interpretation**:
- `c` = scope configuration (set of included/excluded paths)
- `c²` = configuration space (stable topology)
- `J=1/C` solver = compression operates within fixed configuration

**Meaning**: Scope defines a stable **universe** of files; compression selects a temporal **subset** of that universe.

### Mathematical Model

```
U = Universe of files (all files on disk)
S = Scope configuration (included paths)
T = Time window (compress filter)

Archive = S ∩ T
  where:
    S ⊆ U (scope selects subset of universe)
    T is time-based filter
    S ∩ T = files in scope AND in time window
```

**Orthogonality**: Changing S doesn't affect T, and vice versa.

---

## Three-Phase Workflow Details

### Phase 1: Ready (--initialize)

**Purpose**: Establish baseline, prepare skeleton

```bash
./smcompress.sh --identity 3src --initialize

# Actions:
1. Scan disk (full discovery)
2. Build skeleton (index all files)
3. Create baseline manifest
4. Initialize scope config (empty or defaults)

# Result:
- SM_SKELETON_3src.tsv (skeleton)
- SM_3src.tsv (manifest)
- SM_SCOPE_CONFIG.human@machine (scope config)
```

### Phase 2: Set (--scope)

**Purpose**: Configure WHAT to archive

```bash
./smcompress.sh --identity 3src \
  --scope not-hidden:scripts/ \
  --scope hidden:tmp/ \
  --scope priority:CORE/

# Actions:
1. Load existing scope config
2. Apply tag operations (mark paths)
3. Persist to SM_SCOPE_CONFIG.human@machine
4. Update skeleton annotations

# Result:
- Scope configuration updated
- No archive created (configuration only)
```

### Phase 3: Go (--compress)

**Purpose**: Execute compression with WHEN filter

```bash
./smcompress.sh --identity 3src --compress 56HR

# Actions:
1. Load scope config (WHAT)
2. Apply time filter (WHEN)
3. Compute intersection (S ∩ T)
4. Create archive

# Result:
- Archive created with:
  • scripts/ (from scope: not-hidden)
  • CORE/ (from scope: priority)
  • Files modified in last 56HR (from compress: time)
```

---

## Future Extensions

### Pathway Braiding (Phase 4)

**Concept**: Link archives across identities

```bash
# Identity "3src" shares with "4liod"
./smcompress.sh --identity 3src \
  --scope pathway:shared/ \
  --scope mirror:3src,4liod

# Actions:
1. Mark shared/ as pathway
2. Configure mirroring between identities
3. On compress: create symlinks or hardlinks
4. Build unified mirror from all archives

# Result:
- Archives can be braided (reconstructed from multiple identities)
- Shared paths deduplicated across identities
- Unified mirror = union of all identity archives
```

### Delta Compression (Phase 5)

**Concept**: Incremental archives relative to baseline

```bash
./smcompress.sh --identity 3src \
  --scope delta:incremental/ \
  --compress

# Actions:
1. Compare with baseline archive
2. Only include changed files
3. Store deltas (binary diffs)
4. Reference baseline in manifest

# Result:
- Smaller archives (only changes)
- Baseline + deltas = full reconstruction
```

---

## Implementation Roadmap

### Milestone 1: Core Tag System (Week 1)
- [ ] Parse tag syntax (toggle:, hidden:, not-hidden:)
- [ ] Implement tag operations
- [ ] Persist to SM_SCOPE_CONFIG.human@machine
- [ ] Load scope config on startup
- [ ] Apply scope filters to skeleton

### Milestone 2: Integration (Week 2)
- [ ] Integrate with existing --compress logic
- [ ] Orthogonality verification
- [ ] Three-phase workflow (Ready-Set-Go)
- [ ] Testing with real archives

### Milestone 3: Extended Tags (Week 3)
- [ ] Implement sandbox: (temporary inclusion)
- [ ] Implement priority: (always include)
- [ ] Implement archive: (pre-validation)
- [ ] Documentation and examples

### Milestone 4: Future Extensions (Week 4+)
- [ ] Pathway braiding design
- [ ] Mirror multi-identity support
- [ ] Delta compression prototype
- [ ] Encryption tagging

---

## Testing Strategy

### Test 1: Tag Parsing

```bash
# Valid tags
assert_parse "toggle:scripts/" == "tag:toggle:scripts/"
assert_parse "hidden:tmp/" == "tag:hidden:tmp/"
assert_parse "not-hidden:CORE/" == "tag:not-hidden:CORE/"

# Invalid tags
assert_error "[tag:]"
assert_error "/path/without/tag"

# Time scopes (fallback)
assert_parse "56HR" == "time:56HR"
assert_parse "6HR" == "time:6HR"
```

### Test 2: Scope Persistence

```bash
# Mark as not-hidden
./smcompress.sh --identity test --scope not-hidden:scripts/

# Verify in config
assert_in_file "SM_SCOPE_CONFIG.human@machine" "not-hidden: scripts/"

# Reload and verify
./smcompress.sh --identity test --compress ALL

# Verify scripts/ included
assert_in_archive "scripts/"
```

### Test 3: Orthogonality

```bash
# Set scope (configuration)
./smcompress.sh --identity test --scope not-hidden:scripts/

# Compress with different time windows
./smcompress.sh --identity test --compress 1HR
./smcompress.sh --identity test --compress 56HR
./smcompress.sh --identity test --compress ALL

# Verify: scripts/ in all archives (scope constant)
# But content varies (time filter changes)
```

---

## Conclusion

This tag-based scope architecture provides:

1. **Orthogonality**: Clear separation between WHAT (scope) and WHEN (compress)
2. **Persistence**: Scope configuration persisted per identity
3. **Expressiveness**: Rich tag vocabulary for semantic operations
4. **Extensibility**: Future-proof for pathway braiding, delta compression
5. **Invariant**: c² constant (stable configuration space)

**Three-phase workflow** (Ready-Set-Go) provides clear mental model for users and systematic execution for the system.

**Next step**: Implement Milestone 1 (core tag system) with parsing, persistence, and basic operations (toggle, hidden, not-hidden).

---

**Architecture designed**: 2025-11-11
**Status**: Ready for implementation
**Complexity**: ~500 lines of code (Phase 1)
**Impact**: Fundamental enhancement to smcompress.sh semantics
