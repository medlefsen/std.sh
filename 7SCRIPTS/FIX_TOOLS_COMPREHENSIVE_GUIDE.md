# Comprehensive Guide: 3SRC_CONTEXT Fix Tools

**Version**: 2.0.0
**Date**: 2025-11-02
**Status**: Production-Ready
**Issue**: POSIX forbids bash variable names starting with digits

---

## Table of Contents

1. [Quick Start](#quick-start)
2. [Tool Comparison](#tool-comparison)
3. [Consolidated Patch File](#consolidated-patch-file)
4. [Robust Replacement Script](#robust-replacement-script)
5. [Examples](#examples)
6. [Troubleshooting](#troubleshooting)
7. [Rollback Procedures](#rollback-procedures)

---

## Quick Start

### For Simple Cases (Traditional Patch)

```bash
cd /path/to/target/4liod
patch -p1 < /var/www/3src/src/vendor/4liod/fix_3src_context_consolidated.patch
```

### For Complex Cases (Robust Script)

```bash
# Dry run first
/var/www/3src/src/vendor/4liod/fix_3src_context_robust.sh --dry-run /path/to/target

# Apply changes
/var/www/3src/src/vendor/4liod/fix_3src_context_robust.sh /path/to/target
```

---

## Tool Comparison

| Feature | Consolidated Patch | Robust Script | Old Script |
|---------|-------------------|---------------|------------|
| **Precision** | ⭐⭐⭐⭐⭐ Exact context | ⭐⭐⭐⭐ Pattern-based | ⭐⭐⭐ Basic patterns |
| **Flexibility** | ⭐⭐ Needs similar structure | ⭐⭐⭐⭐⭐ Works anywhere | ⭐⭐⭐⭐ Good |
| **Safety** | ⭐⭐⭐ Standard patch | ⭐⭐⭐⭐⭐ Multiple backups | ⭐⭐⭐ Basic backup |
| **Verification** | ⭐⭐ Manual | ⭐⭐⭐⭐⭐ Built-in | ⭐⭐ Basic check |
| **Rollback** | ⭐⭐⭐⭐ Easy (`patch -R`) | ⭐⭐⭐⭐⭐ Automated | ⭐⭐⭐ Manual |
| **Progress** | ⭐ None | ⭐⭐⭐⭐⭐ Detailed | ⭐⭐⭐ Good |
| **Error Handling** | ⭐⭐ Standard | ⭐⭐⭐⭐⭐ Comprehensive | ⭐⭐⭐ Basic |
| **Modes** | ⭐ One mode | ⭐⭐⭐⭐⭐ Multiple modes | ⭐⭐ Two modes |
| **Logging** | ⭐ None | ⭐⭐⭐⭐⭐ Complete logs | ⭐ None |

### When to Use Which Tool

**Use Consolidated Patch when**:
✅ Target has similar directory structure
✅ You need exact line-by-line matching
✅ Traditional version control workflow
✅ Minimal changes needed

**Use Robust Script when**:
✅ Target has different structure
✅ Need flexibility in file discovery
✅ Want comprehensive backups
✅ Need verification and rollback
✅ Processing multiple trees
✅ Documentation files need fixing too

---

## Consolidated Patch File

### Overview

**File**: `fix_3src_context_consolidated.patch`
**Format**: Unified diff
**Coverage**: 22 files, 29 line changes
**Size**: ~8KB

### Features

- ✅ **Precise context matching** - Exact line numbers and surrounding context
- ✅ **Standard format** - Compatible with all patch utilities
- ✅ **Complete coverage** - All known affected files
- ✅ **Organized by directory** - Easy to review changes by section

### Usage

#### Basic Application

```bash
cd /path/to/target/4liod
patch -p1 < fix_3src_context_consolidated.patch
```

#### Dry Run (Test Without Applying)

```bash
patch --dry-run -p1 < fix_3src_context_consolidated.patch
```

Expected output:
```
patching file 3src
patching file cache.4liod
patching file flavor.4liod
...
```

#### Reverse (Rollback)

```bash
patch -R -p1 < fix_3src_context_consolidated.patch
```

#### Check Which Files Would Change

```bash
patch -p1 --dry-run < fix_3src_context_consolidated.patch 2>&1 | grep "patching"
```

### Patch Structure

The patch is organized in sections:

1. **Primary Files** (Root level)
   - `3src`, `cache.4liod`, `flavor.4liod`

2. **CORE Files**
   - `CORE/do.3src`

3. **1R/4LIOD Files**
   - `1R/4LIOD/src/{buds,cache,flavor}.4liod`

4. **1R/3SRC Files**
   - Various `do.3src` files in subdirectories

5. **6SPIKES/12TETRAHEDRONS Files**
   - Mathematical module files

6. **PIC Files**
   - Version-controlled contemporary files

### Handling Patch Failures

If patch fails on some files:

```bash
# Apply and save rejects
patch -p1 < fix_3src_context_consolidated.patch

# Find reject files
find . -name "*.rej"

# Review and manually apply
cat file.rej
# Edit file manually based on reject content
```

---

## Robust Replacement Script

### Overview

**File**: `fix_3src_context_robust.sh`
**Version**: 2.0.0
**Language**: Bash
**Size**: ~15KB
**Lines**: ~600

### Key Features

#### 🛡️ Safety Features

1. **Multiple Backup Strategies**
   - Timestamped backups: `.3src_context_backup_YYYYMMDD_HHMMSS`
   - Custom backup directory support
   - Rollback registry for automated restoration

2. **Comprehensive Verification**
   - Pre-processing checks
   - Post-processing validation
   - Pattern presence confirmation
   - Final system-wide scan

3. **Error Recovery**
   - Automatic backup restoration on failure
   - Detailed error logging
   - Graceful degradation

#### 🎯 Operational Modes

| Mode | Description | File Types |
|------|-------------|-----------|
| **active** | Active code only (default) | `*.3src`, `*.4liod`, `*.sh` |
| **docs** | Documentation only | `*.md`, `*.txt`, `README*` |
| **all** | Everything including archives | All files |

#### 📊 Progress & Reporting

- Color-coded output (with `--no-color` option)
- Real-time progress indicators
- Detailed statistics summary
- Comprehensive logging

#### 🔍 Pattern Coverage

Detects and replaces all variations:

1. `export 3SRC_CONTEXT=`
2. `${3SRC_CONTEXT:-}` (with default)
3. `${3SRC_CONTEXT}` (simple)
4. `$3SRC_CONTEXT` (unbraced)
5. `"3SRC_CONTEXT"` (in double quotes)
6. `'3SRC_CONTEXT'` (in single quotes)

### Command-Line Options

```
Options:
  -h, --help              Show help message
  -v, --version           Show script version
  -n, --dry-run           Preview without modifying
  -m, --mode MODE         active|docs|all (default: active)
  -b, --backup-dir DIR    Custom backup location
  -l, --log-file FILE     Custom log file
  -f, --force             Skip confirmation prompts
  -r, --rollback          Rollback previous changes
  -V, --verify            Enable verification
  --no-color              Disable colors
  --debug                 Enable debug output
```

### Usage Examples

#### Example 1: Basic Dry Run

```bash
./fix_3src_context_robust.sh --dry-run .
```

Output:
```
╔════════════════════════════════════════════════════════════════╗
║  Robust 3SRC_CONTEXT → SRC_CONTEXT Fix Script v2.0.0          ║
╚════════════════════════════════════════════════════════════════╝

Target directory: /var/www/3src/src/vendor/4liod
Mode: active
Mode: DRY RUN (no changes will be made)

Scanning for files with '3SRC_CONTEXT'...

Found 16 file(s) to fix:

  → ./cache.4liod (2 occurrence(s))
  → ./flavor.4liod (1 occurrence(s))
  ...

DRY RUN MODE - No changes will be made
Run without --dry-run to apply changes
```

#### Example 2: Fix Active Files

```bash
./fix_3src_context_robust.sh --mode active /path/to/4liod
```

Interactive prompts:
```
Preview changes for first file? [y/N] y

Preview of changes in: ./cache.4liod
Lines containing '3SRC_CONTEXT':
  Line 210:         if [[ "${3SRC_CONTEXT:-}" == "active" ]]; then
  Line 380:     export 3SRC_CONTEXT="active"

Apply fixes to these files? [y/N] y

Applying fixes...

  ✓ ./cache.4liod (modified)
  ✓ ./flavor.4liod (modified)
  ...

Summary:
  Total files scanned: 16
  ✓ Modified: 15 file(s)
  ⚠ Skipped: 1 file(s)

✓ All instances successfully replaced!

Backup information:
  Backups saved with suffix: .3src_context_backup_20251102_194523
  Rollback registry: /tmp/fix_3src_context_rollback.registry
  To rollback: ./fix_3src_context_robust.sh --rollback

✓ Completed successfully
```

#### Example 3: Fix Including Documentation

```bash
./fix_3src_context_robust.sh --mode docs --force /path/to/project
```

Skips confirmations, processes documentation files.

#### Example 4: Fix Everything (Including Backups)

```bash
./fix_3src_context_robust.sh --mode all --verify /path/to/project
```

Processes all files and verifies each change.

#### Example 5: Custom Backup Directory

```bash
./fix_3src_context_robust.sh \
  --backup-dir /tmp/3src_backups \
  --log-file /tmp/fix.log \
  /path/to/project
```

Organizes all backups in central location.

#### Example 6: Automated Processing (CI/CD)

```bash
./fix_3src_context_robust.sh \
  --force \
  --verify \
  --no-color \
  /path/to/project \
  || exit 1
```

Non-interactive mode suitable for automation.

### Advanced Features

#### Debug Mode

```bash
./fix_3src_context_robust.sh --debug /path/to/project
```

Enables verbose logging:
```
[2025-11-02 19:45:23] [DEBUG] Find command: find "/path" -type f ...
[2025-11-02 19:45:23] [DEBUG] Created backup: ./cache.4liod.3src_context_backup_...
[2025-11-02 19:45:24] [INFO] Processing: ./cache.4liod
```

#### Verification Mode

```bash
./fix_3src_context_robust.sh --verify /path/to/project
```

For each file:
- ✅ Confirms old pattern removed
- ✅ Confirms new pattern present
- ⚠️ Warns if verification uncertain
- ❌ Reports if old pattern remains

#### File Preview

Before applying changes, script can show preview:

```
Preview of changes in: ./cache.4liod
Lines containing '3SRC_CONTEXT':
  Line 210:         if [[ "${3SRC_CONTEXT:-}" == "active" ]]; then
  Line 380:     export 3SRC_CONTEXT="active"
  ... and 0 more occurrence(s)
```

### Exclusion Patterns

#### Active Mode Excludes

```
*/ARCHIVE/*
*/.encoding_backups_*/*
*/backup_*/*
*/workspace_*/*
*/.git/*
*.backup*
*.bak.*
*~
```

#### Rationale

These directories contain:
- Historical backups (intentionally preserved)
- Git internals (should not be modified)
- Temporary files (not part of codebase)

### Output Format

#### Success

```
  ✓ ./cache.4liod (modified)
  ✓ ./flavor.4liod (verified)
```

#### Warning

```
  ⚠ ./some_file.3src (partial - old pattern remains)
  ⚠ ./other.4liod (no changes made)
```

#### Error

```
  ✗ ./broken.3src (failed)
  ✗ ./readonly.4liod (backup failed)
```

### Log File Format

```
[2025-11-02 19:45:23] [INFO] Script started: fix_3src_context_robust.sh v2.0.0
[2025-11-02 19:45:23] [INFO] Target directory: /var/www/3src/src/vendor/4liod
[2025-11-02 19:45:23] [INFO] Mode: active
[2025-11-02 19:45:23] [INFO] Dry run: 0
[2025-11-02 19:45:24] [DEBUG] Find command: find "/var/www..." -type f ...
[2025-11-02 19:45:25] [DEBUG] Created backup: ./cache.4liod.3src_context_backup_20251102_194523
[2025-11-02 19:45:25] [WARN] Verification warning - new pattern not found in: ./test.sh
[2025-11-02 19:45:26] [ERROR] Failed to create backup: ./protected.3src
```

---

## Examples

### Example 1: Single Directory

```bash
# Preview
./fix_3src_context_robust.sh --dry-run /var/www/3src/src/vendor/4liod

# Apply
./fix_3src_context_robust.sh /var/www/3src/src/vendor/4liod

# Verify
./fix_3src_context_robust.sh --verify /var/www/3src/src/vendor/4liod
```

### Example 2: Multiple Trees in Batch

```bash
#!/bin/bash

for tree in /srv/4liod-* /home/*/4liod /var/www/*/vendor/4liod; do
    if [[ -d "$tree" ]]; then
        echo "Processing: $tree"
        ./fix_3src_context_robust.sh --force "$tree"
    fi
done
```

### Example 3: CI/CD Pipeline

```yaml
# .github/workflows/fix-3src-context.yml
name: Fix 3SRC_CONTEXT
on: [push]

jobs:
  fix:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      - name: Run fix script
        run: |
          ./fix_3src_context_robust.sh \
            --mode active \
            --force \
            --verify \
            --no-color \
            . \
          || exit 1
      - name: Commit changes
        run: |
          git add -A
          git commit -m "Fix: Replace 3SRC_CONTEXT with SRC_CONTEXT" || true
          git push
```

### Example 4: Before Deployment

```bash
# Pre-deployment script
#!/bin/bash

echo "Checking for invalid variable names..."

./fix_3src_context_robust.sh --dry-run /opt/app

if [[ $? -eq 0 ]]; then
    echo "✓ No issues found"
else
    echo "✗ Invalid variable names detected!"
    echo "Run fix script? [y/N]"
    read -r response
    if [[ "$response" =~ ^[Yy]$ ]]; then
        ./fix_3src_context_robust.sh --force /opt/app
    fi
fi
```

---

## Troubleshooting

### Issue 1: Patch Rejects

**Problem**: `patch: **** malformed patch at line X`

**Solutions**:

```bash
# 1. Check patch file format
dos2unix fix_3src_context_consolidated.patch

# 2. Verify no trailing whitespace
sed -i 's/[[:space:]]*$//' fix_3src_context_consolidated.patch

# 3. Use robust script instead
./fix_3src_context_robust.sh /path/to/target
```

### Issue 2: Permission Denied

**Problem**: `Error: Failed to create backup: ./file.3src`

**Solutions**:

```bash
# 1. Check file permissions
ls -l ./file.3src

# 2. Run with appropriate privileges
sudo ./fix_3src_context_robust.sh /path/to/target

# 3. Use custom backup directory with write access
./fix_3src_context_robust.sh \
  --backup-dir /tmp/backups \
  /path/to/target
```

### Issue 3: Files Still Contain Old Pattern

**Problem**: After running script, some files still have `3SRC_CONTEXT`

**Diagnosis**:

```bash
# Find remaining instances
grep -r "3SRC_CONTEXT" /path/to/target \
  --include="*.3src" \
  --include="*.4liod"

# Check if they're in excluded directories
grep -r "3SRC_CONTEXT" /path/to/target | grep -E "ARCHIVE|backup_"
```

**Solutions**:

```bash
# If in comments/strings, they're probably fine
# If in active code, run with --mode all
./fix_3src_context_robust.sh --mode all /path/to/target
```

### Issue 4: Backup Cleanup

**Problem**: Too many backup files accumulating

**Solutions**:

```bash
# Find all backup files
find /path/to/target -name "*.3src_context_backup_*"

# Remove backups older than 7 days
find /path/to/target -name "*.3src_context_backup_*" -mtime +7 -delete

# Remove all backups (CAREFUL!)
find /path/to/target -name "*.3src_context_backup_*" -delete
```

---

## Rollback Procedures

### Method 1: Automated Rollback (Robust Script)

```bash
./fix_3src_context_robust.sh --rollback
```

Output:
```
Rolling back changes...

  ✓ Restored: ./cache.4liod
  ✓ Restored: ./flavor.4liod
  ...

Rollback Summary:
  Restored: 15 file(s)
  Errors: 0 file(s)

✓ Rollback completed successfully
```

### Method 2: Manual Rollback (Individual Files)

```bash
# Find backup files
find . -name "*.3src_context_backup_*"

# Restore specific file
mv cache.4liod.3src_context_backup_20251102_194523 cache.4liod

# Or restore all
for backup in $(find . -name "*.3src_context_backup_*"); do
    original="${backup%.3src_context_backup_*}"
    mv "$backup" "$original"
done
```

### Method 3: Patch Reversal

```bash
cd /path/to/target
patch -R -p1 < fix_3src_context_consolidated.patch
```

### Method 4: Git Revert

```bash
# If changes committed to git
git revert <commit-hash>

# Or reset to before changes
git reset --hard HEAD~1

# Or restore specific files
git checkout HEAD -- cache.4liod flavor.4liod
```

### Verification After Rollback

```bash
# Check that old pattern is back
grep -r "3SRC_CONTEXT" /path/to/target \
  --include="*.3src" \
  --include="*.4liod" \
  | wc -l

# Should show original count
```

---

## Best Practices

### 1. Always Dry Run First

```bash
./fix_3src_context_robust.sh --dry-run /path/to/target
```

### 2. Use Version Control

```bash
cd /path/to/target
git add -A
git commit -m "Pre-3SRC_CONTEXT fix snapshot"
./fix_3src_context_robust.sh --force .
git add -A
git commit -m "Fix: Replace 3SRC_CONTEXT with SRC_CONTEXT"
```

### 3. Test After Applying

```bash
# Run your test suite
./test_suite.sh

# Check for bash syntax errors
find . -name "*.3src" -o -name "*.sh" | xargs -I {} bash -n {}

# Verify specific functionality
./3src go go
```

### 4. Keep Backups Temporarily

```bash
# Don't delete backups immediately
# Keep for at least one week after deployment
```

### 5. Document Changes

```bash
# Create change log
cat > CHANGELOG_3SRC_CONTEXT.md << 'EOF'
## 2025-11-02: Fixed Invalid Variable Name

- Replaced `3SRC_CONTEXT` with `SRC_CONTEXT`
- Reason: POSIX forbids variable names starting with digits
- Files affected: 22
- Tool used: fix_3src_context_robust.sh v2.0.0
EOF
```

---

## Files Reference

### Created Tools

1. **fix_3src_context_consolidated.patch**
   - Traditional unified diff patch
   - 22 files, 29 changes
   - ~8KB

2. **fix_3src_context_robust.sh**
   - Comprehensive bash script
   - Multiple modes and options
   - ~15KB, 600 lines

### Documentation Files

3. **FIX_3SRC_CONTEXT_README.md**
   - Original documentation
   - Basic usage guide

4. **FIX_VERIFICATION_REPORT.md**
   - Initial fix verification
   - Files processed report

5. **3SRC_CACHE_SYSTEM_ARCHITECTURE.md**
   - Cache system explanation
   - Error analysis

6. **WHY_3SRC_CONTEXT_WORKED_ELSEWHERE.md**
   - Cross-system compatibility analysis
   - Mystery investigation

7. **CACHE_ERROR_QUICK_FIX.md**
   - Quick reference card
   - Common errors

8. **FIX_TOOLS_COMPREHENSIVE_GUIDE.md**
   - This document
   - Complete reference

---

## Support

### Getting Help

```bash
# Script help
./fix_3src_context_robust.sh --help

# Check version
./fix_3src_context_robust.sh --version

# Enable debug mode
./fix_3src_context_robust.sh --debug /path/to/target
```

### Reporting Issues

Include:
1. Script version
2. Command used
3. Error messages
4. Log file content
5. System information (bash version, OS)

### Contributing

Improvements welcome! Consider:
- Additional pattern detection
- New operational modes
- Enhanced error handling
- Performance optimization

---

**Version**: 2.0.0
**Date**: 2025-11-02
**System**: ROMiii-ALIOD
**Status**: Production-Ready ✅
