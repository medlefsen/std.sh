#!/usr/bin/env bash
# enhanced_classification.sh - Advanced argument classification with tag-based scope system
# Part of sbmerge.sh infrastructure
# Provides: classify_argument, classify_arguments_batch, display_classification_summary
# Tag system: git:, path:, archive:, tag:, toggle:, hidden:, not-hidden:, sandbox:, encrypt:

# ============================================================================
# CORE CLASSIFICATION FUNCTIONS
# ============================================================================

is_archive() {
  local file="$1"

  # Check by extension (fast)
  case "${file,,}" in
    *.tar|*.tar.gz|*.tgz|*.tar.bz2|*.tbz|*.tbz2|*.tar.xz|*.txz|\
    *.tar.lz|*.tar.lzma|*.tar.lzo|*.tar.zst|*.tzst|\
    *.gz|*.bz2|*.xz|*.lz|*.lzma|*.zst|*.Z|\
    *.zip|*.7z|*.rar|*.arj|*.lha|*.lzh|*.cab|\
    *.deb|*.rpm|*.apk|*.jar|*.war|*.ear|\
    *.iso|*.squashfs|*.cpio|*.shar)
      return 0
      ;;
  esac

  # Check by magic bytes (robust) if file command available
  if command -v file &>/dev/null && [[ -f "$file" ]]; then
    local filetype=$(file -b --mime-type "$file" 2>/dev/null)
    case "$filetype" in
      application/x-tar|application/gzip|application/x-bzip2|\
      application/x-xz|application/x-lzip|application/x-lzma|\
      application/x-lzop|application/zstd|\
      application/zip|application/x-7z-compressed|\
      application/x-rar-compressed|application/x-arj|\
      application/x-lzh|application/vnd.ms-cab-compressed|\
      application/x-debian-package|application/x-rpm|\
      application/vnd.android.package-archive|\
      application/java-archive|application/x-iso9660-image|\
      application/x-squashfs-image|application/x-cpio)
        return 0
        ;;
    esac
  fi

  return 1
}

is_git_url() {
  local arg="$1"

  # Direct URL patterns
  if [[ "$arg" =~ ^(https?|ssh|git|ftps?)://.*\.git(/|$) ]] ||
     [[ "$arg" =~ ^(https?|ssh|git|ftps?)://[^/]+/[^/]+/[^/]+(/|$) ]] ||
     [[ "$arg" =~ ^git@ ]]; then
    return 0
  fi

  # GitHub/GitLab shorthand: user/repo
  if [[ "$arg" =~ ^[a-zA-Z0-9_-]+/[a-zA-Z0-9_.-]+$ ]]; then
    return 0
  fi

  return 1
}

normalize_git_url() {
  local url="$1"

  # Already a full URL
  if [[ "$url" =~ ^(https?|ssh|git)://.* ]] || [[ "$url" =~ ^git@ ]]; then
    echo "$url"
    return 0
  fi

  # GitHub shorthand: user/repo
  if [[ "$url" =~ ^[a-zA-Z0-9_-]+/[a-zA-Z0-9_.-]+$ ]]; then
    echo "https://github.com/${url}.git"
    return 0
  fi

  # Unknown format
  echo "$url"
  return 1
}

# ============================================================================
# SINGLE ARGUMENT CLASSIFIER
# ============================================================================

classify_argument() {
  local arg="$1"

  # Priority 0: Check for explicit prefixes
  if [[ "$arg" =~ ^path: ]]; then
    local clean_path="${arg#path:}"
    if [[ -d "$clean_path" ]]; then
      echo "path"
      return 0
    else
      echo "potential_path"
      return 0
    fi
  fi

  if [[ "$arg" =~ ^git: ]]; then
    echo "[classify] Explicit prefix detected for $arg" >&2
    echo "git"
    return 0
  fi

  if [[ "$arg" =~ ^archive: ]]; then
    echo "[classify] Explicit prefix detected for $arg" >&2
    local clean_archive="${arg#archive:}"
    if [[ -f "$clean_archive" ]] && is_archive "$clean_archive"; then
      echo "archive"
      return 0
    else
      echo "potential_archive"
      return 0
    fi
  fi

  # Tag-based scope prefixes (for future scope system)
  if [[ "$arg" =~ ^(tag|toggle|hidden|not-hidden|sandbox|encrypt): ]]; then
    echo "scope_tag"
    return 0
  fi

  # Check for archive extensions even if file doesn't exist
  # This allows specifying archives that haven't been downloaded yet
  case "${arg,,}" in
    *.tar|*.tar.gz|*.tgz|*.tar.bz2|*.tbz|*.tbz2|*.tar.xz|*.txz|\
    *.tar.lz|*.tar.lzma|*.tar.lzo|*.tar.zst|*.tzst|\
    *.gz|*.bz2|*.xz|*.lz|*.lzma|*.zst|*.Z|\
    *.zip|*.7z|*.rar|*.arj|*.lha|*.lzh|*.cab|\
    *.deb|*.rpm|*.apk|*.jar|*.war|*.ear|\
    *.iso|*.squashfs|*.cpio|*.shar)
      echo "archive"
      return 0
      ;;
  esac

  # Priority 1: Check if it's an existing file (potential archive)
  if [[ -f "$arg" ]]; then
    if is_archive "$arg"; then
      echo "archive"
      return 0
    else
      echo "file"
      return 0
    fi
  fi

  # Priority 2: Check if it's a Git URL (including GitHub shorthand)
  if is_git_url "$arg"; then
    echo "git"
    return 0
  fi

  # Priority 3: Check if it's an existing directory
  if [[ -d "$arg" ]]; then
    echo "path"
    return 0
  fi

  # Priority 4: Check if it looks like a relative path without existing file
  # This handles the case where paths don't exist yet
  if [[ "$arg" =~ ^[./] ]] || [[ "$arg" =~ / ]]; then
    echo "potential_path"
    return 0
  fi

  # Unknown - could be anything
  echo "unknown"
  return 1
}

# ============================================================================
# BATCH CLASSIFIER WITH SMART DETECTION
# ============================================================================

classify_arguments_batch() {
  # Array names passed as first three arguments
  local git_array_name="$1"
  local archive_array_name="$2"
  local path_array_name="$3"
  shift 3

  # Create name references to the arrays
  local -n git_refs="$git_array_name"
  local -n archive_refs="$archive_array_name"
  local -n path_refs="$path_array_name"

  # Process each argument
  for arg in "$@"; do
    # Skip flags
    if [[ "$arg" =~ ^-- ]]; then
      continue
    fi

    local classification=$(classify_argument "$arg")
    local clean_arg="$arg"

    # Remove explicit prefixes for storage
    if [[ "$arg" =~ ^(git|path|archive): ]]; then
      clean_arg="${arg#*:}"
    fi

    case "$classification" in
      git)
        # Normalize GitHub shorthand to full URL
        local normalized_url=$(normalize_git_url "$clean_arg")
        git_refs+=("$normalized_url")
        echo "[classify] Git URL detected: $arg → $normalized_url" >&2
        ;;
      archive)
        archive_refs+=("$clean_arg")
        echo "[classify] Archive detected: $arg" >&2
        ;;
      path|potential_path)
        path_refs+=("$clean_arg")
        echo "[classify] Path detected: $arg" >&2
        ;;
      scope_tag)
        # Store tag-based arguments separately (for future implementation)
        echo "[classify] Scope tag detected: $arg (will be handled by scope system)" >&2
        ;;
      file)
        # Regular file (not archive)
        path_refs+=("$clean_arg")
        echo "[classify] File detected: $arg" >&2
        ;;
      unknown)
        echo "[warn] Unknown classification type: $arg" >&2
        # Try GitHub fallback for unknown arguments
        if [[ "$arg" =~ ^[a-zA-Z0-9_-]+/[a-zA-Z0-9_.-]+$ ]]; then
          local normalized_url=$(normalize_git_url "$arg")
          git_refs+=("$normalized_url")
          echo "[classify] Fallback: treating as GitHub repo: $arg → $normalized_url" >&2
        else
          # Store as potential path
          path_refs+=("$arg")
          echo "[classify] Fallback: treating as potential path: $arg" >&2
        fi
        ;;
    esac
  done

  echo "[classify] Classification complete:" >&2
  echo "  Git URLs: ${#git_refs[@]}" >&2
  echo "  Archives: ${#archive_refs[@]}" >&2
  echo "  Paths: ${#path_refs[@]}" >&2
}

# ============================================================================
# CLASSIFICATION SUMMARY DISPLAY
# ============================================================================

display_classification_summary() {
  local git_array_name="$1"
  local archive_array_name="$2"
  local path_array_name="$3"

  local -n git_refs="$git_array_name"
  local -n archive_refs="$archive_array_name"
  local -n path_refs="$path_array_name"

  echo
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "  Argument Classification Summary"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

  if [[ ${#git_refs[@]} -gt 0 ]]; then
    echo
    echo "📦 Git Repositories (${#git_refs[@]}):"
    for repo in "${git_refs[@]}"; do
      echo "  • $repo"
    done
  fi

  if [[ ${#archive_refs[@]} -gt 0 ]]; then
    echo
    echo "📚 Archives (${#archive_refs[@]}):"
    for archive in "${archive_refs[@]}"; do
      if [[ -f "$archive" ]]; then
        local size=$(du -h "$archive" 2>/dev/null | cut -f1)
        echo "  • $archive ($size)"
      else
        echo "  • $archive (not found)"
      fi
    done
  fi

  if [[ ${#path_refs[@]} -gt 0 ]]; then
    echo
    echo "📁 Paths (${#path_refs[@]}):"
    for path in "${path_refs[@]}"; do
      if [[ -e "$path" ]]; then
        if [[ -d "$path" ]]; then
          echo "  • $path/ (directory)"
        else
          echo "  • $path (file)"
        fi
      else
        echo "  • $path (will be created)"
      fi
    done
  fi

  if [[ ${#git_refs[@]} -eq 0 ]] && [[ ${#archive_refs[@]} -eq 0 ]] && [[ ${#path_refs[@]} -eq 0 ]]; then
    echo
    echo "⚠️  No arguments classified"
    echo "   This may indicate a parsing issue."
  fi

  echo
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo
}

# ============================================================================
# TAG-BASED SCOPE SYSTEM (ORTHOGONAL TO --compress)
# ============================================================================
# Philosophy: Ready → Set → Go
#   Ready: --initialize (prepare skeleton)
#   Set:   --scope [tag:]/path (configure WHAT to include/exclude)
#   Go:    --compress 56HR (execute with temporal window of WHEN)
#
# Tag prefixes:
#   tag:name         - Reference a named tag in scope config
#   toggle:/path     - Toggle hidden/not-hidden state for path
#   hidden:/path     - Mark path as hidden (exclude from skeleton)
#   not-hidden:/path - Mark path as not-hidden (include in skeleton)
#   sandbox:/path    - Mark path as sandbox (temporary, exclude from production)
#   archive:/path    - Explicit archive reference
#   encrypt:/path    - Mark path for encryption
#
# The c² constant (J=1/C solver) means scope configuration remains
# stable while compress varies temporally. This maintains orthogonality.
# ============================================================================

parse_scope_tag() {
  local arg="$1"

  if [[ ! "$arg" =~ ^([^:]+):(.+)$ ]]; then
    echo "error:invalid_format"
    return 1
  fi

  local tag_type="${BASH_REMATCH[1]}"
  local tag_value="${BASH_REMATCH[2]}"

  case "$tag_type" in
    tag)
      echo "tag:$tag_value"
      ;;
    toggle)
      echo "toggle:$tag_value"
      ;;
    hidden)
      echo "hidden:$tag_value"
      ;;
    not-hidden)
      echo "not_hidden:$tag_value"
      ;;
    sandbox)
      echo "sandbox:$tag_value"
      ;;
    archive)
      echo "archive:$tag_value"
      ;;
    encrypt)
      echo "encrypt:$tag_value"
      ;;
    git|path)
      # Already handled by main classifier
      echo "classified:$tag_value"
      ;;
    *)
      echo "error:unknown_tag_type:$tag_type"
      return 1
      ;;
  esac

  return 0
}

# Export functions for use by sbmerge.sh
export -f is_archive
export -f is_git_url
export -f normalize_git_url
export -f classify_argument
export -f classify_arguments_batch
export -f display_classification_summary
export -f parse_scope_tag
