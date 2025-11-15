# The Catch: SAFE_NEW vs WARNING_EXTERNAL

## The Detection Logic (detect_live_directory)

```bash
# Line 181-184: Check if target exists
if [[ ! -e "$target_dir" ]]; then
  echo "SAFE_NEW"    # ← Will auto-create with marker!
  return 0
fi

# Lines 203-206: Check if managed
if [[ -f "$target_dir/.sbmerge_managed" ]]; then
  echo "SAFE_MANAGED"
  return 0
fi

# Line 209: Exists but no marker
echo "WARNING_EXTERNAL"
```

## The SAFE_NEW Handler (line 389-393)

```bash
SAFE_NEW)
  echo "✅ Target will be created (safe)" >&2
  # Create as managed directory
  create_managed_directory "$target" "$session_name"  # ← Auto-adds marker!
  ;;
```

## The Catch

**generate_clone_path() at line 995:**
```bash
mkdir -p "$repo_dir"  # ← Creates directory WITHOUT marker!
```

**Result:**
- Directory EXISTS when safety_check runs
- No .sbmerge_managed marker yet
- Can't be SAFE_NEW (exists!)
- Can't be SAFE_MANAGED (no marker!)
- → Falls through to WARNING_EXTERNAL

## The Intended Flow

The RSG algorithm expects:
1. **Ready phase**: generate_clone_path() returns path (NO mkdir)
2. **Ready phase**: safety_check detects SAFE_NEW → creates with marker
3. **Set phase**: git clone into managed directory
4. **Go phase**: process archives into managed directory

## Current Bug

generate_clone_path() creates directory too early (line 995), breaking the SAFE_NEW detection!

## Fix Options

**Option A**: Remove mkdir from generate_clone_path() - let SAFE_NEW handler create it
**Option B**: Add create_managed_directory() call in generate_clone_path() after mkdir
**Option C**: Make detect_live_directory() registry-aware (check registry before WARNING_EXTERNAL)

Recommendation: **Option A** (cleanest, respects RSG design)
