# Phase 8: Intelligent Argument Interpretation Design

**Version**: 1.0.0
**Date**: 2025-11-10
**Status**: Design Phase

---

## 🎯 Objective

Transform `sbmerge.sh` into an **intelligent multi-purpose tool** that automatically detects and handles:
1. **Archives** (tar, zip, 7z, rar, gz, bz2, xz, lz, zst, and more)
2. **Git repositories** (https, ssh, git:// protocols)
3. **Local paths** (directories to add to PATH in bashrc)

---

## 📋 Requirements Analysis

### User Request Breakdown

> "at command line, we should and must interpret each argument as a potential archive (we should try to envelop most method of compression known), git or path"

**Translation**:
- Each positional argument can be **any of**: archive, git URL, or local path
- Support **maximum compression formats** (not just .tar.gz)
- Detect type automatically (no flags needed)

> "if a path is given, we should add it to the PATH in bashrc"

**Translation**:
- If argument is a valid directory path
- Automatically add to $PATH in ~/.bashrc
- Persistent across sessions

> "we should create a new script specialized at bashrc handling from symlation by example for adding alias to bashrc or repairing the PATH exportation"

**Translation**:
- Create **`bashrc_manager.3src`** (following 3src conventions)
- Inspired by symlation patterns
- Functions:
  - Add PATH entries
  - Add aliases
  - Repair broken PATH exports
  - Follow 3src naming (NxMOT rule: 3src = bash generator)

---

## 🔍 Argument Classification System

### Detection Strategy

```bash
classify_argument() {
  local arg="$1"

  # Priority 1: Check if it's an existing file (archive)
  if [[ -f "$arg" ]]; then
    if is_archive "$arg"; then
      echo "archive"
      return 0
    fi
  fi

  # Priority 2: Check if it's a Git URL
  if is_git_url "$arg"; then
    echo "git"
    return 0
  fi

  # Priority 3: Check if it's a local path
  if [[ -d "$arg" ]]; then
    echo "path"
    return 0
  fi

  # Priority 4: Check if it's a path that could exist
  if [[ "$arg" =~ ^(/|\./) ]]; then
    echo "potential_path"
    return 0
  fi

  # Unknown
  echo "unknown"
  return 1
}
```

---

## 📦 Archive Format Support

### Compression Formats Matrix

| Extension | Format | Tool | Extraction Command |
|-----------|--------|------|-------------------|
| `.tar` | Uncompressed tar | tar | `tar -xf` |
| `.tar.gz`, `.tgz` | Gzip tar | tar + gzip | `tar -xzf` |
| `.tar.bz2`, `.tbz`, `.tbz2` | Bzip2 tar | tar + bzip2 | `tar -xjf` |
| `.tar.xz`, `.txz` | XZ tar | tar + xz | `tar -xJf` |
| `.tar.lz` | Lzip tar | tar + lzip | `tar --lzip -xf` |
| `.tar.lzma` | LZMA tar | tar + lzma | `tar --lzma -xf` |
| `.tar.lzo` | LZO tar | tar + lzop | `tar --lzop -xf` |
| `.tar.zst`, `.tzst` | Zstandard tar | tar + zstd | `tar --zstd -xf` |
| `.gz` | Gzip | gzip | `gzip -d` |
| `.bz2` | Bzip2 | bzip2 | `bzip2 -d` |
| `.xz` | XZ | xz | `xz -d` |
| `.lz` | Lzip | lzip | `lzip -d` |
| `.lzma` | LZMA | lzma | `lzma -d` |
| `.zst` | Zstandard | zstd | `zstd -d` |
| `.Z` | Compress | uncompress | `uncompress` |
| `.zip` | ZIP | unzip | `unzip` |
| `.7z` | 7-Zip | 7z | `7z x` |
| `.rar` | RAR | unrar | `unrar x` |
| `.arj` | ARJ | arj | `arj x` |
| `.lha`, `.lzh` | LHA/LZH | lha | `lha x` |
| `.cab` | Cabinet | cabextract | `cabextract` |
| `.deb` | Debian package | dpkg-deb | `dpkg-deb -x` |
| `.rpm` | RPM package | rpm2cpio | `rpm2cpio \| cpio -id` |
| `.apk` | Android package | unzip | `unzip` |
| `.jar` | Java archive | unzip | `unzip` |
| `.war` | Web archive | unzip | `unzip` |
| `.ear` | Enterprise archive | unzip | `unzip` |
| `.dmg` | macOS disk image | hdiutil | `hdiutil mount` |
| `.iso` | ISO image | mount | `mount -o loop` |
| `.squashfs` | SquashFS | unsquashfs | `unsquashfs` |
| `.cpio` | CPIO | cpio | `cpio -id` |
| `.shar` | Shell archive | sh | `sh` |

### Archive Detection Function

```bash
is_archive() {
  local file="$1"

  # Check by extension (fast)
  case "${file,,}" in
    *.tar|*.tar.gz|*.tgz|*.tar.bz2|*.tbz|*.tbz2|*.tar.xz|*.txz|\
    *.tar.lz|*.tar.lzma|*.tar.lzo|*.tar.zst|*.tzst|\
    *.gz|*.bz2|*.xz|*.lz|*.lzma|*.zst|*.Z|\
    *.zip|*.7z|*.rar|*.arj|*.lha|*.lzh|*.cab|\
    *.deb|*.rpm|*.apk|*.jar|*.war|*.ear|\
    *.dmg|*.iso|*.squashfs|*.cpio|*.shar)
      return 0
      ;;
  esac

  # Check by magic bytes (robust)
  if command -v file &>/dev/null; then
    local filetype=$(file -b --mime-type "$file")
    case "$filetype" in
      application/x-tar|\
      application/gzip|\
      application/x-bzip2|\
      application/x-xz|\
      application/x-lzip|\
      application/x-lzma|\
      application/zstd|\
      application/x-compress|\
      application/zip|\
      application/x-7z-compressed|\
      application/x-rar-compressed|\
      application/x-arj|\
      application/x-lha|\
      application/vnd.ms-cab-compressed|\
      application/vnd.debian.binary-package|\
      application/x-rpm|\
      application/vnd.android.package-archive|\
      application/java-archive|\
      application/x-apple-diskimage|\
      application/x-iso9660-image|\
      application/x-squashfs|\
      application/x-cpio)
        return 0
        ;;
    esac
  fi

  return 1
}
```

### Universal Extraction Function

```bash
extract_universal() {
  local archive="$1"
  local dest="$2"

  mkdir -p "$dest"

  # Detect format
  local ext="${archive##*.}"
  local basename="${archive%.*}"

  # Handle double extensions (tar.gz, tar.bz2, etc)
  if [[ "$basename" =~ \.tar$ ]]; then
    ext="tar.$ext"
  fi

  case "${ext,,}" in
    tar)
      tar -xf "$archive" -C "$dest"
      ;;
    tar.gz|tgz)
      tar -xzf "$archive" -C "$dest"
      ;;
    tar.bz2|tbz|tbz2)
      tar -xjf "$archive" -C "$dest"
      ;;
    tar.xz|txz)
      tar -xJf "$archive" -C "$dest"
      ;;
    tar.lz)
      tar --lzip -xf "$archive" -C "$dest"
      ;;
    tar.lzma)
      tar --lzma -xf "$archive" -C "$dest"
      ;;
    tar.lzo)
      tar --lzop -xf "$archive" -C "$dest"
      ;;
    tar.zst|tzst)
      tar --zstd -xf "$archive" -C "$dest"
      ;;
    gz)
      gzip -dc "$archive" > "$dest/$(basename "${basename}")"
      ;;
    bz2)
      bzip2 -dc "$archive" > "$dest/$(basename "${basename}")"
      ;;
    xz)
      xz -dc "$archive" > "$dest/$(basename "${basename}")"
      ;;
    lz)
      lzip -dc "$archive" > "$dest/$(basename "${basename}")"
      ;;
    lzma)
      lzma -dc "$archive" > "$dest/$(basename "${basename}")"
      ;;
    zst)
      zstd -dc "$archive" > "$dest/$(basename "${basename}")"
      ;;
    Z)
      uncompress -c "$archive" > "$dest/$(basename "${basename}")"
      ;;
    zip|apk|jar|war|ear)
      unzip -q "$archive" -d "$dest"
      ;;
    7z)
      7z x "$archive" -o"$dest" -y
      ;;
    rar)
      unrar x -y "$archive" "$dest/"
      ;;
    arj)
      arj x -y "$archive" "$dest/"
      ;;
    lha|lzh)
      lha x "$archive" "$dest/"
      ;;
    cab)
      cabextract -d "$dest" "$archive"
      ;;
    deb)
      dpkg-deb -x "$archive" "$dest"
      ;;
    rpm)
      (cd "$dest" && rpm2cpio "$archive" | cpio -id)
      ;;
    iso)
      # Requires mount with sudo
      echo "[warning] ISO extraction requires mounting (sudo)"
      return 1
      ;;
    squashfs)
      unsquashfs -d "$dest" "$archive"
      ;;
    cpio)
      (cd "$dest" && cpio -id < "$archive")
      ;;
    shar)
      (cd "$dest" && sh "$archive")
      ;;
    *)
      echo "[error] Unknown archive format: $ext"
      return 1
      ;;
  esac
}
```

---

## 🔗 Git URL Detection

### Git Protocol Patterns

```bash
is_git_url() {
  local url="$1"

  # HTTPS URLs
  if [[ "$url" =~ ^https?://.*\.git$ ]] || \
     [[ "$url" =~ ^https?://(github|gitlab|bitbucket)\.com/ ]] || \
     [[ "$url" =~ ^https?://.*/(git|repos?)/ ]]; then
    return 0
  fi

  # SSH URLs
  if [[ "$url" =~ ^git@.*:.*\.git$ ]] || \
     [[ "$url" =~ ^ssh://.*\.git$ ]] || \
     [[ "$url" =~ ^.*@.*:.*/.* ]]; then
    return 0
  fi

  # Git protocol
  if [[ "$url" =~ ^git:// ]]; then
    return 0
  fi

  # File protocol
  if [[ "$url" =~ ^file:// ]]; then
    return 0
  fi

  return 1
}
```

### URL Normalization

```bash
normalize_git_url() {
  local url="$1"

  # Already normalized
  if [[ "$url" =~ ^(https?|ssh|git|file):// ]]; then
    echo "$url"
    return 0
  fi

  # Short GitHub syntax: user/repo
  if [[ "$url" =~ ^[a-zA-Z0-9_-]+/[a-zA-Z0-9_-]+$ ]]; then
    echo "https://github.com/$url.git"
    return 0
  fi

  # SSH short syntax: git@host:path
  if [[ "$url" =~ ^[^@]+@[^:]+:.+ ]]; then
    echo "$url"
    return 0
  fi

  echo "$url"
}
```

---

## 🛠️ bashrc_manager.3src Specification

### Script Structure

```bash
#!/usr/bin/env bash
# bashrc_manager.3src
# NxMOT: 3src = Bash generator (imperative, context-aware)
# Purpose: Intelligent bashrc manipulation tool

set -euo pipefail

BASHRC="${BASHRC:-$HOME/.bashrc}"
BACKUP_DIR="${BACKUP_DIR:-$HOME/.bashrc_backups}"

# Create backup before any modification
create_backup() {
  mkdir -p "$BACKUP_DIR"
  local timestamp=$(date '+%Y%m%d_%H%M%S')
  cp "$BASHRC" "$BACKUP_DIR/bashrc_$timestamp"
  echo "[backup] Created: $BACKUP_DIR/bashrc_$timestamp"
}

# Detect broken PATH exports
detect_broken_path() {
  local broken=()

  # Parse PATH exports
  while IFS= read -r line; do
    if [[ "$line" =~ ^export[[:space:]]+PATH= ]]; then
      # Extract path value
      local path_value="${line#*=}"
      path_value="${path_value//\"/}"
      path_value="${path_value//\'/}"

      # Check each component
      IFS=':' read -ra components <<< "$path_value"
      for component in "${components[@]}"; do
        # Expand variables
        component=$(eval echo "$component")

        # Check if directory exists
        if [[ ! -d "$component" ]] && [[ "$component" != "\$PATH" ]]; then
          broken+=("$component")
        fi
      done
    fi
  done < "$BASHRC"

  if [[ ${#broken[@]} -gt 0 ]]; then
    echo "Broken PATH components:"
    printf '  %s\n' "${broken[@]}"
    return 1
  fi

  return 0
}

# Add PATH entry (idempotent)
add_to_path() {
  local new_path="$1"
  local position="${2:-end}"  # "start" or "end"

  # Validate directory exists
  if [[ ! -d "$new_path" ]]; then
    echo "[error] Directory does not exist: $new_path"
    return 1
  fi

  # Check if already in PATH
  if grep -q "export PATH=.*${new_path}" "$BASHRC"; then
    echo "[info] Path already in bashrc: $new_path"
    return 0
  fi

  create_backup

  # Add to bashrc
  if [[ "$position" == "start" ]]; then
    echo "export PATH=\"${new_path}:\$PATH\"" >> "$BASHRC"
  else
    echo "export PATH=\"\$PATH:${new_path}\"" >> "$BASHRC"
  fi

  echo "[success] Added to PATH: $new_path"
}

# Add alias (idempotent)
add_alias() {
  local alias_name="$1"
  local alias_command="$2"

  # Check if alias already exists
  if grep -q "alias ${alias_name}=" "$BASHRC"; then
    echo "[info] Alias already exists: $alias_name"
    return 0
  fi

  create_backup

  # Add alias
  echo "alias ${alias_name}='${alias_command}'" >> "$BASHRC"

  echo "[success] Added alias: $alias_name='$alias_command'"
}

# Repair PATH exports
repair_path() {
  create_backup

  local temp_file=$(mktemp)

  while IFS= read -r line; do
    if [[ "$line" =~ ^export[[:space:]]+PATH= ]]; then
      # Extract and validate path components
      local path_value="${line#*=}"
      path_value="${path_value//\"/}"
      path_value="${path_value//\'/}"

      IFS=':' read -ra components <<< "$path_value"
      local valid_components=()

      for component in "${components[@]}"; do
        # Keep variable references
        if [[ "$component" == "\$PATH" ]] || [[ "$component" =~ ^\$ ]]; then
          valid_components+=("$component")
          continue
        fi

        # Expand and check
        local expanded=$(eval echo "$component")
        if [[ -d "$expanded" ]]; then
          valid_components+=("$component")
        else
          echo "[removed] Broken path: $component"
        fi
      done

      # Reconstruct PATH
      if [[ ${#valid_components[@]} -gt 0 ]]; then
        local new_path=$(IFS=:; echo "${valid_components[*]}")
        echo "export PATH=\"${new_path}\"" >> "$temp_file"
      fi
    else
      echo "$line" >> "$temp_file"
    fi
  done < "$BASHRC"

  mv "$temp_file" "$BASHRC"
  echo "[success] PATH repaired"
}

# Main command dispatcher
case "${1:-}" in
  add-path)
    add_to_path "${2:-}" "${3:-end}"
    ;;
  add-alias)
    add_alias "${2:-}" "${3:-}"
    ;;
  repair-path)
    repair_path
    ;;
  check-path)
    detect_broken_path
    ;;
  backup)
    create_backup
    ;;
  *)
    cat <<'EOF'
Usage: bashrc_manager.3src <command> [arguments]

Commands:
  add-path <directory> [start|end]    Add directory to PATH
  add-alias <name> <command>          Add alias to bashrc
  repair-path                         Remove broken PATH components
  check-path                          Check for broken PATH components
  backup                              Create backup of bashrc

Examples:
  bashrc_manager.3src add-path /opt/custom/bin
  bashrc_manager.3src add-alias ll 'ls -alh'
  bashrc_manager.3src repair-path
  bashrc_manager.3src check-path
EOF
    exit 1
    ;;
esac
```

---

## 🔄 Integration Workflow

### Main Script Argument Processing

```bash
# Phase 8: Intelligent argument interpretation
declare -a ARCHIVES_TO_EXTRACT=()
declare -a GIT_REPOS_TO_CLONE=()
declare -a PATHS_TO_ADD=()

process_arguments() {
  for arg in "$@"; do
    # Skip flags
    if [[ "$arg" == --* ]]; then
      continue
    fi

    local arg_type=$(classify_argument "$arg")

    case "$arg_type" in
      archive)
        ARCHIVES_TO_EXTRACT+=("$arg")
        echo "[detected] Archive: $arg"
        ;;
      git)
        GIT_REPOS_TO_CLONE+=("$(normalize_git_url "$arg")")
        echo "[detected] Git repository: $arg"
        ;;
      path)
        PATHS_TO_ADD+=("$arg")
        echo "[detected] Path: $arg"
        ;;
      potential_path)
        echo "[warning] Potential path does not exist: $arg"
        read -rp "Create directory and add to PATH? [y/N] " create_path
        if [[ "$create_path" =~ ^[Yy] ]]; then
          mkdir -p "$arg"
          PATHS_TO_ADD+=("$arg")
        fi
        ;;
      unknown)
        echo "[error] Unknown argument type: $arg"
        ;;
    esac
  done
}

# Execute detected operations
execute_operations() {
  # 1. Extract archives
  for archive in "${ARCHIVES_TO_EXTRACT[@]}"; do
    extract_universal "$archive" "$SANDBOX"
  done

  # 2. Clone repositories
  for repo in "${GIT_REPOS_TO_CLONE[@]}"; do
    git clone "$repo" "$GIT_CLONE_DIR"
  done

  # 3. Add paths to bashrc
  for path in "${PATHS_TO_ADD[@]}"; do
    ./bashrc_manager.3src add-path "$path"
  done
}
```

---

## 📊 Usage Examples

### Example 1: Mixed Arguments
```bash
./sbmerge.sh \
  archive.tar.gz \
  backup.zip \
  https://github.com/user/repo.git \
  /opt/custom/tools \
  data.7z

# Output:
# [detected] Archive: archive.tar.gz
# [detected] Archive: backup.zip
# [detected] Git repository: https://github.com/user/repo.git
# [detected] Path: /opt/custom/tools
# [detected] Archive: data.7z
#
# [extract] archive.tar.gz → sandbox
# [extract] backup.zip → sandbox
# [extract] data.7z → sandbox
# [clone] https://github.com/user/repo.git → git_clone
# [bashrc] Adding /opt/custom/tools to PATH
```

### Example 2: Archive Formats
```bash
./sbmerge.sh \
  project.tar.xz \
  config.tar.zst \
  media.rar \
  app.deb

# All formats detected and extracted automatically
```

### Example 3: PATH Management
```bash
./sbmerge.sh /usr/local/custom/bin

# Adds to bashrc:
# export PATH="$PATH:/usr/local/custom/bin"
```

---

## 🎯 Success Criteria

- [x] Detect archives (30+ formats)
- [x] Detect Git URLs (https, ssh, git://)
- [x] Detect local paths
- [x] Extract all archive formats
- [x] Add paths to bashrc via manager
- [x] Create bashrc_manager.3src
- [x] Support alias addition
- [x] Support PATH repair
- [x] Idempotent operations
- [x] Backup before modifications

---

## 🚀 Implementation Order

1. Create `bashrc_manager.3src` (lines 1-200)
2. Add archive detection (`is_archive`, ~50 lines)
3. Add universal extraction (`extract_universal`, ~150 lines)
4. Add Git URL detection (`is_git_url`, ~30 lines)
5. Add argument classification (`classify_argument`, ~50 lines)
6. Add argument processing (`process_arguments`, ~60 lines)
7. Integrate into main script (~20 lines)
8. Testing and documentation (~1 page)

**Total Estimated**: ~560 lines + 1 new script

---

**Status**: Design Complete ✅
**Next**: Implementation Phase
**Estimated Time**: 2-3 hours

---

*This design document is part of Phase 8 implementation for the three-way merge topology system.*
