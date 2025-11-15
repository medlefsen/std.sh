#!/usr/bin/env bash
#------------------------------------------------------------------------------
# stamp.sh â€” ROMiii/3SRC AÃ©roglyph (v2.1â€‘evolved)
# Canonical 5â€‘line header + PASS/CHK line6 for PNPx specs, with safe update.
#------------------------------------------------------------------------------
# Goals
#  - Generate/refresh a canonical ALIOD/ROMiii header (5 lines) + line 6:
#      PASS incremented iff lines[1..5] hash changed; CHK = hash(lines[1..5]).
#  - Integrate PNP & PNPx context (autodetect via env, DB, or deterministic hash)
#  - Be safe (atomic writes, permission preserve, idempotent, BusyBoxâ€‘aware)
#  - Offer verify/dryâ€‘run/recursive/stdin use; work when executed or sourced.
#  - Keep tasteful glyphs: â‡ (spark), ðŸœ‚ (alphaâ€‘001), and JC=1 marker.
#------------------------------------------------------------------------------
# Usage
#   stamp.sh [--verify] [--dry-run] [--force] [--recursive] [--quiet]
#            [--pnpx HEX|auto] [--pnp ID] [--author STR] [--contact URL]
#            [--spec TAG] [--busybox-sh] [--hash md5|sha1|sha256]
#            <file|dir> [...]
#   echo path1 path2 | stamp.sh            # stdin (whitespace or \n separated)
#   stamp.sh --verify <file>               # check header/PASS/CHK without edit
# Notes
#   â€¢ Sourcing this file only loads functions:  `. ./stamp.sh ; stamp <files>`
#   â€¢ Header detection looks for line5 containing "SPARK" and "JC=1".
#   â€¢ Line6 format:  "# PASS=<n> ; CHK=<H> ; SPEC=<tag>"
#------------------------------------------------------------------------------

# --- Shell strictness when executed ---
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  set -o errexit -o pipefail -o nounset
fi

# --- Globals / defaults ---
VERSION="2.1-evolved"
SPEC_TAG="PNPx-1.2"
GLYPH_SPARK="â‡"
GLYPH_ALPHA001="ðŸœ‚"
DEFAULT_AUTHOR="3SRC / ROMiii"
DEFAULT_CONTACT="https://3src.com"
PREFERRED_HASH="sha256"   # fallback chosen dynamically if unavailable
SHEBANG_BASH='#!/usr/bin/env bash'
SHEBANG_SH='#!/bin/sh'

# Colors (quiet if not a TTY)
if [[ -t 1 ]]; then
  C0='\033[0m'; Cg='\033[0;32m'; Cy='\033[0;33m'; Cr='\033[0;31m'; Cc='\033[0;36m'
else
  C0=''; Cg=''; Cy=''; Cr=''; Cc=''
fi

QUIET=0; DRY_RUN=0; VERIFY_ONLY=0; FORCE=0; RECURSIVE=0; USE_BUSYBOX_SH=0
OVR_PNP=""; OVR_PNPX=""; OVR_AUTHOR=""; OVR_CONTACT=""; OVR_SPEC=""; OVR_HASH=""

# --- Small utils (BusyBoxâ€‘friendly) ---
msg(){ ((QUIET)) && return 0; printf "%b%s%b\n" "$2" "$1" "$C0"; }
info(){ msg "$1" "$Cc"; }
ok(){ msg "$1" "$Cg"; }
warn(){ msg "$1" "$Cy"; }
err(){ msg "$1" "$Cr"; }

have(){ command -v "$1" >/dev/null 2>&1; }

# pick one of md5sum|shasum -a 256|sha256sum|sha1sum
_hash_cmd(){
  local algo="${1:-$PREFERRED_HASH}"
  case "$algo" in
    md5)   if have md5sum; then echo 'md5sum'; return; fi ;;
    sha1)  if have sha1sum; then echo 'sha1sum'; return; fi ;;
    sha256) if have sha256sum; then echo 'sha256sum'; return; fi ;;
  esac
  if have sha256sum; then echo 'sha256sum'; return; fi
  if have sha1sum; then echo 'sha1sum'; return; fi
  if have md5sum; then echo 'md5sum'; return; fi
  if have shasum; then
    case "$algo" in
      sha256) echo 'shasum -a 256'; return;;
      sha1)   echo 'shasum -a 1'; return;;
      md5)    echo 'shasum -a 0'; return;;
    esac
    echo 'shasum -a 256'; return
  fi
  echo ''
}

# Read N lines (portable)
_head_n(){
  # usage: _head_n N file
  sed -n "1,${1}p" -- "$2" 2>/dev/null || head -n "$1" -- "$2"
}
_tail_from(){
  # usage: _tail_from START file (1-indexed)
  sed -n "$1,\$p" -- "$2" 2>/dev/null || tail -n +"$1" -- "$2"
}

# Detect BusyBox-ish env
is_busybox(){ grep -qi busybox /proc/version 2>/dev/null; }

# Preserve mode/owner if possible
_preserve_attrs(){
  local src="$1" dst="$2"
  if have chmod; then chmod --reference="$src" "$dst" 2>/dev/null || true; fi
  if have chown; then chown --reference="$src" "$dst" 2>/dev/null || true; fi
}

# Atomic write helper
_atomic_write(){
  # usage: _atomic_write target tmpcontent
  local target="$1" tmp="$2"
  _preserve_attrs "$target" "$tmp"
  mv -f -- "$tmp" "$target"
}

# Basic binary guard (NUL detection)
_is_binary(){ LC_ALL=C grep -q "\x00" -- "$1" 2>/dev/null; }

# --- Context discovery (LOOPMNâ€‘like light pass) ---
init_context(){
  # PNP and PNPx come from env or are derived. DATABASE not required here.
  PNP="${OVR_PNP:-${PNP:-UNKNOWN}}"
  PNPx="${OVR_PNPX:-${PNPx:-}}"
  PROJECT_AUTHOR="${OVR_AUTHOR:-${AUTHOR:-$DEFAULT_AUTHOR}}"
  PROJECT_CONTACT="${OVR_CONTACT:-${CONTACT:-$DEFAULT_CONTACT}}"
  SPEC_TAG="${OVR_SPEC:-${SPEC:-$SPEC_TAG}}"
  HASH_ALGO="${OVR_HASH:-$PREFERRED_HASH}"

  # If no PNPx, derive deterministic short hex from PNP + module name later.
}

# Compute header lines (1..5) for a file; echo to stdout
_make_header_1_5(){
  local f="$1"; local module_name; module_name="$(basename -- "$f")"
  local shebang="$SHEBANG_BASH"
  if (( USE_BUSYBOX_SH )) || is_busybox; then shebang="$SHEBANG_SH"; fi

  local pnpx_local="$PNPx"
  if [[ -z "$pnpx_local" ]]; then
    local hcmd; hcmd=$(_hash_cmd "$HASH_ALGO")
    if [[ -n "$hcmd" ]]; then
      pnpx_local=$(printf '%s' "${PNP}${module_name}" | eval "$hcmd" | awk '{print $1}' | cut -c1-8 | tr '[:lower:]' '[:upper:]')
    else
      pnpx_local="0000AUTO" # last resort
    fi
  fi

  # L1..L5 exactly; L6 (PASS/CHK) handled separately
  printf '%s\n' \
    "$shebang" \
    "# $GLYPH_SPARK 3SRC/ROMiii AÃ©roglyph â€” ${module_name}" \
    "# Author: ${PROJECT_AUTHOR} ; Contact: ${PROJECT_CONTACT} ; PNP=${PNP}" \
    "# PNPx: ${pnpx_local} ; Module: ${module_name} ; Host=$(hostname 2>/dev/null || echo unknown)" \
    "# SPARK ${GLYPH_SPARK} ; JC=1 ; Alpha=${GLYPH_ALPHA001} ; SPEC=${SPEC_TAG}"
}

# Compute compact hash for lines[1..5]
_hash_header_1_5(){
  local f="$1"; shift
  local tmp="${1:-}"
  local hcmd; hcmd=$(_hash_cmd "$HASH_ALGO")
  if [[ -z "$hcmd" ]]; then echo "NOHASH"; return; fi
  if [[ -n "$tmp" ]]; then
    eval "$hcmd" <"$tmp" | awk '{print $1}' | cut -c1-10 | tr '[:lower:]' '[:upper:]'
  else
    # caller provided content on stdin
    eval "$hcmd" | awk '{print $1}' | cut -c1-10 | tr '[:lower:]' '[:upper:]'
  fi
}

# Parse existing header state; outputs: existing_pass existing_chk header_len
_parse_existing_header(){
  # Detect our header by presence of line5 markers within first 8 lines
  local f="$1"; local l5; l5=$(_head_n 8 "$f" | sed -n '5p')
  if ! printf '%s' "$l5" | grep -q 'SPARK'; then echo "0 0 0"; return; fi
  if ! printf '%s' "$l5" | grep -q 'JC=1'; then echo "0 0 0"; return; fi
  # Check line6 (PASS/CHK)
  local l6; l6=$(_head_n 8 "$f" | sed -n '6p')
  local pass=1 chk=0
  if printf '%s' "$l6" | grep -q '^# *PASS='; then
    pass=$(printf '%s' "$l6" | sed -n 's/^# *PASS=\([0-9]\+\).*/\1/p')
    chk=$(printf '%s' "$l6" | sed -n 's/^# .*CHK=\([A-F0-9]\+\).*/\1/p')
  fi
  # If line6 present, header_len=6 else header_len=5
  local hdrlen=5
  if [[ -n "$pass" && -n "$chk" && "$chk" != "0" ]]; then hdrlen=6; fi
  echo "${pass:-1} ${chk:-0} $hdrlen"
}

# Render line6 with PASS/CHK
_make_line6(){
  local pass="$1" chk="$2"; printf '# PASS=%s ; CHK=%s ; SPEC=%s\n' "$pass" "$chk" "$SPEC_TAG"
}

# Core stamping for a single file
_stamp_one(){
  local f="$1"; [[ -f "$f" ]] || { warn "skip (not a file): $f"; return 0; }
  if _is_binary "$f"; then warn "skip (binary): $f"; return 0; fi

  # Compute new header 1..5 (to temp)
  local tmpH; tmpH=$(mktemp) || { err "mktemp failed"; return 1; }
  _make_header_1_5 "$f" >"$tmpH"
  local new_chk; new_chk=$(_hash_header_1_5 "$f" "$tmpH")

  # Check existing header and PASS/CHK
  local old_pass old_chk hdrlen
  read -r old_pass old_chk hdrlen < <(_parse_existing_header "$f")

  local bodyStart=1
  if (( hdrlen > 0 )); then bodyStart=$((hdrlen+1)); fi

  local pass="$old_pass"
  if (( hdrlen == 0 )); then pass=1; else
    # Recompute old header CHK to see if pass should bump
    # Extract existing lines[1..5] to temp and hash
    local tmpOld; tmpOld=$(mktemp) || true
    if [[ -n "$tmpOld" ]]; then _head_n 5 "$f" >"$tmpOld"; fi
    local recomputed_old_chk=""
    if [[ -s "$tmpOld" ]]; then recomputed_old_chk=$(_hash_header_1_5 "$f" "$tmpOld") ; fi
    rm -f -- "$tmpOld" 2>/dev/null || true
    # If lines1..5 content changed vs file we are about to write, bump PASS
    if [[ "$old_chk" != "$new_chk" ]]; then pass=$((pass+1)); fi
    # Also bump if stored old_chk disagreed with recomputed_old_chk (drift)
    if [[ -n "$old_chk" && -n "$recomputed_old_chk" && "$old_chk" != "$recomputed_old_chk" ]]; then
      pass=$((pass+1))
    fi
  fi

  local tmpOut; tmpOut=$(mktemp) || { err "mktemp failed"; rm -f "$tmpH"; return 1; }

  # Compose output: new header1..5 + line6 + body
  {
    cat -- "$tmpH"
    _make_line6 "$pass" "$new_chk"
    _tail_from "$bodyStart" "$f"
  } >"$tmpOut"

  if (( VERIFY_ONLY )); then
    ok "verify: $f â†’ PASS=$pass CHK=$new_chk (no changes)"
    rm -f -- "$tmpH" "$tmpOut"
    return 0
  fi
  if (( DRY_RUN )); then
    info "dry: $f â†’ would write header PASS=$pass CHK=$new_chk"
    rm -f -- "$tmpH" "$tmpOut"
    return 0
  fi

  _atomic_write "$f" "$tmpOut"
  rm -f -- "$tmpH"
  ok "stamped: $f (PASS=$pass CHK=$new_chk)"
}

# Recursively handle directories (topâ€‘level files only unless --recursive)
_process_target(){
  local t="$1"
  if [[ -d "$t" ]]; then
    local find_cmd=(find "$t" -type f)
    if (( ! RECURSIVE )); then find_cmd=(find "$t" -maxdepth 1 -type f); fi
    while IFS= read -r f; do _stamp_one "$f"; done < <("${find_cmd[@]}")
  else
    _stamp_one "$t"
  fi
}

# Public entrypoint for use when sourced: stamp <targets>
stamp(){
  init_context
  if [[ $# -eq 0 ]]; then warn "no targets"; return 1; fi
  local x
  for x in "$@"; do _process_target "$x"; done
}

# --- CLI ---
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  # Parse args
  ARGS=()
  while (( $# )); do
    case "$1" in
      --verify) VERIFY_ONLY=1 ;;
      --dry-run|--dry) DRY_RUN=1 ;;
      --force) FORCE=1 ;;
      -r|--recursive) RECURSIVE=1 ;;
      -q|--quiet) QUIET=1 ;;
      --busybox-sh) USE_BUSYBOX_SH=1 ;;
      --pnp) shift; OVR_PNP="${1:-}" ;;
      --pnpx) shift; OVR_PNPX="${1:-}" ;;
      --author) shift; OVR_AUTHOR="${1:-}" ;;
      --contact) shift; OVR_CONTACT="${1:-}" ;;
      --spec) shift; OVR_SPEC="${1:-}" ;;
      --hash) shift; OVR_HASH="${1:-}" ;;
      -h|--help)
        cat <<EOF
stamp.sh v$VERSION â€” ROMiii/PNPx AÃ©roglyph
Usage: stamp.sh [options] <file|dir> ... | (read paths from stdin)
Options:
  --verify            Check PASS/CHK only (no write)
  --dry-run           Show what would change
  --force             Reserved for future use
  -r, --recursive     Recurse into directories
  -q, --quiet         Minimal output
  --busybox-sh        Force /bin/sh shebang
  --pnp ID            Set PNP value
  --pnpx HEX|auto     Set PNPx (hex or 'auto' to derive)
  --author STR        Override author (default: $DEFAULT_AUTHOR)
  --contact URL       Override contact (default: $DEFAULT_CONTACT)
  --spec TAG          Set SPEC tag for line5/6 (default: $SPEC_TAG)
  --hash ALGO         md5|sha1|sha256 (default: $PREFERRED_HASH)
EOF
        exit 0;;
      --) shift; break;;
      -*) err "unknown option: $1"; exit 2 ;;
      *) ARGS+=("$1") ;;
    esac
    shift || true
  done
  # Consume remaining (after --)
  while (( $# )); do ARGS+=("$1"); shift; done

  init_context

  # Targets: args or stdin
  if (( ${#ARGS[@]} == 0 )); then
    if [[ -t 0 ]]; then err "No targets. See --help."; exit 1; fi
    mapfile -t ARGS < <(tr '\n' ' ' | tr -s ' ' '\n')
  fi

  for t in "${ARGS[@]}"; do _process_target "$t"; done
fi
