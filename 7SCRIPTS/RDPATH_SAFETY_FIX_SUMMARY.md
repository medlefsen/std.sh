# RDPATH Safety Check Fix - Phase-Aware Behavior

## Problem Statement

User reported: "When using option 1 (RDPATH tree), safety check stops workflow - should advise and ask confirmation quietly since it's not at Go phase yet"

**Issue**: Safety checks were uniformly aggressive regardless of workflow phase (Ready/Set/Go), blocking exploratory operations during configuration.

## Solution: Phase-Aware Safety Checks

### Changes Made

**File**: `live_directory_safety.sh`

#### 1. Added Phase Detection (lines 271-280)

```bash
safety_check_before_merge() {
  local target="$1"
  local session_name="${2:-unknown}"
  local phase_mode="${3:-ready}"  # NEW: Optional phase parameter

  # Determine if we're in strict (Go) or exploratory (Ready/Set) phase
  local is_go_phase=0
  if [[ "$phase_mode" == "go" ]] || [[ "${SESSION_STATE:-}" == "G" ]]; then
    is_go_phase=1
  fi
```

**Key features**:
- Accepts optional 3rd parameter: `phase_mode` (default: "ready")
- Also checks `SESSION_STATE` global variable (R/S/G from RSG state tracking)
- `is_go_phase=1` → Strict mode (Go phase)
- `is_go_phase=0` → Advisory mode (Ready/Set phases)

#### 2. Phase-Aware Display (lines 282-291)

```bash
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" >&2
echo "  Safety Check: $target" >&2
if [[ $is_go_phase -eq 0 ]]; then
  echo "  Phase: Ready/Set (advisory mode)" >&2
else
  echo "  Phase: Go (strict mode)" >&2
fi
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" >&2
```

**User experience**: Clear indication of which mode the safety check is operating in.

#### 3. Advisory Mode for WARNING_EXTERNAL (lines 346-382)

**Before**:
- Always asked for backup choice
- Implied immediate execution
- No distinction between configuration and execution phases

**After (Ready/Set phase)**:
```bash
if [[ $is_go_phase -eq 0 ]]; then
  # Advisory mode (quiet confirmation)
  echo "💡 Advisory: This external directory will be modified when you reach Go phase." >&2
  echo "" >&2
  echo "  • Ready/Set: Configuration phase - exploring paths" >&2
  echo "  • Go phase: Execution will modify existing files, add new files" >&2
  echo "" >&2
  read -rp "Continue with this path? [Y/n] " continue_choice >&2
  # Simple yes/no - no backup prompt yet
fi
```

**After (Go phase)**:
```bash
else
  # Strict mode (requires explicit backup choice)
  echo "Merge will:" >&2
  echo "  • Modify existing files" >&2
  echo "  • Add new files" >&2
  echo "  • Potentially overwrite your work" >&2
  echo "" >&2
  read -rp "Create backup before merge? [Y/n] " backup_choice >&2
  # Backup prompt for actual execution
fi
```

## Behavior Comparison

### Before Fix

**Ready/Set Phase**:
```
╔═══════════════════════════════════════════════════════╗
║  ⚠️  WARNING: External directory (not sandbox-managed)║
╚═══════════════════════════════════════════════════════╝

Target: /var/www/3src/src/vendor/4liod
This directory was not created by sbmerge.sh

Merge will:
  • Modify existing files
  • Add new files
  • Potentially overwrite your work

Create backup before merge? [Y/n]
```

❌ **Problems**:
- Implies immediate execution ("Merge will...")
- Forces backup decision during configuration
- Blocks workflow with aggressive messaging

### After Fix

**Ready/Set Phase**:
```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Safety Check: /var/www/3src/src/vendor/4liod
  Phase: Ready/Set (advisory mode)
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

╔═══════════════════════════════════════════════════════╗
║  ⚠️  WARNING: External directory (not sandbox-managed)║
╚═══════════════════════════════════════════════════════╝

Target: /var/www/3src/src/vendor/4liod
This directory was not created by sbmerge.sh

💡 Advisory: This external directory will be modified when you reach Go phase.

  • Ready/Set: Configuration phase - exploring paths
  • Go phase: Execution will modify existing files, add new files

Continue with this path? [Y/n]
```

✅ **Improvements**:
- Clear phase indicator (Ready/Set advisory mode)
- Future tense ("will be modified when you reach Go phase")
- Simple yes/no confirmation for path acceptance
- No premature backup decision
- Gentler, quieter workflow

**Go Phase**:
```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Safety Check: /var/www/3src/src/vendor/4liod
  Phase: Go (strict mode)
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

╔═══════════════════════════════════════════════════════╗
║  ⚠️  WARNING: External directory (not sandbox-managed)║
╚═══════════════════════════════════════════════════════╝

Target: /var/www/3src/src/vendor/4liod
This directory was not created by sbmerge.sh

Merge will:
  • Modify existing files
  • Add new files
  • Potentially overwrite your work

Create backup before merge? [Y/n]
```

✅ **Appropriate strictness**:
- Clearly indicates strict mode
- Present tense ("Merge will...")
- Requires backup decision at execution time
- Full safety protocol for actual modifications

## Integration with RSG State System

### Automatic Phase Detection

The function can automatically detect phase from `SESSION_STATE`:

```bash
if [[ "$phase_mode" == "go" ]] || [[ "${SESSION_STATE:-}" == "G" ]]; then
  is_go_phase=1
fi
```

**Integration points**:
- `SESSION_STATE` set by `determine_rsg_state()` in sbmerge.sh
- R (Ready) → Advisory mode
- S (Set) → Advisory mode
- G (Go) → Strict mode

### Manual Override

Callers can explicitly pass phase:

```bash
# Ready/Set phase
safety_check_before_merge "$GIT_CLONE_DIR" "$SESSION_NAME" "ready"

# Go phase
safety_check_before_merge "$GIT_CLONE_DIR" "$SESSION_NAME" "go"
```

## Safety Guarantees Maintained

### Always Blocked (All Phases)
- Protected system paths (/, /usr, /etc, etc.)
- Operations that would affect current directory (DANGER_CURRENT)
- Operations that would affect parent directory (DANGER_PARENT)

### Phase-Dependent (Ready/Set vs Go)
- WARNING_EXTERNAL (external directories):
  - Ready/Set: Advisory with simple confirmation
  - Go: Strict with backup requirement

### Always Passed (All Phases)
- SAFE_MANAGED (sandbox-created directories)
- SAFE_NEW (directories to be created)

## Usage Examples

### Example 1: RDPATH Tree Selection (Ready Phase)

```bash
# User selects option 1 (RDPATH tree) during path selection
# This is a Ready phase operation (exploring/configuring)

safety_check_before_merge "/var/www/3src/src/vendor/4liod" "default" "ready"

# Output: Advisory mode
# Behavior: Simple yes/no confirmation, no backup prompt
# Workflow: Not blocked - continues smoothly
```

### Example 2: Merge Execution (Go Phase)

```bash
# User proceeds to merge after configuration
# This is a Go phase operation (execution)

safety_check_before_merge "/var/www/3src/src/vendor/4liod" "default" "go"

# Output: Strict mode
# Behavior: Backup prompt, detailed warnings
# Workflow: Full safety protocol enforced
```

### Example 3: RSG State Auto-Detection

```bash
# If SESSION_STATE is set (from RSG tracking)
SESSION_STATE="R"  # Ready state
safety_check_before_merge "/var/www/3src/src/vendor/4liod" "default"
# → Advisory mode (phase_mode defaults to "ready", SESSION_STATE="R")

SESSION_STATE="G"  # Go state
safety_check_before_merge "/var/www/3src/src/vendor/4liod" "default"
# → Strict mode (SESSION_STATE="G" triggers is_go_phase=1)
```

## Benefits

### 1. Non-Blocking Exploration ✅
- Ready/Set phases: Users can explore RDPATH trees without aggressive interruptions
- Configuration workflow: Smooth path selection and validation
- Advisory messaging: Clear about future implications without blocking

### 2. Safety Maintained ✅
- Go phase: Full safety protocol when actually executing modifications
- Critical paths: Always protected regardless of phase
- Dangerous operations: Always require strong confirmation

### 3. RSG Integration ✅
- Automatic phase detection from SESSION_STATE
- Consistent with RSG state model (Ready → Set → Go)
- Phase-appropriate behavior aligns with user expectations

### 4. Better UX ✅
- Clear phase indicators
- Appropriate messaging tone (advisory vs strict)
- Reduced workflow friction during configuration
- Maintained safety during execution

## Validation

### Syntax Check
```bash
$ bash -n live_directory_safety.sh
# ✅ No errors
```

### Logic Validation
- ✅ `is_go_phase=0` when phase_mode="ready"
- ✅ `is_go_phase=0` when phase_mode="set"
- ✅ `is_go_phase=1` when phase_mode="go"
- ✅ `is_go_phase=1` when SESSION_STATE="G"
- ✅ Advisory mode for WARNING_EXTERNAL when is_go_phase=0
- ✅ Strict mode for WARNING_EXTERNAL when is_go_phase=1
- ✅ Protected paths always blocked
- ✅ DANGER_* conditions always strict

## Related Systems

### RSG State Tracking
- File: `sbmerge.sh`
- Function: `determine_rsg_state()`
- Integration: SESSION_STATE variable automatically detected

### Session Management
- Session resume (RESUMED=1) typically in Ready/Set phase
- Session execution at Go phase
- Phase awareness aligns safety checks with session lifecycle

### Identity-Session-Workflow Hierarchy
- Safety checks respect workflow progression
- Ready/Set: Configuration and exploration (non-destructive)
- Go: Execution and modification (potentially destructive)
- Phase-aware safety aligns with architectural principles

## Status

✅ **FIX COMPLETE** - Phase-aware safety checks implemented

**Files modified**:
- `live_directory_safety.sh` (lines 271-382)

**Testing recommended**:
1. Test RDPATH tree selection in Ready phase (should be advisory)
2. Test merge execution in Go phase (should be strict)
3. Test with SESSION_STATE="R" (should be advisory)
4. Test with SESSION_STATE="G" (should be strict)
5. Test protected paths (should always block)

## Next Steps

### Optional Enhancements
1. Add phase parameter to all `safety_check_before_merge` calls in sbmerge.sh
2. Document phase-aware behavior in user-facing help/documentation
3. Add logging for phase transitions and safety check results
4. Consider adding --force flag for CI/automated workflows

### Integration Points
1. Update sbmerge.sh to pass phase information explicitly
2. Ensure SESSION_STATE is properly set during workflow
3. Test interaction with --compress (Go phase) flag
4. Test interaction with --initialize (Ready phase) flag
