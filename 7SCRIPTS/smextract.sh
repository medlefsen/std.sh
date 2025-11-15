#!/usr/bin/env bash
# smextract.sh — extraction sécurisée avec manifeste identitaire et heuristique phase
# Usage: smextract.sh [-C DEST] [-l LIGNES] [-b] [-y] [--dry-run]
#                     [--identity CODE] [--manifest RELPATH]
#                     [--phase data|pile] [--operation MODE] ARCHIVE
#  -C DEST        : dossier de destination (défaut: .)
#  -l LIGNES      : nombre de lignes d’aperçu (défaut: 15)
#  -b             : crée un backup automatique avant remplacement
#  -y             : mode non-interactif (applique la décision par défaut)
#  --dry-run      : simulation complète sans écriture
#  --identity C   : codename identitaire utilisé pour la nomenclature
#  --manifest P   : manifeste cible (peut contenir %IDENTITY% ou {identity})
#  --phase PHASE  : heuristique "data" (contenu grossit) ou "pile" (rétrécit)
#  --operation OP : auto|new-user|new-server|new-manifest|fork|copy|mirror

set -o pipefail
IFS=$'\n\t'

DEST="."
LINES=15
AUTO_BACKUP=0
AUTO_MODE=0
DRY_RUN=0
PHASE="data"
IDENTITY_OVERRIDE=""
MANIFEST_OVERRIDE=""
OPERATION="auto"

MANIFEST_ARCHIVE_REL=""
MANIFEST_TARGET_REL=""
FULL_MANIFEST_ARCHIVE_REL=""
FULL_MANIFEST_TARGET_REL=""
declare -A FULL_MANIFEST_SIZE
declare -A FULL_MANIFEST_SHA
declare -A FULL_MANIFEST_MD5
declare -A FULL_MANIFEST_MTIME
NEEDS_BLANK_MANIFEST=0
COPY_ARCHIVE_TO_ORIGINAL=0

STATE_FILE=""
STATE_LAST_OPERATION=""
STATE_LAST_MANIFEST=""
STATE_LAST_TIMESTAMP=""
STATE_FILE_IDENTITY_TAG=""
STATE_FILE_IDENTITY_RAW=""

current_user=$(id -un 2>/dev/null || whoami || echo unknown)
current_host=$(hostname -f 2>/dev/null || hostname || echo unknown)
IDENTITY_DEFAULT="SM"
IDENTITY_INPUT="$IDENTITY_DEFAULT"
IDENTITY_TAG=""
DEFAULT_MANIFEST_BASENAME=""
DEFAULT_FULL_MANIFEST_BASENAME=""
STATE_BASENAME=""

declare -A MANIFEST_HASH
declare -a LEGACY_MANIFEST_NAMES=()

_color(){ tput setaf "$1" 2>/dev/null || true; }
bold(){ tput bold 2>/dev/null || true; }
reset(){ tput sgr0 2>/dev/null || true; }

die(){ echo "Erreur: $*" >&2; exit 1; }

is_text(){
  local f="$1"
  if command -v file >/dev/null 2>&1; then
    file -b --mime "$f" 2>/dev/null | grep -qi 'text' && return 0 || return 1
  else
    grep -Iq . "$f" 2>/dev/null && return 0 || return 1
  fi
}

human_time(){
  date -d "@$1" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date -r "$1" 2>/dev/null || echo "$1"
}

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

sanitize_identity(){
  printf '%s' "$1" | LC_ALL=C sed 's/[^-A-Za-z0-9@._+]/_/g'
}

to_lower(){ printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

apply_identity_template(){
  local template="$1"
  template=${template//%IDENTITY%/$IDENTITY_TAG}
  template=${template//\{identity\}/$IDENTITY_TAG}
  printf '%s\n' "$template"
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

is_integer(){ [[ "$1" =~ ^[0-9]+$ ]]; }

preview(){
  local title="$1" f="$2" n="$3"
  local c_yellow c_cyan c_reset c_bold
  c_yellow=$(_color 3)
  c_cyan=$(_color 6)
  c_reset=$(reset)
  c_bold=$(bold)
  echo "${c_bold}${c_cyan}--- ${title} ---${c_reset}"
  if [ -f "$f" ]; then
    if is_text "$f"; then
      nl -ba "$f" | sed -n "1,${n}p"
      [ "$(wc -l < "$f" 2>/dev/null)" -gt "$n" ] && echo "…(tronqué)"
    else
      local checksum="n/d" bytes
      if command -v sha256sum >/dev/null 2>&1; then
        checksum=$(sha256sum "$f" | awk '{print $1}')
      fi
      bytes=$(wc -c <"$f" 2>/dev/null || echo 0)
      echo "${c_yellow}(binaire)${c_reset} ${bytes} octets, sha256: $checksum"
    fi
  else
    echo "(absent)"
  fi
}

backup_file(){
  local target="$1"
  local ts
  ts=$(date '+%Y%m%d-%H%M%S')
  local bkp="${target}.bak.${ts}"
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[dry-run] backup: $target -> $bkp"
  else
    cp -a -- "$target" "$bkp" || return 1
    echo "Backup créé: $bkp"
  fi
}

copy_file(){
  local src="$1" dst="$2"
  mkdir -p -- "$(dirname -- "$dst")" || return 1
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[dry-run] cp -a -- \"$src\" \"$dst\""
  else
    cp -a -- "$src" "$dst" || return 1
  fi
}

install_manifest(){
  local src="$1" dst="$2"
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[dry-run] manifest: $src -> $dst"
    return 0
  fi
  mkdir -p -- "$(dirname -- "$dst")" || return 1
  cp -a -- "$src" "$dst" || return 1
}

write_blank_manifest(){
  local dst="$1"
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[dry-run] initialisation manifeste: $dst"
    return 0
  fi
  mkdir -p -- "$(dirname -- "$dst")" || return 1
  printf '# path\tsize\tsha256\tmtime\n' > "$dst"
}

load_manifest_table(){
  local manifest_file="$1"
  [ ! -f "$manifest_file" ] && return 0
  while IFS=$'\t' read -r entry_path _entry_size entry_hash _entry_mtime; do
    [[ -z "$entry_path" ]] && continue
    [[ "$entry_path" = \#* ]] && continue
    MANIFEST_HASH["$entry_path"]="$entry_hash"
  done < "$manifest_file"
}

load_full_manifest_table(){
  local manifest_file="$1"
  [ ! -f "$manifest_file" ] && return 0
  while IFS=$'\t' read -r entry_path entry_size entry_sha entry_md5 entry_mtime; do
    [[ -z "$entry_path" ]] && continue
    [[ "$entry_path" = \#* ]] && continue
    FULL_MANIFEST_SIZE["$entry_path"]="$entry_size"
    FULL_MANIFEST_SHA["$entry_path"]="$entry_sha"
    FULL_MANIFEST_MD5["$entry_path"]="$entry_md5"
    FULL_MANIFEST_MTIME["$entry_path"]="$entry_mtime"
  done < "$manifest_file"
}

write_blank_full_manifest(){
  local dst="$1"
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[dry-run] initialisation manifeste complet: $dst"
    return 0
  fi
  mkdir -p -- "$(dirname -- "$dst")" || return 1
  printf '# path\tsize\tsha256\tmd5\tmtime\n' > "$dst"
}

menu_prompt(){
  local question="$1" default_choice="$2"
  shift 2
  local options=("$@")
  local prompt_line=""
  local opt key label key_upper default_upper="${default_choice^^}"
  for opt in "${options[@]}"; do
    key="${opt%%:*}"; label="${opt#*:}"; key_upper="${key^^}"
    if [ "$key_upper" = "$default_upper" ]; then
      label+=" (défaut)"
    fi
    prompt_line+="[${key_upper}] ${label}  "
  done
  prompt_line+="$question "
  local answer=""
  if read -r -p "$prompt_line" answer < /dev/tty 2>/dev/null; then
    :
  elif [ -t 0 ]; then
    if ! read -r -p "$prompt_line" answer; then
      answer=""
    fi
  else
    printf "%s" "$prompt_line"
    read -r answer || answer=""
  fi
  answer="${answer:-$default_choice}"
  printf '%s\n' "${answer^^}"
}

phase_default_choice(){
  local new_m="$1" old_m="$2" new_sz="$3" old_sz="$4"
  local newer_flag=0 phase_new=1 phase_old=1
  if is_integer "$new_m" && is_integer "$old_m" && [ "$new_m" -gt "$old_m" ]; then
    newer_flag=1
  fi
  if is_integer "$new_sz" && is_integer "$old_sz"; then
    if [ "$PHASE" = "data" ]; then
      phase_new=$([ "$new_sz" -ge "$old_sz" ] && echo 1 || echo 0)
      phase_old=$([ "$old_sz" -ge "$new_sz" ] && echo 1 || echo 0)
    else
      phase_new=$([ "$new_sz" -le "$old_sz" ] && echo 1 || echo 0)
      phase_old=$([ "$old_sz" -le "$new_sz" ] && echo 1 || echo 0)
    fi
  fi
  if [ "$newer_flag" -eq 1 ]; then
    [ "$phase_new" -eq 0 ] && echo "K" || echo "R"
  else
    [ "$phase_old" -eq 0 ] && echo "R" || echo "K"
  fi
}

STATE_FILE_WRITE(){
  local op="$1" manifest="$2" archive_manifest="$3" operation_tag="$4"
  [ "$DRY_RUN" -eq 1 ] && return
  mkdir -p -- "$(dirname -- "$STATE_FILE")" 2>/dev/null || true
  local tmp
  tmp=$(mktemp -p "$(dirname -- "$STATE_FILE")" smstate.XXXXXX)
  {
    printf 'identity=%s\n' "$IDENTITY_TAG"
    printf 'identity_raw=%s\n' "$IDENTITY_INPUT"
    printf 'last_operation=%s\n' "$op"
    printf 'operation_tag=%s\n' "$operation_tag"
    printf 'last_manifest=%s\n' "$manifest"
    printf 'archive_manifest=%s\n' "$archive_manifest"
    printf 'timestamp=%s\n' "$(date +%s)"
  } > "$tmp"
  mv "$tmp" "$STATE_FILE"
}

STATE_FILE_READ(){
  local path="$1"
  [ -f "$path" ] || return
  while IFS='=' read -r key value; do
    case "$key" in
      identity) STATE_FILE_IDENTITY_TAG="$value";;
      identity_raw) STATE_FILE_IDENTITY_RAW="$value";;
      last_operation) STATE_LAST_OPERATION="$value";;
      last_manifest) STATE_LAST_MANIFEST="$value";;
      timestamp) STATE_LAST_TIMESTAMP="$value";;
    esac
  done < "$path"
}

# --- parsing arguments -----------------------------------------------------
while [ $# -gt 0 ]; do
  case "$1" in
    -C) shift; DEST="${1:-.}";;
    -l) shift; LINES="${1:-15}";;
    -b) AUTO_BACKUP=1;;
    -y) AUTO_MODE=1;;
    --dry-run) DRY_RUN=1;;
    --identity) shift; IDENTITY_OVERRIDE="${1:-}";;
    --manifest) shift; MANIFEST_OVERRIDE="${1:-}";;
    --phase) shift; PHASE="${1:-data}";;
    --operation) shift; OPERATION="${1:-auto}";;
    --) shift; break;;
    -*) die "Option inconnue: $1";;
    *) ARCHIVE="$1"; shift; break;;
  esac
  shift
done

[ $# -gt 0 ] && die "Arguments supplémentaires inattendus: $*"

if [ -n "$IDENTITY_OVERRIDE" ]; then
  IDENTITY_INPUT="$IDENTITY_OVERRIDE"
else
  IDENTITY_INPUT="SM"
  default_state="$(sanitize_identity "$IDENTITY_INPUT")"
  default_state="$DEST/identity_${default_state}_state"
  if [ ! -f "$default_state" ]; then
    host_identity="${current_user}@${current_host}"
    host_state_id="$(sanitize_identity "$host_identity")"
    host_state="$DEST/identity_${host_state_id}_state"
    if [ -f "$host_state" ]; then
      IDENTITY_INPUT="$host_identity"
    fi
  fi
fi

[ -z "${ARCHIVE:-}" ] && ARCHIVE=
[ -d "$DEST" ] || die "Dossier de destination inexistant: $DEST"

PHASE=$(to_lower "$PHASE")
case "$PHASE" in
  pile|data) ;;
  *) die "Phase inconnue: $PHASE (attendu data ou pile)";;
esac
IDENTITY_TAG=$(sanitize_identity "$IDENTITY_INPUT")
DEFAULT_MANIFEST_BASENAME="SM_${IDENTITY_TAG}.tsv"
DEFAULT_FULL_MANIFEST_BASENAME="SM_FULL_${IDENTITY_TAG}.tsv"
STATE_BASENAME="identity_${IDENTITY_TAG}_state"
LEGACY_MANIFEST_NAMES=(
  "SM_${IDENTITY_TAG}.tsv"
  "SM_${IDENTITY_TAG}"
  "SAFE_MANIFEST_${IDENTITY_TAG}.tsv"
  "SAFE_MANIFEST_${IDENTITY_TAG}"
  "SAFE_MANIFEST.tsv"
  "SAFE_MANIFEST"
)

apply_manifest_override(){
  local raw="$1"
  raw=$(apply_identity_template "$raw")
  sanitize_rel_path "$raw"
}

MANIFEST_OVERRIDE_RAW="$MANIFEST_OVERRIDE"
if [ -n "$MANIFEST_OVERRIDE" ]; then
  MANIFEST_BASENAME=$(apply_manifest_override "$MANIFEST_OVERRIDE") || die "Chemin manifeste invalide: $MANIFEST_OVERRIDE"
else
  MANIFEST_BASENAME="$DEFAULT_MANIFEST_BASENAME"
fi

STATE_FILE="$DEST/$STATE_BASENAME"
STATE_FILE_READ "$STATE_FILE"
if [ -n "$STATE_LAST_OPERATION" ]; then
  echo "[info] Dernière opération enregistrée: $STATE_LAST_OPERATION sur manifest '$STATE_LAST_MANIFEST'"
  if [ -n "$STATE_LAST_TIMESTAMP" ]; then
    echo "[info] Horodatage précédent: $(human_time "$STATE_LAST_TIMESTAMP")"
  fi
  if [ -z "$IDENTITY_OVERRIDE" ] && [ -n "$STATE_FILE_IDENTITY_TAG" ] && [ "$STATE_FILE_IDENTITY_TAG" != "$IDENTITY_TAG" ]; then
    echo "[info] État précédent lié à l'identité '${STATE_FILE_IDENTITY_RAW}' (code: $STATE_FILE_IDENTITY_TAG). Utilisez --identity pour y accéder."
  fi
fi

if [ -z "${ARCHIVE:-}" ]; then
  latest_archive=""
  latest_ts=0
  while IFS= read -r -d '' candidate; do
    ts=$(stat -c %Y "$candidate" 2>/dev/null || echo 0)
    if [ "$ts" -gt "$latest_ts" ]; then
      latest_ts="$ts"
      latest_archive="${candidate#./}"
    fi
  done < <(find . -maxdepth 1 -type f -name "identity_${IDENTITY_TAG}_smcompress_*.tar.gz" -print0 2>/dev/null)
  if [ -n "$latest_archive" ]; then
    ARCHIVE="$latest_archive"
    echo "[info] Archive auto-sélectionnée: $ARCHIVE"
  fi
fi

[ -z "${ARCHIVE:-}" ] && die "Aucune archive fournie."
[ ! -f "$ARCHIVE" ] && die "Archive introuvable: $ARCHIVE"

OPERATION=$(to_lower "$OPERATION")
OPERATION=${OPERATION//_/-}
case "$OPERATION" in
  auto) ;;
  new-user|new-server)
    NEEDS_BLANK_MANIFEST=1
    MANIFEST_OVERRIDE_RAW="SM_${IDENTITY_TAG}.tsv"
    MANIFEST_BASENAME=$(apply_manifest_override "$MANIFEST_OVERRIDE_RAW") || die "Chemin manifeste invalide"
    MANIFEST_TARGET_REL="$MANIFEST_BASENAME"
    ;;
  new-manifest)
    NEEDS_BLANK_MANIFEST=1
    if [ -z "$MANIFEST_OVERRIDE" ]; then
      MANIFEST_OVERRIDE_RAW="SM_${IDENTITY_TAG}_$(date '+%Y%m%d-%H%M%S').tsv"
    fi
    MANIFEST_BASENAME=$(apply_manifest_override "$MANIFEST_OVERRIDE_RAW") || die "Chemin manifeste invalide"
    MANIFEST_TARGET_REL="$MANIFEST_BASENAME"
    ;;
  fork)
    [ -n "$MANIFEST_OVERRIDE" ] || die "L'opération fork requiert --manifest <nom>"
    MANIFEST_BASENAME=$(apply_manifest_override "$MANIFEST_OVERRIDE") || die "Chemin manifeste invalide"
    MANIFEST_TARGET_REL="$MANIFEST_BASENAME"
    ;;
  copy)
    [ -n "$MANIFEST_OVERRIDE" ] || die "L'opération copy requiert --manifest <nom>"
    MANIFEST_BASENAME=$(apply_manifest_override "$MANIFEST_OVERRIDE") || die "Chemin manifeste invalide"
    MANIFEST_TARGET_REL="$MANIFEST_BASENAME"
    ;;
  mirror)
    [ -n "$MANIFEST_OVERRIDE" ] || die "L'opération mirror requiert --manifest <nom>"
    MANIFEST_BASENAME=$(apply_manifest_override "$MANIFEST_OVERRIDE") || die "Chemin manifeste invalide"
    MANIFEST_TARGET_REL="$MANIFEST_BASENAME"
    COPY_ARCHIVE_TO_ORIGINAL=1
    ;;
  *)
    die "Opération inconnue: $OPERATION"
    ;;
esac

MANIFEST_TARGET_REL="$MANIFEST_BASENAME"
full_manifest_dir=$(dirname -- "$MANIFEST_TARGET_REL")
if [ "$full_manifest_dir" = "." ]; then
  FULL_MANIFEST_TARGET_REL="$DEFAULT_FULL_MANIFEST_BASENAME"
else
  FULL_MANIFEST_TARGET_REL="$full_manifest_dir/$DEFAULT_FULL_MANIFEST_BASENAME"
fi

TMPDIR="$(mktemp -d -t smextract.XXXXXX)" || die "mktemp a échoué"
cleanup(){ rm -rf "$TMPDIR"; }
trap cleanup EXIT

tar_extract(){
  local archive="$1" dest="$2"
  case "$archive" in
    *.tar.gz|*.tgz) tar -xzf "$archive" -C "$dest";;
    *.tar.bz2|*.tbz2) tar -xjf "$archive" -C "$dest";;
    *.tar.xz|*.txz) tar -xJf "$archive" -C "$dest";;
    *.tar) tar -xf "$archive" -C "$dest";;
    *) tar -xf "$archive" -C "$dest" || return 1;;
  esac
}

if ! tar -tf "$ARCHIVE" >/dev/null 2>&1; then
  die "Impossible de lister l'archive (tar -tf)."
fi

echo "Extraction temporaire dans: $TMPDIR"
if ! tar_extract "$ARCHIVE" "$TMPDIR"; then
  die "Échec d'extraction de l'archive."
fi

select_manifest_from_archive(){
  local candidate
  if [ -n "$MANIFEST_OVERRIDE_RAW" ] && [ -f "$TMPDIR/$MANIFEST_BASENAME" ]; then
    MANIFEST_ARCHIVE_REL="$MANIFEST_BASENAME"
    load_manifest_table "$TMPDIR/$MANIFEST_ARCHIVE_REL"
    return
  fi
  if [ -f "$TMPDIR/$DEFAULT_MANIFEST_BASENAME" ]; then
    MANIFEST_ARCHIVE_REL="$DEFAULT_MANIFEST_BASENAME"
    load_manifest_table "$TMPDIR/$MANIFEST_ARCHIVE_REL"
    return
  fi
  for candidate in "${LEGACY_MANIFEST_NAMES[@]}"; do
    [ -z "$candidate" ] && continue
    if [ -f "$TMPDIR/$candidate" ]; then
      MANIFEST_ARCHIVE_REL="$candidate"
      load_manifest_table "$TMPDIR/$MANIFEST_ARCHIVE_REL"
      return
    fi
  done
  candidate=$(find "$TMPDIR" -maxdepth 4 -type f \( -name 'SM_*.tsv' -o -name 'SAFE_MANIFEST*.tsv' \) -print -quit)
  if [ -n "$candidate" ]; then
    MANIFEST_ARCHIVE_REL="${candidate#"$TMPDIR"/}"
    load_manifest_table "$candidate"
  fi
}

select_full_manifest_from_archive(){
  local candidate
  if [ -f "$TMPDIR/$DEFAULT_FULL_MANIFEST_BASENAME" ]; then
    FULL_MANIFEST_ARCHIVE_REL="$DEFAULT_FULL_MANIFEST_BASENAME"
    load_full_manifest_table "$TMPDIR/$FULL_MANIFEST_ARCHIVE_REL"
    return
  fi
  candidate=$(find "$TMPDIR" -maxdepth 4 -type f \( -name 'SM_FULL_*.tsv' -o -name 'SAFE_MANIFEST_FULL*.tsv' \) -print -quit 2>/dev/null)
  if [ -n "$candidate" ]; then
    FULL_MANIFEST_ARCHIVE_REL="${candidate#"$TMPDIR"/}"
    load_full_manifest_table "$candidate"
  fi
}

if [ "$NEEDS_BLANK_MANIFEST" -eq 0 ]; then
  select_manifest_from_archive
  select_full_manifest_from_archive
fi

find "$TMPDIR" -type d -print0 | while IFS= read -r -d '' d; do
  if [ "$d" = "$TMPDIR" ]; then
    continue
  fi
  rel="${d#"$TMPDIR"/}"
  [ -z "$rel" ] && continue
  sanitized_rel=$(sanitize_rel_path "$rel") || { echo "Chemin suspect ignoré (répertoire): $rel" >&2; continue; }
  rel="$sanitized_rel"
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[dry-run] mkdir -p \"$DEST/$rel\""
  else
    mkdir -p -- "$DEST/$rel"
  fi
done
while IFS= read -r -d '' src; do
  raw_rel="${src#"$TMPDIR"/}"
  sanitized_rel=$(sanitize_rel_path "$raw_rel") || { echo "Chemin suspect ignoré (fichier): $raw_rel" >&2; continue; }
  if [ -n "$MANIFEST_ARCHIVE_REL" ] && [ "$sanitized_rel" = "$MANIFEST_ARCHIVE_REL" ]; then
    continue
  fi
  rel="$sanitized_rel"
  dst="$DEST/$rel"

  new_md5=""
  if [ -n "${FULL_MANIFEST_MD5["$rel"]+x}" ]; then
    new_md5="${FULL_MANIFEST_MD5["$rel"]}"
  fi

  if [ -n "${FULL_MANIFEST_MTIME["$rel"]+x}" ]; then
    new_m="${FULL_MANIFEST_MTIME["$rel"]}"
  else
    new_m=$(stat -c %Y "$src" 2>/dev/null || stat -f %m "$src" 2>/dev/null || echo 0)
  fi

  if [ -n "${FULL_MANIFEST_SIZE["$rel"]+x}" ]; then
    new_sz="${FULL_MANIFEST_SIZE["$rel"]}"
  else
    new_sz=$(get_size "$src")
  fi

  if [ -n "${MANIFEST_HASH["$rel"]+x}" ]; then
    new_hash="${MANIFEST_HASH["$rel"]}"
  elif [ -n "${FULL_MANIFEST_SHA["$rel"]+x}" ]; then
    new_hash="${FULL_MANIFEST_SHA["$rel"]}"
  elif command -v sha256sum >/dev/null 2>&1; then
    new_hash=$(sha256sum "$src" | awk '{print $1}')
  else
    new_hash=""
  fi

  if [ -f "$dst" ]; then
    old_m=$(stat -c %Y "$dst" 2>/dev/null || stat -f %m "$dst" 2>/dev/null || echo 0)
    old_sz=$(get_size "$dst")
    if command -v sha256sum >/dev/null 2>&1; then
      old_hash=$(sha256sum "$dst" | awk '{print $1}')
    else
      old_hash=""
    fi
    if [ -z "$old_hash" ] && [ -n "$new_md5" ] && command -v md5sum >/dev/null 2>&1; then
      old_md5=$(md5sum "$dst" | awk '{print $1}')
    else
      old_md5=""
    fi
  else
    old_m=0
    old_sz=0
    old_hash=""
    old_md5=""
  fi

  if [ ! -f "$dst" ]; then
    echo "$(bold)Nouveau$(reset): $rel ($new_sz o, $(human_time "$new_m"))"
    copy_file "$src" "$dst" || die "Copie échouée vers $dst"
    continue
  fi

  if [ "$new_sz" = "$old_sz" ] && [ -n "$new_hash" ] && [ "$new_hash" = "$old_hash" ]; then
    echo "Identique, ignoré: $rel"
    continue
  elif [ "$new_sz" = "$old_sz" ] && [ -z "$new_hash" ] && [ -n "$new_md5" ] && [ "$new_md5" = "$old_md5" ]; then
    echo "Identique (md5), ignoré: $rel"
    continue
  fi

  default_choice=$(phase_default_choice "$new_m" "$old_m" "$new_sz" "$old_sz")
  newer_flag=0
  if is_integer "$new_m" && is_integer "$old_m" && [ "$new_m" -gt "$old_m" ]; then
    newer_flag=1
  fi

  if [ "$AUTO_MODE" -eq 1 ]; then
    if [ "$default_choice" = "R" ]; then
      [ "$AUTO_BACKUP" -eq 1 ] && backup_file "$dst"
      echo "Remplacement automatique ($PHASE): $rel"
      copy_file "$src" "$dst" || die "Copie échouée vers $dst"
    else
      echo "Conservé (automatique): $rel"
    fi
    continue
  fi

  if [ "$newer_flag" -eq 1 ]; then
    echo
    echo "Candidat au remplacement (archive plus récente): $rel"
    echo "  existant: $(human_time "$old_m"), $old_sz o"
    echo "  archive : $(human_time "$new_m"), $new_sz o"
    echo
    preview "EXISTANT: $rel" "$dst" "$LINES"
    echo
    preview "ARCHIVE : $rel" "$src" "$LINES"
    echo
  else
    echo
    echo "Existant aussi récent ou plus récent: $rel"
    echo "  existant: $(human_time "$old_m"), $old_sz o"
    echo "  archive : $(human_time "$new_m"), $new_sz o"
  fi

  while :; do
    ans=$(menu_prompt "Choisir une action:" "$default_choice" \
      "R:Remplacer" "K:Conserver" "B:Backup+remplacer" "D:Afficher diff" "Q:Quitter")
    case "$ans" in
      R)
        [ "$AUTO_BACKUP" -eq 1 ] && backup_file "$dst"
        copy_file "$src" "$dst" || die "Copie échouée vers $dst"
        break
        ;;
      B)
        backup_file "$dst" || die "Backup impossible: $rel"
        copy_file "$src" "$dst" || die "Copie échouée vers $dst"
        break
        ;;
      K)
        echo "Conservé: $rel"
        break
        ;;
      D)
        echo "------ DIFF (limité à 200 lignes) ------"
        if command -v diff >/dev/null 2>&1; then
          diff_cmd=(diff -u)
          if diff --color=always /dev/null /dev/null >/dev/null 2>&1; then
            diff_cmd+=(--color=always)
          fi
          diff_output="$("${diff_cmd[@]}" "$dst" "$src" || true)"
          if [ -z "$diff_output" ]; then
            echo "Aucune différence."
          else
            printf '%s\n' "$diff_output" | sed -n '1,200p'
            if [ "$(printf '%s\n' "$diff_output" | wc -l)" -gt 200 ]; then
              echo "…(tronqué)"
            fi
          fi
        else
          echo "diff indisponible."
        fi
        echo "----------------------------------------"
        ;;
      Q)
        die "Interrompu par l’utilisateur."
        ;;
      *)
        echo "Réponse invalide."
        ;;
    esac
  done

done < <(find "$TMPDIR" -type f ! -xtype l -print0)

TARGET_MANIFEST_PATH="$DEST/$MANIFEST_TARGET_REL"
if [ "$NEEDS_BLANK_MANIFEST" -eq 1 ]; then
  write_blank_manifest "$TARGET_MANIFEST_PATH"
else
  if [ -n "$MANIFEST_ARCHIVE_REL" ] && [ -f "$TMPDIR/$MANIFEST_ARCHIVE_REL" ]; then
    install_manifest "$TMPDIR/$MANIFEST_ARCHIVE_REL" "$TARGET_MANIFEST_PATH"
    if [ "$COPY_ARCHIVE_TO_ORIGINAL" -eq 1 ]; then
      original_path="$DEST/$MANIFEST_ARCHIVE_REL"
      if [ "$original_path" != "$TARGET_MANIFEST_PATH" ]; then
        install_manifest "$TMPDIR/$MANIFEST_ARCHIVE_REL" "$original_path"
      fi
    fi
  else
    echo "[info] Aucun manifeste trouvé dans l'archive."
    write_blank_manifest "$TARGET_MANIFEST_PATH"
  fi
fi

FULL_MANIFEST_TARGET_PATH="$DEST/$FULL_MANIFEST_TARGET_REL"
if [ "$NEEDS_BLANK_MANIFEST" -eq 1 ]; then
  write_blank_full_manifest "$FULL_MANIFEST_TARGET_PATH"
else
  if [ -n "$FULL_MANIFEST_ARCHIVE_REL" ] && [ -f "$TMPDIR/$FULL_MANIFEST_ARCHIVE_REL" ]; then
    install_manifest "$TMPDIR/$FULL_MANIFEST_ARCHIVE_REL" "$FULL_MANIFEST_TARGET_PATH"
    if [ "$COPY_ARCHIVE_TO_ORIGINAL" -eq 1 ]; then
      original_full_path="$DEST/$FULL_MANIFEST_ARCHIVE_REL"
      if [ "$original_full_path" != "$FULL_MANIFEST_TARGET_PATH" ]; then
        install_manifest "$TMPDIR/$FULL_MANIFEST_ARCHIVE_REL" "$original_full_path"
      fi
    fi
  else
    write_blank_full_manifest "$FULL_MANIFEST_TARGET_PATH"
  fi
fi

STATE_FILE_WRITE "extract" "$MANIFEST_TARGET_REL" "$MANIFEST_ARCHIVE_REL" "$OPERATION"

echo "Terminé."
