#!/bin/bash
# validate_three_tier_contexts.sh - Three-Tier Context System Validator
# Validates STRAP.md + CONTEXT.md + PRESCIENCE.md with dynamic structure detection
# Version: 2.0.0 - Three-Tier Aware
# Date: 2025-10-27

set -euo pipefail

# Configuration
TARGET_BASE="${1:-/home/cam/4liod}"
METRICS_DIR="${TARGET_BASE}/.context_metrics"
VALIDATION_REPORT="${TARGET_BASE}/CONTEXT_VALIDATION_REPORT.md"

# Colors
readonly GREEN='\033[0;32m'
readonly BLUE='\033[0;34m'
readonly YELLOW='\033[1;33m'
readonly RED='\033[0;31m'
readonly CYAN='\033[0;36m'
readonly MAGENTA='\033[0;35m'
readonly BOLD='\033[1m'
readonly NC='\033[0m'

# Progress bar characters
readonly PROG_FULL="█"
readonly PROG_PARTIAL="▓"
readonly PROG_EMPTY="░"

# Logging
log() { echo -e "${GREEN}[VALIDATE]${NC} $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*"; }
stat() { echo -e "${MAGENTA}[STAT]${NC} $*"; }

# ============================================================================
# DYNAMIC STRUCTURE DISCOVERY
# ============================================================================

discover_actual_structure() {
    log "Discovering actual directory structure..."

    local structure_file="${METRICS_DIR}/actual_structure.txt"
    mkdir -p "$METRICS_DIR"

    # Find all directories that:
    # 1. Contain .3src files (actual code)
    # 2. Are not backup/workspace/rollback directories
    # 3. Are not hidden directories (except .context_metrics)

    local dirs_with_code=$(mktemp)
    find "$TARGET_BASE" -type d \( -name "*backup*" -o -name "*workspace*" -o -name "*rollback*" -o -name "foundation_backup" \) -prune -o \
        -type f -name "*.3src" -print 2>/dev/null | \
        xargs -r dirname | sort -u > "$dirs_with_code"

    local actual_context_dirs=$(wc -l < "$dirs_with_code")

    # Also count directories that already have STRAP.md or CONTEXT.md
    local dirs_with_contexts=$(mktemp)
    find "$TARGET_BASE" -type d \( -name "*backup*" -o -name "*workspace*" -o -name "*rollback*" \) -prune -o \
        -type f \( -name "STRAP.md" -o -name "CONTEXT.md" -o -name "PRESCIENCE.md" \) -print 2>/dev/null | \
        xargs -r dirname | sort -u > "$dirs_with_contexts"

    local existing_context_dirs=$(wc -l < "$dirs_with_contexts")

    # Combine both lists (unique directories)
    cat "$dirs_with_code" "$dirs_with_contexts" | sort -u > "$structure_file"
    local total_eligible_dirs=$(wc -l < "$structure_file")

    # Classify by depth
    local root_dirs=0
    local branch_dirs=0
    local leaf_dirs=0

    while IFS= read -r dir; do
        local depth=$(echo "$dir" | sed "s|^$TARGET_BASE||" | tr -cd '/' | wc -c)
        if [ $depth -le 1 ]; then
            root_dirs=$((root_dirs + 1))
        elif [ $depth -le 2 ]; then
            branch_dirs=$((branch_dirs + 1))
        else
            leaf_dirs=$((leaf_dirs + 1))
        fi
    done < "$structure_file"

    stat "Actual Directory Structure:"
    stat "  Directories with .3src code: $actual_context_dirs"
    stat "  Directories with contexts:   $existing_context_dirs"
    stat "  Total eligible directories:  $total_eligible_dirs"
    stat ""
    stat "  Classification:"
    stat "    ROOT (depth ≤1):   $root_dirs"
    stat "    BRANCH (depth 2):  $branch_dirs"
    stat "    LEAF (depth ≥3):   $leaf_dirs"

    # Store structure discovery
    {
        echo "# Actual Structure Discovery"
        echo "# Generated: $(date -Iseconds)"
        echo ""
        echo "actual_context_dirs=$actual_context_dirs"
        echo "existing_context_dirs=$existing_context_dirs"
        echo "total_eligible_dirs=$total_eligible_dirs"
        echo "expected_root=$root_dirs"
        echo "expected_branch=$branch_dirs"
        echo "expected_leaf=$leaf_dirs"
    } > "${METRICS_DIR}/structure_discovery.txt"

    rm -f "$dirs_with_code" "$dirs_with_contexts"

    echo "$total_eligible_dirs"
}

# ============================================================================
# THREE-TIER CONTEXT DISCOVERY
# ============================================================================

discover_three_tier_contexts() {
    log "Discovering three-tier context files..."

    # Discover STRAP.md files (exclude backup directories in find)
    local strap_list="${METRICS_DIR}/strap_files.txt"
    find "$TARGET_BASE" -type d \( -name "*backup*" -o -name "*workspace*" -o -name "*rollback*" \) -prune -o \
        -name "STRAP.md" -type f -print 2>/dev/null | sort > "$strap_list"
    local strap_count=$(wc -l < "$strap_list")

    # Discover CONTEXT.md files (exclude backup directories in find)
    local context_list="${METRICS_DIR}/context_files.txt"
    find "$TARGET_BASE" -type d \( -name "*backup*" -o -name "*workspace*" -o -name "*rollback*" \) -prune -o \
        -name "CONTEXT.md" -type f -print 2>/dev/null | sort > "$context_list"
    local context_count=$(wc -l < "$context_list")

    # Discover PRESCIENCE.md files (exclude backup directories in find)
    local prescience_list="${METRICS_DIR}/prescience_files.txt"
    find "$TARGET_BASE" -type d \( -name "*backup*" -o -name "*workspace*" -o -name "*rollback*" \) -prune -o \
        -name "PRESCIENCE.md" -type f -print 2>/dev/null | sort > "$prescience_list"
    local prescience_count=$(wc -l < "$prescience_list")

    # Total completed contexts (STRAP + CONTEXT = complete)
    # PRESCIENCE is optional/additional
    local total_completed=$((strap_count + context_count))

    stat "Three-Tier Context Files:"
    stat "  STRAP.md (raw):        $strap_count files ✓"
    stat "  CONTEXT.md (strategic): $context_count files"
    stat "  PRESCIENCE.md (manual): $prescience_count files"
    stat "  Total completed:       $total_completed"

    # Store discovery
    {
        echo "# Three-Tier Context Discovery"
        echo "# Generated: $(date -Iseconds)"
        echo ""
        echo "strap_count=$strap_count"
        echo "context_count=$context_count"
        echo "prescience_count=$prescience_count"
        echo "total_completed=$total_completed"
    } > "${METRICS_DIR}/three_tier_discovery.txt"
}

# ============================================================================
# DUAL-COLORED PROGRESS BAR
# ============================================================================

render_dual_progress_bar() {
    local strap_count="$1"
    local context_count="$2"
    local total_expected="$3"
    local width="${4:-60}"
    local label="${5:-Progress}"

    # Calculate percentages
    local total_completed=$((strap_count + context_count))
    local percent=$(awk "BEGIN {printf \"%.1f\", ($total_completed / $total_expected) * 100}")

    # Calculate fill widths
    local strap_filled=$(awk "BEGIN {printf \"%.0f\", ($strap_count / $total_expected) * $width}")
    local context_filled=$(awk "BEGIN {printf \"%.0f\", ($context_count / $total_expected) * $width}")
    local total_filled=$((strap_filled + context_filled))

    # Ensure we don't overflow the bar
    if [ $total_filled -gt $width ]; then
        total_filled=$width
    fi

    # Build dual-colored progress bar
    local bar=""
    local i

    for ((i=0; i<width; i++)); do
        if [ "$i" -lt "$strap_filled" ]; then
            # STRAP.md section (CYAN - raw data)
            bar+="${CYAN}${PROG_FULL}${NC}"
        elif [ "$i" -lt "$total_filled" ]; then
            # CONTEXT.md section (GREEN - strategic)
            bar+="${GREEN}${PROG_FULL}${NC}"
        elif [ "$i" -eq "$total_filled" ]; then
            bar+="${PROG_PARTIAL}"
        else
            bar+="${PROG_EMPTY}"
        fi
    done

    # Overall color based on percentage
    local color
    if awk "BEGIN {exit !($percent >= 90)}"; then
        color="$GREEN"
    elif awk "BEGIN {exit !($percent >= 70)}"; then
        color="$CYAN"
    elif awk "BEGIN {exit !($percent >= 50)}"; then
        color="$YELLOW"
    else
        color="$RED"
    fi

    # Calculate individual percentages
    local strap_pct=$(awk "BEGIN {printf \"%.1f\", ($strap_count / $total_expected) * 100}")
    local context_pct=$(awk "BEGIN {printf \"%.1f\", ($context_count / $total_expected) * 100}")

    echo -e "${color}${label}:${NC} [${bar}] ${percent}%"
    echo -e "  ${CYAN}STRAP:${NC} ${strap_pct}% ($strap_count) | ${GREEN}CONTEXT:${NC} ${context_pct}% ($context_count) | Total: $total_completed/$total_expected"
}

# ============================================================================
# WEIGHTED COMPLETION CALCULATION
# ============================================================================

calculate_three_tier_completion() {
    log "Calculating three-tier completion..."

    source "${METRICS_DIR}/structure_discovery.txt" 2>/dev/null || {
        error "Run discover_actual_structure first"
        return 1
    }

    source "${METRICS_DIR}/three_tier_discovery.txt" 2>/dev/null || {
        error "Run discover_three_tier_contexts first"
        return 1
    }

    # Weight factors (adjusted for three-tier)
    local w_strap=0.50      # 50% weight on STRAP coverage (foundational)
    local w_context=0.30    # 30% weight on CONTEXT coverage (strategic)
    local w_structure=0.20  # 20% weight on structure completion

    # 1. STRAP completion (against actual structure)
    local strap_completion=0
    if [ $total_eligible_dirs -gt 0 ]; then
        strap_completion=$(awk "BEGIN {printf \"%.2f\", ($strap_count / $total_eligible_dirs) * 100}")
    fi

    # 2. CONTEXT completion (against actual structure)
    local context_completion=0
    if [ $total_eligible_dirs -gt 0 ]; then
        context_completion=$(awk "BEGIN {printf \"%.2f\", ($context_count / $total_eligible_dirs) * 100}")
    fi

    # 3. Structure completion (how well distributed)
    # This measures if contexts are created in the right places
    local structure_score=0
    if [ $total_eligible_dirs -gt 0 ]; then
        structure_score=$(awk "BEGIN {printf \"%.2f\", ($total_completed / $total_eligible_dirs) * 100}")
    fi

    # Calculate weighted total
    local total_completion=$(awk "BEGIN {
        total = ($strap_completion * $w_strap) + \
                ($context_completion * $w_context) + \
                ($structure_score * $w_structure)
        printf \"%.2f\", total
    }")

    log ""
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    log "THREE-TIER WEIGHTED COMPLETION: ${total_completion}%"
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    log ""
    log "Breakdown:"
    log "  STRAP Coverage (${w_strap}):    ${strap_completion}% ($strap_count/$total_eligible_dirs)"
    log "  CONTEXT Coverage (${w_context}): ${context_completion}% ($context_count/$total_eligible_dirs)"
    log "  Structure (${w_structure}):      ${structure_score}% ($total_completed/$total_eligible_dirs)"
    log ""

    # Store completion analysis
    {
        echo "# Three-Tier Completion Analysis"
        echo "# Generated: $(date -Iseconds)"
        echo ""
        echo "strap_completion=$strap_completion"
        echo "context_completion=$context_completion"
        echo "structure_score=$structure_score"
        echo "total_completion=$total_completion"
        echo ""
        echo "# Counts"
        echo "strap_count=$strap_count"
        echo "context_count=$context_count"
        echo "prescience_count=$prescience_count"
        echo "total_completed=$total_completed"
        echo "total_eligible_dirs=$total_eligible_dirs"
        echo ""
        echo "# Weights"
        echo "weight_strap=$w_strap"
        echo "weight_context=$w_context"
        echo "weight_structure=$w_structure"
    } > "${METRICS_DIR}/completion_analysis.txt"

    return 0
}

# ============================================================================
# REPORT GENERATION
# ============================================================================

generate_three_tier_report() {
    log "Generating three-tier validation report..."

    source "${METRICS_DIR}/structure_discovery.txt"
    source "${METRICS_DIR}/three_tier_discovery.txt"
    source "${METRICS_DIR}/completion_analysis.txt"

    local report="$VALIDATION_REPORT"

    cat > "$report" <<HEADER
# Three-Tier Context System - Validation Report
**Generated**: $(date -Iseconds)
**System**: ROMiii-ALIOD Phase i.B
**Validator**: validate_three_tier_contexts.sh v2.0.0

---

## Executive Summary

**Overall Completion**: **${total_completion}%**

**File Counts**:
- STRAP.md (raw data):        $strap_count files
- CONTEXT.md (strategic):     $context_count files
- PRESCIENCE.md (manual):     $prescience_count files
- **Total Completed**:        **$total_completed files**

**Structure**:
- Actual eligible directories: $total_eligible_dirs
- STRAP coverage:             ${strap_completion}%
- CONTEXT coverage:           ${context_completion}%
- Structure score:            ${structure_score}%

---

## Detailed Metrics

### 1. Actual Directory Structure (Dynamic Discovery)

The system discovered **$total_eligible_dirs eligible directories** based on:
- Directories containing .3src files (actual code)
- Directories already containing context files

**Classification**:
- ROOT contexts (depth ≤1):   $expected_root expected
- BRANCH contexts (depth 2):  $expected_branch expected
- LEAF contexts (depth ≥3):   $expected_leaf expected

**Why Dynamic?** Instead of hardcoding 500 as the target, the system now discovers the actual codebase structure and adjusts expectations accordingly.

---

### 2. Three-Tier File Counts

| Type | Count | Purpose | Status |
|------|-------|---------|--------|
| **STRAP.md** | $strap_count | Comprehensive raw documentation | ✅ Auto-generated |
| **CONTEXT.md** | $context_count | Strategic hierarchical navigation | $([ $context_count -gt 0 ] && echo "✅ Generated" || echo "🔒 Locked") |
| **PRESCIENCE.md** | $prescience_count | Human wisdom and insights | 📝 Manual |
| **Total** | $total_completed | Combined completion | - |

---

### 3. Completion Analysis

**Weighted Calculation**:
\`\`\`
STRAP Coverage    (50%): ${strap_completion}%  ($strap_count/$total_eligible_dirs)
CONTEXT Coverage  (30%): ${context_completion}%  ($context_count/$total_eligible_dirs)
Structure Score   (20%): ${structure_score}%  ($total_completed/$total_eligible_dirs)
────────────────────────────────────────────────
Total Completion:        ${total_completion}%
\`\`\`

**Interpretation**:
HEADER

    # Add status interpretation
    if awk "BEGIN {exit !($total_completion >= 90)}"; then
        cat >> "$report" <<STATUS1
✅ **EXCELLENT** - System is near complete ($total_completion%)
STATUS1
    elif awk "BEGIN {exit !($total_completion >= 70)}"; then
        cat >> "$report" <<STATUS2
✅ **GOOD** - System is progressing well ($total_completion%)
STATUS2
    elif awk "BEGIN {exit !($total_completion >= 50)}"; then
        cat >> "$report" <<STATUS3
⚠️ **FAIR** - System needs more coverage ($total_completion%)
STATUS3
    else
        cat >> "$report" <<STATUS4
❌ **NEEDS WORK** - System requires significant coverage ($total_completion%)
STATUS4
    fi

    cat >> "$report" <<PROGRESS

---

### 4. Visual Progress

PROGRESS

    # Add ASCII progress visualization
    echo '```' >> "$report"
    render_dual_progress_bar "$strap_count" "$context_count" "$total_eligible_dirs" 60 "Overall Progress" >> "$report"
    echo '```' >> "$report"

    cat >> "$report" <<LEGEND

**Legend**:
- ${CYAN}Cyan blocks${NC} = STRAP.md files (raw comprehensive documentation)
- ${GREEN}Green blocks${NC} = CONTEXT.md files (strategic hierarchical navigation)
- Gray blocks = Remaining directories needing context files

---

### 5. Recommendations

LEGEND

    # Generate smart recommendations
    if awk "BEGIN {exit !($strap_completion >= 80)}"; then
        cat >> "$report" <<REC1
✅ **STRAP coverage is sufficient** (${strap_completion}% ≥ 80%)

**Next Steps**:
1. Generate strategic CONTEXT.md files:
   \`\`\`bash
   ./CORE/context_orchestrator.3src --generate
   \`\`\`

2. Create PRESCIENCE.md for key directories:
   \`\`\`bash
   cd [important_directory]
   vim PRESCIENCE.md
   ./owns.3src --track PRESCIENCE.md
   \`\`\`

REC1
    elif awk "BEGIN {exit !($strap_completion >= 60)}"; then
        cat >> "$report" <<REC2
⚠️ **STRAP coverage is moderate** (${strap_completion}%)

**Need**: $(awk "BEGIN {printf \"%.0f\", ($total_eligible_dirs * 0.8) - $strap_count}") more STRAP.md files to reach 80%

**Action**:
\`\`\`bash
./split_context_intelligent.sh --continue
\`\`\`

REC2
    else
        local needed=$(awk "BEGIN {printf \"%.0f\", ($total_eligible_dirs * 0.8) - $strap_count}")
        cat >> "$report" <<REC3
❌ **STRAP coverage is low** (${strap_completion}%)

**Critical**: Need $needed more STRAP.md files to reach 80% threshold

**Action Plan**:
1. Continue STRAP generation:
   \`\`\`bash
   ./split_context_intelligent.sh --continue
   \`\`\`

2. Monitor progress:
   \`\`\`bash
   ./validate_three_tier_contexts.sh
   \`\`\`

3. Target: $(awk "BEGIN {printf \"%.0f\", $total_eligible_dirs * 0.8}") STRAP.md files (80% of $total_eligible_dirs)

REC3
    fi

    cat >> "$report" <<FOOTER

---

## Appendix: File Locations

**STRAP.md files**: See \`$METRICS_DIR/strap_files.txt\`
**CONTEXT.md files**: See \`$METRICS_DIR/context_files.txt\`
**PRESCIENCE.md files**: See \`$METRICS_DIR/prescience_files.txt\`
**Structure map**: See \`$METRICS_DIR/actual_structure.txt\`

---

**Report**: \`$VALIDATION_REPORT\`
**Metrics**: \`$METRICS_DIR/\`
**Generated by**: validate_three_tier_contexts.sh v2.0.0

FOOTER

    log "Report generated: $report"

    return 0
}

# ============================================================================
# MAIN
# ============================================================================

main() {
    log "╔══════════════════════════════════════════════════════════════════╗"
    log "║      Three-Tier Context System Validator v2.0.0                  ║"
    log "║      STRAP.md + CONTEXT.md + PRESCIENCE.md                       ║"
    log "╚══════════════════════════════════════════════════════════════════╝"
    log ""

    mkdir -p "$METRICS_DIR"

    # PHASE 1: Discover actual directory structure (dynamic)
    log "PHASE 1: Dynamic Structure Discovery"
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    discover_actual_structure
    log ""

    # PHASE 2: Discover three-tier context files
    log "PHASE 2: Three-Tier Context Discovery"
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    discover_three_tier_contexts
    log ""

    # PHASE 3: Calculate completion
    log "PHASE 3: Completion Calculation"
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    calculate_three_tier_completion
    log ""

    # PHASE 4: Generate report
    log "PHASE 4: Report Generation"
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    generate_three_tier_report
    log ""

    # Display summary
    source "${METRICS_DIR}/completion_analysis.txt"
    source "${METRICS_DIR}/structure_discovery.txt"
    source "${METRICS_DIR}/three_tier_discovery.txt"

    log "╔══════════════════════════════════════════════════════════════════╗"
    log "║                    VALIDATION COMPLETE                           ║"
    log "╚══════════════════════════════════════════════════════════════════╝"
    log ""

    # Show dual-colored progress bar
    render_dual_progress_bar "$strap_count" "$context_count" "$total_eligible_dirs" 60 "Final Status"

    log ""
    log "📊 Review comprehensive report:"
    log "   $VALIDATION_REPORT"
    log ""
    log "📁 Metrics directory:"
    log "   $METRICS_DIR"
    log ""
}

# Run
main "$@"
