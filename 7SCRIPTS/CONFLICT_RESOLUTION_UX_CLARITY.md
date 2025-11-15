# Conflict Resolution UX Clarity Improvements

**Date**: 2025-11-10
**Issue**: Unclear instructions during conflict resolution workflow
**Location**: Lines 4567-4660 in `sbmerge.sh`

---

## Problem

### User Feedback

> "It's not perfectly clear what the user is ask for"

### Original Messages

```
─────────────────────────────────────────────────────
Conflict: symlation.3src
Git version:    /home/3src/4liod/sandbox/.../symlation.3src.git
RDPATH version: /home/3src/4liod/sandbox/.../symlation.3src.rdpath
─────────────────────────────────────────────────────

Edit and save ONE version as: /home/3src/4liod/sandbox/.../symlation.3src
Then press Enter to continue...
```

**Problems with this message**:

1. ⚠️ **"Edit and save ONE version"** - Confusing instruction
   - Doesn't explain that TWO files will be opened
   - Doesn't explain what to do with the files
   - Implies user must edit, but they might just want to review
   - Doesn't explain the workflow

2. ⚠️ **No context** - User doesn't know what will happen next
   - Will both files open simultaneously (vimdiff)?
   - Will files open sequentially (vim)?
   - Do I need to edit them now or just review?

3. ⚠️ **Resolution options unclear** - After viewing files:
   ```
   Resolution options:
     [g] Use Git version (.git)
     [r] Use RDPATH version (.rdpath)
     [m] I manually created the resolved file
     [s] Skip this conflict
   ```
   - Options are terse without explanation
   - Doesn't explain what each option actually does
   - Option [m] especially confusing - when would I use this?

### User Experience Issues

**Confusion points**:
1. "Edit and save ONE version" → But two files open? Which one to edit?
2. No explanation of vimdiff vs sequential editing
3. No guidance on whether editing is required or optional
4. Resolution options lack context about consequences
5. No clear workflow: view → decide → resolve

---

## Solution

### Improved Pre-Editor Instructions (Lines 4567-4589)

```bash
# BEFORE (UNCLEAR):
echo "─────────────────────────────────────────────────────"
echo "Conflict: $(basename "$base_file")"
echo "Git version:    $git_conflict"
echo "RDPATH version: $rdpath_conflict"
echo "─────────────────────────────────────────────────────"
echo
echo "Edit and save ONE version as: $base_file"
echo "Then press Enter to continue..."
read -r </dev/tty

# AFTER (CLEAR):
echo "╔═════════════════════════════════════════════════════╗"
echo "║  Conflict Detected: $(basename "$base_file")"
echo "╚═════════════════════════════════════════════════════╝"
echo
echo "Two versions of this file exist:"
echo "  • Git version:    $git_conflict"
echo "  • RDPATH version: $rdpath_conflict"
echo
echo "Next steps:"
if command -v vimdiff &>/dev/null; then
  echo "  1. Vimdiff will open showing both versions side-by-side"
  echo "  2. Review the differences between the files"
  echo "  3. Close vimdiff when done (you don't need to edit)"
  echo "  4. You'll be asked which version to keep"
else
  echo "  1. First file ($editor) will open: Git version"
  echo "  2. Then second file will open: RDPATH version"
  echo "  3. Review both files (you don't need to edit them)"
  echo "  4. You'll be asked which version to keep"
fi
echo
read -rp "Press Enter to view the conflict files..." </dev/tty
```

**Improvements**:

1. **Visual hierarchy** (lines 4568-4570)
   - Box drawing characters create clear section header
   - Stands out from surrounding text
   - Professional appearance

2. **Clear context** (lines 4572-4574)
   - "Two versions of this file exist:" - explicit statement
   - Bullet points for visual clarity
   - File paths labeled with version type

3. **Workflow preview** (lines 4576-4587)
   - Numbered steps show what will happen
   - Different instructions for vimdiff vs sequential editing
   - Explicitly states: "you don't need to edit"
   - Sets expectation: "You'll be asked which version to keep"

4. **Better prompt** (line 4589)
   - "Press Enter to view the conflict files..." - action-oriented
   - "view" instead of "continue" - clearer purpose
   - More engaging than passive "Then press Enter..."

### Editor Launch Messages (Lines 4593-4602)

```bash
# BEFORE (NO CONTEXT):
if command -v vimdiff &>/dev/null; then
  vimdiff "$git_conflict" "$rdpath_conflict" </dev/tty
else
  $editor "$git_conflict" </dev/tty
  $editor "$rdpath_conflict" </dev/tty
fi

# AFTER (WITH CONTEXT):
if command -v vimdiff &>/dev/null; then
  vimdiff "$git_conflict" "$rdpath_conflict" </dev/tty
else
  echo
  echo "[Viewing Git version - close editor when done reviewing]"
  $editor "$git_conflict" </dev/tty
  echo
  echo "[Viewing RDPATH version - close editor when done reviewing]"
  $editor "$rdpath_conflict" </dev/tty
fi
```

**Improvements**:
- Messages between sequential editor launches (lines 4597, 4600)
- User knows which version they're viewing
- Reminder to close when done reviewing
- Clear separation between the two files

### Improved Resolution Options (Lines 4606-4625)

```bash
# BEFORE (TERSE):
echo "Resolution options:"
echo "  [g] Use Git version (.git)"
echo "  [r] Use RDPATH version (.rdpath)"
echo "  [m] I manually created the resolved file"
echo "  [s] Skip this conflict"
read -rp "Choice: " resolve_choice </dev/tty

# AFTER (DESCRIPTIVE):
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "How do you want to resolve this conflict?"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo
echo "  [g] Keep Git version"
echo "      → Discard RDPATH changes, use what's in the repository"
echo
echo "  [r] Keep RDPATH version"
echo "      → Discard Git changes, use what's in your working directory"
echo
echo "  [m] I manually merged the files"
echo "      → I edited one of the files and saved my merged version"
echo "      → Use this if you combined changes from both versions"
echo
echo "  [s] Skip for now"
echo "      → Leave conflict unresolved, I'll fix it later"
echo
read -rp "Your choice [g/r/m/s]: " resolve_choice </dev/tty
```

**Improvements**:

1. **Visual separator** (lines 4606-4608)
   - Clear section header with decorative border
   - "How do you want to resolve this conflict?" - action-oriented question
   - Creates visual break from previous section

2. **Descriptive options with consequences** (lines 4610-4621)
   - Short label: "[g] Keep Git version"
   - Indented explanation: "→ Discard RDPATH changes, use what's in the repository"
   - User understands what will be kept AND what will be discarded
   - Blank lines between options for readability

3. **Clarified option [m]** (lines 4616-4618)
   - Two-line explanation
   - When to use: "I edited one of the files and saved my merged version"
   - Use case: "Use this if you combined changes from both versions"
   - No longer mysterious

4. **Better prompt** (line 4623)
   - "Your choice [g/r/m/s]:" - more personal, shows valid options
   - Clear expectation of single-letter response

### Improved Feedback Messages (Lines 4628-4660)

```bash
# BEFORE (MINIMAL):
case "$resolve_choice" in
  g)
    mv "$git_conflict" "$base_file"
    cp "$base_file" "${base_file//$GIT_CLONE_DIR/$CLONE_BASE_PATH}"
    rm -f "$rdpath_conflict"
    echo "✓ Using Git version"
    ;;
  r)
    mv "$rdpath_conflict" "$base_file"
    cp "$base_file" "${base_file//$GIT_CLONE_DIR/$CLONE_BASE_PATH}"
    rm -f "$git_conflict"
    echo "✓ Using RDPATH version"
    ;;
  m)
    if [[ -f "$base_file" ]]; then
      cp "$base_file" "${base_file//$GIT_CLONE_DIR/$CLONE_BASE_PATH}"
      rm -f "$git_conflict" "$rdpath_conflict"
      echo "✓ Using manually resolved version"
    else
      echo "⚠ No resolved file found at $base_file"
    fi
    ;;
  s)
    echo "⚠ Skipping - conflict files remain"
    ;;
esac

# AFTER (INFORMATIVE):
case "$resolve_choice" in
  g)
    mv "$git_conflict" "$base_file"
    cp "$base_file" "${base_file//$GIT_CLONE_DIR/$CLONE_BASE_PATH}"
    rm -f "$rdpath_conflict"
    echo "✓ Resolved: Kept Git version, discarded RDPATH version"
    ;;
  r)
    mv "$rdpath_conflict" "$base_file"
    cp "$base_file" "${base_file//$GIT_CLONE_DIR/$CLONE_BASE_PATH}"
    rm -f "$git_conflict"
    echo "✓ Resolved: Kept RDPATH version, discarded Git version"
    ;;
  m)
    if [[ -f "$base_file" ]]; then
      cp "$base_file" "${base_file//$GIT_CLONE_DIR/$CLONE_BASE_PATH}"
      rm -f "$git_conflict" "$rdpath_conflict"
      echo "✓ Resolved: Using your manually merged version"
    else
      echo "⚠  Error: No resolved file found at:"
      echo "   $base_file"
      echo "   You need to manually create this file with your merged changes."
      echo "   The conflict files remain for you to merge later."
    fi
    ;;
  s)
    echo "⚠  Skipped: Conflict remains unresolved"
    echo "   You can resolve it later by editing:"
    echo "   • $git_conflict"
    echo "   • $rdpath_conflict"
    ;;
  *)
    echo "⚠  Invalid choice '$resolve_choice' - skipping this conflict"
    ;;
esac
```

**Improvements**:

1. **Clear confirmation** (lines 4632, 4638, 4644)
   - "Resolved:" prefix indicates success
   - States what was kept AND what was discarded
   - Complete sentence, not terse abbreviation

2. **Better error message for [m]** (lines 4646-4650)
   - Multi-line error explanation
   - Shows the path that's missing
   - Explains what user needs to do
   - Reassures: "conflict files remain for you to merge later"

3. **Helpful skip message** (lines 4653-4656)
   - Explains what "skip" means: "Conflict remains unresolved"
   - Provides actionable next steps
   - Shows exact file paths to edit later
   - Bullet points for clarity

4. **Invalid input handling** (lines 4658-4659)
   - Shows what invalid input was received
   - Explains action taken: "skipping this conflict"

---

## User Experience Flow

### Complete Workflow (With New Messages)

**Step 1: Conflict Detection**
```
╔═════════════════════════════════════════════════════╗
║  Conflict Detected: symlation.3src
╚═════════════════════════════════════════════════════╝

Two versions of this file exist:
  • Git version:    /path/to/symlation.3src.git
  • RDPATH version: /path/to/symlation.3src.rdpath

Next steps:
  1. Vimdiff will open showing both versions side-by-side
  2. Review the differences between the files
  3. Close vimdiff when done (you don't need to edit)
  4. You'll be asked which version to keep

Press Enter to view the conflict files...
```

**User understanding**:
- ✅ I know what the conflict is
- ✅ I know what files are involved
- ✅ I know what will happen next (vimdiff will open)
- ✅ I know I just need to review, not necessarily edit
- ✅ I know I'll make a decision after reviewing

**Step 2: View Files**
```
[User presses Enter]
[Vimdiff opens with both versions side-by-side]
[User reviews differences]
[User closes vimdiff with :qa]
```

**Step 3: Resolution Decision**
```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
How do you want to resolve this conflict?
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  [g] Keep Git version
      → Discard RDPATH changes, use what's in the repository

  [r] Keep RDPATH version
      → Discard Git changes, use what's in your working directory

  [m] I manually merged the files
      → I edited one of the files and saved my merged version
      → Use this if you combined changes from both versions

  [s] Skip for now
      → Leave conflict unresolved, I'll fix it later

Your choice [g/r/m/s]: g
```

**User understanding**:
- ✅ I know what each option does
- ✅ I understand the consequences of each choice
- ✅ I know when to use option [m] (manual merge)
- ✅ I can skip if I'm not ready to decide

**Step 4: Confirmation**
```
✓ Resolved: Kept Git version, discarded RDPATH version
```

**User understanding**:
- ✅ I know the conflict was resolved
- ✅ I know which version was kept
- ✅ I know what was discarded

---

## UX Design Principles Applied

### 1. **Progressive Disclosure**
- Show information when needed, in the right order
- Step 1: What's the problem? (conflict detected)
- Step 2: What will happen? (workflow preview)
- Step 3: What are my options? (resolution choices)
- Step 4: What happened? (confirmation)

### 2. **Explicit Communication**
- Avoid assumptions: "you don't need to edit" vs implicit "Edit and save"
- State both action and consequence: "Keep Git version → Discard RDPATH changes"
- Show workflow preview: numbered steps of what will happen

### 3. **Visual Hierarchy**
- Box drawing characters for important headers
- Separator lines between sections
- Bullet points for lists
- Indentation for explanations
- Blank lines for breathing room

### 4. **Actionable Feedback**
- Error messages explain what's wrong AND how to fix it
- Skip messages show file paths for later resolution
- Success messages confirm what was done

### 5. **User Empowerment**
- "Your choice" instead of "Choice" - ownership
- Multiple options with clear consequences - informed decision
- Skip option always available - no forced action
- Helpful error recovery - second chances

### 6. **Consistency**
- All options follow same format: [key] Description → Consequence
- All confirmations follow same pattern: "✓ Resolved: ..."
- All errors follow same pattern: "⚠  Error: ..."

---

## Testing

### Syntax Validation

```bash
bash -n /var/www/3src/src/vendor/4liod/scripts/sbmerge.sh
```

**Result**: ✅ Passed (no syntax errors)

### Test Case 1: Vimdiff Workflow

**Setup**: System has vimdiff installed

**Expected Output**:
```
╔═════════════════════════════════════════════════════╗
║  Conflict Detected: myfile.txt
╚═════════════════════════════════════════════════════╝

Two versions of this file exist:
  • Git version:    /path/to/myfile.txt.git
  • RDPATH version: /path/to/myfile.txt.rdpath

Next steps:
  1. Vimdiff will open showing both versions side-by-side
  2. Review the differences between the files
  3. Close vimdiff when done (you don't need to edit)
  4. You'll be asked which version to keep

Press Enter to view the conflict files...
[User presses Enter]
[Vimdiff opens]
[User closes vimdiff]

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
How do you want to resolve this conflict?
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  [g] Keep Git version
      → Discard RDPATH changes, use what's in the repository

  [r] Keep RDPATH version
      → Discard Git changes, use what's in your working directory

  [m] I manually merged the files
      → I edited one of the files and saved my merged version
      → Use this if you combined changes from both versions

  [s] Skip for now
      → Leave conflict unresolved, I'll fix it later

Your choice [g/r/m/s]: g

✓ Resolved: Kept Git version, discarded RDPATH version
```

### Test Case 2: Sequential Editor Workflow

**Setup**: System doesn't have vimdiff, uses vim

**Expected Output**:
```
Next steps:
  1. First file (vim) will open: Git version
  2. Then second file will open: RDPATH version
  3. Review both files (you don't need to edit them)
  4. You'll be asked which version to keep

Press Enter to view the conflict files...
[User presses Enter]

[Viewing Git version - close editor when done reviewing]
[Vim opens with .git file]
[User closes vim]

[Viewing RDPATH version - close editor when done reviewing]
[Vim opens with .rdpath file]
[User closes vim]

[Resolution options appear...]
```

### Test Case 3: Manual Merge Success

**User Actions**:
1. View both conflict files
2. Edit one of them (e.g., the .git file) to create merged version
3. Save to base filename (e.g., myfile.txt)
4. Choose option [m]

**Expected Output**:
```
Your choice [g/r/m/s]: m

✓ Resolved: Using your manually merged version
```

### Test Case 4: Manual Merge Error (File Not Found)

**User Actions**:
1. View both conflict files
2. Don't create merged file
3. Choose option [m]

**Expected Output**:
```
Your choice [g/r/m/s]: m

⚠  Error: No resolved file found at:
   /path/to/myfile.txt
   You need to manually create this file with your merged changes.
   The conflict files remain for you to merge later.
```

### Test Case 5: Skip Conflict

**User Actions**:
1. View conflict files
2. Choose option [s]

**Expected Output**:
```
Your choice [g/r/m/s]: s

⚠  Skipped: Conflict remains unresolved
   You can resolve it later by editing:
   • /path/to/myfile.txt.git
   • /path/to/myfile.txt.rdpath
```

### Test Case 6: Invalid Input

**User Actions**:
1. View conflict files
2. Enter invalid option: "x"

**Expected Output**:
```
Your choice [g/r/m/s]: x

⚠  Invalid choice 'x' - skipping this conflict
```

---

## User Feedback Addressed

### Original Complaint
> "It's not perfectly clear what the user is ask for"

### Resolution

**Before**:
- ❌ Confusing: "Edit and save ONE version"
- ❌ No workflow preview
- ❌ Terse options without explanations
- ❌ Unclear when to use each option

**After**:
- ✅ Clear: "Review the differences between the files"
- ✅ Numbered workflow preview
- ✅ Descriptive options with consequences
- ✅ Explicit guidance on when to use each option

**User now understands**:
1. What will happen (workflow preview)
2. What to do (review differences)
3. What choices are available (descriptive options)
4. What each choice means (consequences explained)
5. What happened (clear confirmation)

---

## Documentation

### For Users

**Q: Do I have to edit the conflict files?**

A: No! The default workflow is just to **review** the differences:
- Option [g]: Keep Git version (no editing needed)
- Option [r]: Keep RDPATH version (no editing needed)
- Option [s]: Skip for now (decide later)
- Option [m]: Only use this if you manually merged the files

**Q: What does option [m] mean?**

A: Use option [m] if you:
1. Opened one of the conflict files in the editor
2. Manually combined changes from both versions
3. Saved your merged result to the base filename
4. Want to use your merged version instead of picking one

**Q: What if I'm not sure which version to keep?**

A: Choose option [s] to skip. The conflict files remain, and you can:
- Review them later more carefully
- Ask a team member for advice
- Run the script again to resolve later

---

## Status

✅ **Fixed**: All conflict resolution messages clarified
✅ **Validated**: Syntax check passes
✅ **Ready**: For user testing

**Next**: User should test conflict resolution workflow:
```bash
./scripts/sbmerge.sh git:org/repo
# When conflicts detected:
# Messages should be clear and informative
# Workflow should be obvious
# Options should be self-explanatory
```

Expected: User understands exactly what to do at each step without confusion.
