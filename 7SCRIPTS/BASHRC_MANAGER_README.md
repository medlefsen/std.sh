# bashrc_manager.3src - Intelligent Bashrc Management Tool

**Version**: 1.1.0
**NxMOT Classification**: `.3src` (3 letters = Bash generator, context-aware)
**Purpose**: Professional bashrc manipulation for PATH management, developer setup, and repairs
**Location**: `scripts/bashrc_manager.3src`

---

## 🎯 Overview

`bashrc_manager.3src` is a comprehensive tool for managing your `~/.bashrc` configuration with safety, intelligence, and developer-focused features. It provides:

- **PATH Management**: Add, remove, repair, and deduplicate PATH entries
- **Developer Setup**: One-command setup for git prompts, aliases, colors, and more
- **Safety First**: Automatic backups before every modification
- **Idempotent Operations**: Run commands multiple times without side effects
- **Smart Detection**: Finds broken paths, duplicates, and inconsistencies
- **Full Repair**: Complete cleanup of messy bashrc files in one command

---

## 📚 Table of Contents

- [Quick Start](#quick-start)
- [Installation](#installation)
- [Command Reference](#command-reference)
  - [PATH Management](#path-management)
  - [Alias Management](#alias-management)
  - [Backup Management](#backup-management)
  - [Setup & Configuration](#setup--configuration)
  - [Diagnostics](#diagnostics)
- [Developer Setup Features](#developer-setup-features)
- [Usage Examples](#usage-examples)
- [Troubleshooting](#troubleshooting)
- [Architecture](#architecture)
- [FAQ](#faq)

---

## 🚀 Quick Start

### The Ultimate Developer Setup (Recommended)

```bash
cd /var/www/3src/src/vendor/4liod/scripts

# Clean up your bashrc + add developer features
./bashrc_manager.3src full-repair
./bashrc_manager.3src setup-dev-bashrc

# Reload to activate
source ~/.bashrc

# Try your new commands!
gs              # git status
ll              # ls -alh
..              # cd ..
reload          # source ~/.bashrc
```

### Common Operations

```bash
# Add directory to PATH
./bashrc_manager.3src add-path /opt/custom/bin

# Remove duplicate PATH entries
./bashrc_manager.3src deduplicate-path

# Check for broken PATH components
./bashrc_manager.3src check-path

# Add useful alias
./bashrc_manager.3src add-alias ll 'ls -alh --color=auto'

# View backups
./bashrc_manager.3src list-backups
```

---

## 💾 Installation

The tool is already installed in `scripts/bashrc_manager.3src`. Make it executable:

```bash
chmod +x /var/www/3src/src/vendor/4liod/scripts/bashrc_manager.3src
```

### Optional: Add to PATH for global access

```bash
# Option 1: Symlink to /usr/local/bin
sudo ln -s /var/www/3src/src/vendor/4liod/scripts/bashrc_manager.3src /usr/local/bin/bashrc_manager

# Option 2: Use the tool to add scripts/ to PATH
cd /var/www/3src/src/vendor/4liod/scripts
./bashrc_manager.3src add-path "$(pwd)" start

# Then reload
source ~/.bashrc

# Now you can run from anywhere:
bashrc_manager.3src status
```

---

## 📖 Command Reference

### PATH Management

#### `add-path <directory> [start|end]`

Add a directory to PATH in your bashrc.

**Usage:**
```bash
# Add to end of PATH (default)
./bashrc_manager.3src add-path /opt/custom/bin

# Add to start of PATH (higher priority)
./bashrc_manager.3src add-path /usr/local/bin start
```

**Features:**
- ✅ Validates directory exists
- ✅ Converts to absolute path
- ✅ Prevents duplicates (idempotent)
- ✅ Creates backup automatically
- ✅ Adds section comment for organization

**Example Output:**
```
[backup] Created: ~/.bashrc_backups/bashrc_20251110_153045
[success] Added to PATH (start): /opt/custom/bin
[info] Reload bashrc or restart shell to apply changes
[info] Quick reload: source ~/.bashrc
```

---

#### `remove-path <directory>`

Remove a directory from PATH.

**Usage:**
```bash
./bashrc_manager.3src remove-path /old/broken/path
```

**Features:**
- ✅ Removes all occurrences
- ✅ Creates backup before removal
- ✅ Preserves other PATH entries

---

#### `repair-path`

Remove broken PATH components (directories that don't exist).

**Usage:**
```bash
./bashrc_manager.3src repair-path
```

**What it does:**
1. Scans all `export PATH=...` lines
2. Checks each directory exists
3. Removes non-existent directories
4. Preserves variable references like `$PATH`
5. Reconstructs clean PATH exports

**Example Output:**
```
[info] Repairing PATH exports in ~/.bashrc...
[backup] Created: ~/.bashrc_backups/bashrc_20251110_153045
[removed] Broken path: /nonexistent/directory
[removed] Broken path: /old/deleted/path
[success] PATH repaired (2 broken components removed)
```

---

#### `deduplicate-path`

Remove duplicate PATH entries and consolidate exports.

**Usage:**
```bash
./bashrc_manager.3src deduplicate-path
```

**What it does:**
1. Finds all PATH export statements
2. Extracts unique path components
3. Detects duplicates (preserves first occurrence)
4. Offers consolidation strategies
5. Cleans up end-of-file formatting

**Interactive Example:**
```
[info] Deduplicating PATH exports in ~/.bashrc...

[found] /home/cam/.local/bin
[found] /home/cam/.npm-global/bin
[duplicate] /home/cam/.local/bin
[duplicate] /home/cam/.npm-global/bin
[duplicate] /home/cam/.local/bin

[summary] Found:
  - 6 export PATH statement(s)
  - 2 unique path component(s)
  - 4 duplicate(s)

Deduplication strategies:
  1) Single export (recommended) - Consolidate all into one export PATH=...
  2) Per-directory exports - Keep one export per unique path
  3) Cancel - Don't modify

Choose strategy [1/2/3]: 1

[strategy] Consolidating into single export
[backup] Created: ~/.bashrc_backups/bashrc_20251110_153046

[success] PATH deduplicated
  - Removed: 4 duplicate(s)
  - Consolidated: 6 export(s) → 1 export

[info] Changes applied. Reload bashrc or restart shell:
  source ~/.bashrc
```

**Before:**
```bash
export PATH="/home/cam/.local/bin:$PATH"
export PATH="/home/cam/.npm-global/bin:$PATH"
export PATH="/home/cam/.local/bin:$PATH"        # DUPLICATE
export PATH="/home/cam/.npm-global/bin:$PATH"   # DUPLICATE
export PATH="/home/cam/.local/bin:$PATH"        # DUPLICATE
export PATH="/home/cam/.npm-global/bin:$PATH"   # DUPLICATE
```

**After (Strategy 1):**
```bash
# Custom PATH additions (managed by bashrc_manager.3src)
export PATH="/home/cam/.local/bin:/home/cam/.npm-global/bin:$PATH"
```

---

#### `full-repair`

Complete cleanup: repair broken paths + deduplicate entries.

**Usage:**
```bash
./bashrc_manager.3src full-repair
```

**What it does:**
1. **Step 1/2**: Remove broken PATH components
2. **Step 2/2**: Deduplicate PATH entries
3. Clean end-of-file formatting
4. Create backups at each step

**Example Output:**
```
╔════════════════════════════════════════════════════════╗
║  Full bashrc Repair & Cleanup                          ║
╚════════════════════════════════════════════════════════╝

This will perform comprehensive cleanup:
  1. Remove broken PATH components
  2. Remove duplicate PATH entries
  3. Clean up end-of-file formatting

[info] Current state:
  - bashrc: /home/cam/.bashrc
  - PATH exports: 6

Proceed with full repair? [Y/n] y

═══════════════════════════════════════════════════════
Step 1/2: Repairing broken PATH components
═══════════════════════════════════════════════════════

[info] Repairing PATH exports in /home/cam/.bashrc...
[backup] Created: /home/cam/.bashrc_backups/bashrc_20251110_152045
[success] PATH repaired (0 broken components removed)

═══════════════════════════════════════════════════════
Step 2/2: Deduplicating PATH entries
═══════════════════════════════════════════════════════

[info] Deduplicating PATH exports in /home/cam/.bashrc...
[found] /home/cam/.local/bin
[found] /home/cam/.npm-global/bin
[duplicate] /home/cam/.local/bin
[duplicate] /home/cam/.npm-global/bin
[duplicate] /home/cam/.local/bin
[duplicate] /home/cam/.npm-global/bin

[summary] Found:
  - 6 export PATH statement(s)
  - 2 unique path component(s)
  - 4 duplicate(s)

Deduplication strategies:
  1) Single export (recommended) - Consolidate all into one export PATH=...
  2) Per-directory exports - Keep one export per unique path
  3) Cancel - Don't modify

Choose strategy [1/2/3]: 1

[strategy] Consolidating into single export
[backup] Created: /home/cam/.bashrc_backups/bashrc_20251110_152046

[success] PATH deduplicated
  - Removed: 4 duplicate(s)
  - Consolidated: 6 export(s) → 1 export

╔════════════════════════════════════════════════════════╗
║  Full Repair Complete ✓                                ║
╚════════════════════════════════════════════════════════╝

[info] Your bashrc has been fully cleaned and optimized
[info] Reload to apply changes:
  source ~/.bashrc

[info] Backups available at: /home/cam/.bashrc_backups
```

---

#### `check-path`

Check for broken PATH components (diagnostic only, no changes).

**Usage:**
```bash
./bashrc_manager.3src check-path
```

**Example Output:**
```
[info] Checking PATH exports in ~/.bashrc...

[ok] /home/cam/.local/bin
[ok] /home/cam/.npm-global/bin
[warning] Broken PATH component: /nonexistent/directory
  Line 42: export PATH="/nonexistent/directory:$PATH"

[summary] Found 1 broken PATH component(s)
[info] Run 'bashrc_manager.3src repair-path' to fix
```

---

### Alias Management

#### `add-alias <name> <command>`

Add an alias to your bashrc.

**Usage:**
```bash
# Simple alias
./bashrc_manager.3src add-alias ll 'ls -alh --color=auto'

# Git shortcuts
./bashrc_manager.3src add-alias gs 'git status'
./bashrc_manager.3src add-alias gc 'git commit'

# Directory navigation
./bashrc_manager.3src add-alias .. 'cd ..'
./bashrc_manager.3src add-alias ... 'cd ../..'
```

**Features:**
- ✅ Detects existing aliases
- ✅ Prompts before overwriting
- ✅ Creates section comment
- ✅ Automatic backup

**Example Output:**
```
[backup] Created: ~/.bashrc_backups/bashrc_20251110_153045
[success] Added alias: ll='ls -alh --color=auto'
[info] Reload bashrc to activate: source ~/.bashrc
```

---

#### `remove-alias <name>`

Remove an alias from bashrc.

**Usage:**
```bash
./bashrc_manager.3src remove-alias ll
```

---

#### `list-aliases`

List all custom aliases in bashrc.

**Usage:**
```bash
./bashrc_manager.3src list-aliases
```

**Example Output:**
```
[info] Custom aliases in ~/.bashrc:
  alias ll='ls -alh --color=auto'
  alias gs='git status'
  alias gc='git commit'
  alias ..='cd ..'
```

---

### Backup Management

#### `backup`

Create a manual backup of bashrc.

**Usage:**
```bash
./bashrc_manager.3src backup
```

**Features:**
- ✅ Timestamped backups: `bashrc_YYYYMMDD_HHMMSS`
- ✅ Stored in `~/.bashrc_backups/`
- ✅ Automatic on all modifications

---

#### `list-backups`

List all available backups.

**Usage:**
```bash
./bashrc_manager.3src list-backups
```

**Example Output:**
```
[info] Available backups:
  20251110_153046 (2.4K)
  20251110_153045 (2.3K)
  20251110_152045 (2.2K)
  20251109_141022 (2.1K)
```

---

#### `restore <timestamp>`

Restore bashrc from a backup.

**Usage:**
```bash
./bashrc_manager.3src restore 20251110_153045
```

**Example Output:**
```
[backup] Creating backup before restore
[backup] Created: ~/.bashrc_backups/bashrc_20251110_153500
[success] Restored from: ~/.bashrc_backups/bashrc_20251110_153045
[info] Reload to apply: source ~/.bashrc
```

---

### Setup & Configuration

#### `setup-dev-bashrc`

Setup developer-friendly bashrc features with interactive selection.

**Usage:**
```bash
./bashrc_manager.3src setup-dev-bashrc
```

**Interactive Menu:**
```
╔════════════════════════════════════════════════════════╗
║  Developer Bashrc Setup                                ║
╚════════════════════════════════════════════════════════╝

This will configure your bashrc with developer-friendly features.

Select features to enable:

  1) Smart prompt (colored, shows git branch, exit status)
  2) Enhanced history (larger size, timestamp, deduplication)
  3) Developer aliases (git shortcuts, ls colors, navigation)
  4) Safety aliases (rm -i, cp -i, mv -i confirmations)
  5) Enhanced completion (case-insensitive, cycle through options)
  6) Color settings (ls, grep, man pages with colors)
  7) All of the above (recommended)
  8) Custom selection (choose individually)

Choose [1-8]: 7

[info] Applying selected features...

  ✓ Adding smart prompt
  ✓ Adding enhanced history
  ✓ Adding developer aliases
  ✓ Adding safety aliases
  ✓ Adding enhanced completion
  ✓ Adding color settings

╔════════════════════════════════════════════════════════╗
║  Developer Setup Complete ✓                            ║
╚════════════════════════════════════════════════════════╝

[info] Features added to: /home/cam/.bashrc
[info] Backup saved to: /home/cam/.bashrc_backups

[info] Reload to activate features:
  source ~/.bashrc

[info] Try these new commands:
  gs          # Git status
  ll          # Detailed listing
  ..          # Go up one directory
  reload      # Reload bashrc
```

See [Developer Setup Features](#developer-setup-features) for detailed feature descriptions.

---

### Diagnostics

#### `status`

Show comprehensive bashrc status report.

**Usage:**
```bash
./bashrc_manager.3src status
```

**Example Output:**
```
╔════════════════════════════════════════════════════════╗
║  bashrc_manager.3src - Status Report                  ║
╚════════════════════════════════════════════════════════╝

Bashrc file: /home/cam/.bashrc
  Size: 2.4K (145 lines)

Backup directory: /home/cam/.bashrc_backups
  Backups: 3

PATH status:
  [success] All PATH components are valid
  Export statements: 1
  Unique paths: 2

Aliases:
  Total: 5
  Custom aliases: 5

Developer features:
  [✓] Smart prompt enabled
  [✓] Enhanced history enabled
  [✓] Developer aliases enabled
  [✓] Safety aliases enabled
  [✓] Enhanced completion enabled
  [✓] Color settings enabled
```

---

#### `help`

Show help message with all commands.

**Usage:**
```bash
./bashrc_manager.3src help
```

---

## 🎨 Developer Setup Features

### Feature 1: Smart Prompt

**What it adds:**
- Colored prompt showing username, hostname, current directory, and git branch
- Visual indication of git repository status
- Exit status indicator

**Example:**
```bash
# Before
cam@server:/var/www/project$

# After (with colors!)
cam@server:/var/www/project (main) $
^^^       ^^^^^^^^^^^^^^^^   ^^^^
green     yellow             magenta
```

**Components:**
```bash
parse_git_branch()  # Extracts current git branch
PS1                 # Custom prompt with colors
```

---

### Feature 2: Enhanced History

**What it adds:**
```bash
HISTSIZE=10000                      # 10,000 commands in memory (vs default 500)
HISTFILESIZE=20000                  # 20,000 commands in file (vs default 500)
HISTCONTROL=ignoredups:erasedups    # Intelligent deduplication
HISTTIMEFORMAT="%Y-%m-%d %H:%M:%S  " # Timestamp each command
shopt -s histappend                 # Append, don't overwrite
PROMPT_COMMAND="history -a; ..."    # Immediate save
```

**Benefits:**
- Never lose important commands
- Search history by date: `history | grep "2025-11-10"`
- No duplicate clutter
- Multiple terminal sessions don't overwrite each other

**Example:**
```bash
$ history | tail -5
 9996  2025-11-10 15:30:22  git status
 9997  2025-11-10 15:30:25  git add .
 9998  2025-11-10 15:30:28  git commit -m "Update docs"
 9999  2025-11-10 15:30:31  git push
10000  2025-11-10 15:30:35  history
```

---

### Feature 3: Developer Aliases

**Git Shortcuts:**
```bash
gs    →  git status
ga    →  git add
gc    →  git commit
gp    →  git push
gl    →  git log --oneline --graph --decorate --all
gd    →  git diff
gco   →  git checkout
gb    →  git branch
```

**Directory Listing:**
```bash
ls    →  ls --color=auto
ll    →  ls -alh              # Detailed with human-readable sizes
la    →  ls -A                # All files except . and ..
l     →  ls -CF               # Compact with indicators
```

**Navigation:**
```bash
..    →  cd ..
...   →  cd ../..
....  →  cd ../../..
~     →  cd ~
-     →  cd -                 # Go back to previous directory
```

**Quick Edits:**
```bash
bashrc  →  ${EDITOR:-nano} ~/.bashrc && source ~/.bashrc
reload  →  source ~/.bashrc
```

**System Info:**
```bash
ports   →  netstat -tulanp                            # Show listening ports
meminfo →  free -m -l -t                              # Memory info
psmem   →  ps auxf | sort -nr -k 4 | head -10        # Top 10 memory users
pscpu   →  ps auxf | sort -nr -k 3 | head -10        # Top 10 CPU users
```

**Find Shortcuts:**
```bash
findf   →  find . -type f -name
findd   →  find . -type d -name
```

**Usage Examples:**
```bash
# Instead of: git status
$ gs

# Instead of: ls -alh
$ ll

# Instead of: cd ../../..
$ ....

# Instead of: find . -type f -name "*.js"
$ findf "*.js"

# Instead of: cd /long/path && cd -
$ cd /long/path
$ -    # Returns to previous directory
```

---

### Feature 4: Safety Aliases

**What it adds:**
```bash
rm='rm -i'    # Confirm before deleting
cp='cp -i'    # Confirm before overwriting
mv='mv -i'    # Confirm before moving/overwriting
ln='ln -i'    # Confirm before creating symbolic links
```

**How it protects you:**
```bash
$ rm important_file.txt
rm: remove regular file 'important_file.txt'? n
# You can say 'n' to cancel!

$ cp new_config.ini config.ini
cp: overwrite 'config.ini'? y
# Confirms before overwriting
```

**Bypass when needed:**
```bash
# Use backslash to bypass alias
\rm file.txt         # Delete without confirmation
\cp src.txt dst.txt  # Copy without confirmation
```

---

### Feature 5: Enhanced Completion

**What it adds:**
```bash
# Case-insensitive completion
bind 'set completion-ignore-case on'

# Show all completions immediately (no double-Tab)
bind 'set show-all-if-ambiguous on'

# Cycle through completions with Tab
bind 'TAB:menu-complete'

# Color completion candidates
bind 'set colored-stats on'

# Mark symlinked directories with trailing slash
bind 'set mark-symlinked-directories on'
```

**Examples:**
```bash
# Case-insensitive
$ cd DOC<Tab>
Documents/      # Works even though it's "Documents" not "DOC"

# Cycle through matches
$ cd d<Tab>
Documents/      # First match
<Tab again>
Downloads/      # Second match
<Tab again>
docs/           # Third match

# Colored output
$ ls <Tab>
file.txt        # Regular files in white
script.sh       # Executables in green
docs/           # Directories in blue
link@           # Symlinks in cyan
```

---

### Feature 6: Color Settings

**What it adds:**

**Colored ls:**
```bash
export LS_COLORS='di=1;34:ln=1;36:so=1;35:pi=1;33:ex=1;32:...'
```
- Directories: Blue
- Symlinks: Cyan
- Executables: Green
- Archives: Red
- Images: Magenta

**Colored grep:**
```bash
alias grep='grep --color=auto'
alias fgrep='fgrep --color=auto'
alias egrep='egrep --color=auto'
```
```bash
$ grep "error" log.txt
This is an error message    # "error" highlighted in red
```

**Colored man pages:**
```bash
export LESS_TERMCAP_mb=$'\e[1;32m'    # Begin blinking
export LESS_TERMCAP_md=$'\e[1;34m'    # Begin bold
export LESS_TERMCAP_me=$'\e[0m'       # End mode
export LESS_TERMCAP_se=$'\e[0m'       # End standout-mode
export LESS_TERMCAP_so=$'\e[1;33m'    # Begin standout-mode
export LESS_TERMCAP_ue=$'\e[0m'       # End underline
export LESS_TERMCAP_us=$'\e[1;4;31m'  # Begin underline
```
- Headers: Blue
- Options: Red underlined
- Emphasized: Yellow

**Better less:**
```bash
export LESS='-R -M -i -j10'
```
- `-R`: Display colors
- `-M`: Verbose prompt
- `-i`: Ignore case in searches
- `-j10`: Center search results

---

## 💡 Usage Examples

### Example 1: New Developer Setup

**Scenario:** Fresh Ubuntu installation, need a developer-friendly environment.

```bash
cd /var/www/3src/src/vendor/4liod/scripts

# Install all developer features
./bashrc_manager.3src setup-dev-bashrc
# Choose option 7: All features

# Reload
source ~/.bashrc

# Test new features
gs              # Git status
ll              # Detailed listing
..              # Navigate up
reload          # Reload bashrc
```

**Result:** Professional environment in < 1 minute!

---

### Example 2: Clean Up Messy Bashrc

**Scenario:** bashrc has 6 duplicate PATH exports and 3 broken paths.

```bash
cd /var/www/3src/src/vendor/4liod/scripts

# Check current state
./bashrc_manager.3src check-path

# Output shows problems:
# [warning] Broken PATH component: /old/deleted/path
# [warning] Broken PATH component: /nonexistent/dir
# [warning] Broken PATH component: /usr/local/old

# Full repair
./bashrc_manager.3src full-repair
# Choose option 1: Single export (recommended)

# Reload
source ~/.bashrc
```

**Result:**
- 6 exports → 1 consolidated export
- 3 broken paths removed
- Clean end-of-file formatting
- 2 backups created (repair + dedup)

---

### Example 3: Add Custom Tooling to PATH

**Scenario:** Installed custom tools in `/opt/mytools/bin`.

```bash
cd /var/www/3src/src/vendor/4liod/scripts

# Add to PATH at start (higher priority)
./bashrc_manager.3src add-path /opt/mytools/bin start

# Reload
source ~/.bashrc

# Verify
echo $PATH
# /opt/mytools/bin:/usr/local/bin:/usr/bin:...
```

**Result:** Custom tools accessible globally with high priority.

---

### Example 4: Create Git Workflow Aliases

**Scenario:** Need quick git aliases for daily workflow.

```bash
cd /var/www/3src/src/vendor/4liod/scripts

# Add git shortcuts
./bashrc_manager.3src add-alias gs 'git status'
./bashrc_manager.3src add-alias ga 'git add'
./bashrc_manager.3src add-alias gc 'git commit'
./bashrc_manager.3src add-alias gp 'git push'
./bashrc_manager.3src add-alias gl 'git log --oneline --graph --decorate --all'

# Or use developer setup for pre-configured aliases
./bashrc_manager.3src setup-dev-bashrc
# Choose option 3: Developer aliases

# Reload
source ~/.bashrc

# Test
gs              # git status
gc -m "Update"  # git commit -m "Update"
gp              # git push
```

**Result:** 60-70% less typing for git commands!

---

### Example 5: Recover from Bad Changes

**Scenario:** Made changes to bashrc, something broke.

```bash
cd /var/www/3src/src/vendor/4liod/scripts

# List available backups
./bashrc_manager.3src list-backups

# Output:
# [info] Available backups:
#   20251110_153046 (2.4K)
#   20251110_153045 (2.3K)  ← Before the problem
#   20251110_152045 (2.2K)

# Restore from before the problem
./bashrc_manager.3src restore 20251110_153045

# Reload
source ~/.bashrc
```

**Result:** Instantly recovered to working state!

---

### Example 6: Idempotent Operations

**Scenario:** Running setup multiple times should be safe.

```bash
cd /var/www/3src/src/vendor/4liod/scripts

# Add path twice (idempotent - no duplicates)
./bashrc_manager.3src add-path /opt/bin
./bashrc_manager.3src add-path /opt/bin

# Output second time:
# [info] Path already in bashrc: /opt/bin

# Add alias twice (prompts before overwriting)
./bashrc_manager.3src add-alias ll 'ls -alh'
./bashrc_manager.3src add-alias ll 'ls -alh'

# Output second time:
# [info] Alias already exists:
#   alias ll='ls -alh'
# Replace it? [y/N] n
```

**Result:** Safe to run commands multiple times, no corruption!

---

## 🔧 Troubleshooting

### Issue: Command not found

**Cause:** Script not executable or not in PATH

**Solution:**
```bash
# Make executable
chmod +x /var/www/3src/src/vendor/4liod/scripts/bashrc_manager.3src

# Run with full path
/var/www/3src/src/vendor/4liod/scripts/bashrc_manager.3src status

# Or add to PATH
cd /var/www/3src/src/vendor/4liod/scripts
./bashrc_manager.3src add-path "$(pwd)"
source ~/.bashrc
```

---

### Issue: Changes not taking effect

**Cause:** Bashrc not reloaded

**Solution:**
```bash
# Reload bashrc
source ~/.bashrc

# Or use the alias (after developer setup)
reload

# Or restart terminal
```

---

### Issue: Git branch not showing in prompt

**Cause:** git-prompt.sh not found

**Solution:**
```bash
# Debian/Ubuntu
sudo apt install bash-completion

# Or edit ~/.bashrc and comment out the git-prompt.sh line
# The parse_git_branch() function will still work
```

---

### Issue: Colors not working

**Cause:** Terminal doesn't support colors

**Solution:**
```bash
# Check terminal type
echo $TERM

# Should be: xterm-256color or similar
# If not, add to ~/.bashrc:
export TERM=xterm-256color
```

---

### Issue: Duplicate PATH after reload

**Cause:** bashrc sources itself or is loaded multiple times

**Solution:**
```bash
# Run deduplicate-path
./bashrc_manager.3src deduplicate-path

# Check if bashrc sources itself
grep "source.*bashrc" ~/.bashrc

# If found, comment it out
```

---

### Issue: Safety aliases too annoying

**Cause:** rm -i, cp -i prompts on every operation

**Solution:**
```bash
# Option 1: Bypass with backslash
\rm file.txt      # Skip confirmation

# Option 2: Remove safety aliases
./bashrc_manager.3src remove-alias rm
./bashrc_manager.3src remove-alias cp
./bashrc_manager.3src remove-alias mv

# Option 3: Use setup-dev-bashrc with custom selection
./bashrc_manager.3src setup-dev-bashrc
# Choose option 8: Custom selection
# Say 'n' to safety aliases
```

---

### Issue: Can't restore backup

**Cause:** Timestamp incorrect or backup deleted

**Solution:**
```bash
# List available backups
./bashrc_manager.3src list-backups

# Copy exact timestamp
./bashrc_manager.3src restore 20251110_153045

# Or restore manually
cp ~/.bashrc_backups/bashrc_20251110_153045 ~/.bashrc
source ~/.bashrc
```

---

## 🏗️ Architecture

### Design Principles

1. **Safety First**
   - Automatic backups before every modification
   - Timestamp-based backup names
   - Never delete without confirmation
   - Idempotent operations

2. **Modularity**
   - Each feature is independent
   - Section markers for clean management
   - Features can be added/removed individually

3. **Idempotency**
   - Running commands multiple times is safe
   - Duplicate detection prevents corruption
   - Prompts before overwriting

4. **User-Friendly**
   - Clear output messages
   - Interactive prompts with defaults
   - Visual progress indicators
   - Helpful error messages

### File Structure

```
~/.bashrc                      # Main bash configuration
~/.bashrc_backups/             # Backup directory
  ├── bashrc_20251110_153046   # Timestamp: YYYYMMDD_HHMMSS
  ├── bashrc_20251110_153045
  └── bashrc_20251110_152045
```

### Section Markers

The tool uses section markers for clean management:

```bash
# ============================================================================
# Developer Features (managed by bashrc_manager.3src)
# Added: 2025-11-10 15:30:45
# ============================================================================

[feature content]

# ============================================================================
# End Developer Features
# ============================================================================
```

### Backup Strategy

- **Automatic**: Created before every modification
- **Manual**: Via `backup` command
- **Retention**: Unlimited (user manages)
- **Format**: `bashrc_YYYYMMDD_HHMMSS`
- **Location**: `~/.bashrc_backups/`

---

## ❓ FAQ

### Q: Is it safe to use on my existing bashrc?

**A:** Yes! The tool creates automatic backups before every modification. You can always restore:

```bash
./bashrc_manager.3src list-backups
./bashrc_manager.3src restore <timestamp>
```

---

### Q: Can I run setup-dev-bashrc multiple times?

**A:** Yes, but it will append features each time. For best results:

1. Run `full-repair` first to clean up
2. Run `setup-dev-bashrc` once
3. If you want to change features, restore from backup first

---

### Q: How do I uninstall developer features?

**A:** Two options:

```bash
# Option 1: Restore from backup (before setup)
./bashrc_manager.3src list-backups
./bashrc_manager.3src restore <timestamp_before_setup>

# Option 2: Manually edit ~/.bashrc
# Delete section between "Developer Features" markers
nano ~/.bashrc
```

---

### Q: Will this work on Mac/BSD?

**A:** Partially. The core features work, but:

- `ls --color=auto` → use `ls -G` on Mac
- `netstat -tulanp` → different flags on Mac
- Some bash 4+ features may not work on older Mac bash

For best Mac compatibility, use Homebrew to install bash 5+:

```bash
brew install bash
```

---

### Q: Can I customize the colors?

**A:** Yes! After running setup, edit the color codes in `~/.bashrc`:

```bash
# Find these lines and change color codes
COLOR_USER='\[\033[1;32m\]'    # Green → Change to your preference
COLOR_HOST='\[\033[1;34m\]'    # Blue
COLOR_DIR='\[\033[1;33m\]'     # Yellow
COLOR_GIT='\[\033[1;35m\]'     # Magenta
COLOR_PROMPT='\[\033[1;36m\]'  # Cyan
```

ANSI color codes:
- `30-37`: Foreground colors (black, red, green, yellow, blue, magenta, cyan, white)
- `1;3X`: Bold colors
- `0;3X`: Normal colors

---

### Q: How much disk space do backups use?

**A:** Very little! Each backup is typically 1-5KB. Even 100 backups = < 500KB.

To clean old backups:

```bash
# List backups
./bashrc_manager.3src list-backups

# Manually delete old ones
rm ~/.bashrc_backups/bashrc_20251001_*
```

---

### Q: Can I use this in automation/scripts?

**A:** Yes! Most commands support non-interactive mode:

```bash
# Add path (no prompts)
./bashrc_manager.3src add-path /opt/bin

# Add alias (no prompts if it doesn't exist)
./bashrc_manager.3src add-alias ll 'ls -alh'

# For interactive commands, use defaults or pipes:
echo "y" | ./bashrc_manager.3src full-repair
echo "7" | ./bashrc_manager.3src setup-dev-bashrc
```

---

### Q: What's the NxMOT classification?

**A:** `.3src` = 3 letters = Bash generator (imperative, context-aware)

This follows the NxMOT (N × Morphological Object Type) naming convention used in the 4liod/ROMiii system:
- N = letter count of extension
- Defines the tool's architectural role
- `.3src` = Bash generators (imperative scripting layer)
- `.4liod` = Haskell logic (pure functional layer)

---

## 📊 Performance

### Benchmarks

| Operation | Time | Disk I/O |
|-----------|------|----------|
| `add-path` | < 0.1s | 2 writes (backup + modify) |
| `check-path` | < 0.2s | 1 read |
| `repair-path` | < 0.5s | 3 writes (backup + temp + modify) |
| `deduplicate-path` | < 0.5s | 3 writes (backup + temp + modify) |
| `full-repair` | < 1s | 6 writes (2 backups + 2 temps + 2 modifies) |
| `setup-dev-bashrc` | < 0.3s | 2 writes (backup + append) |

### Resource Usage

- **Memory**: < 5MB
- **Disk**: < 1KB per backup
- **Dependencies**: bash 4+, coreutils (standard on all Linux)

---

## 🎓 Best Practices

### For Daily Use

1. **Start with full-repair**
   ```bash
   ./bashrc_manager.3src full-repair
   ```

2. **Add developer features once**
   ```bash
   ./bashrc_manager.3src setup-dev-bashrc
   ```

3. **Add custom tools to PATH**
   ```bash
   ./bashrc_manager.3src add-path /your/tools/bin
   ```

4. **Keep backups clean**
   - Review monthly: `./bashrc_manager.3src list-backups`
   - Delete old backups manually if needed

### For Teams

1. **Document custom changes**
   - Add comments to custom sections
   - Share bashrc snippets, not full files

2. **Use version control**
   ```bash
   cd ~
   git init
   git add .bashrc
   git commit -m "Initial bashrc"
   ```

3. **Standardize on developer features**
   - Have team run `setup-dev-bashrc` for consistency
   - Same aliases = better pair programming

### For CI/CD

1. **Automate PATH additions**
   ```bash
   #!/bin/bash
   /path/to/bashrc_manager.3src add-path /opt/app/bin
   ```

2. **Use backups for rollback**
   ```bash
   # Before deployment
   /path/to/bashrc_manager.3src backup

   # If deployment fails
   /path/to/bashrc_manager.3src restore <timestamp>
   ```

---

## 🔗 Related Tools

- **[sbmerge.sh](THREE_WAY_MERGE_README.md)**: Three-way merge system (uses bashrc_manager.3src)
- **[Phase 8 Integration](PHASE_8_COMPLETE_SUMMARY.md)**: Intelligent argument interpretation
- **[symlation.3src](../CORE/symlation.3src)**: Live foundation management

---

## 📝 License

Part of the 4liod/ROMiii system. See main project LICENSE.

---

## 🤝 Contributing

Found a bug? Have a feature request? Create an issue or submit a pull request!

Suggested improvements:
- [ ] Mac-specific color support
- [ ] ZSH compatibility
- [ ] Fish shell support
- [ ] Automatic cleanup of old backups
- [ ] Export/import bashrc configurations
- [ ] Profile system (switch between bashrc presets)

---

## 📚 Additional Resources

- **Quick Reference**: `./bashrc_manager.3src help`
- **Status Check**: `./bashrc_manager.3src status`
- **Backups**: `~/.bashrc_backups/`

---

**Version**: 1.1.0
**Last Updated**: 2025-11-10
**Maintainer**: ROMiii-ALIOD Development Team
**Status**: ✅ Production Ready

---

## 🎉 Quick Command Summary

```bash
# PATH Management
add-path <dir> [start|end]   # Add directory to PATH
remove-path <dir>             # Remove from PATH
repair-path                   # Remove broken paths
deduplicate-path              # Remove duplicates
full-repair                   # Complete cleanup
check-path                    # Diagnostic check

# Setup
setup-dev-bashrc              # Add developer features

# Aliases
add-alias <name> <cmd>        # Add alias
remove-alias <name>           # Remove alias
list-aliases                  # List all

# Backups
backup                        # Create backup
list-backups                  # List all backups
restore <timestamp>           # Restore backup

# Diagnostics
status                        # Show status
help                          # Show help
```

**Happy bashing!** 🚀
