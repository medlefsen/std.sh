#!/bin/bash
# Robust SRC_CONTEXT → SRC_CONTEXT Find and Replace Script
# Version: 2.0.0
# Date: 2025-11-02
# Purpose: Fix invalid bash variable names across entire codebase
# Reason: POSIX forbids variable names starting with digits

set -euo pipefail

# ============================================================================
# Configuration
# ============================================================================

SCRIPT_VERSION="2.0.0"
SCRIPT_NAME="$(basename "$0")"
BACKUP_SUFFIX=".3src_context_backup_$(date +%Y%m%d_%H%M%S)"
LOG_FILE="${LOG_FILE:-/tmp/fix_3src_context_$(date +%Y%m%d_%H%M%S).log}"
ROLLBACK_REGISTRY="${ROLLBACK_REGISTRY:-/tmp/fix_3src_context_rollback.registry}"

# Pattern definitions
OLD_VAR="SRC_CONTEXT"
NEW_VAR="SRC_CONTEXT"

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
BOLD='\033[1m'
NC='\033[0m' # No Color

# Counters
TOTAL_FILES=0
PROCESSED_FILES=0
MODIFIED_FILES=0
SKIPPED_FILES=0
ERROR_FILES=0

# ============================================================================
# Functions
# ============================================================================

log() {
    local level="$1"
    shift
    local message="$*"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] [$level] $message" | tee -a "$LOG_FILE"
}

log_debug() {
    if [[ "${DEBUG:-0}" == "1" ]]; then
        log "DEBUG" "$@"
    fi
    return 0
}
log_info() { log "INFO" "$@"; }
log_warn() { log "WARN" "$@"; }
log_error() { log "ERROR" "$@"; }

print_header() {
    echo -e "${BLUE}╔════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║${WHITE}  Robust SRC_CONTEXT → SRC_CONTEXT Fix Script v${SCRIPT_VERSION}${BLUE}       ║${NC}"
    echo -e "${BLUE}╚════════════════════════════════════════════════════════════════╝${NC}"
    echo ""
}

print_usage() {
    cat << EOF
${BOLD}Usage:${NC} $SCRIPT_NAME [OPTIONS] [TARGET_DIRECTORY]

${BOLD}Description:${NC}
  Finds and replaces invalid variable name 'SRC_CONTEXT' with 'SRC_CONTEXT'
  across the codebase. Creates backups and supports rollback.

${BOLD}Options:${NC}
  -h, --help              Show this help message
  -v, --version           Show script version
  -n, --dry-run           Show what would be changed without modifying files
  -m, --mode MODE         Operation mode (default: active)
                          Modes:
                            active  - Active code files only (*.3src, *.4liod, *.sh)
                            docs    - Documentation files only (*.md, *.txt)
                            all     - All files including backups and archives
  -b, --backup-dir DIR    Custom backup directory (default: inline with suffix)
  -l, --log-file FILE     Custom log file location (default: /tmp/fix_*.log)
  -f, --force             Skip confirmation prompts
  -r, --rollback          Rollback previous changes using registry
  -V, --verify            Verify changes after applying
  --no-color              Disable colored output
  --debug                 Enable debug logging

${BOLD}Examples:${NC}
  # Dry run on current directory (active files only)
  $SCRIPT_NAME --dry-run .

  # Fix active files with confirmation
  $SCRIPT_NAME --mode active /var/www/3src/src/vendor/4liod

  # Fix including documentation
  $SCRIPT_NAME --mode docs --force /path/to/project

  # Fix everything (including backups)
  $SCRIPT_NAME --mode all /path/to/project

  # Rollback previous changes
  $SCRIPT_NAME --rollback

  # Verify without modifying
  $SCRIPT_NAME --verify /path/to/project

${BOLD}Exit Codes:${NC}
  0 - Success
  1 - General error
  2 - Invalid arguments
  3 - No files found
  4 - Permission denied
  5 - Rollback failed

${BOLD}Files:${NC}
  Log file:       $LOG_FILE
  Rollback registry: $ROLLBACK_REGISTRY

EOF
}

parse_args() {
    TARGET_DIR="."
    MODE="active"
    DRY_RUN=0
    FORCE=0
    ROLLBACK=0
    VERIFY=0
    NO_COLOR=0
    DEBUG=0
    BACKUP_DIR=""

    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                print_usage
                exit 0
                ;;
            -v|--version)
                echo "$SCRIPT_NAME version $SCRIPT_VERSION"
                exit 0
                ;;
            -n|--dry-run)
                DRY_RUN=1
                shift
                ;;
            -m|--mode)
                MODE="$2"
                if [[ ! "$MODE" =~ ^(active|docs|all)$ ]]; then
                    echo -e "${RED}Error: Invalid mode '$MODE'. Must be: active, docs, or all${NC}" >&2
                    exit 2
                fi
                shift 2
                ;;
            -b|--backup-dir)
                BACKUP_DIR="$2"
                shift 2
                ;;
            -l|--log-file)
                LOG_FILE="$2"
                shift 2
                ;;
            -f|--force)
                FORCE=1
                shift
                ;;
            -r|--rollback)
                ROLLBACK=1
                shift
                ;;
            -V|--verify)
                VERIFY=1
                shift
                ;;
            --no-color)
                NO_COLOR=1
                shift
                ;;
            --debug)
                DEBUG=1
                shift
                ;;
            -*)
                echo -e "${RED}Error: Unknown option '$1'${NC}" >&2
                print_usage
                exit 2
                ;;
            *)
                TARGET_DIR="$1"
                shift
                ;;
        esac
    done

    # Disable colors if requested
    if [[ $NO_COLOR -eq 1 ]]; then
        RED='' GREEN='' YELLOW='' BLUE='' MAGENTA='' CYAN='' WHITE='' BOLD='' NC=''
    fi

    # Validate target directory
    if [[ ! -d "$TARGET_DIR" ]]; then
        echo -e "${RED}Error: Directory '$TARGET_DIR' not found${NC}" >&2
        exit 2
    fi

    TARGET_DIR=$(realpath "$TARGET_DIR")
}

build_find_command() {
    local mode="$1"
    local target_dir="$2"
    local find_cmd="find \"$target_dir\" -type f"

    case "$mode" in
        active)
            # Active code files only
            find_cmd+=" \( -name '*.3src' -o -name '*.4liod' -o -name '*.sh' -o -name 'do.3src' \)"
            find_cmd+=" ! -path '*/ARCHIVE/*'"
            find_cmd+=" ! -path '*/.encoding_backups_*/*'"
            find_cmd+=" ! -path '*/backup_*/*'"
            find_cmd+=" ! -path '*/workspace_*/*'"
            find_cmd+=" ! -path '*/.git/*'"
            find_cmd+=" ! -name '*.backup*'"
            find_cmd+=" ! -name '*.bak.*'"
            find_cmd+=" ! -name '*~'"
            find_cmd+=" ! -name '*3src_context_backup_*'"
            ;;
        docs)
            # Documentation files only
            find_cmd+=" \( -name '*.md' -o -name '*.txt' -o -name 'README*' -o -name 'CLAUDE*' \)"
            find_cmd+=" ! -path '*/.git/*'"
            ;;
        all)
            # All files (no exclusions)
            find_cmd+=" ! -path '*/.git/*'"
            ;;
    esac

    echo "$find_cmd"
}

find_files_with_pattern() {
    local mode="$1"
    local target_dir="$2"
    local find_cmd=$(build_find_command "$mode" "$target_dir")

    log_debug "Find command: $find_cmd"

    local files=()
    while IFS= read -r -d '' file; do
        if grep -q "$OLD_VAR" "$file" 2>/dev/null; then
            files+=("$file")
        fi
    done < <(eval "$find_cmd -print0" 2>/dev/null)

    if [[ ${#files[@]} -gt 0 ]]; then
        printf '%s\n' "${files[@]}"
    fi
}

count_occurrences() {
    local file="$1"
    grep -c "$OLD_VAR" "$file" 2>/dev/null || echo 0
}

show_file_preview() {
    local file="$1"
    local max_lines=5

    echo -e "${CYAN}Preview of changes in: ${WHITE}$file${NC}"
    echo -e "${YELLOW}Lines containing '${OLD_VAR}':${NC}"

    grep -n "$OLD_VAR" "$file" 2>/dev/null | head -n "$max_lines" | while IFS=: read -r line_num content; do
        echo -e "  ${MAGENTA}Line $line_num:${NC} $content"
    done

    local total_matches=$(count_occurrences "$file")
    if [[ $total_matches -gt $max_lines ]]; then
        echo -e "  ${YELLOW}... and $((total_matches - max_lines)) more occurrence(s)${NC}"
    fi
    echo ""
}

create_backup() {
    local file="$1"
    local backup_file="${file}${BACKUP_SUFFIX}"

    if [[ -n "$BACKUP_DIR" ]]; then
        # Custom backup directory
        mkdir -p "$BACKUP_DIR"
        local rel_path="${file#$TARGET_DIR/}"
        backup_file="$BACKUP_DIR/$rel_path${BACKUP_SUFFIX}"
        mkdir -p "$(dirname "$backup_file")"
    fi

    cp -p "$file" "$backup_file" 2>/dev/null || {
        log_error "Failed to create backup: $file"
        return 1
    }

    # Register in rollback registry
    echo "$file|$backup_file" >> "$ROLLBACK_REGISTRY"
    log_debug "Created backup: $backup_file"
    echo "$backup_file"
}

apply_replacements() {
    local file="$1"
    local temp_file="${file}.tmp.$$"

    sed \
        -e "s/\\<${OLD_VAR}\\>/${NEW_VAR}/g" \
        "$file" > "$temp_file" 2>/dev/null || {
            log_error "sed failed on: $file"
            rm -f "$temp_file"
            return 1
        }

    # Verify the change actually happened
    if ! diff -q "$file" "$temp_file" >/dev/null 2>&1; then
        mv "$temp_file" "$file" || {
            log_error "Failed to write: $file"
            rm -f "$temp_file"
            return 1
        }
        return 0
    else
        log_warn "No changes made to: $file (patterns might not match)"
        rm -f "$temp_file"
        return 2
    fi
}

verify_replacement() {
    local file="$1"

    if grep -q "$OLD_VAR" "$file" 2>/dev/null; then
        log_warn "Verification failed - old pattern still exists in: $file"
        return 1
    fi

    if ! grep -q "$NEW_VAR" "$file" 2>/dev/null; then
        log_warn "Verification warning - new pattern not found in: $file"
        return 2
    fi

    return 0
}

process_file() {
    local file="$1"
    local dry_run="$2"

    ((TOTAL_FILES+=1))

    local count=$(count_occurrences "$file")
    if [[ $count -eq 0 ]]; then
        ((SKIPPED_FILES+=1))
        return 0
    fi

    if [[ $dry_run -eq 1 ]]; then
        echo -e "  ${BLUE}→${NC} $file ${YELLOW}($count occurrence(s))${NC}"
        return 0
    fi

    # Create backup
    local backup_file=$(create_backup "$file")
    if [[ $? -ne 0 ]]; then
        ((ERROR_FILES+=1))
        echo -e "  ${RED}✗${NC} $file ${RED}(backup failed)${NC}"
        return 1
    fi

    # Apply replacements
    local result=0
    if ! apply_replacements "$file"; then
        result=$?
    fi

    if [[ $result -eq 0 ]]; then
        # Success
        if [[ $VERIFY -eq 1 ]]; then
            verify_replacement "$file"
            local verify_result=$?
            if [[ $verify_result -eq 0 ]]; then
                echo -e "  ${GREEN}✓${NC} $file ${GREEN}(verified)${NC}"
            elif [[ $verify_result -eq 1 ]]; then
                echo -e "  ${YELLOW}⚠${NC} $file ${YELLOW}(partial - old pattern remains)${NC}"
            else
                echo -e "  ${YELLOW}⚠${NC} $file ${YELLOW}(modified but verification uncertain)${NC}"
            fi
        else
            echo -e "  ${GREEN}✓${NC} $file ${GREEN}(modified)${NC}"
        fi
        ((MODIFIED_FILES+=1))
    elif [[ $result -eq 2 ]]; then
        # No changes (unexpected)
        echo -e "  ${YELLOW}⚠${NC} $file ${YELLOW}(no changes made)${NC}"
        rm -f "$backup_file"
        ((SKIPPED_FILES+=1))
    else
        # Error
        echo -e "  ${RED}✗${NC} $file ${RED}(failed)${NC}"
        # Restore from backup
        if [[ -f "$backup_file" ]]; then
            mv "$backup_file" "$file"
            log_warn "Restored from backup: $file"
        fi
        ((ERROR_FILES+=1))
    fi

    ((PROCESSED_FILES+=1))
}

perform_rollback() {
    if [[ ! -f "$ROLLBACK_REGISTRY" ]]; then
        echo -e "${RED}Error: Rollback registry not found: $ROLLBACK_REGISTRY${NC}" >&2
        exit 5
    fi

    echo -e "${YELLOW}Rolling back changes...${NC}"
    echo ""

    local rollback_count=0
    local rollback_errors=0

    while IFS='|' read -r original_file backup_file; do
        if [[ -f "$backup_file" ]]; then
            if mv "$backup_file" "$original_file" 2>/dev/null; then
                echo -e "  ${GREEN}✓${NC} Restored: $original_file"
                ((rollback_count+=1))
            else
                echo -e "  ${RED}✗${NC} Failed to restore: $original_file"
                ((rollback_errors+=1))
            fi
        else
            echo -e "  ${YELLOW}⚠${NC} Backup not found: $backup_file"
            ((rollback_errors+=1))
        fi
    done < "$ROLLBACK_REGISTRY"

    echo ""
    echo -e "${BLUE}Rollback Summary:${NC}"
    echo -e "  ${GREEN}Restored:${NC} $rollback_count file(s)"
    echo -e "  ${RED}Errors:${NC} $rollback_errors file(s)"

    if [[ $rollback_errors -eq 0 ]]; then
        rm -f "$ROLLBACK_REGISTRY"
        echo -e "${GREEN}Rollback completed successfully${NC}"
        exit 0
    else
        echo -e "${RED}Rollback completed with errors${NC}"
        exit 5
    fi
}

main() {
    print_header
    parse_args "$@"

    # Initialize log
    : > "$LOG_FILE"
    log_info "Script started: $SCRIPT_NAME v$SCRIPT_VERSION"
    log_info "Target directory: $TARGET_DIR"
    log_info "Mode: $MODE"
    log_info "Dry run: $DRY_RUN"

    # Handle rollback
    if [[ $ROLLBACK -eq 1 ]]; then
        perform_rollback
        exit 0
    fi

    echo -e "${YELLOW}Target directory:${NC} $TARGET_DIR"
    echo -e "${YELLOW}Mode:${NC} $MODE"
    echo -e "${YELLOW}Log file:${NC} $LOG_FILE"
    if [[ $DRY_RUN -eq 1 ]]; then
        echo -e "${YELLOW}Mode:${NC} ${BOLD}DRY RUN${NC} (no changes will be made)"
    fi
    echo ""

    echo -e "${BLUE}Scanning for files with '$OLD_VAR'...${NC}"
    echo ""

    # Find files
    local files=()
    mapfile -t files < <(find_files_with_pattern "$MODE" "$TARGET_DIR")

    if [[ ${#files[@]} -eq 0 ]]; then
        echo -e "${GREEN}✓ No files need fixing (all clean!)${NC}"
        exit 0
    fi

    echo -e "${YELLOW}Found ${#files[@]} file(s) to fix:${NC}"
    echo ""

    # Show files
    for file in "${files[@]}"; do
        local count=$(count_occurrences "$file")
        echo -e "  ${BLUE}→${NC} $file ${YELLOW}($count occurrence(s))${NC}"
    done

    echo ""

    # Confirmation
    if [[ $DRY_RUN -eq 1 ]]; then
        echo -e "${YELLOW}DRY RUN MODE - No changes will be made${NC}"
        echo -e "${YELLOW}Run without --dry-run to apply changes${NC}"
        exit 0
    fi

    if [[ $FORCE -eq 0 ]]; then
        echo -e "${YELLOW}Preview changes for first file?${NC} [y/N] "
        read -r -n 1 response
        echo ""
        if [[ "$response" =~ ^[Yy]$ ]]; then
            show_file_preview "${files[0]}"
        fi

        echo -e "${YELLOW}Apply fixes to these files?${NC} [y/N] "
        read -r -n 1 response
        echo ""
        if [[ ! "$response" =~ ^[Yy]$ ]]; then
            echo -e "${RED}Aborted by user${NC}"
            exit 0
        fi
    fi

    # Initialize rollback registry
    : > "$ROLLBACK_REGISTRY"

    echo ""
    echo -e "${BLUE}Applying fixes...${NC}"
    echo ""

    # Process files
    for file in "${files[@]}"; do
        process_file "$file" "$DRY_RUN"
    done

    # Summary
    echo ""
    echo -e "${BLUE}╔════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║${WHITE}  Summary                                                       ${BLUE}║${NC}"
    echo -e "${BLUE}╚════════════════════════════════════════════════════════════════╝${NC}"
    echo -e "${WHITE}  Total files scanned:${NC} $TOTAL_FILES"
    echo -e "${GREEN}  ✓ Modified:${NC} $MODIFIED_FILES file(s)"
    echo -e "${YELLOW}  ⚠ Skipped:${NC} $SKIPPED_FILES file(s)"
    if [[ $ERROR_FILES -gt 0 ]]; then
        echo -e "${RED}  ✗ Errors:${NC} $ERROR_FILES file(s)"
    fi
    echo ""

    # Final verification
    if [[ $VERIFY -eq 1 ]] || [[ $ERROR_FILES -eq 0 && $MODIFIED_FILES -gt 0 ]]; then
        echo -e "${BLUE}Running final verification...${NC}"
        local remaining=$(find_files_with_pattern "$MODE" "$TARGET_DIR" | wc -l)
        if [[ $remaining -eq 0 ]]; then
            echo -e "${GREEN}✓ All instances successfully replaced!${NC}"
        else
            echo -e "${YELLOW}⚠ Warning: $remaining file(s) still contain '$OLD_VAR'${NC}"
            echo -e "${YELLOW}  (May be in comments, strings, or require manual review)${NC}"
        fi
        echo ""
    fi

    # Rollback instructions
    if [[ $MODIFIED_FILES -gt 0 ]]; then
        echo -e "${CYAN}Backup information:${NC}"
        echo -e "  Backups saved with suffix: ${BACKUP_SUFFIX}"
        echo -e "  Rollback registry: $ROLLBACK_REGISTRY"
        echo -e "  To rollback: $SCRIPT_NAME --rollback"
        echo ""
    fi

    echo -e "${BLUE}Log file:${NC} $LOG_FILE"
    echo ""

    if [[ $ERROR_FILES -gt 0 ]]; then
        echo -e "${RED}Completed with errors${NC}"
        exit 1
    else
        echo -e "${GREEN}✓ Completed successfully${NC}"
        exit 0
    fi
}

# ============================================================================
# Entry Point
# ============================================================================

main "$@"
