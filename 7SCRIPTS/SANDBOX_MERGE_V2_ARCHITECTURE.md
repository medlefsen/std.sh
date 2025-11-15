# sbmerge_v2.sh - Object-Oriented Workflow Orchestrator
## Architectural Specification

**Date**: 2025-11-15
**Status**: Design Phase
**Implementation**: Hybrid (prototype → merge when stable)
**Philosophy**: Ready→Set→Go with Object-Based Directionality

---

## Executive Summary

Transform sbmerge.sh from a linear batch processor into an **object-oriented workflow orchestrator** with:
- Individual object tracking (git remotes, archives, paths)
- Per-object state management (yes/no/always/never)
- Directional flow system (upstream/downstream/bidirectional)
- Visual Objects Manager (OM) with TUI diagrams
- Smart workflow preview and conflict detection

---

## Core Concepts

### 1. Object Model

Every entity is an **Object** with properties:

```bash
# Object Structure
declare -A OBJECT=(
  [type]="git|archive|path"          # Object type
  [source]=""                         # Source identifier (URL, file path, directory)
  [state]="ask|yes|no|always|never"   # Workflow state
  [direction]="upstream|downstream|bidirectional"  # Data flow direction
  [flow]="FORTH|BACK"                 # Bidirectional flow preference
  [memorized]="0|1"                   # From saved session?
  [auth_mode]="ssh|https|none"        # Authentication method
  [auth_key]=""                       # SSH key path or PAT
  [last_commit]=""                    # Git commit SHA (if committed)
  [priority]="1-999"                  # Processing order
)
```

### 2. Object Types

**Git Remote Objects**:
- Type: `git`
- Direction: `downstream` (receives data)
- Source: Git URL (e.g., `git@github.com:user/repo.git`)
- Flow: N/A (always receives)

**Archive Objects**:
- Type: `archive`
- Direction: `upstream` (provides data)
- Source: Archive file path (e.g., `archive-0.0.1.tar.gz`)
- Flow: N/A (always provides)

**Path Objects** (RDPATH):
- Type: `path`
- Direction: `bidirectional` (sync both ways)
- Source: Directory path (e.g., `/var/www/3src/src/vendor/4liod`)
- Flow: `FORTH` or `BACK` (determined by commit history)

### 3. Directional Flow System

```
┌─────────────────────────────────────────────────────────┐
│                  UPSTREAM (Sources)                     │
│                        ↓ ↓ ↓                            │
│  archive-0.0.1.tar.gz  archive-0.0.2.tar.gz             │
│                        ↓ ↓ ↓                            │
├─────────────────────────────────────────────────────────┤
│              BIDIRECTIONAL (Sync Zones)                 │
│                                                          │
│  ← BACK: Pull updates (existing → new)                 │
│     /var/www/3src/ ←→ sandbox                           │
│  → FORTH: Push updates (new → existing)                │
│                                                          │
├─────────────────────────────────────────────────────────┤
│                DOWNSTREAM (Destinations)                │
│                        ↑ ↑ ↑                            │
│              git@github.com:user/repo.git               │
│                        ↑ ↑ ↑                            │
└─────────────────────────────────────────────────────────┘
```

**Upstream Objects** (↓):
- Archives, external data sources
- Always flow downward (provide data)
- Positioned at top of diagram

**Downstream Objects** (↑):
- Git remotes, final destinations
- Always flow upward (receive data)
- Positioned at bottom of diagram

**Bidirectional Objects** (←→):
- RDPATH directories, sync zones
- Flow both ways (sync)
- Positioned at left/right of diagram
- **FORTH (→)**: If object has commits → push updates forward
- **BACK (←)**: If object uncommitted → pull updates backward

### 4. Object States

```
State Machine:
┌─────┐
│ ask │ → Default state (user must decide)
└─────┘
   ↓
┌─────────────────────────┐
│  yes  │  no  │          │
│ (once)│(once)│          │
└───────┴──────┘          │
   ↓       ↓              │
┌────────────────────┐    │
│ always │ never     │←───┘
│ (persist) (persist)│
└────────────────────┘
```

**ask**: Prompt user for this session (default)
**yes**: Process this object once (this session)
**no**: Skip this object once (this session)
**always**: Always process (memorized, persistent)
**never**: Never process (memorized, persistent, blacklist)

---

## Objects Manager (OM) - Visual TUI System

### Rendering: Rich TUI (dialog/whiptail)

**Dependencies**: `dialog` (preferred) or `whiptail` (fallback)

```bash
# Check availability
if command -v dialog &>/dev/null; then
  TUI_CMD="dialog"
elif command -v whiptail &>/dev/null; then
  TUI_CMD="whiptail"
else
  # Fallback to simple ASCII
  TUI_CMD="ascii"
fi
```

### OM Main Menu

```
┌─────────────────────────────────────────────────────────┐
│            Objects Manager - Workflow Preview           │
├─────────────────────────────────────────────────────────┤
│                                                          │
│  UPSTREAM (Sources) ─────────────────────────────────   │
│    ↓ archive-0.0.1.tar.gz          [always]             │
│    ↓ archive-0.0.2.tar.gz          [ask]     ←───────┐  │
│                                                       │  │
│  BIDIRECTIONAL (Sync Zones) ──────────────────────────  │
│    ← /var/www/3src/ (BACK)         [yes]              │  │
│    → ~/4liod/       (FORTH)        [always]           │  │
│                                                          │
│  DOWNSTREAM (Destinations) ───────────────────────────  │
│    ↑ git@github.com:user/repo.git  [always]             │
│                                                          │
├─────────────────────────────────────────────────────────┤
│  Memorized: 3 objects  │  New: 2 objects               │
│  Will Process: 4       │  Will Skip: 1                  │
├─────────────────────────────────────────────────────────┤
│  [1] Edit Object States                                 │
│  [2] Review Workflow Details                            │
│  [3] Execute Workflow                                   │
│  [4] Save Object States                                 │
│  [5] Exit                                               │
└─────────────────────────────────────────────────────────┘
```

### Auto-Display Trigger

**Only when**: Conflicting directionality detected

```bash
# Example conflict:
# - RDPATH set to FORTH (push updates)
# - But git remote has newer commits (should be BACK)
# → Show OM to resolve conflict
```

### OM Features

1. **Visual Diagram**:
   - Top: Upstream objects (archives) with ↓
   - Middle: Bidirectional (paths) with ←→ + FORTH/BACK
   - Bottom: Downstream (git) with ↑
   - Color coding: Green (always), Yellow (ask), Red (never)

2. **Interactive Editing**:
   - Select object → Change state
   - Toggle FORTH/BACK for bidirectional
   - Add/remove objects

3. **Workflow Preview**:
   - Show exact steps that will execute
   - File counts, sizes, operations
   - Conflict warnings

4. **State Persistence**:
   - Save object states to session file
   - Load memorized objects automatically
   - Export/import object configurations

---

## Bidirectional Flow Algorithm

### FORTH vs BACK Determination

**Rule**: Check git commit history

```bash
determine_bidirectional_flow() {
  local object_path="$1"
  local git_clone_dir="$2"

  # Check if object has been committed to git
  cd "$git_clone_dir" || return 1

  if git log --all --format=%H -- "$object_path" 2>/dev/null | grep -q .; then
    # Object has commits → FORTH (push updates forward)
    echo "FORTH"
  else
    # Object uncommitted → BACK (pull updates backward)
    echo "BACK"
  fi
}
```

**FORTH (→)**:
- Object already committed to git
- Priority: New changes push to existing
- Next session: Update object with git changes

**BACK (←)**:
- Object not yet committed
- Priority: Existing (git) pulls to new
- Initial integration phase

### Bidirectional Sync Logic

```bash
sync_bidirectional_object() {
  local object_path="$1"
  local flow_direction="$2"  # FORTH or BACK

  if [[ "$flow_direction" == "FORTH" ]]; then
    # Push priority: object → git
    rsync -a "$object_path"/ "$git_clone_dir"/
    # Then pull updates if any
    rsync -a --update "$git_clone_dir"/ "$object_path"/
  else
    # Pull priority: git → object
    rsync -a "$git_clone_dir"/ "$object_path"/
    # Then push updates if any
    rsync -a --update "$object_path"/ "$git_clone_dir"/
  fi
}
```

---

## Per-Object Prompting System

### Workflow

1. **Load Memorized Objects** (from session file)
2. **Detect New Objects** (from command line)
3. **Process Objects by Priority**:
   - Memorized objects first
   - Git objects second
   - Archive objects third
   - Path objects last

4. **Per-Object Decision**:

```bash
for object in "${OBJECTS[@]}"; do
  case "${object[state]}" in
    always)
      echo "[auto] Processing ${object[source]} (memorized: always)"
      process_object "$object"
      ;;
    never)
      echo "[auto] Skipping ${object[source]} (memorized: never)"
      ;;
    ask)
      read -rp "Process ${object[source]}? [y/n/Always/Never] " choice
      case "$choice" in
        y|Y|yes|Yes)
          process_object "$object"
          ;;
        a|A|always|Always)
          object[state]="always"
          save_object_state "$object"
          process_object "$object"
          ;;
        n|N|never|Never)
          object[state]="never"
          save_object_state "$object"
          ;;
        *)
          echo "Skipping ${object[source]}"
          ;;
      esac
      ;;
  esac
done
```

### 3-Object Auto-OM Rule

If total objects ≤ 3 AND none have state "ask":
- **Do NOT show OM** (workflow is simple and determined)
- Execute directly

If any object has state "ask" OR total objects > 3:
- **Show OM** (user needs overview)

---

## Multi-SSH Authentication

### Per-Object Authentication

Each git remote object has its own auth:

```bash
declare -A GIT_OBJECT_1=(
  [type]="git"
  [source]="git@github.com:user/repo1.git"
  [auth_mode]="ssh"
  [auth_key]="~/.ssh/id_rsa_github"
)

declare -A GIT_OBJECT_2=(
  [type]="git"
  [source]="git@gitlab.com:user/repo2.git"
  [auth_mode]="ssh"
  [auth_key]="~/.ssh/id_rsa_gitlab"
)
```

### SSH Config Generation

```bash
# Generate temporary SSH config for multi-key support
cat > ~/.ssh/config.sbmerge <<EOF
Host github.com
  IdentityFile ${GIT_OBJECT_1[auth_key]}
  IdentitiesOnly yes

Host gitlab.com
  IdentityFile ${GIT_OBJECT_2[auth_key]}
  IdentitiesOnly yes
EOF

# Use custom config
export GIT_SSH_COMMAND="ssh -F ~/.ssh/config.sbmerge"
```

---

## Object Scope System

### Command Line Scope

```bash
./sbmerge_v2.sh \
  --git git@github.com:user/repo.git \
  --archive archive-0.0.1.tar.gz \
  --archive archive-0.0.2.tar.gz \
  --path /var/www/3src/
```

Each `--git`, `--archive`, `--path` creates an object.

### Saved Scope (Memorized Objects)

```bash
# Session file: .sandbox_objects/$SESSION_NAME.objects
# Format: TSV (Tab-Separated Values)
type	source	state	direction	flow	auth_mode	auth_key	priority
git	git@github.com:user/repo.git	always	downstream	N/A	ssh	~/.ssh/id_rsa	1
archive	archive-0.0.1.tar.gz	always	upstream	N/A	none	N/A	2
path	/var/www/3src/	yes	bidirectional	FORTH	none	N/A	3
```

### Object Merging

```bash
merge_object_scopes() {
  # 1. Load memorized objects from session file
  load_memorized_objects "$SESSION_FILE"

  # 2. Parse command line objects
  parse_command_line_objects "$@"

  # 3. Merge (command line overrides memorized for duplicates)
  for cmd_object in "${CMDLINE_OBJECTS[@]}"; do
    local found=0
    for mem_idx in "${!MEMORIZED_OBJECTS[@]}"; do
      if [[ "${MEMORIZED_OBJECTS[$mem_idx][source]}" == "${cmd_object[source]}" ]]; then
        # Duplicate - command line wins
        MEMORIZED_OBJECTS[$mem_idx]="${cmd_object[@]}"
        found=1
        break
      fi
    done

    if [[ $found -eq 0 ]]; then
      # New object from command line
      MEMORIZED_OBJECTS+=("${cmd_object[@]}")
    fi
  done
}
```

---

## HUVITE Integration (Encrypted Archives)

### Security Model

**Encrypted Archives**:
- Only processed by `smextract.sh` (not `sbmerge_v2.sh`)
- Detected by `.encrypted` suffix: `archive-0.0.1.encrypted.tar.gz`
- Require HUVITE review approval
- Never arrive via command line to sbmerge_v2.sh

### Detection & Rejection

```bash
validate_archive_object() {
  local archive_path="$1"

  if [[ "$archive_path" =~ \.encrypted\.(tar\.gz|tgz)$ ]]; then
    echo "[error] Encrypted archives must be processed with smextract.sh first"
    echo "[error] Archive: $archive_path"
    echo "[info] Run: ./smextract.sh $archive_path --decrypt-ketch --ketch-key <key>"
    return 1
  fi

  return 0
}
```

### HUVITE Review Flags

```bash
declare -A ARCHIVE_OBJECT=(
  [type]="archive"
  [source]="archive-0.0.1.tar.gz"
  [huvite_reviewed]="1"          # Passed HUVITE review
  [encryption_approved]="0"      # Approved for encryption
  [ketch_key]=""                 # 14-bit ketch key (if encrypted)
)
```

---

## Implementation Phases

### Phase 1: Object Model Foundation (Week 1)

**Files**:
- `sbmerge_v2.sh` (new prototype script)
- `lib/object_model.sh` (object structure & functions)
- `lib/object_persistence.sh` (save/load objects)

**Tasks**:
1. Define object structure (associative arrays)
2. Implement object creation functions
3. Create object serialization (TSV format)
4. Build object deserialization (load from file)
5. Test object lifecycle

### Phase 2: Directional Flow System (Week 2)

**Files**:
- `lib/directional_flow.sh` (flow determination)
- `lib/bidirectional_sync.sh` (FORTH/BACK logic)

**Tasks**:
1. Implement upstream/downstream/bidirectional detection
2. Build git commit history checker (determine_bidirectional_flow)
3. Create FORTH/BACK sync algorithms
4. Add flow conflict detection
5. Test flow scenarios

### Phase 3: Objects Manager (OM) TUI (Week 3)

**Files**:
- `lib/objects_manager.sh` (OM main logic)
- `lib/om_diagram.sh` (visual diagram generator)
- `lib/om_tui.sh` (dialog/whiptail interface)

**Tasks**:
1. Install/check dialog/whiptail
2. Build ASCII diagram layout algorithm
3. Create interactive object editing
4. Implement workflow preview
5. Add auto-display trigger (conflict detection)
6. Test OM navigation

### Phase 4: Per-Object Prompting (Week 4)

**Files**:
- `lib/object_prompting.sh` (per-object decisions)
- `lib/object_workflow.sh` (execution engine)

**Tasks**:
1. Build per-object prompt system (yes/no/always/never)
2. Implement priority-based processing
3. Create 3-object auto-OM rule
4. Add state persistence after prompting
5. Test workflow execution

### Phase 5: Multi-SSH Authentication (Week 5)

**Files**:
- `lib/multi_ssh_auth.sh` (per-object SSH)
- `lib/ssh_config_generator.sh` (temp SSH config)

**Tasks**:
1. Implement per-object auth storage
2. Build SSH config generator
3. Create GIT_SSH_COMMAND wrapper
4. Handle multiple git remotes
5. Test concurrent SSH auth

### Phase 6: Integration & Testing (Week 6)

**Tasks**:
1. End-to-end workflow testing
2. Performance optimization
3. Error handling & edge cases
4. Documentation
5. Migration plan from v1 to v2

### Phase 7: Merge to Main (When Stable)

**Tasks**:
1. Code review
2. Backward compatibility layer
3. Gradual migration path
4. Deprecation of v1
5. User documentation

---

## File Structure

```
/var/www/3src/src/vendor/4liod/
├── scripts/
│   ├── sbmerge.sh           # Original (v1)
│   └── sbmerge_v2.sh        # New prototype (v2)
│
├── lib/
│   ├── object_model.sh            # Object structure & creation
│   ├── object_persistence.sh      # Save/load objects
│   ├── directional_flow.sh        # Flow determination
│   ├── bidirectional_sync.sh      # FORTH/BACK sync
│   ├── objects_manager.sh         # OM main logic
│   ├── om_diagram.sh              # Visual diagram generator
│   ├── om_tui.sh                  # TUI interface (dialog/whiptail)
│   ├── object_prompting.sh        # Per-object prompts
│   ├── object_workflow.sh         # Execution engine
│   ├── multi_ssh_auth.sh          # Multi-SSH support
│   └── ssh_config_generator.sh    # SSH config builder
│
└── .sandbox_objects/
    ├── $SESSION_NAME.objects      # Memorized objects (TSV)
    └── $SESSION_NAME.flow         # Flow state (FORTH/BACK)
```

---

## CLI Interface

### Basic Usage

```bash
# Single archive (simple)
./sbmerge_v2.sh --archive archive-0.0.1.tar.gz

# Multiple objects (shows OM)
./sbmerge_v2.sh \
  --git git@github.com:user/repo.git \
  --archive archive-0.0.1.tar.gz \
  --archive archive-0.0.2.tar.gz \
  --path /var/www/3src/

# Explicit OM display
./sbmerge_v2.sh --archive archive.tar.gz --show-om

# Set object states from CLI
./sbmerge_v2.sh \
  --git git@github.com:user/repo.git:always \
  --archive archive.tar.gz:ask \
  --path /var/www/3src/:never
```

### Object State Syntax

```
--<type> <source>:<state>

Examples:
--git git@github.com:user/repo.git:always
--archive archive.tar.gz:yes
--path /var/www/3src/:never
```

### Session Management

```bash
# Save current object configuration
./sbmerge_v2.sh --save-objects session_name

# Load saved configuration
./sbmerge_v2.sh --session session_name

# List memorized objects
./sbmerge_v2.sh --list-objects

# Clear all memorized objects
./sbmerge_v2.sh --clear-objects
```

---

## Example Workflows

### Workflow 1: Simple Archive Extraction

```bash
./sbmerge_v2.sh --archive archive-0.0.1.tar.gz

# No OM shown (single object, simple)
# Prompts:
#   Process archive-0.0.1.tar.gz? [y/n/Always/Never]
# User: y
# Extracts archive, merges to git
```

### Workflow 2: Complex Multi-Object

```bash
./sbmerge_v2.sh \
  --git git@github.com:user/repo1.git \
  --git git@gitlab.com:user/repo2.git \
  --archive archive-0.0.1.tar.gz \
  --archive archive-0.0.2.tar.gz \
  --path /var/www/3src/

# OM shown (5 objects, complex)
# Diagram displays:
#   Upstream: archives (↓)
#   Bidirectional: /var/www/3src/ (←→ FORTH)
#   Downstream: 2 git remotes (↑)
# User reviews, edits states, executes
```

### Workflow 3: Bidirectional Conflict

```bash
./sbmerge_v2.sh \
  --path /var/www/3src/ \
  --git git@github.com:user/repo.git

# Detects: /var/www/3src/ has no commits (BACK)
# But git has newer commits than local
# Conflict: Should pull (BACK) or push (FORTH)?
# OM auto-displays to resolve
```

---

## Success Criteria

✅ **Object Model**: Objects created, saved, loaded
✅ **Directional Flow**: Upstream/downstream/bidirectional working
✅ **OM Diagram**: Visual workflow preview functional
✅ **Per-Object Prompts**: Individual yes/no/always/never
✅ **Multi-SSH**: Multiple git remotes with different keys
✅ **FORTH/BACK**: Bidirectional flow determined by commits
✅ **Auto-OM**: Triggers on conflict detection
✅ **3-Object Rule**: Simple workflows bypass OM
✅ **State Persistence**: Memorized objects survive sessions
✅ **HUVITE Integration**: Encrypted archives rejected

---

## Migration Path (v1 → v2)

### Backward Compatibility

```bash
# v2 can run v1 commands
./sbmerge_v2.sh archive.tar.gz  # Works like v1

# v1 sessions can migrate
./sbmerge_v2.sh --migrate-session old_session_name
```

### Feature Parity

All v1 features available in v2:
- Session management ✓
- Archive extraction ✓
- Git integration ✓
- RDPATH sync ✓
- Conflict resolution ✓
- **PLUS** new object-oriented features

### Deprecation Timeline

1. **Month 1-2**: v2 prototype, parallel testing
2. **Month 3-4**: v2 stable, recommended
3. **Month 5-6**: v1 deprecated, v2 default
4. **Month 7+**: v1 removed, v2 only

---

**End of Architectural Specification**

**Next Step**: Begin Phase 1 - Object Model Foundation
