# Advanced Merge Architecture - Design Document

**Date**: 2025-11-10
**Version**: 2.0 (Major architectural revision)
**Status**: Design & Implementation Plan

---

## Overview

This document outlines the next-generation architecture for `sbmerge.sh` with:
1. Intelligent session management with list navigation
2. Smart backup cascade (only divergent versions, with session tracking)
3. Enhanced argument classification (git/path/archive with smart fallbacks)
4. Multi-tree merge algorithms (duality, triangulation, quadrilation)
5. Live directory safety with confirmation gates

---

## 1. Session Resumption UX Enhancement

### Current Behavior (Problematic)

```
Found existing session: default
Resume this session? [Y/n] n
[Creates new default session, overwriting old one]
```

**Problem**: User says "no" but still gets default session

### Proposed Behavior (Intelligent)

```
Found existing session: default
Resume this session? [Y/n] n

[info] Available sessions:
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

[1] my-project
    Created: 2025-11-09 14:30
    Remote:  git@github.com:org/my-project.git
    Clone:   /tmp/sbmerge.abc/clone ✓

[2] ongoing-work
    Created: 2025-11-10 10:15
    Remote:  https://github.com:org/work.git
    Clone:   /tmp/sbmerge.xyz/clone ✓

[3] default
    Created: 2025-11-10 16:00
    Remote:  git@github.com:org/temp.git
    Clone:   /tmp/sbmerge.tmp/clone ✓

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Select session to resume [1-3], or [n] for new session: _
```

**Benefits**:
- User sees all options before choosing
- Can pick any existing session
- Can still create new session with [n]
- No accidental overwriting

### Implementation

```bash
# Check for default session
if [[ -f "$SESSION_DIR/session_default.conf" ]]; then
  echo "Found existing session: default"
  read -rp "Resume this session? [Y/n] " resume_default
  resume_default=${resume_default,,}

  if [[ "$resume_default" == "n" || "$resume_default" == "no" ]]; then
    # User declined default - show session list
    echo
    list_sessions_interactive

    read -rp "Select session to resume [1-N], or [n] for new session: " session_choice

    if [[ "$session_choice" == "n" ]]; then
      # Create new session with unique name
      generate_unique_session_name
    else
      # Load selected session
      load_session_by_index "$session_choice"
    fi
  else
    # Resume default
    load_session "$SESSION_DIR/session_default.conf"
  fi
fi
```

---

## 2. Smart Backup Cascade System

### Problem with Current Approach

**Current**: Creates `.git` and `.rdpath` for EVERY conflict
```
file.txt          # Base file
file.txt.git      # Git version (always created)
file.txt.rdpath   # RDPATH version (always created)
```

**Issues**:
- Multiple sessions → multiple copies → disk waste
- No tracking of WHO created WHAT
- Identical files still get duplicated
- No clear rejection trail

### Proposed: Session-Tracked Divergent Backups

**Only create backups when files diverge**:

#### Step 1: Detect Divergence

```bash
# Compare file sizes first (fast)
git_size=$(stat -c%s "$git_file")
rdpath_size=$(stat -c%s "$rdpath_file")

if [[ "$git_size" == "$rdpath_size" ]]; then
  # Same size - do byte comparison
  if cmp -s "$git_file" "$rdpath_file"; then
    # Files identical - NO BACKUP NEEDED
    echo "  ✓ $rel_path (identical, no conflict)"
    continue
  fi
fi

# Files diverged - create session-tracked backups
create_divergent_backup "$git_file" "$rdpath_file" "$SESSION_NAME"
```

#### Step 2: Session-Tracked Backup Names

```bash
# Format: file.SESSION.SOURCE.backup
# Examples:
file.txt.default.git.backup      # Git version from default session
file.txt.default.rdpath.backup   # RDPATH version from default session
file.txt.my-project.git.backup   # Git version from my-project session
file.txt.my-project.rdpath.backup
```

**Benefits**:
- Track which session created which backup
- Prevent duplicate backups from same session
- Clear audit trail

#### Step 3: Rejection Trail with .rej Extension

When user chooses to REJECT a version:

```bash
case "$resolve_choice" in
  g)
    # Keep Git, reject RDPATH
    mv "$git_conflict" "$base_file"
    mv "$rdpath_conflict" "$base_file.$SESSION_NAME.rdpath.rej"
    REJECTED_FILES+=("$base_file.$SESSION_NAME.rdpath.rej")
    echo "✓ Kept Git version"
    echo "  Rejected: $base_file.$SESSION_NAME.rdpath.rej"
    ;;
  r)
    # Keep RDPATH, reject Git
    mv "$rdpath_conflict" "$base_file"
    mv "$git_conflict" "$base_file.$SESSION_NAME.git.rej"
    REJECTED_FILES+=("$base_file.$SESSION_NAME.git.rej")
    echo "✓ Kept RDPATH version"
    echo "  Rejected: $base_file.$SESSION_NAME.git.rej"
    ;;
esac
```

#### Step 4: Pre-Merge Summary

**Before final merge, show summary**:

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Merge Summary - Session: my-project
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Files to be merged:
  ✅ config.json (kept RDPATH version)
  ✅ utils.sh (kept Git version)
  ✅ README.md (manual merge)

Files rejected:
  ❌ config.json.my-project.git.rej (discarded Git version)
  ❌ utils.sh.my-project.rdpath.rej (discarded RDPATH version)

Unchanged files (identical):
  ✓ package.json
  ✓ LICENSE
  ✓ .gitignore

Total: 3 merged, 2 rejected, 3 unchanged

Proceed with merge? [Y/n] _
```

**Benefits**:
- Clear visibility of what will happen
- Green checks (✅) for kept files
- Red X (❌) for rejected files
- Audit trail of all decisions

### Pruning Duplicate Backups

```bash
# After resolution, clean up duplicate backups
prune_duplicate_backups() {
  local base_file="$1"
  local session="$2"

  # Find all backups for this file
  local backups=()
  mapfile -t backups < <(find "$(dirname "$base_file")" -name "$(basename "$base_file")*.backup" 2>/dev/null)

  # Keep only the most recent backup per session-source combo
  for backup in "${backups[@]}"; do
    # Extract session and source from filename
    if [[ "$backup" =~ \.([^.]+)\.(git|rdpath)\.backup$ ]]; then
      local backup_session="${BASH_REMATCH[1]}"
      local backup_source="${BASH_REMATCH[2]}"

      # If this session already has a newer backup, remove old one
      if [[ "$backup_session" == "$session" ]]; then
        check_and_remove_older_backup "$backup"
      fi
    fi
  done
}
```

---

## 3. Enhanced Argument Classification

### Current Classification

```bash
if [[ "$arg" == git:* ]]; then
  # Git URL
elif [[ "$arg" == path:* ]]; then
  # Path
elif [[ "$arg" == archive:* ]]; then
  # Archive
else
  # Guess?
fi
```

### Proposed: Smart Fallback Chain

```bash
classify_argument_enhanced() {
  local arg="$1"

  # Step 1: Check for explicit prefix
  if [[ "$arg" =~ ^(git|path|archive): ]]; then
    local prefix="${BASH_REMATCH[1]}"
    local clean_arg="${arg#*:}"
    echo "$prefix:$clean_arg"
    return 0
  fi

  # Step 2: No prefix - intelligent detection

  # Try as archive (test extraction)
  if is_valid_archive "$arg"; then
    echo "archive:$arg"
    return 0
  fi

  # Try as existing path
  if [[ -e "$arg" ]]; then
    # Path exists

    # Is it a symlink? Treat as git repo
    if [[ -L "$arg" ]]; then
      echo "[warn] Symlink detected: $arg (treating as git repository)"
      echo "git:$arg"
      return 0
    fi

    # Is it a directory with files?
    if [[ -d "$arg" ]] && [[ -n "$(find "$arg" -type f -print -quit 2>/dev/null)" ]]; then
      echo "path:$arg"
      return 0
    fi

    # Is it a git repository?
    if [[ -d "$arg/.git" ]]; then
      echo "git:$arg"
      return 0
    fi

    # Path exists but unclear type
    echo "path:$arg"
    return 0
  fi

  # Step 3: Path doesn't exist - create as symlink alternative
  echo "[warn] Path does not exist: $arg"
  echo "[info] Creating symlink alternative in sandbox/alternatives/"

  # Create symlink in alternatives directory
  local alt_dir="$SANDBOX/alternatives/$(basename "$arg")"
  mkdir -p "$alt_dir"
  ln -s "$(pwd)" "$alt_dir/source"

  echo "[warn] Created: $alt_dir"
  echo "[warn] This is a NEW working directory (did not exist before)"
  echo "path:$alt_dir"
  return 0
}

is_valid_archive() {
  local file="$1"

  # Test zip
  if unzip -t "$file" &>/dev/null; then
    return 0
  fi

  # Test tar (various compressions)
  if tar -tf "$file" &>/dev/null; then
    return 0
  fi

  # Test tar.gz
  if tar -tzf "$file" &>/dev/null; then
    return 0
  fi

  # Test tar.bz2
  if tar -tjf "$file" &>/dev/null; then
    return 0
  fi

  return 1
}
```

### Classification Decision Tree

```
Input: "$arg"
    |
    v
┌─────────────────┐
│ Has prefix?     │
│ (git:/ path:/ ) │
└────┬────────────┘
     │
     ├─Yes─> Use explicit type
     │
     └─No──> Smart detection
             |
             v
        ┌─────────────┐
        │ Valid       │
        │ archive?    │
        └─────┬───────┘
              |
              ├─Yes─> archive:
              |
              └─No──> Path exists?
                      |
                      ├─Yes─> Is symlink?
                      |       |
                      |       ├─Yes─> git: (follow symlink logic)
                      |       └─No──> Has .git/?
                      |               |
                      |               ├─Yes─> git:
                      |               └─No──> Has files?
                      |                       |
                      |                       ├─Yes─> path:
                      |                       └─No──> path: (empty)
                      |
                      └─No──> Create alternatives symlink
                              |
                              └─> path:sandbox/alternatives/name/
                                  (with WARNING)
```

---

## 4. Multi-Tree Merge Algorithms

### Duality (2-Way Merge)

**Current implementation**: Git vs RDPATH

```
Git Tree          RDPATH Tree
    |                 |
    +-------+---------+
            |
            v
        Conflict?
            |
            ├─ Yes → Mark conflict
            └─ No  → Auto-resolve
```

### Triangulation (3-Way Merge)

**Add ancestor reference**: Git vs RDPATH vs Sandbox Original

```
     Sandbox Original (Ancestor)
            |
            |
    +-------+---------+
    |                 |
Git Tree          RDPATH Tree
    |                 |
    +-------+---------+
            |
            v
    3-Way Merge
```

**Algorithm**:
```bash
triangulate_merge() {
  local git_file="$1"
  local ancestor_file="$2"  # Original from sandbox
  local rdpath_file="$3"
  local output_file="$4"

  # Case 1: Both changed differently from ancestor
  if ! cmp -s "$git_file" "$ancestor_file" && ! cmp -s "$rdpath_file" "$ancestor_file"; then
    if cmp -s "$git_file" "$rdpath_file"; then
      # Both made same changes
      cp "$git_file" "$output_file"
      return 0
    else
      # Real conflict
      return 1
    fi
  fi

  # Case 2: Only Git changed
  if ! cmp -s "$git_file" "$ancestor_file" && cmp -s "$rdpath_file" "$ancestor_file"; then
    cp "$git_file" "$output_file"
    return 0
  fi

  # Case 3: Only RDPATH changed
  if cmp -s "$git_file" "$ancestor_file" && ! cmp -s "$rdpath_file" "$ancestor_file"; then
    cp "$rdpath_file" "$output_file"
    return 0
  fi

  # Case 4: Neither changed
  cp "$ancestor_file" "$output_file"
  return 0
}
```

### Quadrilation (4-Way Merge)

**Four sources**: Git vs RDPATH vs Sandbox vs External

```
       Sandbox Original
             |
    +--------+--------+
    |        |        |
Git Tree  RDPATH   External
    |        |        |
    +--------+--------+
             |
             v
      4-Way Merge
```

**Use cases**:
- Multiple simultaneous git repositories
- Multiple archive extractions
- Multiple path sources

**Algorithm** (simplified):
```bash
quadrilate_merge() {
  local git_file="$1"
  local rdpath_file="$2"
  local sandbox_file="$3"
  local external_file="$4"
  local output_file="$5"

  # Find consensus (majority rule)
  local versions=()
  versions+=("$git_file")
  versions+=("$rdpath_file")
  versions+=("$sandbox_file")
  versions+=("$external_file")

  # Group by content hash
  declare -A hash_counts
  for ver in "${versions[@]}"; do
    local hash=$(md5sum "$ver" | cut -d' ' -f1)
    ((hash_counts[$hash]++))
  done

  # Find most common version
  local max_count=0
  local consensus_hash=""
  for hash in "${!hash_counts[@]}"; do
    if [[ ${hash_counts[$hash]} -gt $max_count ]]; then
      max_count=${hash_counts[$hash]}
      consensus_hash="$hash"
    fi
  done

  # If 3+ agree, use consensus
  if [[ $max_count -ge 3 ]]; then
    for ver in "${versions[@]}"; do
      local hash=$(md5sum "$ver" | cut -d' ' -f1)
      if [[ "$hash" == "$consensus_hash" ]]; then
        cp "$ver" "$output_file"
        return 0
      fi
    done
  fi

  # No consensus - conflict
  return 1
}
```

---

## 5. Live Directory Safety

### Danger Detection

```bash
detect_live_directory() {
  local target_dir="$1"

  # Get absolute paths
  local target_abs=$(realpath "$target_dir")
  local current_abs=$(realpath "$(pwd)")

  # Is target the current directory?
  if [[ "$target_abs" == "$current_abs" ]]; then
    echo "DANGER_CURRENT"
    return 1
  fi

  # Is target a parent of current?
  if [[ "$current_abs" == "$target_abs"* ]]; then
    echo "DANGER_PARENT"
    return 1
  fi

  # Is target created by sbmerge?
  if [[ -f "$target_dir/.sbmerge_managed" ]]; then
    echo "SAFE_MANAGED"
    return 0
  fi

  # External directory
  echo "WARNING_EXTERNAL"
  return 2
}
```

### Safety Gates

```bash
# Before final merge into live directory
safety_check_before_merge() {
  local target="$1"

  local safety_status=$(detect_live_directory "$target")

  case "$safety_status" in
    DANGER_CURRENT)
      echo "╔═══════════════════════════════════════════════════════╗"
      echo "║  ⚠️  DANGER: Target is your CURRENT DIRECTORY        ║"
      echo "╚═══════════════════════════════════════════════════════╝"
      echo
      echo "Merging into the current directory can:"
      echo "  • Overwrite files you're actively using"
      echo "  • Break running processes"
      echo "  • Corrupt your working environment"
      echo
      echo "Recommendation: Use a different target directory"
      echo
      read -rp "Are you ABSOLUTELY SURE you want to continue? [yes/NO] " confirm
      if [[ "$confirm" != "yes" ]]; then
        echo "[info] Merge aborted. Wise choice!"
        exit 0
      fi
      ;;

    DANGER_PARENT)
      echo "╔═══════════════════════════════════════════════════════╗"
      echo "║  ⚠️  DANGER: Target is a PARENT of current directory ║"
      echo "╚═══════════════════════════════════════════════════════╝"
      echo
      echo "This merge will affect:"
      echo "  • Your current directory: $(pwd)"
      echo "  • Parent directory: $target"
      echo
      read -rp "Continue? [yes/NO] " confirm
      if [[ "$confirm" != "yes" ]]; then
        exit 0
      fi
      ;;

    WARNING_EXTERNAL)
      echo "╔═══════════════════════════════════════════════════════╗"
      echo "║  ⚠️  WARNING: External directory (not managed)        ║"
      echo "╚═══════════════════════════════════════════════════════╝"
      echo
      echo "Target: $target"
      echo "This directory was not created by sbmerge.sh"
      echo
      echo "Merge will:"
      echo "  • Modify existing files"
      echo "  • Add new files"
      echo "  • Potentially overwrite your work"
      echo
      read -rp "Create backup before merge? [Y/n] " backup_choice
      if [[ "$backup_choice" != "n" && "$backup_choice" != "no" ]]; then
        create_safety_backup "$target"
      fi
      ;;

    SAFE_MANAGED)
      echo "[info] Target is sandbox-managed directory (safe)"
      ;;
  esac
}
```

### Managed Directory Marker

```bash
# When creating a sandbox-managed directory
create_managed_directory() {
  local dir="$1"

  mkdir -p "$dir"

  # Create marker file
  cat > "$dir/.sbmerge_managed" <<EOF
# This directory is managed by sbmerge.sh
# Created: $(date '+%Y-%m-%d %H:%M:%S')
# Session: $SESSION_NAME
# Script: $0
# PID: $$
EOF

  echo "[info] Created managed directory: $dir"
}
```

---

## Implementation Priority

### Phase 1: Core Safety (Immediate)
1. ✅ Live directory detection
2. ✅ Safety gates with confirmation
3. ✅ Managed directory markers

### Phase 2: Smart Backups (High Priority)
1. ✅ Divergence detection
2. ✅ Session-tracked backup names
3. ✅ .rej extension for rejected files
4. ✅ Pre-merge summary

### Phase 3: Enhanced Classification (Medium Priority)
1. ✅ Smart fallback chain
2. ✅ Archive validation
3. ✅ Symlink detection
4. ✅ Alternatives directory creation

### Phase 4: Multi-Tree Merges (Advanced)
1. ⏳ Triangulation (3-way) with sandbox original
2. ⏳ Quadrilation (4-way) with multiple sources
3. ⏳ Consensus algorithms

### Phase 5: UX Polish (Final)
1. ✅ Session list navigation
2. ✅ Pre-merge summary display
3. ✅ Green checks and red X's
4. ✅ Pruning duplicate backups

---

## Testing Strategy

### Test Suite 1: Session Navigation
- [ ] Decline default session → see list
- [ ] Select session by number
- [ ] Create new session from list

### Test Suite 2: Smart Backups
- [ ] Identical files → no backup
- [ ] Divergent files → session-tracked backup
- [ ] Rejected files → .rej extension
- [ ] Pre-merge summary → all files listed

### Test Suite 3: Classification
- [ ] Explicit prefix → use directly
- [ ] Valid archive → detect
- [ ] Existing path → detect
- [ ] Symlink → treat as git
- [ ] Non-existent → create alternatives

### Test Suite 4: Multi-Tree
- [ ] 2-way merge (git vs rdpath)
- [ ] 3-way merge (+ sandbox original)
- [ ] 4-way merge (+ external source)
- [ ] Consensus resolution

### Test Suite 5: Live Directory Safety
- [ ] Current directory → danger warning
- [ ] Parent directory → danger warning
- [ ] External directory → backup offer
- [ ] Managed directory → proceed safely

---

## Status

📋 **Design**: Complete
⏳ **Implementation**: In Progress
🧪 **Testing**: Not Started

**Next Step**: Implement Phase 1 (Core Safety)
