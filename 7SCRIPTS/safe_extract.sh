#!/usr/bin/env bash
# safe_extract.sh — Extraction tar/tar.gz avec contrôle d'ancienneté, aperçu et backup
# Usage: safe_extract.sh [-C DEST] [-l LIGNES] [-b] [-y] [--dry-run] [--manifest RELPATH] [--phase data|pile] ARCHIVE
#  -C DEST        : dossier de destination (défaut: .)
#  -l LIGNES      : nombre de lignes d’aperçu (défaut: 15)
#  -b             : créer un backup automatiquement lors d’un remplacement
#  -y             : mode non-interactif (remplace seulement si l’archive est plus récente)
#  --dry-run      : simulation (aucune écriture)
#  --manifest P   : nom/chemin relatif du manifeste dans l’archive (défaut: SAFE_MANIFEST.tsv)
#  --phase PHASE  : heuristique de comparaison (data=grossit, pile=rétrécit)
# Exemples:
#   ./safe_extract.sh -C /var/www site.tar.gz
#   ./safe_extract.sh -b -y pkg.tar.xz
#   ./safe_extract.sh --manifest meta/info.tsv archive.tgz

set -o pipefail
IFS=$'\n\t'

DEST="."
LINES=15
AUTO_BACKUP=0
AUTO_MODE=0
DRY_RUN=0
PHASE="data"
MANIFEST_BASENAME="SAFE_MANIFEST.tsv"
MANIFEST_OVERRIDE=""

declare -A MANIFEST_SIZE
declare -A MANIFEST_HASH

_color() { tput setaf "$1" 2>/dev/null || true; }
bold() { tput bold 2>/dev/null || true; }
reset() { tput sgr0 2>/dev/null || true; }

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
      local checksum bytes
      if command -v sha256sum >/dev/null 2>&1; then
        checksum=$(sha256sum "$f" | awk '{print $1}')
      else
        checksum="n/d"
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
  [ "$DRY_RUN" -eq 1 ] && { echo "[dry-run] backup: $target -> $bkp"; return 0; }
  cp -a -- "$target" "$bkp" || return 1
  echo "Backup créé: $bkp"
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

is_integer(){
  local value="$1"
  [[ "$value" =~ ^[0-9]+$ ]]
}

load_manifest_table(){
  local manifest_file="$1"
  [ ! -f "$manifest_file" ] && return 0
  # shellcheck disable=SC2034  # entry_mtime retained for future heuristics
  while IFS=$'\t' read -r entry_path entry_size entry_hash entry_mtime; do
    [[ -z "$entry_path" ]] && continue
    [[ "$entry_path" = \#* ]] && continue
    MANIFEST_SIZE["$entry_path"]="$entry_size"
    MANIFEST_HASH["$entry_path"]="$entry_hash"
  done < "$manifest_file"
}

menu_prompt(){
  local question="$1" default_choice="$2"
  shift 2
  local options=("$@")
  local prompt_line=""
  local opt key label key_upper
  local default_upper="${default_choice^^}"

  for opt in "${options[@]}"; do
    key="${opt%%:*}"
    label="${opt#*:}"
    key_upper="${key^^}"
    if [ "$key_upper" = "$default_upper" ]; then
      label+=" (default)"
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

determine_phase_default(){
  local manifest_known="$1" new_sz="$2" old_sz="$3" new_m="$4" old_m="$5"
  local default_choice="K"

  if [ "$manifest_known" -eq 0 ]; then
    if is_integer "$new_sz" && is_integer "$old_sz"; then
      case "$PHASE" in
        pile)
          [ "$new_sz" -le "$old_sz" ] && default_choice="R"
          ;;
        data|*)
          [ "$new_sz" -ge "$old_sz" ] && default_choice="R"
          ;;
      esac
    fi
  else
    if is_integer "$new_m" && is_integer "$old_m" && [ "$new_m" -gt "$old_m" ]; then
      default_choice="R"
    fi
  fi

  printf '%s\n' "$default_choice"
}

# Parse args
while [ $# -gt 0 ]; do
  case "$1" in
    -C) shift; DEST="${1:-.}";;
    -l) shift; LINES="${1:-15}";;
    -b) AUTO_BACKUP=1;;
    -y) AUTO_MODE=1;;
    --dry-run) DRY_RUN=1;;
    --manifest)
      shift
      MANIFEST_OVERRIDE="${1:-}"
      ;;
    --phase)
      shift
      PHASE="${1:-data}"
      ;;
    --) shift; break;;
    -*)
      die "Option inconnue: $1"
      ;;
    *)
      ARCHIVE="$1"
      shift
      break
      ;;
  esac
  shift
done

[ -z "${ARCHIVE:-}" ] && die "Aucune archive fournie."
[ ! -f "$ARCHIVE" ] && die "Archive introuvable: $ARCHIVE"
[ -d "$DEST" ] || die "Dossier de destination inexistant: $DEST"

case "$PHASE" in
  pile|data) ;;
  *) die "Phase inconnue: $PHASE (attendu: data ou pile)";;
esac

MANIFEST_REL_PATH="$MANIFEST_BASENAME"
if [ -n "$MANIFEST_OVERRIDE" ]; then
  MANIFEST_REL_PATH=$(sanitize_rel_path "$MANIFEST_OVERRIDE") || die "Chemin de manifeste invalide: $MANIFEST_OVERRIDE"
fi

TMPDIR="$(mktemp -d -t safe_extract.XXXXXX)" || die "mktemp a échoué"
cleanup(){ rm -rf "$TMPDIR"; }
trap cleanup EXIT

# Détermine options tar selon l'extension
tar_extract(){
  local archive="$1" dest="$2"
  case "$archive" in
    *.tar.gz|*.tgz) tar -xzf "$archive" -C "$dest";;
    *.tar.bz2|*.tbz2) tar -xjf "$archive" -C "$dest";;
    *.tar.xz|*.txz) tar -xJf "$archive" -C "$dest";;
    *.tar) tar -xf "$archive" -C "$dest";;
    *)
      tar -xf "$archive" -C "$dest" || return 1
      ;;
  esac
}

if ! tar -tf "$ARCHIVE" >/dev/null 2>&1; then
  die "Impossible de lister l'archive (tar -tf)."
fi

echo "Extraction temporaire dans: $TMPDIR"
if ! tar_extract "$ARCHIVE" "$TMPDIR"; then
  die "Échec d'extraction de l'archive."
fi

MANIFEST_FILE_PATH="$TMPDIR/$MANIFEST_REL_PATH"
if [ -f "$MANIFEST_FILE_PATH" ]; then
  load_manifest_table "$MANIFEST_FILE_PATH"
else
  alt_manifest=$(find "$TMPDIR" -maxdepth 3 -type f -name "$(basename "$MANIFEST_REL_PATH")" -print -quit)
  [ -n "$alt_manifest" ] && load_manifest_table "$alt_manifest"
fi

# Première passe: créer les dossiers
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
    continue
  fi
  mkdir -p -- "$DEST/$rel"
done

# Deuxième passe: traiter les fichiers réguliers uniquement
while IFS= read -r -d '' src; do
  raw_rel="${src#"$TMPDIR"/}"
  sanitized_rel=$(sanitize_rel_path "$raw_rel") || { echo "Chemin suspect ignoré (fichier): $raw_rel" >&2; continue; }
  if [ "$sanitized_rel" = "$MANIFEST_REL_PATH" ]; then
    continue
  fi
  rel="$sanitized_rel"
  dst="$DEST/$rel"

  new_m=$(stat -c %Y "$src" 2>/dev/null || stat -f %m "$src" 2>/dev/null || echo 0)
  new_sz=$(get_size "$src")
  new_hash=""
  if [ -n "${MANIFEST_HASH["$rel"]+x}" ]; then
    new_hash="${MANIFEST_HASH["$rel"]}"
  elif command -v sha256sum >/dev/null 2>&1; then
    new_hash=$(sha256sum "$src" | awk '{print $1}')
  fi

  if [ -f "$dst" ]; then
    old_m=$(stat -c %Y "$dst" 2>/dev/null || stat -f %m "$dst" 2>/dev/null || echo 0)
    old_sz=$(get_size "$dst")
    if command -v sha256sum >/dev/null 2>&1; then
      old_hash=$(sha256sum "$dst" | awk '{print $1}')
    else
      old_hash=""
    fi
  else
    old_m=0
    old_sz=0
    old_hash=""
  fi

  if [ ! -f "$dst" ]; then
    echo "$(bold)Nouveau$(reset): $rel ($new_sz o, $(human_time "$new_m"))"
    copy_file "$src" "$dst" || die "Copie échouée vers $dst"
    continue
  fi

  if [ "$new_sz" = "$old_sz" ] && [ -n "$new_hash" ] && [ "$new_hash" = "$old_hash" ]; then
    echo "Identique, ignoré: $rel"
    continue
  fi

  manifest_known=0
  if [ -n "${MANIFEST_SIZE["$rel"]+x}" ] || [ -n "${MANIFEST_HASH["$rel"]+x}" ]; then
    manifest_known=1
  fi

  newer_flag=0
  if is_integer "$new_m" && is_integer "$old_m" && [ "$new_m" -gt "$old_m" ]; then
    newer_flag=1
  fi

  default_choice=$(determine_phase_default "$manifest_known" "$new_sz" "$old_sz" "$new_m" "$old_m")

  if [ "$newer_flag" -eq 1 ]; then
    if [ "$AUTO_MODE" -eq 1 ]; then
      if [ "$AUTO_BACKUP" -eq 1 ]; then
        backup_file "$dst" || die "Backup impossible: $rel"
      fi
      echo "Remplacement (plus récent): $rel"
      copy_file "$src" "$dst" || die "Copie échouée vers $dst"
      continue
    fi

    echo
    echo "Candidat au remplacement (archive plus récente): $rel"
    echo "  existant: $(human_time "$old_m"), $old_sz o"
    echo "  archive : $(human_time "$new_m"), $new_sz o"
    echo

    preview "EXISTANT: $rel" "$dst" "$LINES"
    echo
    preview "ARCHIVE : $rel" "$src" "$LINES"
    echo

    while :; do
      ans=$(menu_prompt "Choisir une action:" "$default_choice" \
        "R:Replace file" \
        "K:Keep existing" \
        "D:Show diff" \
        "B:Backup then replace" \
        "Q:Quit")
      case "$ans" in
        R)
          if [ "$AUTO_BACKUP" -eq 1 ]; then
            backup_file "$dst" || die "Backup impossible: $rel"
          fi
          copy_file "$src" "$dst" || die "Copie échouée vers $dst"
          break
          ;;
        B)
          backup_file "$dst" || die "Backup impossible"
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
            unset diff_cmd diff_output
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
  else
    if [ "$AUTO_MODE" -eq 1 ]; then
      echo "Skip (existant plus récent ou égal): $rel"
      continue
    fi
    echo
    echo "Existant est plus récent ou égal, ignorer par défaut: $rel"
    echo "  existant: $(human_time "$old_m"), $old_sz o"
    echo "  archive : $(human_time "$new_m"), $new_sz o"
    ans=$(menu_prompt "Choisir une action:" "$default_choice" \
      "R:Replace file" \
      "K:Keep existing" \
      "B:Backup then replace" \
      "Q:Quit")
    case "$ans" in
      R)
        if [ "$AUTO_BACKUP" -eq 1 ]; then
          backup_file "$dst" || die "Backup impossible: $rel"
        else
          printf "Créer un backup avant de remplacer ? [y/N] "
          read -r bb
          if [[ "$bb" =~ ^[yYoO]$ ]]; then
            backup_file "$dst" || die "Backup impossible: $rel"
          fi
        fi
        copy_file "$src" "$dst" || die "Copie échouée vers $dst"
        ;;
      B)
        backup_file "$dst" || die "Backup impossible: $rel"
        copy_file "$src" "$dst" || die "Copie échouée vers $dst"
        ;;
      Q)
        die "Interrompu par l’utilisateur."
        ;;
      *)
        echo "Conservé: $rel"
        ;;
    esac
  fi

done < <(find "$TMPDIR" -type f ! -xtype l -print0)

echo "Terminé."
