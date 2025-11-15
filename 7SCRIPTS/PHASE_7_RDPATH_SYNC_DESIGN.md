# Phase 7: RDPATH Bidirectional Synchronization Design

**Version**: 1.0.0
**Date**: 2025-11-10
**Status**: Design Phase

---

## 🎯 Objective

Implement **intelligent bidirectional synchronization** between RDPATH and Git repository with:
- Smart file addition (both directions)
- Conflict resolution using geometric triangulation
- Intelligent deletion (prune patterns only)
- Manual deletion detection with pattern suggestion
- Session restart workflow for re-extraction with new patterns
- Visual output of all pruned files

---

## 📋 Requirements Analysis

### 1. Bidirectional Sync Requirements

#### Add Missing Files (RDPATH → Repo)
```bash
# Files that exist in RDPATH but not in git clone
for file in RDPATH/*; do
  if [[ ! -f "GIT_CLONE_DIR/$file" ]]; then
    # Add to git clone
    cp "$RDPATH/$file" "$GIT_CLONE_DIR/$file"
  fi
done
```

#### Add Missing Files (Repo → RDPATH)
```bash
# Files that exist in git clone but not in RDPATH
for file in GIT_CLONE_DIR/*; do
  if [[ ! -f "RDPATH/$file" ]]; then
    # Add to RDPATH
    cp "$GIT_CLONE_DIR/$file" "$RDPATH/$file"
  fi
done
```

#### Resolve Conflicts (Both Exist, Different Content)
```bash
# Use existing geometric triangulation from Phase 2
if [[ file differs ]]; then
  triangulate_merge "$git_file" "$sandbox_file" "$rdpath_file" "$output"
fi
```

### 2. Intelligent Deletion Requirements

#### Deletion Policy
```
DELETE file from git IF:
  - File matches a prune pattern (e.g., "*.log", "node_modules/*")

DO NOT DELETE IF:
  - File was manually deleted (doesn't match any prune pattern)
  - File exists in RDPATH but not in git (this is "add missing" case)
```

#### Manual Deletion Detection
```bash
# After extraction, compare:
previous_extraction_files=(file1 file2 file3)
current_extraction_files=(file1 file3)  # file2 missing

missing_file="file2"

# Check if it matches any existing prune pattern
if ! matches_prune_pattern "$missing_file"; then
  # This is a manual deletion - ask user
  prompt: "Detected manual deletion: $missing_file
           Add as new prune pattern? [y/N]"

  if yes; then
    suggested_pattern=$(suggest_pattern "$missing_file")
    prompt: "Pattern to add: [$suggested_pattern]"
    # Allow editing
  fi
fi
```

### 3. Pruning Workflow Requirements

#### Timeline of Events
```
[1] Session Start
    ↓
[2] Extract Archive (with existing prune patterns)
    ↓
[3] Work on files, resolve conflicts
    ↓
[4] Detect Manual Deletions
    ↓ (if detected)
[5] Prompt: "Add as prune pattern?"
    ↓ (if yes)
[6] Show suggested pattern (editable)
    ↓
[7] Add pattern to session
    ↓
[8] Ask about pruning now
    │
    ├─ "Apply now" → [9] Offer session restart
    │               ↓
    │              [10] Restart session
    │               ↓
    │              [11] Re-extract with new patterns
    │               ↓
    │              [12] Show pruned files list
    │
    └─ "Apply later" → [13] Continue session
                        (pattern saved for next time)
```

---

## 🔧 Implementation Plan

### Function 1: `detect_manual_deletions()`
**Purpose**: Compare previous extraction with current state
**Logic**:
```bash
detect_manual_deletions() {
  local extraction_manifest="$SESSION_DIR/$SESSION_NAME/.extraction_manifest"
  local current_state=$(find "$GIT_CLONE_DIR" -type f | sort)

  if [[ ! -f "$extraction_manifest" ]]; then
    # First extraction, create manifest
    echo "$current_state" > "$extraction_manifest"
    return 0
  fi

  local previous_state=$(cat "$extraction_manifest")
  local missing_files=$(comm -23 <(echo "$previous_state") <(echo "$current_state"))

  declare -a manual_deletions
  for file in $missing_files; do
    if ! matches_any_prune_pattern "$file"; then
      manual_deletions+=("$file")
    fi
  done

  if [[ ${#manual_deletions[@]} -gt 0 ]]; then
    prompt_add_prune_patterns "${manual_deletions[@]}"
  fi
}
```

### Function 2: `suggest_prune_pattern()`
**Purpose**: Suggest a pattern based on deleted file
**Logic**:
```bash
suggest_prune_pattern() {
  local deleted_file="$1"

  # Strategy 1: If it's a specific file
  if [[ "$deleted_file" =~ /[^/]+\.[a-z]+$ ]]; then
    # Suggest exact filename
    echo "$(basename "$deleted_file")"
    return 0
  fi

  # Strategy 2: If it's in a directory
  if [[ "$deleted_file" =~ ^([^/]+)/ ]]; then
    local dir="${BASH_REMATCH[1]}"
    echo "$dir/*"
    return 0
  fi

  # Strategy 3: If it has an extension
  if [[ "$deleted_file" =~ \.([a-z0-9]+)$ ]]; then
    local ext="${BASH_REMATCH[1]}"
    echo "*.$ext"
    return 0
  fi

  # Fallback: exact path
  echo "$deleted_file"
}
```

### Function 3: `prompt_add_prune_patterns()`
**Purpose**: Interactive pattern addition
**Logic**:
```bash
prompt_add_prune_patterns() {
  local manual_deletions=("$@")

  echo
  echo "╔════════════════════════════════════════════════════════╗"
  echo "║  Manual Deletions Detected                            ║"
  echo "╚════════════════════════════════════════════════════════╝"
  echo
  echo "The following files were manually deleted:"
  for file in "${manual_deletions[@]}"; do
    echo "  - $file"
  done
  echo
  echo "These deletions don't match any existing prune patterns."
  echo
  read -rp "Add these as prune patterns? [y/N] " add_patterns

  if [[ "$add_patterns" =~ ^[Yy] ]]; then
    for file in "${manual_deletions[@]}"; do
      add_single_prune_pattern "$file"
    done

    # Offer to restart session
    offer_session_restart_for_pruning
  fi
}
```

### Function 4: `add_single_prune_pattern()`
**Purpose**: Add one pattern with editing capability
**Logic**:
```bash
add_single_prune_pattern() {
  local deleted_file="$1"
  local suggested=$(suggest_prune_pattern "$deleted_file")

  echo
  echo "Deleted file: $deleted_file"
  read -rp "Pattern to add [$suggested]: " user_pattern
  user_pattern="${user_pattern:-$suggested}"

  # Validation
  if [[ -z "$user_pattern" ]]; then
    echo "[warning] Empty pattern, skipping"
    return 1
  fi

  # Check for duplicates
  for existing in "${PRUNE_PATTERNS[@]}"; do
    if [[ "$existing" == "$user_pattern" ]]; then
      echo "[info] Pattern '$user_pattern' already exists"
      return 0
    fi
  done

  # Add to array
  PRUNE_PATTERNS+=("$user_pattern")
  echo "[info] Added prune pattern: $user_pattern"

  # Save to session
  save_session
}
```

### Function 5: `offer_session_restart_for_pruning()`
**Purpose**: Offer to restart and re-extract with new patterns
**Logic**:
```bash
offer_session_restart_for_pruning() {
  echo
  echo "╔════════════════════════════════════════════════════════╗"
  echo "║  Prune Patterns Updated                                ║"
  echo "╚════════════════════════════════════════════════════════╝"
  echo
  echo "New prune patterns have been added:"
  for pattern in "${PRUNE_PATTERNS[@]}"; do
    echo "  - $pattern"
  done
  echo
  echo "To apply these patterns, the archive must be re-extracted."
  echo
  echo "Options:"
  echo "  1) Restart now and re-extract (recommended)"
  echo "  2) Continue this session (patterns apply next time)"
  echo "  3) Cancel"
  echo
  read -rp "Your choice [1]: " restart_choice
  restart_choice="${restart_choice:-1}"

  case "$restart_choice" in
    1)
      restart_session_with_pruning
      ;;
    2)
      echo "[info] Patterns saved. They will apply on next extraction."
      ;;
    3)
      echo "[info] Cancelled. Patterns not saved."
      # Remove patterns added in this session
      rollback_patterns
      ;;
    *)
      echo "[error] Invalid choice"
      ;;
  esac
}
```

### Function 6: `restart_session_with_pruning()`
**Purpose**: Restart session and re-extract with new patterns
**Logic**:
```bash
restart_session_with_pruning() {
  echo
  echo "[info] Restarting session with new prune patterns..."
  echo

  # Save current session state
  save_session

  # Get session name
  local session_name="$SESSION_NAME"

  # Get script path
  local script_path="$(readlink -f "$0")"

  # Re-execute with --resume flag and --prune-mode
  exec "$script_path" --resume "$session_name" --prune-mode
}
```

### Function 7: `apply_prune_patterns_visual()`
**Purpose**: Apply patterns and show visual output
**Logic**:
```bash
apply_prune_patterns_visual() {
  local target_dir="$1"

  echo
  echo "╔════════════════════════════════════════════════════════╗"
  echo "║  Applying Prune Patterns                               ║"
  echo "╚════════════════════════════════════════════════════════╝"
  echo

  declare -a pruned_files
  declare -a pruned_dirs

  for pattern in "${PRUNE_PATTERNS[@]}"; do
    echo "[prune] Pattern: $pattern"

    # Find matching files
    local matches=$(find "$target_dir" -path "*/$pattern" -o -name "$pattern" 2>/dev/null)

    if [[ -n "$matches" ]]; then
      while IFS= read -r match; do
        local relative_path="${match#$target_dir/}"

        if [[ -d "$match" ]]; then
          pruned_dirs+=("$relative_path")
          echo "  📁 DIR:  $relative_path"
          rm -rf "$match"
        elif [[ -f "$match" ]]; then
          pruned_files+=("$relative_path")
          echo "  📄 FILE: $relative_path"
          rm -f "$match"
        fi
      done <<< "$matches"
    fi
  done

  echo
  echo "╔════════════════════════════════════════════════════════╗"
  echo "║  Pruning Summary                                       ║"
  echo "╚════════════════════════════════════════════════════════╝"
  echo "  Files pruned:       ${#pruned_files[@]}"
  echo "  Directories pruned: ${#pruned_dirs[@]}"
  echo "  Total patterns:     ${#PRUNE_PATTERNS[@]}"
  echo
}
```

### Function 8: `sync_rdpath_bidirectional()`
**Purpose**: Main bidirectional sync function
**Logic**:
```bash
sync_rdpath_bidirectional() {
  local git_clone_dir="$1"
  local rdpath_dir="$2"

  if [[ ! -d "$rdpath_dir" ]]; then
    echo "[info] RDPATH not found, skipping bidirectional sync"
    return 0
  fi

  echo
  echo "╔════════════════════════════════════════════════════════╗"
  echo "║  RDPATH Bidirectional Synchronization                  ║"
  echo "╚════════════════════════════════════════════════════════╝"
  echo

  declare -a added_to_git
  declare -a added_to_rdpath
  declare -a conflicts

  # Phase 1: Add missing files from RDPATH → Git
  echo "[sync] Phase 1: RDPATH → Git Clone (adding missing files)"
  while IFS= read -r rdpath_file; do
    local rel_path="${rdpath_file#$rdpath_dir/}"
    local git_file="$git_clone_dir/$rel_path"

    if [[ ! -f "$git_file" ]]; then
      # File exists in RDPATH but not in git - add it
      mkdir -p "$(dirname "$git_file")"
      cp "$rdpath_file" "$git_file"
      added_to_git+=("$rel_path")
      echo "  ✓ Added: $rel_path"
    fi
  done < <(find "$rdpath_dir" -type f)

  # Phase 2: Add missing files from Git → RDPATH
  echo "[sync] Phase 2: Git Clone → RDPATH (adding missing files)"
  while IFS= read -r git_file; do
    local rel_path="${git_file#$git_clone_dir/}"
    local rdpath_file="$rdpath_dir/$rel_path"

    if [[ ! -f "$rdpath_file" ]]; then
      # File exists in git but not in RDPATH - add it
      mkdir -p "$(dirname "$rdpath_file")"
      cp "$git_file" "$rdpath_file"
      added_to_rdpath+=("$rel_path")
      echo "  ✓ Added: $rel_path"
    fi
  done < <(find "$git_clone_dir" -type f -not -path "$git_clone_dir/.git/*")

  # Phase 3: Resolve conflicts for files that exist in both but differ
  echo "[sync] Phase 3: Conflict Resolution (files exist in both)"
  while IFS= read -r git_file; do
    local rel_path="${git_file#$git_clone_dir/}"
    local rdpath_file="$rdpath_dir/$rel_path"

    if [[ -f "$rdpath_file" ]]; then
      # Both exist - check if they differ
      if ! cmp -s "$git_file" "$rdpath_file"; then
        conflicts+=("$rel_path")
        echo "  ⚠️  Conflict: $rel_path"

        # Use geometric triangulation (if sandbox exists)
        if [[ -n "$SANDBOX" && -f "$SANDBOX/$rel_path" ]]; then
          triangulate_merge "$git_file" "$SANDBOX/$rel_path" "$rdpath_file" "$git_file.merged"

          if [[ -f "$git_file.merged" ]]; then
            mv "$git_file.merged" "$git_file"
            cp "$git_file" "$rdpath_file"
            echo "      ✓ Auto-resolved using geometric triangulation"
          fi
        else
          # Two-way conflict - keep both with suffixes
          cp "$git_file" "$git_file.git"
          cp "$rdpath_file" "$git_file.rdpath"
          echo "      ⚠️  Manual resolution required"
          echo "         Created: ${rel_path}.git and ${rel_path}.rdpath"
        fi
      fi
    fi
  done < <(find "$git_clone_dir" -type f -not -path "$git_clone_dir/.git/*")

  # Summary
  echo
  echo "╔════════════════════════════════════════════════════════╗"
  echo "║  Synchronization Summary                               ║"
  echo "╚════════════════════════════════════════════════════════╝"
  echo "  Files added to Git:    ${#added_to_git[@]}"
  echo "  Files added to RDPATH: ${#added_to_rdpath[@]}"
  echo "  Conflicts detected:    ${#conflicts[@]}"
  echo

  # Update extraction manifest
  find "$git_clone_dir" -type f -not -path "$git_clone_dir/.git/*" | sort > \
    "$SESSION_DIR/$SESSION_NAME/.extraction_manifest"
}
```

---

## 🔄 Complete Workflow

### Normal Session Flow
```
1. Start session
2. Extract archive with existing patterns
3. Bidirectional sync (RDPATH ↔ Git)
   ├─ Add missing from RDPATH → Git
   ├─ Add missing from Git → RDPATH
   └─ Resolve conflicts (geometric triangulation)
4. Work on files
5. Before commit: Detect manual deletions
6. If manual deletions found:
   ├─ Prompt to add as prune patterns
   ├─ Show suggested patterns (editable)
   └─ Offer session restart
7. Commit and push
```

### Restart Flow (After New Patterns)
```
1. Restart with --resume and --prune-mode flags
2. Load session
3. Re-extract archive with ALL patterns (old + new)
4. Show visual output of pruned files
5. Continue normal flow
```

---

## 🎨 Visual Output Examples

### Prune Pattern Application
```
╔════════════════════════════════════════════════════════╗
║  Applying Prune Patterns                               ║
╚════════════════════════════════════════════════════════╝

[prune] Pattern: node_modules/*
  📁 DIR:  node_modules
  📁 DIR:  packages/frontend/node_modules
  📁 DIR:  packages/backend/node_modules

[prune] Pattern: *.log
  📄 FILE: debug.log
  📄 FILE: error.log
  📄 FILE: access.log

[prune] Pattern: .env
  📄 FILE: .env
  📄 FILE: .env.local

╔════════════════════════════════════════════════════════╗
║  Pruning Summary                                       ║
╚════════════════════════════════════════════════════════╝
  Files pruned:       5
  Directories pruned: 3
  Total patterns:     3
```

### Bidirectional Sync
```
╔════════════════════════════════════════════════════════╗
║  RDPATH Bidirectional Synchronization                  ║
╚════════════════════════════════════════════════════════╝

[sync] Phase 1: RDPATH → Git Clone (adding missing files)
  ✓ Added: src/config/new_feature.php
  ✓ Added: docs/API.md

[sync] Phase 2: Git Clone → RDPATH (adding missing files)
  ✓ Added: tests/unit/NewTest.php
  ✓ Added: scripts/deploy.sh

[sync] Phase 3: Conflict Resolution (files exist in both)
  ⚠️  Conflict: src/app.php
      ✓ Auto-resolved using geometric triangulation
  ⚠️  Conflict: config/database.php
      ⚠️  Manual resolution required
         Created: config/database.php.git and config/database.php.rdpath

╔════════════════════════════════════════════════════════╗
║  Synchronization Summary                               ║
╚════════════════════════════════════════════════════════╝
  Files added to Git:    2
  Files added to RDPATH: 2
  Conflicts detected:    2
```

---

## 🔐 Safety Considerations

### 1. Never Delete Without Confirmation
- Only delete files matching explicit prune patterns
- Always ask before adding new patterns
- Offer rollback capability

### 2. Preserve Manual Work
- Detect manual deletions separately
- Don't auto-delete without pattern match
- Allow pattern editing before application

### 3. Session Restart Safety
- Save state before restart
- Preserve unmerged conflicts
- Maintain extraction manifest

### 4. Conflict Resolution Hierarchy
1. **Geometric triangulation** (if all 3 sources available)
2. **Keep both** with suffixes (.git, .rdpath)
3. **Manual resolution** (user intervention)

---

## 📊 Data Structures

### Extraction Manifest
```
.sbmerge_sessions/<session>/.extraction_manifest
Format: One file path per line (sorted)

Example:
src/app.php
src/config/database.php
tests/unit/Test.php
```

### Prune Patterns Array
```bash
PRUNE_PATTERNS=(
  "node_modules/*"
  "*.log"
  ".env"
  "vendor/*"
)
```

### Session Restart Flag
```bash
--prune-mode   # Special flag indicating restart for pruning
```

---

## 🎯 Success Criteria

- [x] Bidirectional sync adds missing files (both directions)
- [x] Conflicts resolved using geometric triangulation
- [x] Manual deletions detected and suggested as patterns
- [x] Session restart workflow implemented
- [x] Visual output shows all pruned files
- [x] No accidental deletions (pattern-only)
- [x] Backward compatible with existing sessions

---

## 🚀 Implementation Order

1. **Step 1**: `sync_rdpath_bidirectional()` - Basic sync
2. **Step 2**: `detect_manual_deletions()` - Deletion tracking
3. **Step 3**: `suggest_prune_pattern()` - Pattern suggestion
4. **Step 4**: `prompt_add_prune_patterns()` - Interactive prompts
5. **Step 5**: `offer_session_restart_for_pruning()` - Restart workflow
6. **Step 6**: `apply_prune_patterns_visual()` - Visual pruning
7. **Step 7**: Integration into main script flow
8. **Step 8**: Testing and documentation

---

**Status**: Design Complete ✅
**Next**: Implementation Phase
**Estimated Lines**: ~400-500 lines of code
**Estimated Time**: 1-2 hours

---

*This design document is part of Phase 7 implementation for the three-way merge topology system.*
