# Advanced Merge System - Quick Reference

**For**: sbmerge.sh users
**Version**: Enhanced with smart backup, classification, and safety features

---

## Quick Start

```bash
# Basic merge with archives
./sbmerge.sh archive1.tar.gz archive2.zip

# Merge with git repository
./sbmerge.sh git:https://github.com/org/repo.git archive.tar.gz

# Merge with explicit path
./sbmerge.sh path:/home/user/files archive.tar.gz

# Named session
SESSION_NAME=my-feature ./sbmerge.sh archive.tar.gz
```

---

## New Features

### 1. Smart Backup Cascade

**What it does**: Only creates backups for files that actually differ, tracks by session name.

**Naming convention**:
- Backups: `file.SESSION.SOURCE.backup` (e.g., `config.json.my-project.git.backup`)
- Rejected: `file.SESSION.SOURCE.rej` (e.g., `config.json.my-project.rdpath.rej`)

**Output symbols**:
- `✓` = Files are identical (no backup needed)
- `⚠️` = Files differ (conflict detected)
- `✅` = File kept (merged version)
- `❌` = File rejected (.rej extension)

**Example**:
```
✓ package.json (identical)
⚠️  Conflict: config.json
    ⚠️  Manual resolution required
    Created: config.json.my-project.git and config.json.my-project.rdpath

# After resolution:
✅ config.json (kept Git version)
❌ config.json.my-project.rdpath.rej (rejected RDPATH version)
```

### 2. Enhanced Argument Classification

**Smart detection** (no prefix needed):
- Archives: Automatically validated (zip, tar, tar.gz, tar.bz2, tar.xz)
- Git repos: Detects .git directory
- Symlinks: Follows and classifies target
- Non-existent paths: Creates alternatives/ with warning

**Explicit prefixes** (override auto-detection):
```bash
# Force git interpretation
./sbmerge.sh git:/path/to/repo

# Force path interpretation
./sbmerge.sh path:/path/to/directory

# Force archive interpretation
./sbmerge.sh archive:file.tar.gz
```

**Classification output**:
```
[info] Classifying arguments with enhanced detection...
[classify] → Detected as archive (validated)

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Argument Classification Summary
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Git Repositories (1):
  🔗 https://github.com/org/repo.git

Archives (1):
  📦 test.tar.gz

Paths (1):
  📁 /home/user/files
```

### 3. Live Directory Safety

**Safety levels**:
- **DANGER_CURRENT**: Merging into current directory
  - Requires typing: `I UNDERSTAND THE RISKS`
- **DANGER_PARENT**: Merging into parent directory
  - Requires typing: `yes`
- **WARNING_EXTERNAL**: External directory (not script-created)
  - Offers: [b] Backup / [c] Continue / [a] Abort
- **SAFE_MANAGED**: Script-created directory
  - Proceeds smoothly

**Warning example**:
```
╔═══════════════════════════════════════════════════════╗
║  ⚠️  DANGER: Target is your CURRENT DIRECTORY        ║
╚═══════════════════════════════════════════════════════╝

Merging into your current working directory is DANGEROUS:
  ⚠️  Can overwrite files you're actively using
  ⚠️  May break running processes
  ⚠️  Can corrupt your working environment

Type 'I UNDERSTAND THE RISKS' to continue: _
```

**Managed directories**:
- Automatically created with `.sbmerge_managed` marker
- No warnings when merging into these
- Tracks creation date, session name, user

### 4. Metadata-First Conflict Resolution

**New workflow**:
1. See file size and modification date
2. Decide without opening editor (if trivial)
3. Only open editor if needed

**Options before viewing**:
- `[v]` View files in editor first
- `[g]` Keep Git version (no editor)
- `[r]` Keep RDPATH version (no editor)
- `[s]` Skip for now (no editor)

**Options after viewing**:
- `[g]` Keep Git version
- `[r]` Keep RDPATH version
- `[m]` Use manual merge (if you created file)
- `[s]` Skip for now
- `[b]` View files again

**Conflict display**:
```
╔═════════════════════════════════════════════════════╗
║  Conflict Detected: config.json
╚═════════════════════════════════════════════════════╝

  Git version:     /tmp/clone/config.json.git
    Size: 2KB       Modified: 2025-11-10 14:30:00

  RDPATH version:  /tmp/clone/config.json.rdpath
    Size: 3KB       Modified: 2025-11-11 09:15:00

  [v] View files in editor first
  [g] Keep Git version
  [r] Keep RDPATH version
  [s] Skip for now

Your choice [v/g/r/s]: _
```

### 5. Pre-Merge Summary

**When**: Before final git commit confirmation

**Shows**:
- All files to be merged (with version kept)
- All rejected files (.rej extension)
- All unchanged files (identical)
- Total counts

**Example**:
```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Merge Summary - Session: my-feature
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Files to be merged:
  ✅ config.json (kept RDPATH version)
  ✅ utils.sh (kept Git version)
  ✅ main.py (manual merge)

Files rejected:
  ❌ config.json.my-feature.git.rej (discarded Git version)
  ❌ utils.sh.my-feature.rdpath.rej (discarded RDPATH version)

Unchanged files (identical):
  ✓ package.json
  ✓ LICENSE
  ✓ README.md

Total: 3 merged, 2 rejected, 3 unchanged

Proceed with git add/commit/push? [y/N] _
```

---

## Common Workflows

### Workflow 1: Simple Merge (No Conflicts)
```bash
./sbmerge.sh archive.tar.gz

# Output:
[info] Classifying arguments...
✓ file1.txt (identical)
✓ file2.txt (identical)
✓ file3.txt (identical)

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Merge Summary - Session: default
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Unchanged files (identical):
  ✓ file1.txt
  ✓ file2.txt
  ✓ file3.txt

Total: 0 merged, 0 rejected, 3 unchanged

Proceed with git add/commit/push? [y/N] y
```

### Workflow 2: Merge with Trivial Conflicts
```bash
./sbmerge.sh git:repo.git archive.tar.gz

# Output:
⚠️  Conflict: config.json

╔═════════════════════════════════════════════════════╗
║  Conflict Detected: config.json
╚═════════════════════════════════════════════════════╝

  Git version:     /tmp/clone/config.json.git
    Size: 2KB       Modified: 2025-11-10 14:30:00

  RDPATH version:  /tmp/clone/config.json.rdpath
    Size: 2KB       Modified: 2025-11-11 09:15:00

Your choice [v/g/r/s]: g  # Keep git version without viewing

✓ Resolved: Kept Git version
  ❌ Rejected: RDPATH version → config.json.default.rdpath.rej
```

### Workflow 3: Merge with Complex Conflicts
```bash
./sbmerge.sh archive1.tar.gz archive2.tar.gz

# Output:
⚠️  Conflict: complex.js

╔═════════════════════════════════════════════════════╗
║  Conflict Detected: complex.js
╚═════════════════════════════════════════════════════╝

  Git version:     /tmp/clone/complex.js.git
    Size: 15KB      Modified: 2025-11-10 14:30:00

  RDPATH version:  /tmp/clone/complex.js.rdpath
    Size: 18KB      Modified: 2025-11-11 09:15:00

Your choice [v/g/r/s]: v  # View files first

# Editor opens with both files (vimdiff if available)

# After viewing:
Your choice [g/r/m/s/b]: m  # I manually merged them

✓ Resolved: Using your manually merged version
  ❌ Original versions saved with .rej extension
```

### Workflow 4: Merge into Current Directory (Dangerous)
```bash
cd /home/user/my-project
./sbmerge.sh archive.tar.gz

# Output:
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Safety Check: /home/user/my-project
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

╔═══════════════════════════════════════════════════════╗
║  ⚠️  DANGER: Target is your CURRENT DIRECTORY        ║
╚═══════════════════════════════════════════════════════╝

Merging into your current working directory is DANGEROUS:
  ⚠️  Can overwrite files you're actively using
  ⚠️  May break running processes
  ⚠️  Can corrupt your working environment

Type 'I UNDERSTAND THE RISKS' to continue: I UNDERSTAND THE RISKS

[warn] Proceeding at your own risk...
```

### Workflow 5: Named Session
```bash
SESSION_NAME=feature-auth ./sbmerge.sh archive.tar.gz

# Output:
[info] Session: feature-auth
⚠️  Conflict: auth.js
    Created: auth.js.feature-auth.git and auth.js.feature-auth.rdpath

# After resolution:
✅ auth.js (kept Git version)
❌ auth.js.feature-auth.rdpath.rej (rejected RDPATH version)

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Merge Summary - Session: feature-auth
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Files to be merged:
  ✅ auth.js (kept Git version)

Files rejected:
  ❌ auth.js.feature-auth.rdpath.rej (discarded rdpath version)

Total: 1 merged, 1 rejected, 0 unchanged
```

---

## File Naming Reference

### Session-Tracked Files

**Format**: `filename.SESSION.SOURCE.extension`

**Examples**:
- `config.json.my-project.git.backup` - Git backup from "my-project" session
- `config.json.my-project.rdpath.backup` - RDPATH backup from "my-project" session
- `config.json.my-project.git.rej` - Rejected Git version
- `config.json.my-project.rdpath.rej` - Rejected RDPATH version

**Conflict markers** (temporary):
- `config.json.my-project.git` - Git version (for resolution)
- `config.json.my-project.rdpath` - RDPATH version (for resolution)

**Benefits**:
- Easy to identify which session created which files
- Can clean up by session: `rm *.my-project.*`
- Clear audit trail
- No confusion between different merge sessions

---

## Cleanup

### Remove rejected files
```bash
# From current session
rm *.${SESSION_NAME:-default}.*.rej

# From specific session
rm *.my-project.*.rej

# All rejected files
rm *.*.rej
```

### Remove backups from session
```bash
# Current session backups
rm *.${SESSION_NAME:-default}.*.backup

# Specific session backups
rm *.my-project.*.backup

# All backups
rm *.*.backup
```

### Remove all session-tracked files
```bash
# All files from specific session
rm *.my-project.*

# All session-tracked files
rm *.*.*.{backup,rej}
```

---

## Tips & Tricks

### 1. Use Named Sessions
```bash
# Name sessions by feature/branch
SESSION_NAME=feature-auth ./sbmerge.sh archive.tar.gz
SESSION_NAME=bugfix-123 ./sbmerge.sh archive.tar.gz

# Easy to track which files belong to which merge
ls *.feature-auth.*
ls *.bugfix-123.*
```

### 2. Review Before Committing
```bash
# The pre-merge summary shows everything
# Review carefully before saying 'y'

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Merge Summary - Session: my-project
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Files to be merged:
  ✅ config.json (kept RDPATH version)  # ← Check this!
  ✅ utils.sh (kept Git version)        # ← Check this!

Files rejected:
  ❌ config.json.my-project.git.rej     # ← Discarded!
```

### 3. Use Metadata for Quick Decisions
```bash
# If sizes are very different, probably not mergeable
  Git version:     Size: 2KB
  RDPATH version:  Size: 150KB  # ← Very different!

# If dates are old vs new, probably keep new
  Git version:     Modified: 2025-01-10  # Old
  RDPATH version:  Modified: 2025-11-11  # New ← Keep this?
```

### 4. Save Rejected Files for Reference
```bash
# .rej files are kept for review
cat config.json.my-project.git.rej  # See what was rejected
diff config.json config.json.my-project.git.rej  # Compare
```

### 5. Test in /tmp First
```bash
# Test dangerous merges in safe location first
cd /tmp
./sbmerge.sh archive.tar.gz

# No safety warnings, safe to experiment
```

---

## Troubleshooting

### "Input is not from a terminal"
**Fixed** in current version. If you see this:
- Update to latest sbmerge.sh
- Conflict resolution now uses `/dev/tty` correctly

### Classification not detecting archive
```bash
# Force classification with explicit prefix
./sbmerge.sh archive:file.tar.gz

# Or check file is valid
unzip -t file.zip
tar -tzf file.tar.gz
```

### Safety check blocking merge
```bash
# Review the warning carefully
# If sure, follow the confirmation prompts
# Or use a different target directory

# Create managed directory first
./sbmerge.sh --create-managed /tmp/safe-target
# Then merge into it (no warnings)
```

---

## See Also

- **ADVANCED_MERGE_ARCHITECTURE.md**: Complete architectural design
- **INTEGRATION_GUIDE.md**: Integration instructions
- **IMPLEMENTATION_SUMMARY.md**: What was implemented
- **INTEGRATION_COMPLETE.md**: Integration completion summary

---

**Quick Reference Version**: 1.0
**Last Updated**: 2025-11-11
**For Script Version**: Enhanced (with smart backup, classification, safety)
