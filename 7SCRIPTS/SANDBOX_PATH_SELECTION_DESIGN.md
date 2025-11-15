# Sandbox Merge: Custom Path Selection & Repository Registry

**Date:** 2025-11-09
**Purpose:** Design document for adding custom clone path selection with /tmp mirroring and multi-repository registry
**Status:** Design Phase

---

## 🎯 Requirements

Based on user feedback:

1. **Path Selection**: Three-form interface helping users configure custom paths
2. **3src Integration**: Execute `3src go go` and integrate with do.3src for automatic RDPATH resolution
3. **Path Structure**: `$RDPATH/${RPATH[current_environment]}/sandbox/session-<name>/repo-<gen>.<div>.<ver>`
4. **Repository Registry**: Separate tracking for multiple repositories across sessions
5. **Automatic RDPATH**: Relax RDPATH automatically based on execution environment

---

## 📊 Architecture Overview

### 1. Repository Registry System

**File**: `.sbmerge_registry/repos.registry`

```bash
# Repository Registry Format
# repo_id|remote_url|clone_base_path|session_name|created|last_accessed

4liod-main|git@github.com:4liod/4liod.git|/var/www/3src/src/vendor/4liod/sandbox/session-default|default|2025-11-09T10:00:00|2025-11-09T15:30:00
myproject-dev|git@github.com:user/myproject.git|/var/www/3src/src/vendor/4liod/sandbox/session-myproj|myproj|2025-11-09T11:00:00|2025-11-09T14:20:00
```

**Registry Functions**:
- `registry_init()`: Create registry file if missing
- `registry_add_repo()`: Add new repository entry
- `registry_get_repo()`: Fetch repository by ID or remote
- `registry_list_repos()`: List all tracked repositories
- `registry_update_access()`: Update last_accessed timestamp
- `registry_remove_repo()`: Remove repository entry

### 2. Path Selection Interface

**Three-form approach**:

```
┌──────────────────────────────────────────────────────┐
│ SANDBOX CLONE PATH CONFIGURATION                     │
├──────────────────────────────────────────────────────┤
│                                                       │
│ Select clone path configuration:                     │
│                                                       │
│ [1] Auto (3src ecosystem) - RECOMMENDED              │
│     → Uses $RDPATH with automatic discovery          │
│     → Path: $RDPATH/sandbox/session-<name>/repo-*    │
│                                                       │
│ [2] Custom base directory                            │
│     → Specify custom base path                       │
│     → Path: /custom/path/sandbox/session-<name>/...  │
│                                                       │
│ [3] Traditional /tmp (current behavior)              │
│     → Uses /tmp/sandbox_repo.XXXXXX                  │
│     → Temporary, cleaned on reboot                   │
│                                                       │
│ Choice [1-3]: _                                      │
└──────────────────────────────────────────────────────┘
```

### 3. Path Structure Components

**Pattern**: `${BASE}/${ENVIRONMENT}/sandbox/session-${SESSION_NAME}/repo-${GEN}.${DIV}.${VER}`

- **BASE**: `$RDPATH` or custom path
- **ENVIRONMENT**: `${RPATH[current]}` - detected from 3src context
- **SESSION_NAME**: Session identifier (e.g., "default", "feature-auth")
- **GEN**: Generation counter (increments per session restart)
- **DIV**: Division/branch identifier (derived from git branch)
- **VER**: Version counter (increments per archive merge)

**Example paths**:
```bash
# Auto mode (3src ecosystem)
/var/www/3src/src/vendor/4liod/sandbox/session-default/repo-001.main.000

# Custom base
/home/user/projects/sandbox/session-myproject/repo-001.feature-auth.002

# Traditional /tmp
/tmp/sandbox_repo.xyz123
```

### 4. RDPATH Integration

**Detection sequence**:

1. Check if running under `3src` environment
2. Source `/var/www/3src/src/vendor/4liod/3src~` to initialize RDPATH
3. If RDPATH unset, try common locations:
   - `/var/www/3src/src/vendor/4liod`
   - `/usr/src/3src`
   - `/home/$USER/4liod`
4. Fallback to current directory if nothing found

**Environment detection**:

```bash
detect_3src_environment() {
  # Check if we're in a 3src execution context
  if [[ -n "${RUN:-}" ]] && [[ "$RUN" == "3src" ]]; then
    echo "3src"
    return 0
  fi

  # Check if RDPATH is already set
  if [[ -n "${RDPATH:-}" ]]; then
    echo "${RDPATH}"
    return 0
  fi

  # Try to source 3src environment
  if [[ -f "/var/www/3src/src/vendor/4liod/3src~" ]]; then
    source "/var/www/3src/src/vendor/4liod/3src~" 2>/dev/null || true
    if [[ -n "${RDPATH:-}" ]]; then
      echo "${RDPATH}"
      return 0
    fi
  fi

  # Fallback detection
  for path in "/var/www/3src/src/vendor/4liod" "/usr/src/3src" "$HOME/4liod"; do
    if [[ -d "$path" ]]; then
      echo "$path"
      return 0
    fi
  done

  echo "$(pwd)"
  return 1
}
```

---

## 🔧 Implementation Plan

### Phase 1: Repository Registry

**File**: `scripts/sbmerge.sh` additions

```bash
# Repository registry configuration
REGISTRY_DIR="${REGISTRY_DIR:-$PWD/.sbmerge_registry}"
REGISTRY_FILE="$REGISTRY_DIR/repos.registry"

# Initialize registry
registry_init() {
  mkdir -p "$REGISTRY_DIR"
  if [[ ! -f "$REGISTRY_FILE" ]]; then
    cat > "$REGISTRY_FILE" <<'EOF'
# Sandbox Merge Repository Registry
# Format: repo_id|remote_url|clone_base_path|session_name|created|last_accessed
EOF
  fi
}

# Add repository to registry
registry_add_repo() {
  local repo_id="$1"
  local remote_url="$2"
  local clone_base_path="$3"
  local session_name="$4"
  local timestamp=$(date '+%Y-%m-%dT%H:%M:%S')

  # Check if repo already exists
  if registry_get_repo "$repo_id" >/dev/null 2>&1; then
    echo "[warn] Repository '$repo_id' already in registry, updating..."
    registry_update_repo "$repo_id" "$clone_base_path" "$session_name"
    return 0
  fi

  echo "$repo_id|$remote_url|$clone_base_path|$session_name|$timestamp|$timestamp" >> "$REGISTRY_FILE"
  echo "[info] Added repository to registry: $repo_id"
}

# Get repository entry
registry_get_repo() {
  local search_key="$1"  # Can be repo_id or remote_url

  if [[ ! -f "$REGISTRY_FILE" ]]; then
    return 1
  fi

  # Search by repo_id (column 1) or remote_url (column 2)
  grep -E "^${search_key}\||[|]${search_key}[|]" "$REGISTRY_FILE" 2>/dev/null || return 1
}

# Update repository access time
registry_update_access() {
  local repo_id="$1"
  local timestamp=$(date '+%Y-%m-%dT%H:%M:%S')

  if [[ ! -f "$REGISTRY_FILE" ]]; then
    return 1
  fi

  # Update last_accessed (6th column)
  awk -F'|' -v id="$repo_id" -v ts="$timestamp" \
    'BEGIN{OFS="|"} $1==id {$6=ts} 1' "$REGISTRY_FILE" > "$REGISTRY_FILE.tmp"
  mv "$REGISTRY_FILE.tmp" "$REGISTRY_FILE"
}

# List all repositories
registry_list_repos() {
  if [[ ! -f "$REGISTRY_FILE" ]]; then
    echo "[info] No repository registry found"
    return 1
  fi

  echo "=========================================="
  echo "REGISTERED REPOSITORIES"
  echo "=========================================="

  local idx=1
  while IFS='|' read -r repo_id remote_url clone_path session created accessed; do
    # Skip comments and empty lines
    [[ "$repo_id" =~ ^# ]] && continue
    [[ -z "$repo_id" ]] && continue

    local status="✓"
    [[ ! -d "$clone_path" ]] && status="✗ (missing)"

    printf "[%d] %s\n" "$idx" "$repo_id"
    printf "    Remote:  %s\n" "$remote_url"
    printf "    Path:    %s %s\n" "$clone_path" "$status"
    printf "    Session: %s\n" "$session"
    printf "    Created: %s | Last: %s\n" "$created" "$accessed"
    echo

    idx=$((idx + 1))
  done < "$REGISTRY_FILE"
}
```

### Phase 2: Path Selection Interface

```bash
# Path selection configuration
CLONE_PATH_MODE="${CLONE_PATH_MODE:-auto}"  # auto|custom|tmp
CLONE_BASE_PATH=""  # Set by path selection

# Detect 3src environment and RDPATH
detect_3src_environment() {
  # Implementation as shown above
  ...
}

# Prompt for path selection
select_clone_path() {
  echo "=========================================="
  echo "SANDBOX CLONE PATH CONFIGURATION"
  echo "=========================================="
  echo
  echo "Select clone path configuration:"
  echo
  echo "[1] Auto (3src ecosystem) - RECOMMENDED"
  echo "    → Uses \$RDPATH with automatic discovery"

  local detected_rdpath=$(detect_3src_environment)
  if [[ -n "$detected_rdpath" ]] && [[ "$detected_rdpath" != "$(pwd)" ]]; then
    echo "    → Detected: $detected_rdpath"
  else
    echo "    → Will search for 3src environment"
  fi
  echo
  echo "[2] Custom base directory"
  echo "    → Specify custom base path"
  echo
  echo "[3] Traditional /tmp (current behavior)"
  echo "    → Uses /tmp/sandbox_repo.XXXXXX"
  echo "    → Temporary, cleaned on reboot"
  echo

  local choice
  read -rp "Choice [1-3, default=1]: " choice
  choice=${choice:-1}

  case "$choice" in
    1)
      CLONE_PATH_MODE="auto"
      CLONE_BASE_PATH=$(detect_3src_environment)
      echo "[info] Using auto mode: $CLONE_BASE_PATH"
      ;;
    2)
      CLONE_PATH_MODE="custom"
      read -rp "Enter custom base path: " CLONE_BASE_PATH
      # Expand tilde and validate
      CLONE_BASE_PATH="${CLONE_BASE_PATH/#\~/$HOME}"
      if [[ ! -d "$CLONE_BASE_PATH" ]]; then
        read -rp "Path doesn't exist. Create it? [Y/n]: " create
        if [[ ! "$create" =~ ^[Nn] ]]; then
          mkdir -p "$CLONE_BASE_PATH" || {
            echo "[error] Failed to create directory: $CLONE_BASE_PATH"
            exit 1
          }
        else
          echo "[error] Cannot proceed without valid base path"
          exit 1
        fi
      fi
      echo "[info] Using custom base: $CLONE_BASE_PATH"
      ;;
    3)
      CLONE_PATH_MODE="tmp"
      CLONE_BASE_PATH="/tmp"
      echo "[info] Using traditional /tmp mode"
      ;;
    *)
      echo "[error] Invalid choice: $choice"
      exit 1
      ;;
  esac
}
```

### Phase 3: Path Generation

```bash
# Generate structured clone path
generate_clone_path() {
  local session_name="$1"
  local base_path="$2"
  local mode="$3"

  if [[ "$mode" == "tmp" ]]; then
    # Traditional /tmp behavior
    mktemp -d "${TMPDIR:-/tmp}/sandbox_repo.XXXXXX"
    return 0
  fi

  # Structured path generation
  local environment="vendor/4liod"  # Default, can be detected from context

  # Detect current git branch for DIV component
  local current_branch="main"
  if git rev-parse --git-dir >/dev/null 2>&1; then
    current_branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "main")
  fi

  # Get generation number (how many times session restarted)
  local gen_counter=1
  local session_dir="$base_path/sandbox/session-${session_name}"
  if [[ -d "$session_dir" ]]; then
    # Count existing repo-* directories
    local existing=$(find "$session_dir" -maxdepth 1 -name "repo-*" -type d 2>/dev/null | wc -l)
    gen_counter=$((existing + 1))
  fi

  # Version starts at 0 (increments per archive merge)
  local version=0

  # Generate path
  local repo_dir=$(printf "%s/sandbox/session-%s/repo-%03d.%s.%03d" \
    "$base_path" \
    "$session_name" \
    "$gen_counter" \
    "$current_branch" \
    "$version")

  # Create directory structure
  mkdir -p "$repo_dir" || {
    echo "[error] Failed to create clone directory: $repo_dir"
    return 1
  }

  echo "$repo_dir"
}
```

### Phase 4: Session File Updates

Update session file format to include new fields:

```bash
# In save_session():
cat > "$session_file" <<EOF
# Sandbox Merge Session: $session_name
# Created: $(date '+%Y-%m-%d %H:%M:%S')
# Last Modified: $(date '+%Y-%m-%d %H:%M:%S')
# State: [$SESSION_STATE]
# Identity: ${SESSION_IDENTITY_USER}@${SESSION_IDENTITY_SERVER}${SESSION_IDENTITY_SPECTRUM:+ → $SESSION_IDENTITY_SPECTRUM}

SESSION_NAME='$session_name'
SESSION_STATE='$SESSION_STATE'
SESSION_IDENTITY_USER='$SESSION_IDENTITY_USER'
SESSION_IDENTITY_SERVER='$SESSION_IDENTITY_SERVER'
SESSION_IDENTITY_SPECTRUM='${SESSION_IDENTITY_SPECTRUM:-}'

# Clone configuration
CLONE_PATH_MODE='$CLONE_PATH_MODE'
CLONE_BASE_PATH='$CLONE_BASE_PATH'
GIT_CLONE_DIR='$GIT_CLONE_DIR'
GIT_REMOTE='${GIT_REMOTE:-}'
AUTH_MODE='${AUTH_MODE:-}'
AUTH_REMOTE='${AUTH_REMOTE:-}'

# Repository registry
REPO_ID='${REPO_ID:-}'

PROCESSED_ARCHIVES=($processed_archives_serialized)
PENDING_ARCHIVES=($pending_archives_serialized)
PRUNE_PATTERNS=($patterns_serialized)
EOF
```

### Phase 5: Integration Points

**Where to insert path selection**:

Location in script: **Before line 1968** (before `GIT_CLONE_DIR=$(mktemp -d ...)`)

```bash
# Around line 1965, after authentication setup:

echo "[DEBUG] Authentication variables validated successfully"

# NEW: Initialize repository registry
registry_init

# NEW: Path selection interface (only if not resumed)
if [[ "$RESUMED" -eq 0 ]]; then
  select_clone_path
fi

# NEW: Generate structured clone path
echo "[DEBUG] Creating GIT_CLONE_DIR..."
if [[ "$CLONE_PATH_MODE" == "tmp" ]]; then
  GIT_CLONE_DIR=$(mktemp -d "${TMPDIR:-/tmp}/sandbox_repo.XXXXXX")
else
  GIT_CLONE_DIR=$(generate_clone_path "$SESSION_NAME" "$CLONE_BASE_PATH" "$CLONE_PATH_MODE")
fi

if [[ -z "$GIT_CLONE_DIR" || ! -d "$GIT_CLONE_DIR" ]]; then
  echo "[error] Failed to create clone directory" >&2
  exit 1
fi
echo "[DEBUG] GIT_CLONE_DIR created: $GIT_CLONE_DIR"

# NEW: Add to repository registry
REPO_ID="${SESSION_NAME}-$(basename "$GIT_CLONE_DIR")"
registry_add_repo "$REPO_ID" "$GIT_REMOTE" "$GIT_CLONE_DIR" "$SESSION_NAME"

# Continue with existing code...
```

---

## 🔍 Testing Strategy

### Test Case 1: Auto Mode (3src ecosystem)
```bash
# With RDPATH set
RDPATH=/var/www/3src/src/vendor/4liod
SESSION_NAME=test-auto ./sbmerge.sh archive.tar.gz

# Expected path:
# /var/www/3src/src/vendor/4liod/sandbox/session-test-auto/repo-001.main.000
```

### Test Case 2: Custom Base Path
```bash
# Custom location
SESSION_NAME=test-custom ./sbmerge.sh archive.tar.gz
# Select option [2]
# Enter: /home/user/my-sandboxes

# Expected path:
# /home/user/my-sandboxes/sandbox/session-test-custom/repo-001.main.000
```

### Test Case 3: Traditional /tmp
```bash
# Legacy behavior
SESSION_NAME=test-tmp ./sbmerge.sh archive.tar.gz
# Select option [3]

# Expected path:
# /tmp/sandbox_repo.abc123
```

### Test Case 4: Multi-Repository Registry
```bash
# Create multiple sessions
SESSION_NAME=project-a ./sbmerge.sh archive-a.tar.gz
SESSION_NAME=project-b ./sbmerge.sh archive-b.tar.gz

# List registry
./sbmerge.sh --list-repos

# Expected output:
# [1] project-a-repo-001.main.000
#     Remote: git@github.com:user/project-a.git
#     Path: /path/to/sandbox/session-project-a/repo-001.main.000
# [2] project-b-repo-001.main.000
#     Remote: git@github.com:user/project-b.git
#     Path: /path/to/sandbox/session-project-b/repo-001.main.000
```

---

## 📚 New Command-Line Options

```bash
# Path selection
--path-mode=auto|custom|tmp    Set clone path mode
--base-path=/custom/path       Set custom base path (requires --path-mode=custom)

# Repository registry
--list-repos                   List all registered repositories
--clean-registry               Remove invalid entries from registry
--repo-info=<repo-id>         Show detailed info for repository

# Session management (enhanced)
--list-sessions               List sessions (existing)
--session-repos               Show repositories for current session
```

---

## 🎯 Migration Path

**Backward Compatibility**:
- Existing sessions continue working with `/tmp` paths
- No breaking changes to session file format
- New fields are optional and have defaults

**Migration Steps**:
1. Deploy updated script
2. Registry auto-creates on first run
3. Existing sessions remain in `/tmp`
4. New sessions prompt for path selection
5. Users can migrate sessions manually by editing session file

---

## 📖 Documentation Updates Required

1. **SESSION_FILE_STRUCTURE.md**: Add new session fields
2. **README**: Add path selection usage examples
3. **New file**: `REPOSITORY_REGISTRY_GUIDE.md`
4. **New file**: `3SRC_INTEGRATION_GUIDE.md`

---

## ✅ Success Criteria

- [x] Design complete
- [ ] Repository registry implementation
- [ ] Path selection interface implementation
- [ ] RDPATH detection implementation
- [ ] Path generation logic implementation
- [ ] Session file format updates
- [ ] Integration with existing code
- [ ] Testing suite
- [ ] Documentation updates
- [ ] User validation

---

**Design Version:** 1.0
**Status:** Ready for implementation review
**Next Step:** User approval → Implementation

