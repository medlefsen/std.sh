#!/bin/bash
# safe_archive.sh - PIC System Archive & Reintegration
# Phase: i.A → i.B (Preservation of fallen leafs)
#
# PIC System (Precursor-Intermediary-Contemporary):
#   pre = Precursor (ROOT)    - Obsolete/discarded, historical baseline
#   int = Intermediary (BRANCH) - Absorbed/merged, evolutionary middle
#   con = Contemporary (LEAF)   - Current/ported, active versions
#
# Versioning: file.{pre,int,con}-v{N}.{3src,4liod,sh,md}

set -euo pipefail

# Environment
ARCHIVE_ROOT="/home/cam/4liod"
PHASE_SRC="${ARCHIVE_ROOT}/1R/3SRC/phase/src"
MAIN_SRC="${ARCHIVE_ROOT}/src"
ARCHIVE_DATE=$(date +%Y%m%d_%H%M%S)
ARCHIVE_DIR="${ARCHIVE_ROOT}/ARCHIVE/PIC_${ARCHIVE_DATE}"
PIC_MANIFEST="${ARCHIVE_DIR}/PIC_MANIFEST.md"

# PIC directories
PIC_PRE="${ARCHIVE_ROOT}/PIC/pre"  # ROOT - Precursors
PIC_INT="${ARCHIVE_ROOT}/PIC/int"  # BRANCH - Intermediaries
PIC_CON="${ARCHIVE_ROOT}/PIC/con"  # LEAF - Contemporary

# Tracking
OWNS="${ARCHIVE_ROOT}/CORE/owns.3src"
FALLEN_LEAFS_LOG="${ARCHIVE_DIR}/fallen_leafs.log"
REINTEGRATION_LOG="${ARCHIVE_DIR}/reintegration.log"
CONFLICT_LOG="${ARCHIVE_DIR}/conflicts.log"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
NC='\033[0m'

log() { echo -e "${GREEN}[PIC]${NC} $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*"; }
info() { echo -e "${CYAN}[INFO]${NC} $*"; }
pic_pre() { echo -e "${BLUE}[PRE]${NC} $*"; }
pic_int() { echo -e "${MAGENTA}[INT]${NC} $*"; }
pic_con() { echo -e "${GREEN}[CON]${NC} $*"; }

# ============================================================================
# PHASE 0: INITIALIZE PIC SYSTEM
# ============================================================================

initialize_pic_system() {
    log "Initializing PIC (Precursor-Intermediary-Contemporary) system..."

    mkdir -p "${ARCHIVE_DIR}"/{analysis,duplicates,fallen_leafs,conflicts}
    mkdir -p "${PIC_PRE}" "${PIC_INT}" "${PIC_CON}"

    # Create PIC manifest header
    cat > "$PIC_MANIFEST" <<'MANIFEST_HEADER'
# PIC System Manifest
## Date: $(date)
## Phase: i.A Archive Analysis & Reintegration

### PIC Classification System

**Precursor (pre)** - ROOT Level
- Obsolete versions, discarded from active tree
- Historical baseline, evolutionary origin
- Preserved for archaeological analysis
- Location: `PIC/pre/`

**Intermediary (int)** - BRANCH Level
- Absorbed versions, partially merged
- Evolutionary middle stage
- Shows transformation trajectory
- Location: `PIC/int/`

**Contemporary (con)** - LEAF Level
- Current ported versions, actively maintained
- Latest evolutionary state
- Integration target
- Location: `PIC/CON/`

### Versioning Format

```
basename.{pre,int,con}-v{VERSION}.{extension}

Examples:
  owns.pre-v1.3src    # Original precursor from iA.tar
  owns.int-v2.3src    # Intermediate absorbed version
  owns.con-v3.3src    # Current contemporary version
```

---

## Analysis Results

MANIFEST_HEADER

    info "PIC directories created: pre/ int/ con/"
}

# ============================================================================
# PHASE 1: DISCOVER FALLEN LEAFS
# ============================================================================

discover_fallen_leafs() {
    log "Phase 1: Discovering fallen leafs (orphaned files from iA.tar)..."

    if [ ! -d "$PHASE_SRC" ]; then
        warn "Phase source not found: $PHASE_SRC"
        warn "Expected extraction of iA.tar at 1R/3SRC/phase/"
        return 1
    fi

    {
        echo "# Fallen Leafs Discovery Report"
        echo "## Date: $(date)"
        echo "## Source: $PHASE_SRC"
        echo ""
        echo "### Files in phase/src NOT in main structure:"
        echo ""
    } > "$FALLEN_LEAFS_LOG"

    local count_fallen=0

    # Find all files in phase/src
    find "$PHASE_SRC" -type f 2>/dev/null | while read -r phase_file; do
        # Get relative path from phase/src/
        local rel_path="${phase_file#$PHASE_SRC/}"

        # Check if exists in main src/
        local main_file="${MAIN_SRC}/${rel_path}"

        if [ ! -f "$main_file" ]; then
            # FALLEN LEAF - exists in phase but not in main structure
            local size=$(stat -c%s "$phase_file" 2>/dev/null || echo "0")
            local mtime=$(stat -c%Y "$phase_file" 2>/dev/null || echo "0")
            local mtime_human=$(date -d "@$mtime" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo "unknown")

            echo "FALLEN: ${rel_path} | ${size} bytes | ${mtime_human}" | tee -a "$FALLEN_LEAFS_LOG"
            ((count_fallen++)) || true
        fi
    done

    info "Found $count_fallen fallen leafs"

    {
        echo ""
        echo "### Summary"
        echo "Total fallen leafs: $count_fallen"
        echo ""
    } >> "$FALLEN_LEAFS_LOG"
}

# ============================================================================
# PHASE 2: ANALYZE FILES FOR PIC CLASSIFICATION
# ============================================================================

classify_file_pic_level() {
    local file="$1"
    local basename=$(basename "$file")
    local extension="${basename##*.}"
    local name="${basename%.*}"

    # Classification logic:
    # 1. Check if file exists in main structure (con = yes, pre = no)
    # 2. Check modification time (older = pre, middle = int, newer = con)
    # 3. Check content similarity (identical = con, similar = int, different = pre)

    local main_file="${MAIN_SRC}/${file#$PHASE_SRC/}"

    if [ -f "$main_file" ]; then
        # File exists in main structure - compare versions
        if diff -q "$file" "$main_file" > /dev/null 2>&1; then
            # Identical - contemporary version
            echo "con"
        else
            # Different - check if intermediate (partially merged)
            local similarity=$(diff "$file" "$main_file" 2>/dev/null | wc -l)
            if [ "$similarity" -lt 10 ]; then
                # Very similar - intermediate
                echo "int"
            else
                # Very different - precursor
                echo "pre"
            fi
        fi
    else
        # File doesn't exist in main structure
        # Check age to determine pre vs int
        local mtime=$(stat -c%Y "$file" 2>/dev/null || echo "0")
        local now=$(date +%s)
        local age_days=$(( (now - mtime) / 86400 ))

        if [ "$age_days" -gt 30 ]; then
            # Old file - precursor
            echo "pre"
        elif [ "$age_days" -gt 7 ]; then
            # Medium age - intermediate
            echo "int"
        else
            # Recent - contemporary (new addition)
            echo "con"
        fi
    fi
}

determine_version_number() {
    local basename="$1"
    local pic_level="$2"
    local target_dir="$3"

    # Check existing versions in target PIC directory
    local existing_count=$(find "$target_dir" -name "${basename}.${pic_level}-v*.*" 2>/dev/null | wc -l || echo "0")

    # Next version number
    echo $((existing_count + 1))
}

analyze_and_classify() {
    log "Phase 2: Analyzing and classifying files for PIC system..."

    {
        echo ""
        echo "## PIC Classification Analysis"
        echo ""
        echo "| File | Original Path | PIC Level | Version | Reason |"
        echo "|------|---------------|-----------|---------|--------|"
    } >> "$PIC_MANIFEST"

    local count_pre=0 count_int=0 count_con=0

    find "$PHASE_SRC" -type f 2>/dev/null | while read -r file; do
        local rel_path="${file#$PHASE_SRC/}"
        local basename=$(basename "$file")
        local extension="${basename##*.}"
        local name="${basename%.*}"

        # Classify
        local pic_level=$(classify_file_pic_level "$file")

        # Determine version
        local target_dir=""
        case "$pic_level" in
            pre) target_dir="$PIC_PRE"; ((count_pre++)) || true ;;
            int) target_dir="$PIC_INT"; ((count_int++)) || true ;;
            con) target_dir="$PIC_CON"; ((count_con++)) || true ;;
        esac

        local version=$(determine_version_number "$name" "$pic_level" "$target_dir")

        # New filename
        local new_name="${name}.${pic_level}-v${version}.${extension}"

        # Log classification
        local reason=""
        local main_file="${MAIN_SRC}/${rel_path}"

        if [ -f "$main_file" ]; then
            if diff -q "$file" "$main_file" > /dev/null 2>&1; then
                reason="Identical to main structure"
            else
                reason="Differs from main structure"
            fi
        else
            reason="Not in main structure (fallen leaf)"
        fi

        echo "| $basename | $rel_path | **$pic_level** | v$version | $reason |" >> "$PIC_MANIFEST"

        case "$pic_level" in
            pre) pic_pre "$basename → $new_name (ROOT/precursor)" ;;
            int) pic_int "$basename → $new_name (BRANCH/intermediate)" ;;
            con) pic_con "$basename → $new_name (LEAF/contemporary)" ;;
        esac
    done

    {
        echo ""
        echo "### Classification Summary"
        echo "- **Precursors (pre)**: $count_pre files"
        echo "- **Intermediaries (int)**: $count_int files"
        echo "- **Contemporary (con)**: $count_con files"
        echo ""
    } >> "$PIC_MANIFEST"

    info "Classified: $count_pre pre, $count_int int, $count_con con"
}

# ============================================================================
# PHASE 3: REINTEGRATE FILES WITH PIC NAMING
# ============================================================================

reintegrate_file() {
    local file="$1"
    local pic_level="$2"
    local version="$3"

    local basename=$(basename "$file")
    local extension="${basename##*.}"
    local name="${basename%.*}"
    local new_name="${name}.${pic_level}-v${version}.${extension}"

    # Determine target directory
    local target_dir=""
    case "$pic_level" in
        pre) target_dir="$PIC_PRE" ;;
        int) target_dir="$PIC_INT" ;;
        con) target_dir="$PIC_CON" ;;
    esac

    # Preserve directory structure within PIC
    local rel_path="${file#$PHASE_SRC/}"
    local dir_path=$(dirname "$rel_path")
    local target_subdir="${target_dir}/${dir_path}"

    mkdir -p "$target_subdir"

    local target_file="${target_subdir}/${new_name}"

    # Copy file
    cp -a "$file" "$target_file"

    # Track with owns.3src if available
    if [ -f "$OWNS" ]; then
        "$OWNS" --track "$target_file" 2>/dev/null || true
    fi

    echo "REINTEGRATE: ${file} → ${target_file}" >> "$REINTEGRATION_LOG"

    echo "$target_file"
}

reintegrate_all() {
    log "Phase 3: Reintegrating files with PIC versioning..."

    {
        echo "# Reintegration Log"
        echo "## Date: $(date)"
        echo ""
        echo "### Files reintegrated from phase/src/ to PIC structure:"
        echo ""
    } > "$REINTEGRATION_LOG"

    local count_reintegrated=0

    find "$PHASE_SRC" -type f 2>/dev/null | while read -r file; do
        local basename=$(basename "$file")
        local extension="${basename##*.}"
        local name="${basename%.*}"

        # Classify
        local pic_level=$(classify_file_pic_level "$file")

        # Determine version
        local target_dir=""
        case "$pic_level" in
            pre) target_dir="$PIC_PRE" ;;
            int) target_dir="$PIC_INT" ;;
            con) target_dir="$PIC_CON" ;;
        esac

        local version=$(determine_version_number "$name" "$pic_level" "$target_dir")

        # Reintegrate
        local target_file=$(reintegrate_file "$file" "$pic_level" "$version")

        info "Reintegrated: $basename → $(basename "$target_file")"
        ((count_reintegrated++)) || true
    done

    {
        echo ""
        echo "### Summary"
        echo "Total files reintegrated: $count_reintegrated"
        echo ""
    } >> "$REINTEGRATION_LOG"

    log "Reintegrated $count_reintegrated files to PIC structure"
}

# ============================================================================
# PHASE 4: DETECT AND MANAGE CONFLICTS
# ============================================================================

detect_conflicts() {
    log "Phase 4: Detecting version conflicts..."

    {
        echo "# Conflict Detection Report"
        echo "## Date: $(date)"
        echo ""
        echo "### Files with multiple PIC versions:"
        echo ""
    } > "$CONFLICT_LOG"

    local conflict_count=0

    # Check for files that exist in multiple PIC levels
    for level in pre int con; do
        local pic_dir=""
        case "$level" in
            pre) pic_dir="$PIC_PRE" ;;
            int) pic_dir="$PIC_INT" ;;
            con) pic_dir="$PIC_CON" ;;
        esac

        find "$pic_dir" -type f 2>/dev/null | while read -r file; do
            local basename=$(basename "$file")
            # Extract original name (before .pre-v1 suffix)
            local orig_name=$(echo "$basename" | sed -E 's/\.(pre|int|con)-v[0-9]+\./\./')

            # Check if same base file exists in other levels
            for other_level in pre int con; do
                [ "$level" = "$other_level" ] && continue

                local other_dir=""
                case "$other_level" in
                    pre) other_dir="$PIC_PRE" ;;
                    int) other_dir="$PIC_INT" ;;
                    con) other_dir="$PIC_CON" ;;
                esac

                # Check for same base name
                if find "$other_dir" -type f -name "${orig_name%.*}.${other_level}-v*.*" 2>/dev/null | grep -q .; then
                    echo "CONFLICT: $orig_name exists in both $level and $other_level" >> "$CONFLICT_LOG"
                    ((conflict_count++)) || true
                fi
            done
        done
    done

    if [ "$conflict_count" -gt 0 ]; then
        warn "Found $conflict_count file conflicts across PIC levels"
        {
            echo ""
            echo "### Resolution Strategy"
            echo ""
            echo "Multiple versions indicate evolutionary history:"
            echo "- **pre** version = original baseline (keep for history)"
            echo "- **int** version = intermediate transformation (keep for diff analysis)"
            echo "- **con** version = current state (active version)"
            echo ""
            echo "**Action**: Preserve all versions for evolutionary analysis"
            echo ""
        } >> "$CONFLICT_LOG"
    else
        info "No version conflicts detected"
    fi
}

# ============================================================================
# PHASE 5: CREATE PIC INDEX
# ============================================================================

create_pic_index() {
    log "Phase 5: Creating PIC system index..."

    local pic_index="${ARCHIVE_ROOT}/PIC/INDEX.md"

    cat > "$pic_index" <<'INDEX_HEADER'
# PIC System Index
## Precursor-Intermediary-Contemporary Version Control

### Purpose

The PIC system preserves evolutionary history of ROMiii-ALIOD codebase:
- **Precursors (pre)** - Historical baselines, discarded versions (ROOT)
- **Intermediaries (int)** - Absorbed versions, transformation states (BRANCH)
- **Contemporary (con)** - Current active versions (LEAF)

### Structure

```
PIC/
├── pre/          # ROOT - Precursor versions (obsolete)
├── int/          # BRANCH - Intermediate versions (absorbed)
└── con/          # LEAF - Contemporary versions (current)
```

### Versioning Convention

```
filename.{pre,int,con}-v{N}.{ext}

Examples:
  owns.pre-v1.3src     # First precursor version
  owns.int-v2.3src     # Second intermediate version
  owns.con-v3.3src     # Third contemporary version
```

---

## File Inventory

INDEX_HEADER

    # Generate inventory for each PIC level
    for level in pre int con; do
        local pic_dir=""
        local description=""

        case "$level" in
            pre)
                pic_dir="$PIC_PRE"
                description="Precursor versions (ROOT - historical baseline)"
                ;;
            int)
                pic_dir="$PIC_INT"
                description="Intermediate versions (BRANCH - absorbed)"
                ;;
            con)
                pic_dir="$PIC_CON"
                description="Contemporary versions (LEAF - current)"
                ;;
        esac

        {
            echo ""
            echo "### ${level^^} - $description"
            echo ""
            echo "| File | Path | Size | Modified |"
            echo "|------|------|------|----------|"
        } >> "$pic_index"

        if [ -d "$pic_dir" ]; then
            find "$pic_dir" -type f 2>/dev/null | sort | while read -r file; do
                local rel_path="${file#$pic_dir/}"
                local size=$(stat -c%s "$file" 2>/dev/null || echo "0")
                local size_human=$(numfmt --to=iec-i --suffix=B "$size" 2>/dev/null || echo "${size}B")
                local mtime=$(stat -c%Y "$file" 2>/dev/null || echo "0")
                local mtime_human=$(date -d "@$mtime" '+%Y-%m-%d' 2>/dev/null || echo "unknown")

                echo "| $(basename "$file") | $rel_path | $size_human | $mtime_human |" >> "$pic_index"
            done
        fi
    done

    {
        echo ""
        echo "---"
        echo ""
        echo "## Integration Strategy"
        echo ""
        echo "### Using PIC Versions"
        echo ""
        echo "1. **Archaelogical Analysis**: Compare pre → int → con to understand evolution"
        echo "2. **Diff Analysis**: \`diff PIC/pre/file.pre-v1.3src PIC/con/file.con-v3.3src\`"
        echo "3. **Rollback**: Restore from pre or int if con version has issues"
        echo "4. **Merge**: Integrate features from int versions into con"
        echo ""
        echo "### owns.3src Integration"
        echo ""
        echo "All PIC files are tracked by owns.3src for evolution monitoring."
        echo ""
        echo "### Maintenance"
        echo ""
        echo "- **Add new version**: Increment version number, maintain PIC level"
        echo "- **Promote version**: Move int → con when absorbed and tested"
        echo "- **Archive version**: Move con → pre when superseded"
        echo ""
    } >> "$pic_index"

    log "Created PIC index: $pic_index"
}

# ============================================================================
# PHASE 6: ARCHIVE DUPLICATES (SAFE)
# ============================================================================

archive_duplicates() {
    log "Phase 6: Safely archiving duplicate directories..."

    # Archive src/docs/ if identical
    if [ -d "${ARCHIVE_ROOT}/src/docs" ]; then
        info "Archiving src/docs/..."
        tar czf "${ARCHIVE_DIR}/duplicates/src_docs.tar.gz" "${ARCHIVE_ROOT}/src/docs/"
        echo "ARCHIVED: src/docs/ → duplicates/src_docs.tar.gz" >> "$REINTEGRATION_LOG"
    fi

    # Archive 1R/3SRC/phase/src/ after reintegration
    if [ -d "$PHASE_SRC" ]; then
        info "Archiving phase/src/..."
        tar czf "${ARCHIVE_DIR}/duplicates/phase_src.tar.gz" "$PHASE_SRC"
        echo "ARCHIVED: phase/src/ → duplicates/phase_src.tar.gz" >> "$REINTEGRATION_LOG"
    fi

    log "Duplicates archived safely"
}

# ============================================================================
# PHASE 7: GENERATE SUMMARY REPORT
# ============================================================================

generate_summary() {
    log "Phase 7: Generating PIC system summary..."

    local summary="${ARCHIVE_DIR}/PIC_SUMMARY.md"

    cat > "$summary" <<SUMMARY
# PIC System Archive & Reintegration Summary
## Date: $(date)

## Overview

Analyzed iA.tar extraction at \`1R/3SRC/phase/\` and reintegrated files using PIC versioning system.

## Statistics

### Files Processed

- Total files in phase/src/: $(find "$PHASE_SRC" -type f 2>/dev/null | wc -l)
- Fallen leafs (unique to phase/): $(grep -c "^FALLEN:" "$FALLEN_LEAFS_LOG" 2>/dev/null || echo "0")
- Files reintegrated: $(grep -c "^REINTEGRATE:" "$REINTEGRATION_LOG" 2>/dev/null || echo "0")

### PIC Classification

- **Precursor (pre)**: $(find "$PIC_PRE" -type f 2>/dev/null | wc -l) files
- **Intermediate (int)**: $(find "$PIC_INT" -type f 2>/dev/null | wc -l) files
- **Contemporary (con)**: $(find "$PIC_CON" -type f 2>/dev/null | wc -l) files

### Space Usage

- PIC/pre/: $(du -sh "$PIC_PRE" 2>/dev/null | cut -f1)
- PIC/int/: $(du -sh "$PIC_INT" 2>/dev/null | cut -f1)
- PIC/con/: $(du -sh "$PIC_CON" 2>/dev/null | cut -f1)

## PIC System Structure

\`\`\`
$ARCHIVE_ROOT/PIC/
├── pre/          # Precursor versions (ROOT - discarded/obsolete)
├── int/          # Intermediate versions (BRANCH - absorbed)
├── con/          # Contemporary versions (LEAF - current)
└── INDEX.md      # Complete file inventory
\`\`\`

## Reports Generated

1. **PIC Manifest**: \`${PIC_MANIFEST}\`
2. **Fallen Leafs Log**: \`${FALLEN_LEAFS_LOG}\`
3. **Reintegration Log**: \`${REINTEGRATION_LOG}\`
4. **Conflict Log**: \`${CONFLICT_LOG}\`
5. **PIC Index**: \`${ARCHIVE_ROOT}/PIC/INDEX.md\`

## Next Steps

1. Review PIC index: \`cat ${ARCHIVE_ROOT}/PIC/INDEX.md\`
2. Analyze evolutionary diffs:
   \`\`\`bash
   # Compare versions
   diff PIC/pre/file.pre-v1.3src PIC/int/file.int-v2.3src
   diff PIC/int/file.int-v2.3src PIC/con/file.con-v3.3src
   \`\`\`

3. Validate reintegration:
   \`\`\`bash
   # Check all PIC files tracked
   cd $ARCHIVE_ROOT
   find PIC/ -type f | while read f; do
     ./CORE/owns.3src --status "\$f"
   done
   \`\`\`

4. **Safe deletion** (only after validation):
   \`\`\`bash
   # Remove duplicate directories (archives exist)
   rm -rf src/docs/
   rm -rf 1R/3SRC/phase/src/
   \`\`\`

## Archive Location

All artifacts saved to: \`${ARCHIVE_DIR}/\`

SUMMARY

    log "Summary generated: $summary"
    cat "$summary"
}

# ============================================================================
# MAIN EXECUTION
# ============================================================================

main() {
    log "Starting PIC (Precursor-Intermediary-Contemporary) archive system..."
    log "Archive root: ${ARCHIVE_ROOT}"

    initialize_pic_system
    discover_fallen_leafs
    analyze_and_classify
    reintegrate_all
    detect_conflicts
    create_pic_index
    archive_duplicates
    generate_summary

    log ""
    log "PIC system complete!"
    log "Review: ${ARCHIVE_ROOT}/PIC/INDEX.md"
    log "Artifacts: ${ARCHIVE_DIR}/"
}

# Command-line options
case "${1:-}" in
    --init-only)
        initialize_pic_system
        ;;
    --analyze-only)
        initialize_pic_system
        discover_fallen_leafs
        analyze_and_classify
        ;;
    --help)
        cat <<HELP
Usage: $0 [OPTION]

PIC System Archive & Reintegration Tool

Options:
  (none)        Run complete PIC analysis and reintegration
  --init-only   Initialize PIC structure only
  --analyze-only Analyze without reintegration
  --help        Show this help

PIC Levels:
  pre - Precursor (ROOT)      Obsolete, discarded versions
  int - Intermediate (BRANCH)  Absorbed, partially merged versions
  con - Contemporary (LEAF)    Current, active versions

Example:
  ./safe_archive.sh               # Full reintegration
  ./safe_archive.sh --analyze-only # Dry run analysis

HELP
        ;;
    *)
        main "$@"
        ;;
esac
