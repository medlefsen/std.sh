# 3src Cache Errors - Quick Fix Reference Card

**For**: Users experiencing `find` command errors
**System**: ROMiii-ALIOD Cache System
**Date**: 2025-11-02

---

## 🚨 Error: `bash: 3src_find_replacement: command not found`

### What Happened?

Your shell has a `find()` wrapper function but the underlying cache system isn't loaded.

### Quick Fix (Choose One)

```bash
# Option 1: Restart shell (RECOMMENDED)
exec bash

# Option 2: Remove broken function
unset -f find

# Option 3: Use system find directly
command find -name "test"

# Option 4: Load cache properly
source /var/www/3src/src/vendor/4liod/cache.4liod
export SRC_CONTEXT="active"
setup_find_alias
```

### Why It Happened

The `find` wrapper was exported from a previous session, but `3src_find_replacement` wasn't. This creates a broken dependency.

---

## 🚨 Error: `bash: ${3SRC_CONTEXT:-}: bad substitution`

### What Happened?

Old code used invalid variable name `3SRC_CONTEXT` (starts with digit).

### Quick Fix

```bash
# Restart shell to clear old functions
exec bash
```

### Status

✅ **FIXED** - All active files updated to `SRC_CONTEXT` (see `FIX_VERIFICATION_REPORT.md`)

---

## 🔍 Diagnostic Commands

```bash
# Check if find is overridden
type find

# Check if cache function exists
type 3src_find_replacement

# Check cache status
echo $SRC_CONTEXT
ls ~/.cache/3src/
```

---

## 📖 Full Documentation

For complete understanding of the cache system:
- **3SRC_CACHE_SYSTEM_ARCHITECTURE.md** - Complete cache architecture
- **FIX_VERIFICATION_REPORT.md** - Variable naming fix details
- **FIX_3SRC_CONTEXT_README.md** - Fix usage guide

---

## ⚡ When in Doubt

```bash
exec bash
```

**This fixes 95% of cache-related issues**

---

**Generated**: 2025-11-02
