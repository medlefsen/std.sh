# Analysis: symlation.3src & Live Foundation System

**Date**: 2025-10-27
**Analyst**: Claude Code
**Subject**: Symbolic Link Management for Live Foundation Architecture
**Status**: CRITICAL MISSING FUNCTIONALITY IDENTIFIED

---

## Executive Summary

**symlation.3src** currently exists in `/home/cam/4liod/CORE/symlation.3src` (765 lines, v1.0.0-telesis) but only manages `owns.3src` version switching. It **lacks** the essential functionality to create and maintain symbolic links at the project root (`~/4liod/`) for the "live foundation" scripts distributed across CORE/, arc/, 1R/3SRC/, and other directories.

### Current State
- ✅ **symlation.3src exists**: Version discovery, owns.3src symlink management
- ✅ **owns.3src versions tracked**: owns_v5.3src (PASS=2), owns.3src (PASS=1)
- ❌ **Root symlinks**: Only 2/128 .3src files have root symlinks
- ❌ **General symlink management**: No system to expose CORE/arc scripts at root
- ❌ **Live foundation mapping**: No registry of which scripts belong to "live foundation"

---

## Problem Statement

### The Vision: Live Foundation Architecture

The ROMiii-ALIOD system should allow users to execute core scripts from the project root without navigating deep directory structures:

```bash
# DESIRED (Live Foundation)
~/4liod/owns.3src          # → CORE/owns.3src
~/4liod/do.3src            # → CORE/do.3src or 1R/3SRC/do.3src
~/4liod/divert.3src        # → CORE/divert.3src
~/4liod/forloop.3src       # → CORE/forloop.3src
~/4liod/bootstrap.3src     # → CORE/bootstrap.3src
~/4liod/consciousness.3src # → CORE/consciousness.3src
~/4liod/strand_interface.3src # → CORE/strand_interface.3src
# ... etc for ~30-50 core scripts
```

### Current Reality

```bash
# CURRENT STATE
~/4liod/
├── only 2 symlinks: 4liod.3src, addmail
├── 126 regular .3src files (duplicates, copies, stale versions)
└── Deep navigation required:
    ├── CORE/owns.3src
    ├── CORE/do.3src
    ├── 1R/3SRC/do.3src (conflict!)
    ├── arc/spark/cleqc.sh
    └── ... scattered across multiple directories
```

---

## symlation.3src Analysis

### What It Does (Currently)

```bash
# Version Discovery
./symlation.3src --init    # Finds all owns*.3src files
./symlation.3src --list    # Lists discovered versions

# Version Activation (owns.3src ONLY)
./symlation.3src --term owns_v5.3src  # Creates CORE/owns.3src → owns_v5.3src

# Status Checking
./symlation.3src --status  # Shows current owns.3src symlink
```

**Features**:
- ✓ Version guessing (PASS, PNP, content analysis)
- ✓ sc/cs authorization (snowflake checking)
- ✓ Process locking (flock, PID checking)
- ✓ Telesis progression tracking
- ✓ 56-State Crownstrand awareness
- ✓ Simulation logging

### What It DOESN'T Do (Missing)

- ❌ **Root-level symlink creation** for general scripts
- ❌ **Live foundation registry** (which scripts to expose at root)
- ❌ **Conflict resolution** (multiple scripts with same name in different dirs)
- ❌ **Automatic discovery** of "essential scripts"
- ❌ **Priority system** (CORE > arc > 1R/3SRC > ...)
- ❌ **Cleanup** of broken/stale symlinks
- ❌ **Bidirectional sync** (tree → root, root → tree)

---

## Architecture Gap: The Missing Component

### Required: `symlation.3src --foundation` Mode

**New Commands Needed**:

```bash
# Foundation Management
./symlation.3src --foundation-init        # Discover live foundation scripts
./symlation.3src --foundation-create      # Create all root symlinks
./symlation.3src --foundation-status      # Show mapping status
./symlation.3src --foundation-cleanup     # Remove broken symlinks
./symlation.3src --foundation-add <script> # Add script to live foundation
./symlation.3src --foundation-remove <script> # Remove from foundation

# Registry Management
./symlation.3src --foundation-list        # List all foundation scripts
./symlation.3src --foundation-conflicts   # Show naming conflicts
./symlation.3src --foundation-priority    # Show resolution priority
```

### Data Structures Required

**1. Live Foundation Registry** (`~/.symlation/live_foundation.registry`)

```
# Format: script_name|priority|source_path|symlink_path|status
owns.3src|1|/home/cam/4liod/CORE/owns.3src|/home/cam/4liod/owns.3src|ACTIVE
do.3src|1|/home/cam/4liod/CORE/do.3src|/home/cam/4liod/do.3src|CONFLICT
divert.3src|1|/home/cam/4liod/CORE/divert.3src|/home/cam/4liod/divert.3src|ACTIVE
forloop.3src|1|/home/cam/4liod/CORE/forloop.3src|/home/cam/4liod/forloop.3src|ACTIVE
cleqc.sh|2|/home/cam/4liod/arc/spark/src/cleqc/cleqc.sh|/home/cam/4liod/cleqc.sh|ACTIVE
```

**2. Conflict Resolution Map** (`~/.symlation/conflicts.map`)

```json
{
  "do.3src": {
    "candidates": [
      {"path": "/home/cam/4liod/CORE/do.3src", "priority": 1, "pass": 5},
      {"path": "/home/cam/4liod/1R/3SRC/do.3src", "priority": 2, "pass": 3}
    ],
    "selected": "/home/cam/4liod/CORE/do.3src",
    "reason": "CORE priority + higher PASS counter"
  }
}
```

**3. Priority Hierarchy**

```
Priority 1 (Highest): CORE/*.3src
Priority 2: arc/spark/*.3src, arc/spark/src/*/*.sh
Priority 3: 1R/3SRC/*.3src
Priority 4: 1R/4LIOD/*.4liod
Priority 5 (Lowest): Other locations
```

---

## Implementation Roadmap

### Phase 1: Discovery & Registry (2-3 hours)

**Add to symlation.3src**:

```bash
discover_live_foundation() {
    # Scan CORE/, arc/, 1R/3SRC/ for essential scripts
    # Classify by priority
    # Detect conflicts
    # Generate live_foundation.registry
}

classify_script_priority() {
    # Determine priority based on location
    # CORE/ = Priority 1
    # arc/ = Priority 2
    # etc.
}

detect_naming_conflicts() {
    # Find scripts with same basename in different locations
    # Apply resolution rules
    # Log conflicts
}
```

### Phase 2: Symlink Creation (2-3 hours)

```bash
create_foundation_symlinks() {
    # Read live_foundation.registry
    # Create symlinks at ~/4liod/ root
    # Skip conflicts (require manual resolution)
    # Log all operations
}

resolve_conflict_interactive() {
    # Present user with conflict options
    # Allow manual selection
    # Update registry
}
```

### Phase 3: Maintenance (1-2 hours)

```bash
cleanup_broken_symlinks() {
    # Find symlinks pointing to non-existent files
    # Remove or report
}

sync_foundation_bidirectional() {
    # If root symlink changes, update registry
    # If source script moves, update symlink
}
```

### Phase 4: Integration (1 hour)

```bash
integrate_with_owns_workflow() {
    # When owns.3src version changes, update root symlink
    # Maintain coherence with existing --term functionality
}
```

**Total Estimated Time**: 6-9 developer hours

---

## Essential Scripts for Live Foundation

Based on system analysis, these scripts should have root symlinks:

### Tier 1: Core Operations (CORE/)
```
owns.3src          - Evolution tracking (CENTRAL)
do.3src            - Main entry point
divert.3src        - Transcription system
forloop.3src       - Tokenization
bootstrap.3src     - Quantum bootstrap
consciousness.3src - Consciousness orchestrator
strand_interface.3src - 7-strand unifier
go.3src            - Full launch
```

### Tier 2: Infrastructure (arc/)
```
cleqc.sh           - Multistrap system
spark              - Initialization
sc/cs              - Authorization
```

### Tier 3: Strand Conductors (CORE/ or 1R/3SRC/)
```
strand1.conductor.3src
strand2.conductor.3src
... through strand7.conductor.3src
```

### Tier 4: Utilities (CORE/)
```
crowns.3src        - Boxing/encapsulation
rown.3src          - Weaving
has.3src           - Bash↔Haskell translator
di.3src            - Diversity pathways
```

**Total**: ~30-40 scripts should have root-level symlinks

---

## Risks & Mitigations

### Risk 1: Symlink Conflicts
**Problem**: Multiple scripts with same name (e.g., do.3src in CORE/ and 1R/3SRC/)
**Mitigation**: Priority system + conflict resolution prompt + registry tracking

### Risk 2: Breaking Existing Workflows
**Problem**: Some scripts may source others using relative paths
**Mitigation**: Test mode + validation + rollback capability

### Risk 3: Stale Symlinks
**Problem**: Source script moves/deleted, symlink becomes broken
**Mitigation**: Regular cleanup + validation on --status

### Risk 4: User Confusion
**Problem**: Two locations for same script (symlink + original)
**Mitigation**: Clear documentation + `--foundation-status` showing mapping

---

## Recommended Action Plan

### Immediate (Today)
1. ✅ **Read** symlation.3src and understand current architecture
2. ✅ **Analyze** current root vs. CORE/arc structure
3. ⏳ **Design** live foundation registry format
4. ⏳ **Prototype** discovery function

### Short-term (This Week)
1. ⏳ **Implement** `--foundation-init` command
2. ⏳ **Create** live_foundation.registry
3. ⏳ **Test** conflict detection
4. ⏳ **Document** priority system

### Medium-term (Next Week)
1. ⏳ **Implement** `--foundation-create` command
2. ⏳ **Add** conflict resolution interactive mode
3. ⏳ **Create** cleanup/maintenance functions
4. ⏳ **Integrate** with existing owns.3src workflow

### Validation
1. ⏳ **Test** on clean system
2. ⏳ **Verify** all Tier 1 scripts accessible at root
3. ⏳ **Confirm** conflict resolution works
4. ⏳ **Document** user workflow

---

## Code Sketch: Foundation Discovery

```bash
#!/bin/bash
# symlation.3src - FOUNDATION EXTENSION

# ==============================================================================
# LIVE FOUNDATION MANAGEMENT
# ==============================================================================

FOUNDATION_REGISTRY="${SYMLATION_DIR}/live_foundation.registry"
CONFLICT_MAP="${SYMLATION_DIR}/conflicts.json"

# Priority definitions
declare -A PRIORITY_MAP
PRIORITY_MAP["/home/cam/4liod/CORE"]=1
PRIORITY_MAP["/home/cam/4liod/arc/spark"]=2
PRIORITY_MAP["/home/cam/4liod/1R/3SRC"]=3
PRIORITY_MAP["/home/cam/4liod/1R/4LIOD"]=4

discover_live_foundation() {
    log_info "Discovering live foundation scripts..."

    # Clear registry
    echo "# Live Foundation Registry - $(date -Iseconds)" > "$FOUNDATION_REGISTRY"
    echo "# Format: script_name|priority|source_path|symlink_path|status" >> "$FOUNDATION_REGISTRY"
    echo "" >> "$FOUNDATION_REGISTRY"

    # Scan essential directories
    local search_paths=(
        "/home/cam/4liod/CORE"
        "/home/cam/4liod/arc/spark"
        "/home/cam/4liod/1R/3SRC"
    )

    declare -A discovered_scripts

    for search_path in "${search_paths[@]}"; do
        [[ ! -d "$search_path" ]] && continue

        local priority="${PRIORITY_MAP[$search_path]}"

        while IFS= read -r script_path; do
            local script_name="$(basename "$script_path")"
            local symlink_path="/home/cam/4liod/${script_name}"

            # Check if already discovered
            if [[ -n "${discovered_scripts[$script_name]}" ]]; then
                log_warn "CONFLICT: $script_name found in multiple locations"
                # Add to conflict map
                add_to_conflict_map "$script_name" "$script_path" "$priority"
                continue
            fi

            # Add to registry
            discovered_scripts[$script_name]="$script_path"
            echo "${script_name}|${priority}|${script_path}|${symlink_path}|DISCOVERED" >> "$FOUNDATION_REGISTRY"

        done < <(find "$search_path" -maxdepth 1 -type f \( -name "*.3src" -o -name "*.sh" \) 2>/dev/null)
    done

    log_success "Discovered ${#discovered_scripts[@]} live foundation scripts"
    log_info "Registry: $FOUNDATION_REGISTRY"
}

create_foundation_symlinks() {
    log_info "Creating live foundation symlinks at ~/4liod/..."

    if [[ ! -f "$FOUNDATION_REGISTRY" ]]; then
        log_error "Foundation registry not found. Run --foundation-init first."
        return 1
    fi

    local created=0
    local skipped=0
    local conflicts=0

    while IFS='|' read -r script_name priority source_path symlink_path status; do
        # Skip comments and empty lines
        [[ "$script_name" =~ ^# ]] && continue
        [[ -z "$script_name" ]] && continue

        # Skip conflicted scripts
        if [[ "$status" == "CONFLICT" ]]; then
            log_warn "Skipping $script_name (conflict - use --foundation-resolve)"
            ((conflicts++))
            continue
        fi

        # Check if source exists
        if [[ ! -f "$source_path" ]]; then
            log_error "Source not found: $source_path"
            ((skipped++))
            continue
        fi

        # Check if symlink already exists
        if [[ -L "$symlink_path" ]]; then
            local current_target="$(readlink "$symlink_path")"
            if [[ "$current_target" == "$source_path" ]]; then
                log_debug "Symlink already correct: $symlink_path"
                ((skipped++))
                continue
            else
                log_warn "Updating symlink: $symlink_path"
                rm "$symlink_path"
            fi
        elif [[ -e "$symlink_path" ]]; then
            log_warn "File exists (not symlink): $symlink_path - creating backup"
            mv "$symlink_path" "${symlink_path}.foundation_backup_$(date +%Y%m%d_%H%M%S)"
        fi

        # Create symlink
        ln -s "$source_path" "$symlink_path"

        if [[ $? -eq 0 ]]; then
            log_success "Created: $symlink_path → $source_path"
            ((created++))
        else
            log_error "Failed to create: $symlink_path"
            ((skipped++))
        fi

    done < "$FOUNDATION_REGISTRY"

    echo ""
    log_info "Summary: Created=$created, Skipped=$skipped, Conflicts=$conflicts"
}

show_foundation_status() {
    echo ""
    echo -e "${BOLD}Live Foundation Status:${NC}"
    echo "======================="
    echo ""

    if [[ ! -f "$FOUNDATION_REGISTRY" ]]; then
        echo -e "${YELLOW}⚠${NC} Foundation not initialized. Run: --foundation-init"
        return 1
    fi

    local total=0
    local active=0
    local broken=0
    local missing=0

    while IFS='|' read -r script_name priority source_path symlink_path status; do
        [[ "$script_name" =~ ^# ]] && continue
        [[ -z "$script_name" ]] && continue

        ((total++))

        if [[ -L "$symlink_path" ]]; then
            local target="$(readlink "$symlink_path")"
            if [[ -f "$target" ]]; then
                echo -e "${GREEN}✓${NC} $script_name → ${CYAN}$(basename $(dirname "$target"))/${NC}$(basename "$target")"
                ((active++))
            else
                echo -e "${RED}✗${NC} $script_name → BROKEN (target missing)"
                ((broken++))
            fi
        else
            echo -e "${YELLOW}⚠${NC} $script_name - NO SYMLINK"
            ((missing++))
        fi
    done < "$FOUNDATION_REGISTRY"

    echo ""
    echo -e "${BOLD}Statistics:${NC}"
    echo "  Total: $total"
    echo "  ${GREEN}Active: $active${NC}"
    echo "  ${YELLOW}Missing: $missing${NC}"
    echo "  ${RED}Broken: $broken${NC}"
    echo ""
}

# ==============================================================================
# MAIN - Add foundation commands
# ==============================================================================

main() {
    init_symlation

    case "${1:-}" in
        --foundation-init)
            discover_live_foundation
            ;;
        --foundation-create)
            create_foundation_symlinks
            ;;
        --foundation-status)
            show_foundation_status
            ;;
        # ... existing commands ...
    esac
}
```

---

## Conclusion

**symlation.3src** is an excellent foundation for version management but **critically lacks** the functionality to create and maintain the "live foundation" symlink architecture at the project root.

**Recommendation**: Extend symlation.3src with `--foundation-*` commands to:
1. Discover essential scripts across CORE/, arc/, 1R/
2. Create prioritized symlinks at ~/4liod/ root
3. Manage conflicts intelligently
4. Maintain coherence with version switching

**Effort**: 6-9 developer hours
**Impact**: HIGH - Dramatically improves usability and system coherence
**Priority**: IMMEDIATE - Essential for Phase i.B transition

---

**Status**: READY FOR IMPLEMENTATION
**Next Step**: Prototype `discover_live_foundation()` function
**Blocker**: None - symlation.3src architecture supports extension

**Signature**: Claude Code Analysis
**Timestamp**: 2025-10-27T15:35:00Z
