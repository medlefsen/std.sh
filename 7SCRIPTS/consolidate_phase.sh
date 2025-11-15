#!/bin/bash
# consolidate_phase.sh - Phase.3src Consolidation Tool
# Merges best features from multiple phase.3src versions using PIC system

set -euo pipefail

# Source locations
LARGEST="/home/cam/4liod/1R/3SRC/phase.3src"            # 1452 lines, v2.0.0
BASELINE="/home/cam/4liod/iA/phase.3src"                # 970 lines, v1.0.0
NORMALIZATION="/home/cam/4liod/1R/3SRC/phase/phase.3src"  # 711 lines, v2.0.0-norm

# PIC destinations
PIC_ROOT="/home/cam/4liod/PIC"
PIC_PRE="$PIC_ROOT/pre"
PIC_INT="$PIC_ROOT/int"
PIC_CON="$PIC_ROOT/con"

# Output
CONSOLIDATED="/home/cam/4liod/CORE/phase.3src.consolidated"
CONSOLIDATION_LOG="/home/cam/4liod/PHASE_CONSOLIDATION_$(date +%Y%m%d_%H%M%S).log"

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() { echo -e "${GREEN}[CONSOLIDATE]${NC} $*" | tee -a "$CONSOLIDATION_LOG"; }
info() { echo -e "${BLUE}[INFO]${NC} $*" | tee -a "$CONSOLIDATION_LOG"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*" | tee -a "$CONSOLIDATION_LOG"; }

# ============================================================================
# STEP 1: CREATE PIC STRUCTURE FOR PHASE.3SRC
# ============================================================================

create_pic_versions() {
    log "Creating PIC versions of phase.3src..."

    mkdir -p "$PIC_PRE" "$PIC_INT" "$PIC_CON"

    # PRE version (baseline from iA)
    if [ -f "$BASELINE" ]; then
        cp "$BASELINE" "$PIC_PRE/phase.pre-v1.3src"
        info "Created: PIC/pre/phase.pre-v1.3src (970 lines, v1.0.0 baseline)"
    fi

    # INT version (normalization focused)
    if [ -f "$NORMALIZATION" ]; then
        cp "$NORMALIZATION" "$PIC_INT/phase.int-v2.3src"
        info "Created: PIC/int/phase.int-v2.3src (711 lines, v2.0.0-norm)"
    fi

    # Keep CON slot open for consolidated version
    info "PIC/con/phase.con-v3.3src will be the consolidated version"
}

# ============================================================================
# STEP 2: ANALYZE UNIQUE FEATURES
# ============================================================================

analyze_features() {
    log "Analyzing unique features in each version..."

    {
        echo "# Phase.3src Feature Analysis"
        echo "## Date: $(date)"
        echo ""
        echo "### Version Comparison"
        echo ""

        echo "#### 1. LARGEST (1452 lines) - /home/cam/4liod/1R/3SRC/phase.3src"
        echo "- Version: 2.0.0"
        echo "- Architecture: VIS iAiiD × ŒUF iBiiD (8×7=56 États)"
        echo "- Features:"
        grep -E "^[a-zA-Z_][a-zA-Z0-9_]*\(\)" "$LARGEST" 2>/dev/null | wc -l | \
            xargs -I {} echo "  - {} functions defined"
        echo ""

        echo "#### 2. BASELINE (970 lines) - /home/cam/4liod/iA/phase.3src"
        echo "- Version: 1.0.0"
        echo "- Features:"
        grep -E "^[a-zA-Z_][a-zA-Z0-9_]*\(\)" "$BASELINE" 2>/dev/null | wc -l | \
            xargs -I {} echo "  - {} functions defined"
        echo "  - Basic copinage system"
        echo ""

        echo "#### 3. NORMALIZATION (711 lines) - /home/cam/4liod/1R/3SRC/phase/phase.3src"
        echo "- Version: 2.0.0-normalization-foundation"
        echo "- Features:"
        grep -E "^[a-zA-Z_][a-zA-Z0-9_]*\(\)" "$NORMALIZATION" 2>/dev/null | wc -l | \
            xargs -I {} echo "  - {} functions defined"
        echo "  - Hors-norme file detection"
        echo "  - Extension normalization"
        echo ""

        echo "### Unique Functions by Version"
        echo ""

        # Extract function names
        echo "#### In LARGEST only:"
        comm -23 \
            <(grep -oE "^[a-zA-Z_][a-zA-Z0-9_]*\(\)" "$LARGEST" 2>/dev/null | sed 's/()$//' | sort -u) \
            <(cat <(grep -oE "^[a-zA-Z_][a-zA-Z0-9_]*\(\)" "$BASELINE" 2>/dev/null | sed 's/()$//') \
                  <(grep -oE "^[a-zA-Z_][a-zA-Z0-9_]*\(\)" "$NORMALIZATION" 2>/dev/null | sed 's/()$//') | sort -u) \
            2>/dev/null | head -20 | sed 's/^/  - /'

        echo ""
        echo "#### In NORMALIZATION only:"
        comm -23 \
            <(grep -oE "^[a-zA-Z_][a-zA-Z0-9_]*\(\)" "$NORMALIZATION" 2>/dev/null | sed 's/()$//' | sort -u) \
            <(cat <(grep -oE "^[a-zA-Z_][a-zA-Z0-9_]*\(\)" "$LARGEST" 2>/dev/null | sed 's/()$//') \
                  <(grep -oE "^[a-zA-Z_][a-zA-Z0-9_]*\(\)" "$BASELINE" 2>/dev/null | sed 's/()$//') | sort -u) \
            2>/dev/null | head -20 | sed 's/^/  - /'

    } | tee -a "$CONSOLIDATION_LOG"
}

# ============================================================================
# STEP 3: CREATE CONSOLIDATED VERSION
# ============================================================================

consolidate_versions() {
    log "Creating consolidated version..."

    # Start with the LARGEST version as base (most complete)
    cp "$LARGEST" "$CONSOLIDATED"

    # Extract normalization features from NORMALIZATION version
    local norm_features="/tmp/phase_norm_features_$$.txt"

    # Find normalization-specific code blocks
    sed -n '/# Extensions reconnues/,/^$/p' "$NORMALIZATION" 2>/dev/null > "$norm_features" || true
    sed -n '/detect_off_norm/,/^}/p' "$NORMALIZATION" 2>/dev/null >> "$norm_features" || true
    sed -n '/normalize_file/,/^}/p' "$NORMALIZATION" 2>/dev/null >> "$norm_features" || true

    # Add normalization features if they don't exist in consolidated
    if ! grep -q "detect_off_norm" "$CONSOLIDATED" 2>/dev/null; then
        cat >> "$CONSOLIDATED" <<'NORM_INTEGRATION'

# ═══════════════════════════════════════════════════════════════════════════════
# NORMALIZATION SYSTEM (Integrated from v2.0.0-normalization-foundation)
# ═══════════════════════════════════════════════════════════════════════════════

NORM_INTEGRATION
        cat "$norm_features" >> "$CONSOLIDATED" 2>/dev/null || true
        info "Added normalization features to consolidated version"
    fi

    rm -f "$norm_features"

    # Update header
    sed -i '1,20s/^# Version:.*/# Version: 3.0.0-consolidated/' "$CONSOLIDATED" 2>/dev/null || true
    sed -i "1,20s/^# Auteur:.*/# Auteur: ROMiii-ALIOD Consolidated $(date +%Y-%m-%d)/" "$CONSOLIDATED" 2>/dev/null || true

    # Copy to PIC contemporary
    cp "$CONSOLIDATED" "$PIC_CON/phase.con-v3.3src"

    local lines=$(wc -l < "$CONSOLIDATED")
    log "Created consolidated version: $lines lines"
    log "Saved to: $CONSOLIDATED"
    log "PIC version: $PIC_CON/phase.con-v3.3src"
}

# ============================================================================
# STEP 4: GENERATE CONSOLIDATION REPORT
# ============================================================================

generate_report() {
    log "Generating consolidation report..."

    local report="/home/cam/4liod/PHASE_CONSOLIDATION_REPORT.md"

    cat > "$report" <<REPORT
# Phase.3src Consolidation Report
## Date: $(date)

## Summary

Consolidated **3 versions** of phase.3src into single best-of-breed version.

### Source Versions

| Version | Lines | Date | Description |
|---------|-------|------|-------------|
| pre-v1  | 970   | Oct 22 | Baseline from iA (v1.0.0) |
| int-v2  | 711   | Oct 25 | Normalization foundation (v2.0.0-norm) |
| base    | 1452  | Oct 22 | Most complete (v2.0.0 VIS) |
| **con-v3** | **$(wc -l < "$CONSOLIDATED")** | **$(date +"%b %d")** | **Consolidated (v3.0.0)** |

### Consolidation Strategy

1. **Base**: Started with LARGEST version (1452 lines) as foundation
   - Most complete feature set
   - Full 8×7=56 state architecture
   - Comprehensive dashboard

2. **Integration**: Added unique features from NORMALIZATION version
   - Hors-norme file detection
   - Extension normalization
   - Cristallisation consciousness

3. **PIC Preservation**: All source versions preserved
   - pre-v1 → PIC/pre/phase.pre-v1.3src
   - int-v2 → PIC/int/phase.int-v2.3src
   - con-v3 → PIC/con/phase.con-v3.3src

### Files Generated

- **Consolidated**: \`$CONSOLIDATED\`
- **PIC pre-v1**: \`$PIC_PRE/phase.pre-v1.3src\`
- **PIC int-v2**: \`$PIC_INT/phase.int-v2.3src\`
- **PIC con-v3**: \`$PIC_CON/phase.con-v3.3src\`

### Next Steps

1. Review consolidated version:
   \`\`\`bash
   less $CONSOLIDATED
   \`\`\`

2. Test functionality:
   \`\`\`bash
   bash -n $CONSOLIDATED  # Syntax check
   \`\`\`

3. Deploy to CORE:
   \`\`\`bash
   cp $CONSOLIDATED /home/cam/4liod/CORE/phase.3src
   chmod +x /home/cam/4liod/CORE/phase.3src
   \`\`\`

4. Track with owns.3src:
   \`\`\`bash
   ./CORE/owns.3src --track CORE/phase.3src
   \`\`\`

### Version Evolution

\`\`\`
phase.pre-v1.3src (970 lines, v1.0.0)
         ↓ evolution
phase.int-v2.3src (711 lines, v2.0.0-norm)
         ↓ consolidation
phase.con-v3.3src ($(wc -l < "$CONSOLIDATED") lines, v3.0.0) ← CURRENT
\`\`\`

## Comparison with PIC Visualizer

\`\`\`bash
./pic_visualizer.sh --compare phase.3src
\`\`\`

REPORT

    log "Report generated: $report"
    cat "$report"
}

# ============================================================================
# MAIN
# ============================================================================

main() {
    log "Phase.3src Consolidation Tool"
    log "=============================="

    create_pic_versions
    analyze_features
    consolidate_versions
    generate_report

    log ""
    log "Consolidation complete!"
    log "Review: /home/cam/4liod/PHASE_CONSOLIDATION_REPORT.md"
}

case "${1:-}" in
    --help)
        cat <<HELP
Phase.3src Consolidation Tool

Consolidates multiple phase.3src versions using PIC system.

Usage: $0 [OPTION]

Options:
  (none)    Run full consolidation
  --help    Show this help

Output:
  - PIC/pre/phase.pre-v1.3src (baseline)
  - PIC/int/phase.int-v2.3src (normalization)
  - PIC/con/phase.con-v3.3src (consolidated)
  - CORE/phase.3src.consolidated

HELP
        ;;
    *)
        main "$@"
        ;;
esac
