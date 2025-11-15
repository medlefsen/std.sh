#!/usr/bin/env bash
# validate_spokes_integrity.sh - SPOKES System Integrity Validator
#
# Purpose: Comprehensive validation of SPOKES system integrity
#   - Structural validation (directories, files)
#   - Reference validation (cross-references resolve)
#   - Semantic validation (content consistency)
#   - Generates detailed integrity report
#
# Architecture: Three-tier validation (structure → references → meaning)
#   Tier 1: File/directory structure
#   Tier 2: Cross-reference resolution
#   Tier 3: Theory consistency
#
# Usage:
#   ./validate_spokes_integrity.sh [--verbose] [--report FILE]
#   ./validate_spokes_integrity.sh --quick        # Skip semantic validation
#   ./validate_spokes_integrity.sh --position N   # Validate single position
#
# Output: Integrity report (SPOKES_INTEGRITY_REPORT.md)
#
# Exit Codes:
#   0 - All checks passed
#   1 - Validation errors detected
#   2 - Critical errors (system unusable)
#
# Author: ROMiii-ALIOD System
# Version: 1.0.0
# Date: 2025-11-13

set -euo pipefail

# ============================================================================
# CONFIGURATION
# ============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SPOKES_ROOT="${SCRIPT_DIR}/../SPOKES"
REPORT_FILE="${SPOKES_ROOT}/SPOKES_INTEGRITY_REPORT.md"

# Position configuration
TOTAL_POSITIONS=35
QUINTESSENCES=(0 5 10 15 20 25 30 35)
PIC_STATES=(pre int con parity)

# Cross-reference symbols
XREF_UPSTREAM="←"
XREF_DOWNSTREAM="→"
XREF_INTEGRATION="⊗"
XREF_PARALLEL="∥"

# Validation results
declare -A STRUCTURAL_ERRORS=()
declare -A REFERENCE_ERRORS=()
declare -A SEMANTIC_ERRORS=()
TOTAL_CHECKS=0
PASSED_CHECKS=0
FAILED_CHECKS=0

# Options
VERBOSE=false
QUICK_MODE=false
SINGLE_POSITION=""

# Colors (ANSI)
COLOR_RESET="\033[0m"
COLOR_RED="\033[0;31m"
COLOR_GREEN="\033[0;32m"
COLOR_YELLOW="\033[0;33m"
COLOR_BLUE="\033[0;34m"
COLOR_CYAN="\033[0;36m"
COLOR_BOLD="\033[1m"

# ============================================================================
# UTILITY FUNCTIONS
# ============================================================================

log_verbose() {
    if [[ "$VERBOSE" == "true" ]]; then
        echo -e "${COLOR_CYAN}[VERBOSE]${COLOR_RESET} $*" >&2
    fi
}

log_info() {
    echo -e "${COLOR_BLUE}[INFO]${COLOR_RESET} $*" >&2
}

log_success() {
    echo -e "${COLOR_GREEN}[SUCCESS]${COLOR_RESET} $*" >&2
}

log_warning() {
    echo -e "${COLOR_YELLOW}[WARNING]${COLOR_RESET} $*" >&2
}

log_error() {
    echo -e "${COLOR_RED}[ERROR]${COLOR_RESET} $*" >&2
}

# ============================================================================
# STRUCTURAL VALIDATION (TIER 1)
# ============================================================================

find_position_directory() {
    local pos_num="$1"

    # Try new convention first: SPOKE_NN_NAME (most specific)
    local spoke_pattern="${SPOKES_ROOT}/SPOKE_$(printf "%02d" "$pos_num")_*"
    local spoke_match=$(ls -d $spoke_pattern 2>/dev/null | head -1)
    if [[ -n "$spoke_match" && -d "$spoke_match" ]]; then
        echo "$spoke_match"
        return 0
    fi

    # Fall back to old convention: N_NAME (less specific, may have multiple matches)
    local num_pattern="${SPOKES_ROOT}/${pos_num}_*"
    local num_match=$(ls -d $num_pattern 2>/dev/null | head -1)
    if [[ -n "$num_match" && -d "$num_match" ]]; then
        echo "$num_match"
        return 0
    fi

    return 1
}

validate_position_structure() {
    local pos_num="$1"

    # Find the position directory (try both naming conventions)
    local actual_dir
    actual_dir=$(find_position_directory "$pos_num")

    if [[ -z "$actual_dir" ]]; then
        STRUCTURAL_ERRORS["pos_${pos_num}_missing"]="Position $pos_num directory not found"
        ((FAILED_CHECKS++)) || true
        return 1
    fi

    log_verbose "Checking position $pos_num: $actual_dir"

    # Check CLAUDE.md exists
    ((TOTAL_CHECKS++))
    if [[ ! -f "${actual_dir}/CLAUDE.md" ]]; then
        STRUCTURAL_ERRORS["pos_${pos_num}_claude"]="CLAUDE.md missing in position $pos_num"
        ((FAILED_CHECKS++)) || true
    else
        ((PASSED_CHECKS++))
        log_verbose "  ✓ CLAUDE.md found"
    fi

    # Check each PIC state
    for state in "${PIC_STATES[@]}"; do
        ((TOTAL_CHECKS++))
        local pic_dir="${actual_dir}/${state}"
        local context_file="${pic_dir}/CONTEXT.md"

        if [[ ! -d "$pic_dir" ]]; then
            STRUCTURAL_ERRORS["pos_${pos_num}_${state}_dir"]="PIC state $state/ missing in position $pos_num"
            ((FAILED_CHECKS++)) || true
            continue
        fi

        if [[ ! -f "$context_file" ]]; then
            STRUCTURAL_ERRORS["pos_${pos_num}_${state}_context"]="CONTEXT.md missing in position $pos_num/$state/"
            ((FAILED_CHECKS++)) || true
        else
            ((PASSED_CHECKS++))
            log_verbose "  ✓ ${state}/CONTEXT.md found"
        fi
    done

    return 0
}

validate_all_structures() {
    log_info "Starting structural validation (Tier 1)..."

    if [[ -n "$SINGLE_POSITION" ]]; then
        validate_position_structure "$SINGLE_POSITION"
    else
        for pos in $(seq 0 35); do
            validate_position_structure "$pos"
        done
    fi

    local structural_pass=$((TOTAL_CHECKS - ${#STRUCTURAL_ERRORS[@]}))
    log_info "Structural validation: $structural_pass/$TOTAL_CHECKS passed"
}

# ============================================================================
# REFERENCE VALIDATION (TIER 2)
# ============================================================================

extract_cross_references() {
    local file="$1"
    local xref_type="$2"  # ←, →, ⊗, ∥

    if [[ ! -f "$file" ]]; then
        return
    fi

    # Extract position numbers from cross-references
    # Format: "Position N:" or "SPOKE_NN_" or "SPOKES/SPOKE_NN"
    grep -oP "(?<=${xref_type}\s+Position\s+)\d+|(?<=SPOKE_)\d+(?=_)|(?<=SPOKE_)\d+(?=/)" "$file" 2>/dev/null || true
}

validate_cross_reference() {
    local source_pos="$1"
    local target_pos="$2"
    local xref_type="$3"

    local target_dir
    target_dir=$(find_position_directory "$target_pos")

    if [[ -z "$target_dir" ]]; then
        REFERENCE_ERRORS["xref_${source_pos}_to_${target_pos}"]="Position $source_pos references missing position $target_pos ($xref_type)"
        return 1
    fi

    return 0
}

validate_all_references() {
    if [[ "$QUICK_MODE" == "true" ]]; then
        log_info "Skipping reference validation (quick mode)"
        return
    fi

    log_info "Starting reference validation (Tier 2)..."

    local positions_to_check
    if [[ -n "$SINGLE_POSITION" ]]; then
        positions_to_check=("$SINGLE_POSITION")
    else
        positions_to_check=($(seq 0 35))
    fi

    for pos in "${positions_to_check[@]}"; do
        local actual_dir
        actual_dir=$(find_position_directory "$pos")

        if [[ -z "$actual_dir" ]]; then
            continue
        fi

        # Check cross-references in con/CONTEXT.md (primary reference)
        local con_context="${actual_dir}/con/CONTEXT.md"
        if [[ -f "$con_context" ]]; then
            log_verbose "Checking cross-references in position $pos..."

            # Upstream dependencies (←)
            while IFS= read -r target; do
                ((TOTAL_CHECKS++))
                if validate_cross_reference "$pos" "$target" "$XREF_UPSTREAM"; then
                    ((PASSED_CHECKS++))
                    log_verbose "  ✓ Upstream reference to position $target"
                else
                    ((FAILED_CHECKS++))
                fi
            done < <(extract_cross_references "$con_context" "$XREF_UPSTREAM")

            # Downstream applications (→)
            while IFS= read -r target; do
                ((TOTAL_CHECKS++))
                if validate_cross_reference "$pos" "$target" "$XREF_DOWNSTREAM"; then
                    ((PASSED_CHECKS++))
                    log_verbose "  ✓ Downstream reference to position $target"
                else
                    ((FAILED_CHECKS++))
                fi
            done < <(extract_cross_references "$con_context" "$XREF_DOWNSTREAM")
        fi
    done

    log_info "Reference validation: $((TOTAL_CHECKS - ${#REFERENCE_ERRORS[@]}))/$TOTAL_CHECKS cross-references resolved"
}

# ============================================================================
# SEMANTIC VALIDATION (TIER 3)
# ============================================================================

validate_content_consistency() {
    local pos_num="$1"

    local actual_dir
    actual_dir=$(find_position_directory "$pos_num")

    if [[ -z "$actual_dir" ]]; then
        return
    fi

    # Check for empty CONTEXT.md files (semantic error)
    for state in "${PIC_STATES[@]}"; do
        local context_file="${actual_dir}/${state}/CONTEXT.md"
        if [[ -f "$context_file" ]]; then
            local line_count=$(wc -l < "$context_file")
            ((TOTAL_CHECKS++))

            if (( line_count < 10 )); then
                SEMANTIC_ERRORS["pos_${pos_num}_${state}_empty"]="CONTEXT.md in position $pos_num/$state/ is suspiciously short ($line_count lines)"
                ((FAILED_CHECKS++)) || true
            else
                ((PASSED_CHECKS++))
            fi
        fi
    done
}

validate_quintessence_completeness() {
    log_info "Validating quintessence positions (critical)..."

    local quintessence_errors=0
    for qpos in "${QUINTESSENCES[@]}"; do
        local actual_dir
        actual_dir=$(find_position_directory "$qpos")

        ((TOTAL_CHECKS++))
        if [[ -z "$actual_dir" ]]; then
            SEMANTIC_ERRORS["quintessence_${qpos}_missing"]="CRITICAL: Quintessence position $qpos missing"
            ((quintessence_errors++))
            ((FAILED_CHECKS++)) || true
            continue
        fi

        local con_context="${actual_dir}/con/CONTEXT.md"

        ((TOTAL_CHECKS++))
        if [[ ! -f "$con_context" ]]; then
            SEMANTIC_ERRORS["quintessence_${qpos}_con"]="CRITICAL: Quintessence position $qpos missing con/CONTEXT.md"
            ((quintessence_errors++))
            ((FAILED_CHECKS++)) || true
        else
            ((PASSED_CHECKS+=2))
            log_verbose "  ✓ Quintessence position $qpos complete"
        fi
    done

    log_info "Quintessence validation: $((${#QUINTESSENCES[@]} - quintessence_errors))/${#QUINTESSENCES[@]} complete"
}

validate_all_semantics() {
    if [[ "$QUICK_MODE" == "true" ]]; then
        log_info "Skipping semantic validation (quick mode)"
        return
    fi

    log_info "Starting semantic validation (Tier 3)..."

    # Validate content consistency
    if [[ -n "$SINGLE_POSITION" ]]; then
        validate_content_consistency "$SINGLE_POSITION"
    else
        for pos in $(seq 0 35); do
            validate_content_consistency "$pos"
        done
    fi

    # Validate quintessence completeness (critical positions)
    if [[ -z "$SINGLE_POSITION" ]]; then
        validate_quintessence_completeness
    fi

    log_info "Semantic validation: $((TOTAL_CHECKS - ${#SEMANTIC_ERRORS[@]}))/$TOTAL_CHECKS checks passed"
}

# ============================================================================
# REPORT GENERATION
# ============================================================================

calculate_completion_percentage() {
    local total_files=$((TOTAL_POSITIONS * 5))  # CLAUDE.md + 4 PIC states
    local existing_files=$((total_files - ${#STRUCTURAL_ERRORS[@]}))
    echo "scale=1; ($existing_files * 100) / $total_files" | bc
}

calculate_quintessence_completion() {
    local complete=0
    for qpos in "${QUINTESSENCES[@]}"; do
        local actual_dir
        actual_dir=$(find_position_directory "$qpos")

        if [[ -n "$actual_dir" && -f "${actual_dir}/con/CONTEXT.md" ]]; then
            ((complete++))
        fi
    done
    echo "scale=1; ($complete * 100) / ${#QUINTESSENCES[@]}" | bc
}

generate_report() {
    log_info "Generating integrity report: $REPORT_FILE"

    local overall_completion=$(calculate_completion_percentage)
    local quintessence_completion=$(calculate_quintessence_completion)
    local total_errors=$((${#STRUCTURAL_ERRORS[@]} + ${#REFERENCE_ERRORS[@]} + ${#SEMANTIC_ERRORS[@]}))

    # Determine system status
    local status_emoji="🔴"
    local status_text="CRITICAL"
    if (( total_errors == 0 )); then
        status_emoji="✅"
        status_text="HEALTHY"
    elif (( total_errors < 10 )); then
        status_emoji="🟡"
        status_text="WARNING"
    fi

    cat > "$REPORT_FILE" << EOF
# SPOKES System Integrity Report

**Generated**: $(date '+%Y-%m-%d %H:%M:%S')
**Validator**: validate_spokes_integrity.sh v1.0.0
**System Status**: $status_emoji **$status_text**

---

## Executive Summary

**Overall Completion**: ${overall_completion}% (${TOTAL_POSITIONS} positions, 5 files each)
**Quintessence Completion**: ${quintessence_completion}% (${#QUINTESSENCES[@]} critical positions)

**Validation Results**:
- **Total Checks**: $TOTAL_CHECKS
- **Passed**: $PASSED_CHECKS ($(echo "scale=1; ($PASSED_CHECKS * 100) / $TOTAL_CHECKS" | bc)%)
- **Failed**: $FAILED_CHECKS ($(echo "scale=1; ($FAILED_CHECKS * 100) / $TOTAL_CHECKS" | bc)%)

**Errors by Category**:
- **Structural**: ${#STRUCTURAL_ERRORS[@]} errors (missing files/directories)
- **Reference**: ${#REFERENCE_ERRORS[@]} errors (broken cross-references)
- **Semantic**: ${#SEMANTIC_ERRORS[@]} errors (content issues)

---

## Validation Tiers

### Tier 1: Structural Integrity (Files & Directories)

**Status**: $(if (( ${#STRUCTURAL_ERRORS[@]} == 0 )); then echo "✅ PASS"; else echo "❌ FAIL (${#STRUCTURAL_ERRORS[@]} errors)"; fi)

EOF

    if (( ${#STRUCTURAL_ERRORS[@]} > 0 )); then
        cat >> "$REPORT_FILE" << EOF
**Errors Detected**:

EOF
        for key in "${!STRUCTURAL_ERRORS[@]}"; do
            echo "- **$key**: ${STRUCTURAL_ERRORS[$key]}" >> "$REPORT_FILE"
        done
    else
        echo "All directories and files present. System structure is intact." >> "$REPORT_FILE"
    fi

    cat >> "$REPORT_FILE" << EOF

### Tier 2: Reference Integrity (Cross-References)

**Status**: $(if (( ${#REFERENCE_ERRORS[@]} == 0 )); then echo "✅ PASS"; else echo "❌ FAIL (${#REFERENCE_ERRORS[@]} errors)"; fi)

EOF

    if (( ${#REFERENCE_ERRORS[@]} > 0 )); then
        cat >> "$REPORT_FILE" << EOF
**Errors Detected**:

EOF
        for key in "${!REFERENCE_ERRORS[@]}"; do
            echo "- **$key**: ${REFERENCE_ERRORS[$key]}" >> "$REPORT_FILE"
        done
    else
        echo "All cross-references resolve correctly. No broken links detected." >> "$REPORT_FILE"
    fi

    cat >> "$REPORT_FILE" << EOF

### Tier 3: Semantic Integrity (Content Consistency)

**Status**: $(if (( ${#SEMANTIC_ERRORS[@]} == 0 )); then echo "✅ PASS"; else echo "⚠️ WARNING (${#SEMANTIC_ERRORS[@]} issues)"; fi)

EOF

    if (( ${#SEMANTIC_ERRORS[@]} > 0 )); then
        cat >> "$REPORT_FILE" << EOF
**Issues Detected**:

EOF
        for key in "${!SEMANTIC_ERRORS[@]}"; do
            echo "- **$key**: ${SEMANTIC_ERRORS[$key]}" >> "$REPORT_FILE"
        done
    else
        echo "Content consistency checks passed. No semantic issues detected." >> "$REPORT_FILE"
    fi

    cat >> "$REPORT_FILE" << EOF

---

## Position Completeness Matrix

| Position | CLAUDE.md | pre/ | int/ | con/ | parity/ | Status |
|----------|-----------|------|------|------|---------|--------|
EOF

    for pos in $(seq 0 35); do
        local actual_dir
        actual_dir=$(find_position_directory "$pos")

        local status="❌"
        local claude="❌"
        local pre="❌"
        local int="❌"
        local con="❌"
        local parity="❌"

        if [[ -n "$actual_dir" ]]; then
            [[ -f "${actual_dir}/CLAUDE.md" ]] && claude="✅"
            [[ -f "${actual_dir}/pre/CONTEXT.md" ]] && pre="✅"
            [[ -f "${actual_dir}/int/CONTEXT.md" ]] && int="✅"
            [[ -f "${actual_dir}/con/CONTEXT.md" ]] && con="✅"
            [[ -f "${actual_dir}/parity/CONTEXT.md" ]] && parity="✅"

            if [[ "$claude" == "✅" && "$pre" == "✅" && "$con" == "✅" ]]; then
                status="✅ Complete"
            elif [[ "$claude" == "✅" ]]; then
                status="🟡 Partial"
            fi
        fi

        local pos_marker="$pos"
        # Mark quintessences
        for qpos in "${QUINTESSENCES[@]}"; do
            if (( pos == qpos )); then
                pos_marker="**$pos** 🔷"
                break
            fi
        done

        echo "| $pos_marker | $claude | $pre | $int | $con | $parity | $status |" >> "$REPORT_FILE"
    done

    cat >> "$REPORT_FILE" << EOF

**Legend**: 🔷 = Quintessence (critical position)

---

## Recommendations

EOF

    if (( ${#STRUCTURAL_ERRORS[@]} > 0 )); then
        cat >> "$REPORT_FILE" << EOF
### High Priority: Structural Errors

**Action Required**: Create missing directories and files

\`\`\`bash
# Create missing position structures
EOF
        for key in "${!STRUCTURAL_ERRORS[@]}"; do
            if [[ "$key" =~ pos_([0-9]+)_missing ]]; then
                local pos="${BASH_REMATCH[1]}"
                echo "./scripts/create_spoke_position.sh $pos  # ${STRUCTURAL_ERRORS[$key]}" >> "$REPORT_FILE"
            fi
        done
        echo '```' >> "$REPORT_FILE"
        echo "" >> "$REPORT_FILE"
    fi

    if (( ${#REFERENCE_ERRORS[@]} > 0 )); then
        cat >> "$REPORT_FILE" << EOF
### Medium Priority: Reference Errors

**Action Required**: Fix broken cross-references or create missing positions

Review errors above and either:
1. Create missing target positions
2. Remove invalid cross-references
3. Update cross-reference format

EOF
    fi

    if (( quintessence_completion != 100 )); then
        cat >> "$REPORT_FILE" << EOF
### Critical: Incomplete Quintessences

**Quintessence Completion**: ${quintessence_completion}%

**Missing Quintessences**:
EOF
        for qpos in "${QUINTESSENCES[@]}"; do
            local actual_dir
            actual_dir=$(find_position_directory "$qpos")

            if [[ -z "$actual_dir" ]]; then
                echo "- Position $qpos: Not created" >> "$REPORT_FILE"
            else
                if [[ ! -f "${actual_dir}/con/CONTEXT.md" ]]; then
                    echo "- Position $qpos: Missing con/CONTEXT.md" >> "$REPORT_FILE"
                fi
            fi
        done
        echo "" >> "$REPORT_FILE"
    fi

    cat >> "$REPORT_FILE" << EOF

---

## System Health Metrics

**Overall Health**: $(if (( total_errors == 0 )); then echo "100% ✅"; elif (( total_errors < 10 )); then echo "$((100 - total_errors * 2))% 🟡"; else echo "$((100 - total_errors))% 🔴"; fi)

**Component Health**:
- Structure: $((100 - ${#STRUCTURAL_ERRORS[@]} * 2))%
- References: $((100 - ${#REFERENCE_ERRORS[@]} * 2))%
- Semantics: $((100 - ${#SEMANTIC_ERRORS[@]} * 2))%

**Critical Positions** (Quintessences):
- Completion: ${quintessence_completion}%
- Status: $(if (( quintessence_completion == 100 )); then echo "✅ All quintessences complete"; else echo "⚠️ Incomplete quintessences"; fi)

---

**Validation Timestamp**: $(date -u '+%Y-%m-%d %H:%M:%S UTC')
**Next Validation**: Run \`./scripts/validate_spokes_integrity.sh\` after making changes

EOF

    log_success "Report generated: $REPORT_FILE"
}

# ============================================================================
# MAIN EXECUTION
# ============================================================================

print_usage() {
    cat << EOF
Usage: $0 [OPTIONS]

SPOKES System Integrity Validator

OPTIONS:
    --verbose           Enable verbose output
    --quick             Skip semantic validation (faster)
    --position N        Validate single position N (0-35)
    --report FILE       Custom report output path
    --help              Show this help message

EXAMPLES:
    $0                               # Full validation
    $0 --verbose                     # Verbose full validation
    $0 --quick                       # Quick validation (structure + references)
    $0 --position 10                 # Validate Position 10 only
    $0 --report /tmp/report.md       # Custom report location

EXIT CODES:
    0 - All checks passed
    1 - Validation errors detected
    2 - Critical errors (system unusable)

VALIDATION TIERS:
    Tier 1: Structural (files/directories exist)
    Tier 2: Reference (cross-references resolve)
    Tier 3: Semantic (content consistency)

EOF
}

main() {
    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --verbose)
                VERBOSE=true
                shift
                ;;
            --quick)
                QUICK_MODE=true
                shift
                ;;
            --position)
                SINGLE_POSITION="$2"
                shift 2
                ;;
            --report)
                REPORT_FILE="$2"
                shift 2
                ;;
            --help)
                print_usage
                exit 0
                ;;
            *)
                log_error "Unknown option: $1"
                print_usage
                exit 2
                ;;
        esac
    done

    # Validate SPOKES directory exists
    if [[ ! -d "$SPOKES_ROOT" ]]; then
        log_error "SPOKES directory not found: $SPOKES_ROOT"
        exit 2
    fi

    log_info "Starting SPOKES integrity validation..."
    log_info "Target: $SPOKES_ROOT"

    # Run validation tiers
    validate_all_structures
    validate_all_references
    validate_all_semantics

    # Generate report
    generate_report

    # Print summary
    echo ""
    echo "╔═══════════════════════════════════════════════════════════╗"
    echo "║              VALIDATION SUMMARY                          ║"
    echo "╠═══════════════════════════════════════════════════════════╣"
    printf "║ Total Checks:    %-40s ║\n" "$TOTAL_CHECKS"
    printf "║ Passed:          %-40s ║\n" "$PASSED_CHECKS ($(echo "scale=1; ($PASSED_CHECKS * 100) / $TOTAL_CHECKS" | bc)%)"
    printf "║ Failed:          %-40s ║\n" "$FAILED_CHECKS ($(echo "scale=1; ($FAILED_CHECKS * 100) / $TOTAL_CHECKS" | bc)%)"
    echo "╠═══════════════════════════════════════════════════════════╣"
    printf "║ Structural:      %-40s ║\n" "$(if (( ${#STRUCTURAL_ERRORS[@]} == 0 )); then echo "✅ PASS"; else echo "❌ FAIL (${#STRUCTURAL_ERRORS[@]} errors)"; fi)"
    printf "║ References:      %-40s ║\n" "$(if (( ${#REFERENCE_ERRORS[@]} == 0 )); then echo "✅ PASS"; else echo "❌ FAIL (${#REFERENCE_ERRORS[@]} errors)"; fi)"
    printf "║ Semantics:       %-40s ║\n" "$(if (( ${#SEMANTIC_ERRORS[@]} == 0 )); then echo "✅ PASS"; else echo "⚠️ WARNING (${#SEMANTIC_ERRORS[@]} issues)"; fi)"
    echo "╠═══════════════════════════════════════════════════════════╣"
    printf "║ Report:          %-40s ║\n" "$REPORT_FILE"
    echo "╚═══════════════════════════════════════════════════════════╝"
    echo ""

    # Determine exit code
    local total_errors=$((${#STRUCTURAL_ERRORS[@]} + ${#REFERENCE_ERRORS[@]} + ${#SEMANTIC_ERRORS[@]}))

    if (( total_errors == 0 )); then
        log_success "✅ All validation checks passed!"
        exit 0
    elif (( total_errors < 10 )); then
        log_warning "⚠️ Validation completed with warnings"
        exit 1
    else
        log_error "❌ Critical validation errors detected"
        exit 2
    fi
}

# Run main function
main "$@"
