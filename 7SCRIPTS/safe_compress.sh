#!/usr/bin/env bash
# safe_compress.sh — Archive sélective avec manifeste et filtrage temporel
# Usage: safe_compress.sh [-C BASE] [-o ARCHIVE] [--manifest PATH] [--scope NHR|NDAY|NMTH|NYR] [--dry-run] [paths...]
#  -C BASE        : répertoire racine pour la collecte des fichiers (défaut: .)
#  -o, --output   : nom de l’archive résultante (défaut: safe_compress_YYYmmdd-HHMMSS.tar.gz dans BASE)
#  --manifest     : chemin (relatif à BASE ou absolu sous BASE) du manifeste (défaut: SAFE_MANIFEST.tsv)
#  --scope        : limiter aux fichiers modifiés récemment (ex: 3HR, 2DAY, 1MTH, 1YR)
#  --dry-run      : simulation (ne crée pas l’archive, n’écrit pas le manifeste)
#  paths...       : chemins spécifiques à inclure (relatifs à BASE ou absolus)

set -o pipefail
IFS=$'\n\t'

BASE_DIR="."
OUTPUT_NAME=""
MANIFEST_NAME="SAFE_MANIFEST.tsv"
MANIFEST_CUSTOM=""
SCOPE_SPEC=""
DRY_RUN=0

declare -A STATE_SIZE
declare -A STATE_HASH
declare -A STATE_MTIME

declare -A UPDATED_SIZE
declare -A UPDATED_HASH
declare -A UPDATED_MTIME

declare -A SEEN_REL

declare -a CANDIDATE_REL

die(){ echo "Erreur: $*" >&2; exit 1; }
info(){ echo "[info] $*"; }

sanitize_rel_path(){
  local path="$1"
  while [[ "$path" == ./* ]]; do
    path="${path#./}"
  done
  if [ -z "$path" ]; then
    return 1
  fi
  case "$path" in
    /*|../*|*/../*|..|*/..) return 1;;
  esac
  if printf '%s' "$path" | LC_ALL=C grep -q '[[:cntrl:]]'; then
    return 1
  fi
  printf '%s\n' "$path"
}

get_size(){
  local target="$1" size
  if size=$(stat -c %s "$target" 2>/dev/null); then
    printf '%s\n' "$size"
  elif size=$(stat -f %z "$target" 2>/dev/null); then
    printf '%s\n' "$size"
  else
    size=$(wc -c < "$target" 2>/dev/null || echo 0)
    size=${size//[[:space:]]/}
    printf '%s\n' "$size"
  fi
}

get_mtime(){
  local target="$1" mt
  mt=$(stat -c %Y "$target" 2>/dev/null || stat -f %m "$target" 2>/dev/null || echo 0)
  printf '%s\n' "$mt"
}

get_hash(){
  local target="$1" hash=""
  if command -v sha256sum >/dev/null 2>&1; then
    hash=$(sha256sum "$target" | awk '{print $1}')
  fi
  printf '%s\n' "$hash"
}

parse_scope(){
  local spec="$1"
  [[ -z "$spec" ]] && { echo 0; return; }
  if [[ "$spec" =~ ^([0-9]+)(HR|DAY|MTH|YR)$ ]]; then
    local amount="${BASH_REMATCH[1]}"
    local unit="${BASH_REMATCH[2]}"
    local seconds
    case "$unit" in
      HR) seconds=$((amount * 3600));;
      DAY) seconds=$((amount * 86400));;
      MTH) seconds=$((amount * 2592000));;   # approx 30 jours
      YR) seconds=$((amount * 31536000));;   # 365 jours
      *) die "Unité d'intervalle inconnue: $unit";;
    esac
    echo "$seconds"
  else
    die "Format de scope invalide: $spec (ex: 3HR, 2DAY, 1MTH, 1YR)"
  fi
}

load_manifest(){
  local manifest_file="$1"
  [ ! -f "$manifest_file" ] && return 0
  while IFS=$'\t' read -r entry_path entry_size entry_hash entry_mtime; do
    [[ -z "$entry_path" ]] && continue
    [[ "$entry_path" = \#* ]] && continue
    STATE_SIZE["$entry_path"]="$entry_size"
    STATE_HASH["$entry_path"]="$entry_hash"
    STATE_MTIME["$entry_path"]="$entry_mtime"
  done < "$manifest_file"
  for path in "${!STATE_SIZE[@]}"; do
    UPDATED_SIZE["$path"]="${STATE_SIZE[$path]}"
    UPDATED_HASH["$path"]="${STATE_HASH[$path]}"
    UPDATED_MTIME["$path"]="${STATE_MTIME[$path]}"
  done
}

write_manifest(){
  local outfile="$1"
  local tmp
  tmp=$(mktemp -p "${outfile%/*}" manifest.XXXXXX)
  printf '# path\tsize\tsha256\tmtime\n' > "$tmp"
  printf '%s\n' "${!UPDATED_SIZE[@]}" | LC_ALL=C sort | while IFS= read -r key; do
    printf '%s\t%s\t%s\t%s\n' \
      "$key" \
      "${UPDATED_SIZE[$key]:-0}" \
      "${UPDATED_HASH[$key]:-}" \
      "${UPDATED_MTIME[$key]:-0}" >> "$tmp"
  done
  mv "$tmp" "$outfile"
}

is_blocked_build_nav(){
  local rel="$1"
  [[ "$rel" == build_nav ]] && return 0
  [[ "$rel" == build_nav/* ]] && return 0
  [[ "$rel" == */build_nav/* ]] && return 0
  return 1
}

add_candidate_rel(){
  local rel="$1"
  rel=$(sanitize_rel_path "$rel") || return
  if [ "$rel" = "$MANIFEST_RELATIVE" ]; then
    return
  fi
  if is_blocked_build_nav "$rel"; then
    return
  fi
  if [ ! -f "$rel" ]; then
    return
  fi
  if [ -h "$rel" ]; then
    return
  fi
  if [ -n "${SEEN_REL[$rel]+x}" ]; then
    return
  fi
  SEEN_REL["$rel"]=1
  CANDIDATE_REL+=("$rel")
}

collect_first_run(){
  while IFS= read -r -d '' file; do
    rel="${file#./}"
    [ -z "$rel" ] && continue
    add_candidate_rel "$rel"
  done < <(find . -maxdepth 1 -type f ! -xtype l -print0)
  for primary in CORE DOCS; do
    if [ -d "$primary" ]; then
      while IFS= read -r -d '' file; do
        add_candidate_rel "$file"
      done < <(find "$primary" -type f ! -xtype l -print0)
    fi
  done
}

collect_incremental(){
  while IFS= read -r -d '' file; do
    add_candidate_rel "${file#./}"
  done < <(find . -type f ! -xtype l \
    ! -path './build_nav/*' \
    ! -path '*/build_nav/*' \
    -print0)
}

collect_from_args(){
  local path abs rel
  for path in "$@"; do
    if [[ "$path" == /* ]]; then
      abs="$path"
    else
      abs="$BASE_ABS/$path"
    fi
    case "$abs" in
      "$BASE_ABS"|"$BASE_ABS"/*)
        ;;
      *)
        continue
        ;;
    esac
    if [ -d "$abs" ]; then
      while IFS= read -r -d '' file; do
        rel="${file#"$BASE_ABS"/}"
        add_candidate_rel "$rel"
      done < <(find "$abs" -type f ! -xtype l -print0)
    elif [ -f "$abs" ] && [ ! -h "$abs" ]; then
      rel="${abs#"$BASE_ABS"/}"
      add_candidate_rel "$rel"
    fi
  done
}

FILES_FROM_ARGS=()

while [ $# -gt 0 ]; do
  case "$1" in
    -C)
      shift
      BASE_DIR="${1:-.}"
      ;;
    -o|--output)
      shift
      OUTPUT_NAME="${1:-}"
      ;;
    --manifest)
      shift
      MANIFEST_CUSTOM="${1:-}"
      ;;
    --scope)
      shift
      SCOPE_SPEC="${1:-}"
      ;;
    --dry-run)
      DRY_RUN=1
      ;;
    --)
      shift
      FILES_FROM_ARGS+=("$@")
      break
      ;;
    -* )
      die "Option inconnue: $1"
      ;;
    * )
      FILES_FROM_ARGS+=("$1")
      ;;
  esac
  shift
 done

BASE_ABS=$(cd "$BASE_DIR" 2>/dev/null && pwd) || die "Répertoire de base introuvable: $BASE_DIR"
pushd "$BASE_ABS" >/dev/null || die "Impossible de se placer dans $BASE_ABS"
trap 'popd >/dev/null' EXIT

MANIFEST_RELATIVE="$MANIFEST_NAME"
if [ -n "$MANIFEST_CUSTOM" ]; then
  if [[ "$MANIFEST_CUSTOM" == /* ]]; then
    case "$MANIFEST_CUSTOM" in
      "$BASE_ABS"/*)
        MANIFEST_RELATIVE="${MANIFEST_CUSTOM#"$BASE_ABS"/}"
        ;;
      *)
        die "Le manifeste doit se trouver dans l'arborescence $BASE_ABS"
        ;;
    esac
  else
    MANIFEST_RELATIVE=$(sanitize_rel_path "$MANIFEST_CUSTOM") || die "Chemin de manifeste invalide: $MANIFEST_CUSTOM"
  fi
fi
STATE_MANIFEST="$BASE_ABS/$MANIFEST_RELATIVE"
MANIFEST_DIR="$(dirname -- "$STATE_MANIFEST")"
mkdir -p "$MANIFEST_DIR" 2>/dev/null || die "Impossible de créer le dossier manifeste: $MANIFEST_DIR"

load_manifest "$STATE_MANIFEST"

if [ ${#FILES_FROM_ARGS[@]} -gt 0 ]; then
  collect_from_args "${FILES_FROM_ARGS[@]}"
else
  if [ -f "$STATE_MANIFEST" ]; then
    collect_incremental
  else
    collect_first_run
  fi
fi

if [ ${#CANDIDATE_REL[@]} -eq 0 ]; then
  info "Aucun fichier éligible trouvé."
  exit 0
fi

SCOPE_SECONDS=$(parse_scope "$SCOPE_SPEC")
CUTOFF=0
if [ "$SCOPE_SECONDS" -gt 0 ]; then
  NOW_TS=$(date +%s)
  CUTOFF=$((NOW_TS - SCOPE_SECONDS))
fi

include_rel=()

for rel in "${CANDIDATE_REL[@]}"; do
  if [ "$rel" = "$MANIFEST_RELATIVE" ]; then
    continue
  fi
  if [ ! -f "$rel" ]; then
    continue
  fi
  mtime=$(get_mtime "$rel")
  if [ "$SCOPE_SECONDS" -gt 0 ] && [ "$mtime" -lt "$CUTOFF" ]; then
    continue
  fi
  size=$(get_size "$rel")
  hash=$(get_hash "$rel")
  old_size="${STATE_SIZE[$rel]}"
  old_hash="${STATE_HASH[$rel]}"
  old_mtime="${STATE_MTIME[$rel]}"
  include_flag=0
  if [ -z "$old_size" ] && [ -z "$old_hash" ] && [ -z "$old_mtime" ]; then
    include_flag=1
  else
    if [ "$size" != "${old_size:-}" ]; then
      include_flag=1
    elif [ -n "$hash" ] && [ -n "$old_hash" ] && [ "$hash" != "$old_hash" ]; then
      include_flag=1
    elif [ -z "$hash" ] && [ -n "$old_mtime" ] && [ "$mtime" -gt "$old_mtime" ]; then
      include_flag=1
    fi
  fi
  if [ "$include_flag" -eq 0 ]; then
    continue
  fi
  include_rel+=("$rel")
  UPDATED_SIZE["$rel"]="$size"
  UPDATED_HASH["$rel"]="$hash"
  UPDATED_MTIME["$rel"]="$mtime"
done

if [ ${#include_rel[@]} -eq 0 ]; then
  info "Aucun nouveau fichier à compresser (scope ou manifeste à jour)."
  exit 0
fi

if [ -z "$OUTPUT_NAME" ]; then
  OUTPUT_NAME="safe_compress_$(date '+%Y%m%d-%H%M%S').tar.gz"
fi
if [[ "$OUTPUT_NAME" != /* ]]; then
  OUTPUT_PATH="$BASE_ABS/$OUTPUT_NAME"
else
  OUTPUT_PATH="$OUTPUT_NAME"
fi

if [ -e "$OUTPUT_PATH" ] && [ "$DRY_RUN" -eq 0 ]; then
  die "L'archive existe déjà: $OUTPUT_PATH"
fi

include_rel+=("$MANIFEST_RELATIVE")

if [ "$DRY_RUN" -eq 1 ]; then
  info "Mode simulation — aucune écriture."
  printf 'Archive cible: %s\n' "$OUTPUT_PATH"
  printf 'Manifeste: %s\n' "$STATE_MANIFEST"
  printf 'Fichiers inclus (%d):\n' "${#include_rel[@]}"
  printf '  %s\n' "${include_rel[@]}"
  exit 0
fi

write_manifest "$STATE_MANIFEST"

list_file=$(mktemp -p "$BASE_ABS" compress.XXXXXX)
cleanup_list(){ rm -f "$list_file"; }
trap 'cleanup_list; popd >/dev/null' EXIT

: > "$list_file"
for rel in "${include_rel[@]}"; do
  printf '%s\0' "$rel" >> "$list_file"
done

tar -czf "$OUTPUT_PATH" -C "$BASE_ABS" --null -T "$list_file" || die "Échec de création de l'archive"

cleanup_list
trap 'popd >/dev/null' EXIT

info "Archive créée: $OUTPUT_PATH"
printf 'Fichiers stockés (%d):\n' "${#include_rel[@]}"
printf '  %s\n' "${include_rel[@]}"
