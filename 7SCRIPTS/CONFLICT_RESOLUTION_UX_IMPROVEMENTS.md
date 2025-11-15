# Conflict Resolution UX Improvements

**Date**: 2025-11-10
**Issues Fixed**:
1. Menu doesn't loop back after showing conflict list
2. Pruning message implies immediate commit

---

## Issue 1: Menu Doesn't Return After Showing List

### Problem

When user selects option 2 (Show conflict file list), the script displays the list but then **immediately exits the conflict resolution interface** and continues to the next phase:

```
Options:
  [1] Open conflict files in editor (default)
  [2] Show conflict file list
  [3] Continue without resolving (conflicts remain)

Choice [1-3]: 2

Conflict files:
identity_SM_state.rdpath
symlation.3src.git
CLAUDE.md.git
[... more files ...]

Do you want to prune files by pattern before committing? [y/N]  ← WRONG!
```

**User expectation**: After viewing the list, return to the menu to choose an action (edit conflicts or continue).

**Actual behavior**: Script proceeds to next phase (pruning), giving no opportunity to resolve conflicts.

### Solution

**Wrapped conflict resolution in a `while true` loop** (lines 4537-4642):

```bash
# BEFORE (NO LOOP):
if ! sync_rdpath_bidirectional "$GIT_CLONE_DIR" "$CLONE_BASE_PATH"; then
  echo "Options:"
  echo "  [1] Open conflict files in editor (default)"
  echo "  [2] Show conflict file list"
  echo "  [3] Continue without resolving (conflicts remain)"

  read -rp "Choice [1-3]: " conflict_choice

  case "$conflict_choice" in
    1) # resolve conflicts ;;
    2) # show list ;;        ← Exits immediately after
    3) # continue ;;
  esac
fi

# AFTER (WITH LOOP):
if ! sync_rdpath_bidirectional "$GIT_CLONE_DIR" "$CLONE_BASE_PATH"; then
  while true; do  # ← Loop added
    echo "Options:"
    echo "  [1] Open conflict files in editor (default)"
    echo "  [2] Show conflict file list"
    echo "  [3] Continue without resolving (conflicts remain)"

    read -rp "Choice [1-3]: " conflict_choice

    case "$conflict_choice" in
      1)
        # resolve conflicts
        break  # Exit loop after resolving
        ;;
      2)
        # show list
        # (no break - loops back to menu)
        ;;
      3)
        # continue
        break  # Exit loop
        ;;
      *)
        echo "[error] Invalid choice. Please select 1, 2, or 3."
        ;;
    esac
  done
fi
```

**Key changes**:
- Line 4537: Added `while true; do` loop wrapper
- Line 4624: Added `break` after option 1 (resolve) completes
- Line 4632: **No `break`** for option 2 (show list) - loops back to menu
- Line 4636: Added `break` for option 3 (continue)
- Lines 4638-4640: Added `*)` case for invalid input
- Line 4642: Added `done` to close the loop

### New User Experience

```
Options:
  [1] Open conflict files in editor (default)
  [2] Show conflict file list
  [3] Continue without resolving (conflicts remain)

Choice [1-3]: 2

Conflict files:
identity_SM_state.rdpath
symlation.3src.git
CLAUDE.md.git
[... more files ...]

╔════════════════════════════════════════════════════════╗
║  ⚠️  Manual Conflict Resolution Required              ║
╚════════════════════════════════════════════════════════╝

Options:                                    ← Menu returns!
  [1] Open conflict files in editor (default)
  [2] Show conflict file list
  [3] Continue without resolving (conflicts remain)

Choice [1-3]: _                             ← User can now choose action
```

**Benefits**:
- User can view the list multiple times
- User can decide whether to resolve after seeing the list
- Matches standard menu interaction patterns
- Prevents accidental skip of conflict resolution

---

## Issue 2: Confusing Pruning Message

### Problem

After the conflict resolution phase, the script displays:

```
Do you want to prune files by pattern before committing? [y/N]
```

**Issues with this message**:
1. ⚠️ **"before committing"** - Implies a git commit will happen immediately, which is **misleading**
   - No commit happens at this stage
   - This is just file selection/filtering
   - Commit (if any) happens much later

2. ⚠️ **"prune files by pattern"** - Technical jargon without context
   - Doesn't explain what pruning does
   - Doesn't give examples
   - Doesn't explain the benefit

3. ⚠️ **Abrupt transition** - No visual separation or context from previous phase

### Solution

**Replaced with clear, contextual prompt** (lines 4715-4722):

```bash
# BEFORE (CONFUSING):
echo
read -rp "Do you want to prune files by pattern before committing? [y/N] " prune_choice

# AFTER (CLEAR):
echo
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  File Selection: Prune Unwanted Files"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo
echo "You can exclude files from the merge by pattern (e.g., *.log, node_modules/*, etc.)"
echo "This helps you select only the files you want to work with."
echo
read -rp "Do you want to filter files by pattern? [y/N] " prune_choice
```

**Improvements**:

1. **Visual separator** (lines 4715-4717)
   - Clear section header with decorative border
   - "File Selection: Prune Unwanted Files" - explicit purpose
   - Creates visual break from previous phase

2. **Context explanation** (line 4719)
   - Explains what pruning does: "exclude files from the merge"
   - Gives concrete examples: `*.log`, `node_modules/*`
   - Shows pattern syntax

3. **User benefit** (line 4720)
   - Explains why: "helps you select only the files you want to work with"
   - Positive framing (selection vs. deletion)

4. **Clearer question** (line 4722)
   - "Do you want to filter files by pattern?" - clearer verb
   - Removed misleading "before committing" phrase
   - Focus on current action, not future steps

### New User Experience

```
[... conflict resolution complete ...]

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  File Selection: Prune Unwanted Files
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

You can exclude files from the merge by pattern (e.g., *.log, node_modules/*, etc.)
This helps you select only the files you want to work with.

Do you want to filter files by pattern? [y/N] _
```

**Benefits**:
- Clear section transition
- User understands what action is being offered
- Examples guide proper usage
- No false expectation of immediate commit
- Positive framing (filter/select vs. delete/remove)

---

## Implementation Details

### Loop Control Flow

```
┌─────────────────────────────────────┐
│  Conflicts Detected                 │
└────────────┬────────────────────────┘
             │
             v
┌─────────────────────────────────────┐
│  while true; do                     │◄──┐
│                                     │   │
│  ╔═══════════════════════════════╗ │   │
│  ║ Conflict Resolution Menu       ║ │   │
│  ╚═══════════════════════════════╝ │   │
│                                     │   │
│  [1] Open in editor                │   │
│  [2] Show list      ───────────────┼───┘ (loop back)
│  [3] Continue                      │
│                                     │
│  Choice: _                         │
└────────────┬────────────────────────┘
             │
             v
     ┌───────┴────────┐
     │                │
   [1]              [3]
     │                │
     v                v
  resolve          continue
     │                │
     └────────┬───────┘
              │
            break
              │
              v
       ┌──────────────┐
       │ Next Phase   │
       └──────────────┘
```

### Menu Loop Behavior

| Option | Action | Behavior | Break? |
|--------|--------|----------|--------|
| 1 | Open in editor | Resolve conflicts interactively | ✅ Yes - exits after completion |
| 2 | Show list | Display conflict files | ❌ No - loops back to menu |
| 3 | Continue | Skip resolution | ✅ Yes - exits immediately |
| Invalid | Error message | Display error | ❌ No - loops back to menu |

### Error Handling

Added catch-all case for invalid input:
```bash
*)
  echo "[error] Invalid choice. Please select 1, 2, or 3."
  ;;
```

This prevents the script from proceeding with undefined behavior if user enters something other than 1, 2, or 3.

---

## Testing

### Syntax Validation
```bash
bash -n /var/www/3src/src/vendor/4liod/scripts/sbmerge.sh
```
**Result**: ✅ Passed (no syntax errors)

### Test Case 1: View List, Then Resolve

**User actions**:
1. Select option 2 (show list)
2. Review conflicts
3. Select option 1 (resolve in editor)
4. Resolve conflicts

**Expected**:
- List displays
- Menu returns
- Editor opens for each conflict
- User can resolve systematically

### Test Case 2: View List Multiple Times

**User actions**:
1. Select option 2 (show list)
2. Select option 2 again (show list again)
3. Select option 2 again (show list third time)
4. Select option 3 (continue)

**Expected**:
- List displays each time
- Menu returns after each display
- Finally exits on option 3

### Test Case 3: Invalid Input Recovery

**User actions**:
1. Type "4" (invalid)
2. Type "abc" (invalid)
3. Type "2" (valid - show list)
4. Type "1" (valid - resolve)

**Expected**:
- Error message for invalid inputs
- Menu returns after each error
- Proceeds normally with valid input

### Test Case 4: Pruning Message Clarity

**User observation**:
After conflict resolution, user sees:

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  File Selection: Prune Unwanted Files
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

You can exclude files from the merge by pattern (e.g., *.log, node_modules/*, etc.)
This helps you select only the files you want to work with.

Do you want to filter files by pattern? [y/N]
```

**Expected understanding**:
- User knows this is about file selection (not commit)
- User sees examples of what patterns look like
- User understands the benefit (selective merge)
- User is not confused about timing

---

## Related UX Improvements

This builds on previous fixes:

1. **Menu display hanging** (FIXED) - Added timeout to environment detection
2. **Subshell variable scoping** (FIXED) - Used temp files for array updates
3. **Missing conflict resolver** (FIXED) - Added interactive resolution
4. **Session directory creation** (FIXED) - Ensured directory exists before write
5. **Menu looping** (FIXED) ← **YOU ARE HERE**
6. **Pruning message clarity** (FIXED) ← **YOU ARE HERE**

---

## User Experience Design Principles Applied

### 1. **Reversibility**
- User can go back (option 2 loops to menu)
- No irreversible actions without confirmation
- Multiple chances to review before deciding

### 2. **Clarity**
- Clear section headers with visual separators
- Explicit explanations of what each action does
- Examples provided for technical operations

### 3. **Guidance**
- Examples in prompts: `*.log`, `node_modules/*`
- Benefit statements: "helps you select only the files you want"
- Default options indicated: `[y/N]` means N is default

### 4. **Error Recovery**
- Invalid input doesn't crash or proceed
- Error message explains what's expected
- Menu redisplays for retry

### 5. **Progressive Disclosure**
- Option 2 (show list) lets user see scope before committing to action
- No forced action until user is ready
- Information available when needed, not overwhelming upfront

### 6. **Appropriate Feedback**
- Visual separators mark phase transitions
- Status messages confirm actions taken
- Errors clearly marked with `[error]` prefix

---

## Documentation

### For Users

**Q: Why does the menu keep coming back after I select option 2?**

A: This is intentional! Option 2 lets you review the conflict list without committing to an action. After seeing the list, the menu returns so you can decide what to do:
- Option 1: Resolve the conflicts now
- Option 2: View the list again
- Option 3: Continue without resolving (you can resolve later)

**Q: What does "filter files by pattern" mean?**

A: It means you can exclude certain files from the merge using wildcard patterns. For example:
- `*.log` - excludes all log files
- `node_modules/*` - excludes the entire node_modules directory
- `*.tmp` - excludes all temporary files

This helps you focus on only the files you care about.

**Q: Does selecting "yes" for file filtering commit my changes?**

A: No! It only helps you select which files to include in your working directory. No git commit happens at this stage. You'll have separate opportunities later to review and commit changes if desired.

### For Developers

**Implementation Pattern**: Menu with Selective Loop

```bash
while true; do
  display_menu
  read choice

  case $choice in
    action_with_exit)
      do_action
      break  # Exit loop
      ;;
    informational_action)
      show_information
      # No break - loop back
      ;;
    invalid)
      show_error
      # No break - loop back
      ;;
  esac
done
```

This pattern allows:
- Informational commands to loop back
- Action commands to exit after completion
- Error recovery without script termination

---

## Status

✅ **Fixed**: Menu loops back after showing conflict list
✅ **Fixed**: Pruning message clarified and contextualized
✅ **Validated**: Syntax check passes
✅ **Ready**: For end-to-end testing

**Next**: User should test the complete conflict resolution workflow:
```bash
./scripts/sbmerge.sh git:4liod/4liod
```

Expected: Menu returns after viewing list, pruning message is clear about purpose.
