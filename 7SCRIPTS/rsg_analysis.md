# Ready-Set-Go Phase Algorithm Analysis

## State Definitions (lines 73-94)

**R (Ready)**: Initial configuration phase
- Default state
- No repository cloned yet
- Exploring paths, gathering configuration

**S (Set)**: Repository prepared
- Has GIT_REMOTE configured
- GIT_CLONE_DIR exists with .git directory
- Repository successfully cloned
- Ready to process archives

**G (Go)**: Execution phase
- PROCESSED_ARCHIVES > 0, OR
- commit_count > 1
- Actual work has been done

## Safety Check Logic (live_directory_safety.sh:279)

```bash
if [[ "$phase_mode" == "go" ]] || [[ "${SESSION_STATE:-}" == "G" ]]; then
  is_go_phase=1
fi
```

Triggers strict mode if:
1. Explicitly passed phase_mode="go", OR
2. SESSION_STATE auto-computed as "G"

## The Twist: WARNING_EXTERNAL vs SAFE_MANAGED

### WARNING_EXTERNAL behavior:
- **Ready/Set phase** (is_go_phase=0):
  - Advisory mode (line 357)
  - Quiet [Y/n] confirmation
  - Message: "You can review/backup before Go phase"
  
- **Go phase** (is_go_phase=1):
  - Strict mode (line 371)
  - Forces backup choice
  - Warns about overwriting

### SAFE_MANAGED behavior:
- Just prints ✅ and continues
- No phase checking needed

## The Current Issue

Line 4909: `safety_check_before_merge "$GIT_CLONE_DIR" "$SESSION_NAME"`
- Only 2 parameters → phase_mode defaults to "ready"
- But directory just created by generate_clone_path()
- No .sbmerge_managed marker yet
- Appears as WARNING_EXTERNAL (technically correct!)

## The Question

Should newly created directories get:
1. Immediate marker when mkdir happens? → SAFE_MANAGED
2. Marker only after git clone succeeds? → WARNING_EXTERNAL initially

Current design: Option 2 (marker after git clone)
Effect: Even self-created dirs trigger WARNING_EXTERNAL warning
