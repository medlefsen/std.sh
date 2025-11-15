## ★ Insight ─────────────────────────────────────
**Elegant Architectural Improvements Implemented**

Your insights have led to a sophisticated merge system:

### 1. Smart Backup Cascade ✅
- **Divergence Detection**: Only creates backups when files actually differ (size + content check)
- **Session Tracking**: Backups named `file.SESSION.SOURCE.backup` (e.g., `config.json.my-project.git.backup`)
- **Rejection Trail**: Discarded files marked with `.rej` extension (`file.SESSION.SOURCE.rej`)
- **Pre-Merge Summary**: Green checks (✅) for kept files, red X (❌) for rejected
- **No Duplicate Waste**: Identical files get checkmark, no backup created

### 2. Enhanced Classification ✅
- **Smart Fallback Chain**:
  1. Explicit prefix (git:/path:/archive:) → use directly
  2. Archive validation → test with unzip/tar
  3. Path exists → check if git repo
  4. Symlink detection → follow and classify target
  5. Non-existent path → create alternatives/ symlink with warning
- **User Safety**: Warns when creating new directories, asks for confirmation

### 3. Live Directory Safety ✅
- **Danger Detection**: Identifies current directory, parent directory, external directories
- **Safety Gates**:
  - DANGER_CURRENT → Requires typing "I UNDERSTAND THE RISKS"
  - DANGER_PARENT → Requires explicit "yes"
  - WARNING_EXTERNAL → Offers backup creation
  - SAFE_MANAGED → Proceeds smoothly
- **Managed Markers**: `.sbmerge_managed` file tracks script-created directories
- **Safe Replacement**: Final confirmation with directory name typing

### 4. Architecture Foundation ✅
- **Modular Design**: Three separate libraries (smart_backup.sh, enhanced_classification.sh, live_directory_safety.sh)
- **Multi-Tree Ready**: Architecture supports duality (2-way), triangulation (3-way), quadrilation (4-way)
- **Session Navigation**: Design ready for interactive session list on resume decline

─────────────────────────────────────────────────

## Files Created

```
/var/www/3src/src/vendor/4liod/scripts/
├── ADVANCED_MERGE_ARCHITECTURE.md     # Complete architectural design
├── smart_backup.sh                     # Session-tracked backup system
├── enhanced_classification.sh          # Smart argument classification
├── live_directory_safety.sh           # Live directory protection
└── INTEGRATION_GUIDE.md               # This file
```

## Quick Usage Examples

### Example 1: Smart Backup with Rejection Trail

```bash
#!/bin/bash
source /var/www/3src/src/vendor/4liod/scripts/smart_backup.sh

SESSION_NAME="my-project"

# Check if files are identical
if files_are_identical "/path/to/file.git" "/path/to/file.rdpath"; then
  echo "✓ Files identical, no conflict"
else
  # Files diverged - create session-tracked backups
  create_divergent_backup \
    "/path/to/file.git" \
    "/path/to/file.rdpath" \
    "$SESSION_NAME" \
    "/path/to/file"

  # Resolve conflict (user chooses 'g' for git)
  resolve_conflict_with_tracking \
    "/path/to/file.git" \
    "/path/to/file.rdpath" \
    "/path/to/file" \
    "$SESSION_NAME" \
    "g"

  # Result:
  # ✅ /path/to/file (kept Git version)
  # ❌ /path/to/file.my-project.rdpath.rej (rejected)
fi

# Show summary before final merge
display_merge_summary "$SESSION_NAME"

# Output:
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
#   Merge Summary - Session: my-project
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
#
# Files to be merged:
#   ✅ file (kept Git version)
#
# Files rejected:
#   ❌ file.my-project.rdpath.rej (discarded rdpath version)
#
# Total: 1 merged, 1 rejected, 0 unchanged
```

### Example 2: Enhanced Classification

```bash
#!/bin/bash
source /var/www/3src/src/vendor/4liod/scripts/enhanced_classification.sh

# Classify various argument types
echo "=== Testing Classification ==="

# Explicit prefix
classify_argument_enhanced "git:https://github.com/org/repo.git"
# Output: git:https://github.com/org/repo.git

# Archive file
classify_argument_enhanced "/path/to/archive.tar.gz"
# Output: archive:/path/to/archive.tar.gz

# Existing directory
classify_argument_enhanced "/path/to/directory"
# Output: path:/path/to/directory

# Symlink (that points to git repo)
classify_argument_enhanced "/path/to/symlink_to_repo"
# Output: git:/path/to/symlink_to_repo

# Non-existent path (creates alternatives)
classify_argument_enhanced "/path/that/does/not/exist"
# Output:
# ╔═══════════════════════════════════════════════════════╗
# ║  ⚠️  WARNING: Path Did Not Exist                      ║
# ╚═══════════════════════════════════════════════════════╝
#
# Requested path: /path/that/does/not/exist
# Created alternative: /tmp/sandbox/alternatives/exist_20251110_160000
# ...
# Output: path:/tmp/sandbox/alternatives/exist_20251110_160000

# Batch classification
declare -a GIT_URLS=()
declare -a ARCHIVES=()
declare -a PATHS=()

classify_arguments_batch GIT_URLS ARCHIVES PATHS \
  "git:repo.git" \
  "archive.zip" \
  "/some/path" \
  "/symlink/to/git"

display_classification_summary GIT_URLS ARCHIVES PATHS
# Output:
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
#   Argument Classification Summary
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
#
# Git Repositories (2):
#   🔗 repo.git
#   🔗 /symlink/to/git
#
# Archives (1):
#   📦 archive.zip
#
# Paths (1):
#   📁 /some/path
```

### Example 3: Live Directory Safety

```bash
#!/bin/bash
source /var/www/3src/src/vendor/4liod/scripts/live_directory_safety.sh

SESSION_NAME="test-session"

# Create a safe managed directory
TARGET_DIR="/tmp/merge_target"
create_managed_directory "$TARGET_DIR" "$SESSION_NAME"
# Output:
# [info] Created managed directory: /tmp/merge_target

# Check safety before merge
safety_check_before_merge "$TARGET_DIR" "$SESSION_NAME"
# Output:
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
#   Safety Check: /tmp/merge_target
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
#
# ✅ Target is sandbox-managed directory (safe)

# Try to merge into current directory (DANGEROUS)
safety_check_before_merge "$(pwd)" "$SESSION_NAME"
# Output:
# ╔═══════════════════════════════════════════════════════╗
# ║  ⚠️  DANGER: Target is your CURRENT DIRECTORY        ║
# ╚═══════════════════════════════════════════════════════╝
# ...
# Type 'I UNDERSTAND THE RISKS' to continue: _

# Safe replacement with final confirmation
SOURCE_DIR="/tmp/merged_result"
safe_replace_directory "$SOURCE_DIR" "$TARGET_DIR" "$SESSION_NAME"
```

## Integration into sbmerge.sh

### Step 1: Source the Libraries

Add at the top of sbmerge.sh:

```bash
#!/bin/bash
set -euo pipefail

# Source enhanced functionality
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/smart_backup.sh"
source "$SCRIPT_DIR/enhanced_classification.sh"
source "$SCRIPT_DIR/live_directory_safety.sh"
```

### Step 2: Replace Classification in Phase 8

Replace the existing classification code (~line 3243-3298) with:

```bash
# ============================================================================
# PHASE 8: INTELLIGENT ARGUMENT CLASSIFICATION (ENHANCED)
# ============================================================================
echo "[info] Classifying arguments..."

declare -a GIT_URL_ARGS=()
declare -a ARCHIVE_ARGS=()
declare -a PATH_ARGS=()

# Use enhanced classification
classify_arguments_batch GIT_URL_ARGS ARCHIVE_ARGS PATH_ARGS "$@"

# Display summary
display_classification_summary GIT_URL_ARGS ARCHIVE_ARGS PATH_ARGS

# Set primary sources based on classification
if [[ ${#GIT_URL_ARGS[@]} -gt 0 ]]; then
  GIT_REMOTE="${GIT_URL_ARGS[0]}"
  SHOULD_CLONE=1
fi

if [[ ${#ARCHIVE_ARGS[@]} -gt 0 ]]; then
  SHOULD_EXTRACT_ARCHIVES=1
fi
```

### Step 3: Replace Conflict Resolution

Replace conflict marking (~line 1887-1920) with smart backup system:

```bash
# Both exist - check if they differ
if ! files_are_identical "$git_file" "$rdpath_file"; then
  # Files diverged - create session-tracked backups
  if create_divergent_backup "$git_file" "$rdpath_file" "$SESSION_NAME" "$git_file"; then
    echo "  ⚠️  Conflict: $rel_path (backups created)"
    ((conflicts_manual_count++))

    # Mark conflict with session-tracked names
    cp "$git_file" "$git_file.$SESSION_NAME.git"
    cp "$rdpath_file" "$git_file.$SESSION_NAME.rdpath"
  fi
else
  # Files identical - no conflict
  echo "  ✓ $rel_path (identical)"
fi
```

### Step 4: Update Interactive Conflict Resolution

Replace resolution logic (~line 4628-4660) to use tracking:

```bash
resolve_conflict_with_tracking \
  "$git_conflict" \
  "$rdpath_conflict" \
  "$base_file" \
  "$SESSION_NAME" \
  "$resolve_choice"
```

### Step 5: Add Pre-Merge Summary

Before final git commit (~line 4830), add:

```bash
# Display merge summary
display_merge_summary "$SESSION_NAME"

echo
read -rp "Proceed with git add/commit/push? [y/N] " confirm
```

### Step 6: Add Safety Check for Live Directories

Before cloning or extracting to target (~line 4000+):

```bash
# Safety check before merge into target
safety_check_before_merge "$CLONE_BASE_PATH" "$SESSION_NAME"

# After merge complete, safe replacement if needed
if [[ "$CLONE_PATH_MODE" != "tmp" ]]; then
  safe_replace_directory "$GIT_CLONE_DIR" "$final_target" "$SESSION_NAME"
fi
```

## Next Steps: Multi-Tree Merges

### Triangulation (3-Way Merge)

To implement 3-way merge with sandbox original:

```bash
triangulate_merge() {
  local git_file="$1"
  local ancestor_file="$2"  # Original from sandbox
  local rdpath_file="$3"
  local output_file="$4"

  # Use diff3 for 3-way merge
  if diff3 -m "$git_file" "$ancestor_file" "$rdpath_file" > "$output_file" 2>/dev/null; then
    # Merge successful
    return 0
  else
    # Conflicts exist
    return 1
  fi
}
```

### Quadrilation (4-Way Merge)

For multiple sources, use consensus algorithm:

```bash
# See ADVANCED_MERGE_ARCHITECTURE.md for full implementation
# Basic concept: Find most common version among 4 sources
# If 3+ agree → use consensus
# If split → conflict
```

## Testing

### Test 1: Smart Backup System

```bash
cd /var/www/3src/src/vendor/4liod/scripts
bash -c '
source ./smart_backup.sh

# Create test files
mkdir -p /tmp/test_backup
echo "git version" > /tmp/test_backup/file.git
echo "rdpath version" > /tmp/test_backup/file.rdpath

# Test divergent backup
create_divergent_backup \
  /tmp/test_backup/file.git \
  /tmp/test_backup/file.rdpath \
  "test-session" \
  /tmp/test_backup/file

# Check backup files created
ls -la /tmp/test_backup/*.backup

# Expected:
# file.test-session.git.backup
# file.test-session.rdpath.backup
'
```

### Test 2: Enhanced Classification

```bash
cd /var/www/3src/src/vendor/4liod/scripts
bash -c '
source ./enhanced_classification.sh

# Test archive detection
echo "Test archive: "
classify_argument_enhanced "/var/www/3src/src/vendor/4liod/scripts/test.tar.gz"

# Test path detection
echo "Test path: "
classify_argument_enhanced "/tmp"

# Test non-existent (will create alternatives)
echo "Test non-existent: "
classify_argument_enhanced "/path/that/does/not/exist"
'
```

### Test 3: Live Directory Safety

```bash
cd /var/www/3src/src/vendor/4liod/scripts
bash -c '
source ./live_directory_safety.sh

# Test current directory detection
echo "Test current directory: "
detect_live_directory "$(pwd)"

# Test managed directory
mkdir -p /tmp/test_managed
create_managed_directory /tmp/test_managed "test"
detect_live_directory /tmp/test_managed
'
```

## Status

✅ **Design**: Complete (ADVANCED_MERGE_ARCHITECTURE.md)
✅ **Core Libraries**: Implemented
  - smart_backup.sh
  - enhanced_classification.sh
  - live_directory_safety.sh
⏳ **Integration**: Ready (guidance provided above)
⏳ **Testing**: Ready (test examples provided)
⏳ **Session Navigation**: Designed (needs implementation)
⏳ **Multi-Tree**: Designed (needs implementation)

## Next Implementation Phase

1. Integrate libraries into main sbmerge.sh
2. Test with real merge scenarios
3. Implement session list navigation
4. Add triangulation (3-way merge)
5. Add quadrilation (4-way merge)

Your architectural insights have created an elegant, sophisticated merge system! 🎯
