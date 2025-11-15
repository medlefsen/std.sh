#!/bin/bash 
# split_context_intelligent.sh - Intelligent Context Splitter v2.0
# Splits claude_context.md into distributed STRAP.md files
# Leverages do.3src architecture patterns for file organization
# NEW: --continue mode, progress tracking, verification

set -euo pipefail

# Configuration
SOURCE_FILE="${SOURCE_FILE:-/home/cam/4liod/claude_context.md}"  # FIXED: was claude_strap.md
TARGET_BASE="${TARGET_BASE:-/home/cam/4liod}"
TARGET_LINES=${TARGET_LINES:-3000}  # Lines per STRAP.md
MIN_LINES=${MIN_LINES:-500}         # Minimum viable context

# State tracking (NEW)
STATE_FILE="${TARGET_BASE}/.split_progress.state"
RESUME_FROM_LINE=0
RESUME_MODE=false

# Output
SPLIT_LOG="${TARGET_BASE}/SPLIT_CONTEXT_$(date +%Y%m%d_%H%M%S).log"
MANIFEST="${TARGET_BASE}/CONTEXT_MANIFEST.md"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
RED='\033[0;31m'
NC='\033[0m'

log() { echo -e "${GREEN}[SPLIT]${NC} $*" | tee -a "$SPLIT_LOG"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*" | tee -a "$SPLIT_LOG"; }
info() { echo -e "${BLUE}[INFO]${NC} $*" | tee -a "$SPLIT_LOG"; }
error() { echo -e "${RED}[ERROR]${NC} $*" | tee -a "$SPLIT_LOG"; }
stat() { echo -e "${CYAN}[STAT]${NC} $*" | tee -a "$SPLIT_LOG"; }

# ============================================================================
# STATE MANAGEMENT (NEW)
# ============================================================================

save_progress() {
    local current_line="$1"
    local current_dir="$2"
    local contexts_created="$3"

    cat > "$STATE_FILE" <<EOF
# Split Progress State
# Last updated: $(date)
LAST_LINE=$current_line
LAST_DIR="$current_dir"
STRAP_COUNT=$contexts_created
TIMESTAMP=$(date +%s)
SOURCE_FILE="$SOURCE_FILE"
TARGET_BASE="$TARGET_BASE"
EOF

    # Save to log as well
    info "Progress saved: line $current_line, dir: $current_dir, contexts: $contexts_created"
}

load_progress() {
    if [ ! -f "$STATE_FILE" ]; then
        info "No previous state found - starting fresh"
        return 1
    fi

    source "$STATE_FILE"

    # Validate state file
    if [ -z "${LAST_LINE:-}" ]; then
        warn "Invalid state file - starting fresh"
        return 1
    fi

    RESUME_FROM_LINE=$LAST_LINE
    RESUME_MODE=true

    log "Resuming from previous session:"
    log "  Last line: $RESUME_FROM_LINE"
    log "  Last directory: ${LAST_DIR:-unknown}"
    log "  Contexts created: ${STRAP_COUNT:-0}"
    log "  Previous run: $(date -d @${TIMESTAMP:-0} 2>/dev/null || echo 'unknown')"

    return 0
}

clear_progress() {
    if [ -f "$STATE_FILE" ]; then
        rm -f "$STATE_FILE"
        log "Progress state cleared"
    fi
}

# ============================================================================
# VERIFICATION (NEW)
# ============================================================================

verify_file_markers() {
    log "Verifying file marker coverage..."

    if [ ! -f "$SOURCE_FILE" ]; then
        error "Source file not found: $SOURCE_FILE"
        return 1
    fi

    # Count markers in source
    local source_markers=$(grep -c "^│ File:" "$SOURCE_FILE" 2>/dev/null || echo "0")

    # Count markers in all STRAP.md files
    local strap_markers=0
    local strap_files=$(find "$TARGET_BASE" -name "STRAP.md" -type f 2>/dev/null)

    if [ -n "$strap_files" ]; then
        strap_markers=$(echo "$strap_files" | xargs grep -h "^│ File:" 2>/dev/null | wc -l)
    fi

    local coverage_pct=0
    if [ $source_markers -gt 0 ]; then
        coverage_pct=$(( strap_markers * 100 / source_markers ))
    fi

    echo ""
    stat "File Marker Verification:"
    stat "  Source (claude_context.md): $source_markers files"
    stat "  STRAP.md files:             $strap_markers files"
    stat "  Coverage:                   $coverage_pct%"

    if [ $strap_markers -lt $source_markers ]; then
        local missing=$(( source_markers - strap_markers ))
        warn "Missing $missing file markers ($missing files not yet processed)"
        return 1
    else
        log "✓ All files accounted for!"
        return 0
    fi
}

# ============================================================================
# REPAIR MODE (NEW)
# ============================================================================

repair_missing_files() {
    log "Starting repair mode - analyzing missing files..."

    if [ ! -f "$SOURCE_FILE" ]; then
        error "Source file not found: $SOURCE_FILE"
        return 1
    fi

    # Temporary files for comparison
    local source_files_list=$(mktemp)
    local processed_files_list=$(mktemp)
    local missing_files_list=$(mktemp)
    local extraction_temp=$(mktemp)

    # Extract all file paths from source
    log "Extracting file list from source..."
    grep "^│ File:" "$SOURCE_FILE" | sed 's/^│ File: //' | sed 's/^[[:space:]]*//' > "$source_files_list"
    local total_source=$(wc -l < "$source_files_list")
    info "Found $total_source files in source"

    # Extract all file paths from existing STRAP.md files
    log "Extracting file list from existing STRAP.md files..."
    find "$TARGET_BASE" -name "STRAP.md" -type f -exec grep -h "^│ File:" {} \; 2>/dev/null | \
        sed 's/^│ File: //' | sed 's/^[[:space:]]*//' | sort -u > "$processed_files_list"
    local total_processed=$(wc -l < "$processed_files_list")
    info "Found $total_processed files already processed"

    # Compute difference (files in source but not in STRAP.md)
    log "Computing missing files..."
    comm -23 <(sort "$source_files_list") <(sort "$processed_files_list") > "$missing_files_list"
    local total_missing=$(wc -l < "$missing_files_list")

    if [ $total_missing -eq 0 ]; then
        log "✓ No missing files found - system is complete!"
        rm -f "$source_files_list" "$processed_files_list" "$missing_files_list" "$extraction_temp"
        return 0
    fi

    warn "Found $total_missing missing files to process"
    echo ""
    stat "Repair Plan:"
    stat "  Total files in source:     $total_source"
    stat "  Already processed:         $total_processed"
    stat "  Missing (to repair):       $total_missing"
    echo ""

    # SUPER-OPTIMIZED: Use AWK for extraction (C-speed, ~100x faster than bash)
    # AWK processes 1.7M lines in seconds instead of minutes
    log "Extracting missing files using awk (fast C-based extraction)..."

    # Create temp directory for extracted files
    local temp_extract_dir=$(mktemp -d)

    # Create manifest for filename mapping
    local manifest_file="${temp_extract_dir}/manifest.txt"

    # Create awk script for extraction
    local awk_script=$(mktemp)
    cat > "$awk_script" <<'AWK_SCRIPT'
BEGIN {
    # Read missing files list into hash
    while ((getline missing_file < missing_list_file) > 0) {
        missing_files[missing_file] = 1
    }
    close(missing_list_file)

    current_file = ""
    is_missing = 0
    extracted = 0
    file_counter = 0
}

/^│ File:/ {
    # Close previous file if it was missing
    if (is_missing && current_file != "") {
        close(output_file)
        extracted++
        if (extracted % 50 == 0) {
            print "[INFO] Extracted: " extracted " files" > "/dev/stderr"
        }
    }

    # Extract file path
    sub(/^│ File: /, "")
    gsub(/^[[:space:]]+/, "")
    current_file = $0

    # Check if this file is missing
    if (current_file in missing_files) {
        is_missing = 1
        file_counter++

        # Use sequential numbering instead of path-based names (safer!)
        safe_name = sprintf("file_%06d", file_counter)
        output_file = temp_dir "/" safe_name ".txt"

        # Write to manifest: temp_name|original_path
        print safe_name ".txt|" current_file >> manifest_file

        # Write content
        print "│ File: " current_file > output_file
    } else {
        is_missing = 0
    }
    next
}

{
    # If we're in a missing file, write the line
    if (is_missing) {
        print $0 >> output_file
    }
}

END {
    # Close last file
    if (is_missing && current_file != "") {
        close(output_file)
        extracted++
    }
    close(manifest_file)
    print "[INFO] AWK extraction complete: " extracted " files extracted" > "/dev/stderr"
}
AWK_SCRIPT

    # Run awk extraction (this is FAST - seconds instead of minutes!)
    info "Running awk extraction (processing 1.7M lines)..."
    awk -v missing_list_file="$missing_files_list" \
        -v temp_dir="$temp_extract_dir" \
        -v manifest_file="$manifest_file" \
        -f "$awk_script" \
        "$SOURCE_FILE" 2>&1 | while read -r line; do
            echo "$line" | grep -q "^\[INFO\]" && info "${line#\[INFO\] }"
        done

    rm -f "$awk_script"

    # Count extracted files (excluding manifest)
    local processed=$(find "$temp_extract_dir" -name "file_*.txt" -type f 2>/dev/null | wc -l)
    log "Extraction complete: $processed files extracted"

    # Verify manifest exists
    if [ ! -f "$manifest_file" ]; then
        error "Manifest file not created!"
        return 1
    fi

    local manifest_count=$(wc -l < "$manifest_file")
    info "Manifest contains $manifest_count entries"

    # Now inject all extracted files using manifest
    local injected=0
    local inject_failed=0

    log "Injecting $processed extracted files into STRAP.md files..."
    info "Manifest file: $manifest_file ($(wc -l < "$manifest_file") lines)"

    # DIRECT INJECTION LOOP - simplified for debugging
    info "Starting injection loop..."
    local line_num=0
    local total_entries=$(wc -l < "$manifest_file")
    info "Processing $total_entries files..."

    while IFS='|' read -r temp_name original_file || [ -n "$temp_name" ]; do
        # Skip empty lines
        [ -z "$temp_name" ] && continue

        # Increment counters
        line_num=$((line_num + 1))

        local extracted_file="${temp_extract_dir}/${temp_name}"

        # Check if extracted file exists
        if [ ! -f "$extracted_file" ]; then
            error "Extracted file not found: $extracted_file"
            inject_failed=$((inject_failed + 1))
            continue
        fi

        local target_dir=$(determine_context_directory "$original_file")

        # Quick progress (every 50 files)
        if [ $(( line_num % 50 )) -eq 0 ]; then
            info "Processing: $line_num/$total_entries - $original_file"
        fi

        # Skip if can't determine directory
        if [ -z "$target_dir" ] || [ "$target_dir" = "." ]; then
            warn "Cannot determine directory for: $original_file"
            inject_failed=$((inject_failed + 1))
            continue
        fi

        # Inject (atomic operation with error handling)
        if inject_to_strap "$target_dir" "$extracted_file" >/dev/null 2>&1; then
            injected=$((injected + 1))
        else
            error "Injection failed for: $original_file"
            inject_failed=$((inject_failed + 1))
        fi

    done < "$manifest_file"

    info "Injection loop completed: processed $line_num lines, injected $injected files"

    # Cleanup temp directory
    rm -rf "$temp_extract_dir"

    local failed=$inject_failed

    # Cleanup
    rm -f "$source_files_list" "$processed_files_list" "$missing_files_list" "$extraction_temp"

    echo ""
    log "Repair complete!"
    stat "  Extracted: $processed files"
    stat "  Injected:  $injected files"
    stat "  Failed:    $failed files"
    echo ""

    # Run verification
    log "Running verification..."
    verify_file_markers

    if [ $? -eq 0 ]; then
        log "✓ Repair successful - all files accounted for!"
        return 0
    else
        warn "⚠ Repair incomplete - some files still missing"
        return 1
    fi
}

# extract_file_content() - REMOVED
# Old slow version replaced by single-pass extraction in repair_missing_files()
# This function was scanning the entire 1.7M line file for each of 795 files
# New approach: scan once, extract all missing files in one pass

inject_to_strap() {
    local target_dir="$1"
    local content_file="$2"

    local target_path="${TARGET_BASE}/${target_dir}"
    local strap_file="${target_path}/STRAP.md"

    # Create directory if it doesn't exist
    mkdir -p "$target_path"

    # Check if STRAP.md exists
    if [ -f "$strap_file" ]; then
        # Append to existing file with separator
        {
            echo ""
            echo "---"
            echo ""
            echo "## Repaired Content (added via --repair)"
            echo ""
            cat "$content_file"
        } >> "$strap_file"
    else
        # Create new STRAP.md
        local phase="unknown"
        local context_type=$(classify_context_type "$target_dir" 100)

        # Generate header
        generate_context_header "$target_dir" "$phase" "$context_type" 1 > "$strap_file"

        # Append content
        cat "$content_file" >> "$strap_file"

        log "Created new STRAP.md: $target_dir"
    fi

    # Track with owns.3src if available (DISABLED during repair for speed)
    # if [ -f "${TARGET_BASE}/CORE/owns.3src" ]; then
    #     "${TARGET_BASE}/CORE/owns.3src" --track "$strap_file" 2>/dev/null || true
    # fi

    return 0
}

show_split_status() {
    echo ""
    echo -e "${CYAN}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}  Split Context Status Report${NC}"
    echo -e "${CYAN}═══════════════════════════════════════════════════════════${NC}"
    echo ""

    # Source file stats
    if [ -f "$SOURCE_FILE" ]; then
        local source_lines=$(wc -l < "$SOURCE_FILE")
        local source_size=$(du -h "$SOURCE_FILE" | cut -f1)
        local source_markers=$(grep -c "^│ File:" "$SOURCE_FILE" 2>/dev/null || echo "0")

        echo "📄 Source (claude_context.md):"
        echo "   Path:  $SOURCE_FILE"
        echo "   Lines: $source_lines"
        echo "   Size:  $source_size"
        echo "   Files: $source_markers"
        echo ""
    else
        error "Source file not found: $SOURCE_FILE"
        return 1
    fi

    # Generated STRAP.md stats
    local strap_count=$(find "$TARGET_BASE" -name "STRAP.md" -type f 2>/dev/null | wc -l)

    if [ $strap_count -gt 0 ]; then
        local strap_lines=$(find "$TARGET_BASE" -name "STRAP.md" -type f -exec wc -l {} + 2>/dev/null | tail -1 | awk '{print $1}')
        local strap_markers=$(find "$TARGET_BASE" -name "STRAP.md" -type f -exec grep -h "^│ File:" {} \; 2>/dev/null | wc -l)

        local line_coverage=$(( strap_lines * 100 / source_lines ))
        local file_coverage=$(( strap_markers * 100 / source_markers ))

        echo "📦 Generated (STRAP.md files):"
        echo "   Count: $strap_count files"
        echo "   Lines: $strap_lines / $source_lines ($line_coverage%)"
        echo "   Files: $strap_markers / $source_markers ($file_coverage%)"
        echo ""

        # Coverage gap
        if [ $line_coverage -lt 100 ] || [ $file_coverage -lt 100 ]; then
            local missing_lines=$(( source_lines - strap_lines ))
            local missing_files=$(( source_markers - strap_markers ))

            echo "⚠️  Coverage Gap:"
            echo "   Missing lines: $missing_lines"
            echo "   Missing files: $missing_files"
            echo ""
            echo "   Recommendation: Run ./split_context_intelligent.sh --continue"
            echo ""
        else
            echo "✅ Coverage: Complete!"
            echo ""
        fi
    else
        echo "📦 Generated (STRAP.md files):"
        echo "   None found"
        echo ""
        echo "   Recommendation: Run ./split_context_intelligent.sh to start"
        echo ""
    fi

    # Last run info
    if [ -f "$STATE_FILE" ]; then
        source "$STATE_FILE"
        echo "🕐 Last Run:"
        echo "   Stopped at line: ${LAST_LINE:-unknown}"
        echo "   Last directory:  ${LAST_DIR:-unknown}"
        echo "   Contexts saved:  ${STRAP_COUNT:-0}"
        echo "   Timestamp:       $(date -d @${TIMESTAMP:-0} 2>/dev/null || echo 'unknown')"
        echo ""
    fi

    # Directory coverage
    local dirs_with_strap=$(find "$TARGET_BASE" -name "STRAP.md" -type f -exec dirname {} \; 2>/dev/null | sort -u | wc -l)
    echo "📂 Directory Coverage:"
    echo "   Directories with STRAP.md: $dirs_with_strap"
    echo ""

    echo -e "${CYAN}═══════════════════════════════════════════════════════════${NC}"
}

# ============================================================================
# PHASE DETECTION
# ============================================================================

detect_phase() {
    local line="$1"

    # Detect phase markers from claude_context.md
    if echo "$line" | grep -qE "Phase i\.[A-D]|Phase ii\.[A-D]"; then
        echo "$line" | sed -E 's/.*Phase (i{1,2}\.[A-D]).*/\1/' | tr '.' '_'
    else
        echo ""
    fi
}

# ============================================================================
# DIRECTORY DETECTION
# ============================================================================

extract_file_path() {
    local line="$1"

    # Extract file path from "│ File: path/to/file.ext" format
    if echo "$line" | grep -qE "│ File:"; then
        echo "$line" | sed -E 's/.*│ File: (.*)/\1/' | xargs
    else
        echo ""
    fi
}

determine_context_directory() {
    local filepath="$1"

    # Determine which directory this file belongs to
    local dir=$(dirname "$filepath")

    # Map to context directory (smart grouping)
    case "$dir" in
        CORE|CORE/*)
            echo "CORE"
            ;;
        arc/spark/src/cleqc|arc/spark/src/cleqc/*)
            echo "arc/spark/src/cleqc"
            ;;
        arc/spark/src/ROMiii|arc/spark/src/ROMiii/*)
            echo "arc/spark/src/ROMiii"
            ;;
        arc/spark|arc/spark/*)
            echo "arc/spark"
            ;;
        arc/root|arc/root/*)
            echo "arc/root"
            ;;
        arc|arc/*)
            echo "arc"
            ;;
        1R/LIBS|1R/LIBS/*)
            echo "1R/LIBS"
            ;;
        1R/3SRC|1R/3SRC/*)
            echo "1R/3SRC"
            ;;
        1R/4LIOD|1R/4LIOD/*)
            echo "1R/4LIOD"
            ;;
        1R|1R/*)
            echo "1R"
            ;;
        0CORE|0CORE/*)
            echo "0CORE"
            ;;
        PHASE_STATE|PHASE_STATE/*)
            echo "PHASE_STATE"
            ;;
        PIC/con|PIC/con/*)
            echo "PIC/con"
            ;;
        PIC/int|PIC/int/*)
            echo "PIC/int"
            ;;
        PIC/pre|PIC/pre/*)
            echo "PIC/pre"
            ;;
        PIC|PIC/*)
            echo "PIC"
            ;;
        src/lib|src/lib/*)
            echo "src/lib"
            ;;
        src|src/*)
            echo "src"
            ;;
        lib|lib/*)
            echo "lib"
            ;;
        *)
            # Default to parent directory
            echo "$dir"
            ;;
    esac
}

# ============================================================================
# CONTEXT TYPE CLASSIFICATION (ROOT/BRANCH/LEAF)
# ============================================================================

classify_context_type() {
    local dir="$1"
    local line_count="$2"

    # Classify based on directory and content size
    case "$dir" in
        CORE|1R|arc|0CORE|PHASE_STATE|PIC)
            # Strategic directories = ROOT
            echo "ROOT"
            ;;
        arc/spark|arc/root|1R/LIBS|1R/3SRC|1R/4LIOD|PIC/con|PIC/int|PIC/pre)
            # Major subsystems = BRANCH
            echo "BRANCH"
            ;;
        arc/spark/src/cleqc|arc/spark/src/ROMiii|src/lib|lib)
            # Specific subsystems = BRANCH
            echo "BRANCH"
            ;;
        *)
            # Specific implementations = LEAF
            if [ "$line_count" -gt 5000 ]; then
                # Large contexts might be BRANCH level
                echo "BRANCH"
            else
                echo "LEAF"
            fi
            ;;
    esac
}

# ============================================================================
# CONTEXT FILE GENERATOR
# ============================================================================

generate_context_header() {
    local dir="$1"
    local phase="$2"
    local context_type="$3"
    local file_count="$4"

    cat <<HEADER
# STRAP.md - ${dir}
## Classification: ${context_type} | Phase: ${phase}

**Generated**: $(date)
**Source**: claude_context.md extraction
**Files documented**: ${file_count}

### Navigation

HEADER

    # Add parent/child links based on context type
    case "$context_type" in
        ROOT)
            echo "**Level**: ROOT - Strategic overview"
            echo "**Children**: See BRANCH contexts in subdirectories"
            ;;
        BRANCH)
            echo "**Level**: BRANCH - Subsystem documentation"
            echo "**Parent**: ../STRAP.md (ROOT)"
            echo "**Children**: See LEAF contexts in subdirectories"
            ;;
        LEAF)
            echo "**Level**: LEAF - Specific implementation"
            echo "**Parent**: ../STRAP.md (BRANCH)"
            ;;
    esac

    cat <<FRAMEWORK

### Architecture Integration

**Framework reference**: [~/4liod/1R/3SRC/CLAUDE.md](../1R/3SRC/CLAUDE.md)

- **NxMOT Rule**: File extensions encode architectural layers
- **7-Strand DNA**: Computational consciousness via helicoidal architecture
- **owns.3src**: Central evolution tracking (PASS counter)
- **PIC System**: Precursor-Intermediary-Contemporary versioning

---

## Files in This Context

FRAMEWORK
}

# ============================================================================
# MAIN SPLITTING LOGIC
# ============================================================================

split_contexts() {
    log "Starting intelligent context splitting..."
    log "Source: $SOURCE_FILE"
    log "Target: $TARGET_BASE"
    log "Lines per context: ~$TARGET_LINES"

    if [ ! -f "$SOURCE_FILE" ]; then
        error "Source file not found: $SOURCE_FILE"
        return 1
    fi

    # Initialize or append to manifest
    if [ ! -f "$MANIFEST" ] || [ "$RESUME_MODE" = "false" ]; then
        cat > "$MANIFEST" <<MANIFEST_HEADER
# Context Manifest
## Generated: $(date)

This manifest tracks all generated STRAP.md files from claude_context.md split.

## Statistics

- **Source file**: $SOURCE_FILE
- **Total lines**: $(wc -l < "$SOURCE_FILE")
- **Target lines/context**: $TARGET_LINES
- **Minimum lines/context**: $MIN_LINES

---

## Generated Contexts

| Directory | Type | Phase | Files | Lines | Path |
|-----------|------|-------|-------|-------|------|
MANIFEST_HEADER
    else
        log "Appending to existing manifest"
    fi

    # State tracking
    local current_phase=""
    local current_dir=""
    local current_type=""
    local line_buffer=()
    local file_count=0
    local total_contexts=${STRAP_COUNT:-0}
    local line_num=0
    local processed_lines=0

    # Progress reporting
    local total_lines=$(wc -l < "$SOURCE_FILE")
    local last_progress_pct=0

    # Process source file line by line
    while IFS= read -r line || [ -n "$line" ]; do
        line_num=$((line_num + 1))

        # Skip lines until resume point
        if [ $line_num -lt $RESUME_FROM_LINE ]; then
            continue
        fi

        processed_lines=$((processed_lines + 1))

        # Progress reporting (every 5%)
        local progress_pct=$(( processed_lines * 100 / (total_lines - RESUME_FROM_LINE + 1) ))
        if [ $(( progress_pct / 5 )) -gt $(( last_progress_pct / 5 )) ]; then
            info "Progress: $progress_pct% (line $line_num/$total_lines, contexts: $total_contexts)"
            last_progress_pct=$progress_pct

            # Save progress every 5%
            save_progress "$line_num" "$current_dir" "$total_contexts"
        fi

        # Detect phase boundary
        local detected_phase=$(detect_phase "$line")
        if [ -n "$detected_phase" ] && [ "$detected_phase" != "$current_phase" ]; then
            # Phase changed - flush buffer if substantial
            if [ ${#line_buffer[@]} -ge $MIN_LINES ]; then
                write_context_file "$current_dir" "$current_phase" "$current_type" "${line_buffer[@]}"
                total_contexts=$((total_contexts + 1))
                line_buffer=()
                file_count=0
            fi
            current_phase="$detected_phase"
            info "Entering phase: $current_phase"
        fi

        # Detect file boundary
        local filepath=$(extract_file_path "$line")
        if [ -n "$filepath" ]; then
            local new_dir=$(determine_context_directory "$filepath")

            # Directory changed and buffer is full enough
            if [ -n "$new_dir" ] && [ "$new_dir" != "$current_dir" ] && [ ${#line_buffer[@]} -ge $TARGET_LINES ]; then
                write_context_file "$current_dir" "$current_phase" "$current_type" "${line_buffer[@]}"
                total_contexts=$((total_contexts + 1))
                save_progress "$line_num" "$current_dir" "$total_contexts"
                line_buffer=()
                file_count=0
            fi

            if [ -n "$new_dir" ]; then
                current_dir="$new_dir"
                current_type=$(classify_context_type "$current_dir" "${#line_buffer[@]}")
            fi

            file_count=$((file_count + 1))
        fi

        # Add line to buffer
        line_buffer+=("$line")

    done < "$SOURCE_FILE"

    # Flush final buffer
    if [ ${#line_buffer[@]} -ge $MIN_LINES ]; then
        write_context_file "$current_dir" "$current_phase" "$current_type" "${line_buffer[@]}"
        total_contexts=$((total_contexts + 1))
    fi

    # Finalize manifest
    {
        echo ""
        echo "---"
        echo ""
        echo "## Summary"
        echo ""
        echo "- **Total contexts created**: $total_contexts"
        echo "- **Average lines/context**: $(( $(wc -l < "$SOURCE_FILE") / (total_contexts + 1) ))"
        echo ""
    } >> "$MANIFEST"

    log "Context splitting complete!"
    log "Created $total_contexts STRAP.md files"
    log "Manifest: $MANIFEST"

    # Clear progress state on successful completion
    clear_progress
}

write_context_file() {
    local dir="${1:-unknown}"
    local phase="${2:-unknown}"
    local context_type="${3:-LEAF}"
    shift 3
    local content=("$@")

    # Skip if no directory
    if [ "$dir" = "unknown" ] || [ -z "$dir" ]; then
        warn "Skipping write - unknown directory"
        return 0
    fi

    # Create target directory
    local target_dir="${TARGET_BASE}/${dir}"
    mkdir -p "$target_dir"

    local target_file="${target_dir}/STRAP.md"

    # Check if file already exists (append mode)
    local mode="create"
    if [ -f "$target_file" ]; then
        mode="append"
        warn "STRAP.md already exists at $dir - appending"
    fi

    # Count files in this context
    local file_count=$(printf '%s\n' "${content[@]}" | grep -c "│ File:" || echo "0")

    if [ "$mode" = "create" ]; then
        # Generate header
        generate_context_header "$dir" "$phase" "$context_type" "$file_count" > "$target_file"
    else
        # Append separator
        {
            echo ""
            echo "---"
            echo ""
            echo "## Additional Content (Phase: $phase)"
            echo ""
        } >> "$target_file"
    fi

    # Write content
    printf '%s\n' "${content[@]}" >> "$target_file"

    local line_count=${#content[@]}

    # Log to manifest
    echo "| $dir | $context_type | $phase | $file_count | $line_count | $target_file |" >> "$MANIFEST"

    log "$mode: $dir/STRAP.md ($context_type, $line_count lines, $file_count files)"

    # Track with owns.3src if available
    if [ -f "${TARGET_BASE}/CORE/owns.3src" ]; then
        "${TARGET_BASE}/CORE/owns.3src" --track "$target_file" 2>/dev/null || true
    fi
}

# ============================================================================
# VALIDATION
# ============================================================================

validate_contexts() {
    log "Validating generated contexts..."

    local context_files=$(find "$TARGET_BASE" -name "STRAP.md" -type f 2>/dev/null | wc -l)

    info "Found $context_files STRAP.md files"

    local issues=0

    # Check for broken links
    find "$TARGET_BASE" -name "STRAP.md" -type f 2>/dev/null | while read -r context; do
        # Check if it references framework
        if ! grep -q "1R/3SRC/CLAUDE.md" "$context" 2>/dev/null; then
            warn "Missing framework reference: $context"
            issues=$((issues + 1))
        fi

        # Check minimum content
        local lines=$(wc -l < "$context")
        if [ "$lines" -lt 50 ]; then
            warn "Context too small ($lines lines): $context"
            issues=$((issues + 1))
        fi
    done

    if [ $issues -eq 0 ]; then
        log "✓ Validation complete - no issues found"
    else
        warn "Validation found $issues issues"
    fi
}

# ============================================================================
# MAIN
# ============================================================================

run_split() {
    log "Intelligent Context Splitter v2.0"

    split_contexts
    validate_contexts

    log "Complete! Review manifest: $MANIFEST"

    # Show verification
    echo ""
    verify_file_markers
}

# ============================================================================
# COMMAND LINE INTERFACE
# ============================================================================

show_usage() {
    cat <<HELP
Intelligent Context Splitter v2.0

Usage: $0 [OPTION] [SOURCE_FILE] [TARGET_BASE]

Splits large claude_context.md into distributed STRAP.md files.

OPTIONS:
    --help              Show this help message
    --status            Show current split status and coverage
    --verify            Verify file marker coverage
    --continue          Resume from last saved progress
    --repair            Repair missing files without previous state (smart mode)
    --reset             Clear progress state and start fresh

Arguments:
  SOURCE_FILE   Path to claude_context.md (default: ~/4liod/claude_context.md)
  TARGET_BASE   Base directory for output (default: ~/4liod)

Environment:
  TARGET_LINES  Lines per context (default: 3000)
  MIN_LINES     Minimum viable context (default: 500)

Examples:
  # Show current status
  $0 --status

  # Start fresh split
  $0

  # Resume from last position
  $0 --continue

  # Repair missing files (no state needed)
  $0 --repair

  # Verify coverage
  $0 --verify

  # Custom parameters
  TARGET_LINES=2000 $0 ~/4liod/claude_context.md ~/4liod

Output:
  - Creates STRAP.md in appropriate directories
  - Generates CONTEXT_MANIFEST.md
  - Tracks progress in .split_progress.state
  - Tracks with owns.3src if available

Features:
  ✓ Resume capability with --continue
  ✓ Repair mode with --repair (works without state)
  ✓ Progress tracking and state files
  ✓ File marker verification
  ✓ Status reporting
  ✓ Smart directory grouping
  ✓ ROOT/BRANCH/LEAF classification
  ✓ Intelligent file diff and extraction

HELP
}

# ============================================================================
# MAIN ENTRY POINT
# ============================================================================

case "${1:-}" in
    --help)
        show_usage
        ;;
    --status)
        show_split_status
        ;;
    --verify)
        verify_file_markers
        ;;
    --continue)
        if load_progress; then
            run_split
        else
            error "No progress to resume. Run --repair instead to fix missing files."
            exit 1
        fi
        ;;
    --repair)
        log "Repair mode: intelligently processing missing files..."
        repair_missing_files
        ;;
    --reset)
        clear_progress
        log "Progress reset. Run without options to start fresh."
        ;;
    *)
        # Check if custom source/target provided
        if [ $# -ge 1 ] && [ "$1" != "--"* ]; then
            SOURCE_FILE="$1"
        fi
        if [ $# -ge 2 ]; then
            TARGET_BASE="$2"
        fi

        run_split
        ;;
esac
