#!/usr/bin/env bash
# smcompress.sh — compression sélective avec manifeste identitaire et filtrage temporel
# Usage: smcompress.sh [-C BASE] [-o ARCHIVE] [--identity CODE]
#                      [--manifest PATH] [--scope SPEC]... [--compress MODE]
#                      [--verbose] [--no-stat]
#                      [--operation MODE] [--exclude PATH]...
#                      [--cache-clean] [--cache-repair] [--initialize] [--first-run]
#                      [--list-archives] [--registry-get ID]
#                      [--recursive-archive]
#                      [--dry-run] [paths...]
#  -C BASE        : répertoire racine pour la collecte (défaut: .)
#  -o, --output   : archive résultante (défaut: identity_<code>_smcompress_YYYYmmdd-HHMMSS.tar.gz)
#  --identity C   : codename identitaire (sinon user@host)
#  --manifest P   : manifeste cible (placeholders %IDENTITY% ou {identity} acceptés)
#  --scope SPEC   : fenêtre temporelle OU tag de configuration
#                   • Temps: 30MIN, 6HR, 2DAY, -, <day:-yesterday>...-<day:-today>...
#                   • Tags: toggle:PATH, hidden:PATH, not-hidden:PATH, sandbox:PATH, priority:PATH
#                   • Orthogonal: --scope configure WHAT, --compress filtre WHEN
#  --no-scope [PATH] : sans argument: désactive complètement le système de scope
#                      avec PATH: exclut ce chemin du scope (équivalent à --scope hidden:PATH)
#                      Peut être combiné avec --scope pour un contrôle précis
#  --compress MODE: auto|ALL|YR|MTH|DAY|HR|MIN (contrôle la plage d'archive)
#  --verbose       : active les journaux détaillés (INFO/WARN) sur les phases sensibles
#  --no-stat       : désactive les statistiques de durée (ignoré si --verbose absent)
#  --operation OP : auto|new-user|new-server|new-manifest|fork|copy|mirror
#  --exclude P    : exclut un fichier ou répertoire (option répétable)
#  --include P    : force l’inclusion d’un fichier ou répertoire (option répétable)
#  --cache-clean  : supprime les squelettes (SM_SKELETON*.tsv) avant traitement
#  --cache-repair : reconstruit et vérifie les squelettes avant la collecte
#  --cache-exclude-config P : motifs à exclure du squelette (défaut: SM_SKELETON_EXCLUDE.conf)
#  --initialize   : initialisation complète (force première collecte, archive core-only)
#  --first-run    : purge manifeste/squelette après confirmation puis lance une initialisation complète
#  --reset-generation : remet à zéro le compteur d'archives de l'identité (confirmation requise)
#  --list-archives : affiche le registre des archives anonymes (mode sans --identity)
#  --recursive-archive : inclut les archives (*.tar, *.tar.gz, …) dans l’archive finale (exclues par défaut)
#  --dry-run      : simulation complète sans écriture
#  paths...       : chemins explicites à inclure (relatifs ou absolus)

set -o pipefail
IFS=$'\n\t'

# Source scope tag system
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ -f "$SCRIPT_DIR/smcompress_scope_tags.sh" ]]; then
  source "$SCRIPT_DIR/smcompress_scope_tags.sh"
else
  echo "[warn] Scope tag system not found: $SCRIPT_DIR/smcompress_scope_tags.sh" >&2
fi

# Source QDL engine for symlink quantum leap detection
QDL_ENGINE="${SCRIPT_DIR}/CORE/qdl_engine.3src"
if [[ ! -f "$QDL_ENGINE" ]]; then
  # Try parent directory
  QDL_ENGINE="${SCRIPT_DIR}/../CORE/qdl_engine.3src"
fi

if [[ -f "$QDL_ENGINE" ]]; then
  source "$QDL_ENGINE"
  # Initialize QDL context for smcompress workflow
  if command -v qdl_init_context &>/dev/null; then
    WORKFLOW="smcompress" qdl_init_context
    echo "[qdl] Quantum Detection Language engine loaded (smcompress workflow)" >&2
  fi
else
  echo "[warn] QDL engine not found - symlink quantum leap detection limited" >&2
  echo "[warn] Searched: ${SCRIPT_DIR}/CORE/qdl_engine.3src and ${SCRIPT_DIR}/../CORE/qdl_engine.3src" >&2
fi

BASE_DIR="."
OUTPUT_NAME=""
IDENTITY_OVERRIDE=""
MANIFEST_CUSTOM=""
SCOPE_SPEC=""
NO_SCOPE_DISABLE_ALL=0
declare -a NO_SCOPE_PATHS=()
OPERATION="auto"
DRY_RUN=0
CACHE_CLEAN=0
CACHE_REPAIR=0
USE_CACHE=1
FIRST_RUN=0
INITIALIZE=0
CACHE_EXCLUDE_CONFIG=""
SKELETON_EXCLUDE_CONFIG_DEFAULT="SM_SKELETON_EXCLUDE.conf"
declare -a SKELETON_EXCLUDE_DEFAULTS=("*backup_*" "rollback_")
declare -a SKELETON_EXCLUDE_PATTERNS=()
SKELETON_EXCLUDE_CONFIG_PATH=""
RESET_GENERATION=0
RESET_GENERATION_CONFIRMED=0
RESET_GENERATION_APPLIED=0
RESET_GENERATION_PREVIOUS=0
MANIFEST_FORWARD_INTERVAL=300
SCOPE_CONFIG_RELATIVE="SM_SCOPE_CONFIG.human@machine"
SCOPE_CONFIG_PATH=""
COMPRESS_REQUESTED_MODE="AUTO"
COMPRESS_MODE="auto"
COMPRESS_EFFECTIVE_MODE="SCOPE"
COMPRESS_REQUESTED_SPAN=0
FAST_ARCHIVE_REQUESTED=0
FAST_ARCHIVE_MODE=0
FAST_INITIALIZE_MODE=0
VERBOSE=0
NO_STATS=0
FAST_SCAN_SECONDS=0
FULL_SCAN_SECONDS=0
FAST_SCAN_START=0
FULL_SCAN_START=0
FAST_STATS_TOTAL=0
FULL_STATS_TOTAL=0
FAST_STATS_RUNS=0
FULL_STATS_RUNS=0
PENDING_INCOMPLETE_ARCHIVE=0
declare -a FAST_PENDING_ENTRIES=()
SCOPE_LAST_TAG=""
SCOPE_LAST_ARCHIVE_REL=""
SCOPE_LAST_SCOPE_SPEC=""
declare -a FAST_PENDING_FILES=()
IDENTITY_EXPLICIT=0
LIST_ARCHIVES=0
ANON_ARCHIVE_MODE=0
ARCHIVE_REGISTRY_ROOT=".smarchives"
ARCHIVE_REGISTRY_REL=""
ARCHIVE_REGISTRY_PATH=""
ARCHIVE_IDENTITY_DIR_REL=""
ARCHIVE_STORE_REL=""
ARCHIVE_STORE_PATH=""
ARCHIVE_DIVERGENCE=0
ARCHIVE_VERSION=0
PAYLOAD_SIGNATURE=""
PREV_PAYLOAD_SIG=""
PREV_ARCHIVE_REL=""
ANON_ORIGIN_REL=""
PROMOTE_ID=""
REGISTRY_GET_ID=""
HYDRATE_TEMP_DIR=""
HYDRATE_ROOT=""
ARCHIVE_IDENTITY_REL=""
STATE_CURRENT_OPERATION="compress"

SOURCE_MANIFEST_PATH=""
MANIFEST_RELATIVE=""
TARGET_MANIFEST_PATH=""
FULL_MANIFEST_RELATIVE=""
FULL_MANIFEST_TARGET_PATH=""
FORCE_FIRST_RUN=0
COPY_TO_SOURCE=0
MIRROR_TO_SOURCE=0
STAGE_PROMOTION=0
PROMOTE_TARGET=""
PROMOTE_SOURCE_REL=""
PROMOTE_ANON_REL=""

current_user=$(id -un 2>/dev/null || whoami || echo unknown)
current_host=$(hostname -f 2>/dev/null || hostname || echo unknown)
IDENTITY_DEFAULT="SM"
IDENTITY_INPUT="$IDENTITY_DEFAULT"
IDENTITY_TAG=""
DEFAULT_MANIFEST_NAME=""
DEFAULT_FULL_MANIFEST_NAME=""
DEFAULT_CACHE_NAME=""
DEFAULT_SCOPE_LOG_NAME=""
STATE_BASENAME=""
MODEL_TAG=""
USER_HOST_TAG=""

STATE_FILE=""
STATE_LAST_OPERATION=""
STATE_LAST_TIMESTAMP=""
STATE_BOOTSTRAP_PENDING=0
STATE_DIVERGENCE=0
STATE_VERSION=0

SCOPE_SECONDS=0
CUTOFF=0

declare -A STATE_SIZE
declare -A STATE_HASH
declare -A STATE_MTIME

declare -A UPDATED_SIZE
declare -A UPDATED_HASH
declare -A UPDATED_MTIME
declare -A UPDATED_MD5
TOTAL_SELECTED_BYTES=0
TOTAL_ARCHIVE_BYTES=0
CACHE_RELATIVE=""
CACHE_TARGET_PATH=""
CACHE_DRY_RELATIVE=""
CACHE_DRY_TARGET_PATH=""
MANIFEST_DRY_RELATIVE=""
MANIFEST_DRY_TARGET_PATH=""
FULL_MANIFEST_DRY_RELATIVE=""
FULL_MANIFEST_DRY_TARGET_PATH=""
SCOPE_LOG_RELATIVE=""
SCOPE_LOG_TARGET_PATH=""
SCOPE_LOG_DRY_RELATIVE=""
SCOPE_LOG_DRY_TARGET_PATH=""
SIMULATION_REF_PATH=""
SIMULATION_REF_SOURCE=""
SIMULATION_REF_TIMESTAMP=0
SIMULATION_AGE=0
SIMULATION_STALE=0
SIMULATION_RATIO=0
WARM_INIT=0
DIVERGENCE_INDEX=0
DIVERGENCE_NEXT=0
DIVERGENCE_INCREMENT_PENDING=0
VERSION_INDEX=0
VERSION_NEXT=0
VERSION_INCREMENT_PENDING=0
GENERATION_INDEX=0
GENERATION_NEXT=0
GENERATION_INCREMENT_PENDING=0
declare -a SCOPE_SPECS=()
declare -a SCOPE_STARTS=()
declare -a SCOPE_ENDS=()
SCOPE_REF_SECONDS=86400
SCOPE_HAS_WINDOWS=0
SCOPE_WINDOW_MIN=0
SCOPE_WINDOW_MAX=0
ARCHIVE_WINDOW_MIN=0
ARCHIVE_WINDOW_MAX=0
ARCHIVE_WINDOW_ACTIVE=0
ARCHIVE_WINDOW_OVERRIDE=0
SCOPE_TOTAL_SPAN=0
declare -A CACHE_HASH_PREV=()
declare -A CACHE_MTIME_PREV
declare -A CACHE_COUNT_PREV
declare -A CACHE_HASH_NEW
declare -A CACHE_MTIME_NEW
declare -A CACHE_COUNT_NEW
declare -A CACHE_PRUNE_SET
declare -a CACHE_PRUNE_LIST
declare -A DIR_LINES
declare -A DIR_MAX_MTIME
declare -A DIR_COUNT
declare -A CACHE_STATUS
declare -A SKIP_REASON
declare -a EXCLUDE_LIST
declare -a EXCLUDE_DIRS
declare -a CORE_MISSING=()
STAGE_DIR=""
STAGE_NAME=""
declare -a STAGE_TRANSFORM_OPTS=()
CORE_SCOPE_REQUESTED=0
CORE_ONLY_MODE=0
INCLUDE_RECURSIVE_ARCHIVE=0
declare -a INCLUDE_LIST=()
declare -a INCLUDE_DIRS=()
declare -a INCLUDE_FILES=()
declare -A INCLUDE_DIR_SET=()
declare -A INCLUDE_FILE_SET=()
DEFAULT_INCLUDE_DIRS=(CORE DOCS SPOKES)
declare -a NX_INCLUDE_DIRS=()
declare -a SCOPE_SKIP_LOG=()

is_nxmot_name(){
  local name="$1"
  [[ "$name" =~ ^([0-9]+)([A-Za-z]+(-[A-Za-z]+)*)$ ]] || return 1
  local count="${BASH_REMATCH[1]:-}"
  local tail="${BASH_REMATCH[2]:-}"
  local letters="${tail//-/}"
  (( count > 0 )) || return 1
  (( ${#letters} == count )) || return 1
  return 0
}

detect_nxmot_dirs(){
  NX_INCLUDE_DIRS=()
  [ -d "$BASE_ABS" ] || return
  local entry name
  while IFS= read -r -d '' entry; do
    name="${entry##*/}"
    if is_nxmot_name "$name"; then
      NX_INCLUDE_DIRS+=("$name")
    fi
  done < <(find "$BASE_ABS" -mindepth 1 -maxdepth 1 -type d -print0 2>/dev/null)
}

trim_whitespace(){
  local value="$1"
  while [[ "$value" == ' '* ]]; do
    value="${value# }"
  done
  while [[ "$value" == $'\t'* ]]; do
    value="${value#$'\t'}"
  done
  while [[ "$value" == *' ' ]]; do
    value="${value% }"
  done
  while [[ "$value" == *$'\t' ]]; do
    value="${value%$'\t'}"
  done
  printf '%s\n' "$value"
}

load_skeleton_exclude_patterns(){
  local config_input="$1"
  local path line trimmed
  SKELETON_EXCLUDE_PATTERNS=()
  if [ -n "$config_input" ]; then
    if [[ "$config_input" == /* ]]; then
      path="$config_input"
    else
      path="$BASE_ABS/$config_input"
    fi
  else
    path="$BASE_ABS/$SKELETON_EXCLUDE_CONFIG_DEFAULT"
  fi
  SKELETON_EXCLUDE_CONFIG_PATH="$path"
  if [ -f "$path" ]; then
    while IFS= read -r line || [ -n "$line" ]; do
      line=${line%%$'\r'}
      trimmed="${line%%#*}"
      trimmed=$(trim_whitespace "$trimmed")
      [ -n "$trimmed" ] && SKELETON_EXCLUDE_PATTERNS+=("$trimmed")
    done < "$path"
  fi
  if [ ${#SKELETON_EXCLUDE_PATTERNS[@]} -eq 0 ]; then
    SKELETON_EXCLUDE_PATTERNS=("${SKELETON_EXCLUDE_DEFAULTS[@]}")
  fi
}

skeleton_path_excluded(){
  local rel="$1" pattern
  for pattern in "${SKELETON_EXCLUDE_PATTERNS[@]}"; do
    [ -n "$pattern" ] || continue
    if [[ "$pattern" == *'*'* || "$pattern" == *'?'* || "$pattern" == *'['* ]]; then
      if [[ "$rel" == $pattern ]]; then
        return 0
      fi
    else
      if [[ "$rel" == *"$pattern"* ]]; then
        return 0
      fi
    fi
  done
  return 1
}

next_manifest_slot(){
  local base_ts="${1:-$(date +%s)}"
  local interval="${MANIFEST_FORWARD_INTERVAL:-0}"
  if [ -z "$interval" ] || [ "$interval" -le 0 ]; then
    interval=300
  fi
  local slot=$(( ( (base_ts + interval - 1) / interval ) * interval ))
  if [ "$slot" -le "$base_ts" ]; then
    slot=$((slot + interval))
  fi
  echo "$slot"
}

align_manifest_timestamp(){
  local rel="$1" label="${2:-manifeste}"
  [ -n "$rel" ] || return
  local path="$BASE_ABS/$rel"
  [ -f "$path" ] || return
  local now
  now=$(date +%s)
  local slot
  slot=$(next_manifest_slot "$now")
  case "$slot" in
    ''|*[!0-9]*) return;;
  esac
  if touch -d "@$slot" "$path" 2>/dev/null; then
    UPDATED_MTIME["$rel"]="$slot"
    if [ -n "${STATE_MTIME[$rel]+x}" ]; then
      STATE_MTIME["$rel"]="$slot"
    fi
    local human_ts
    human_ts=$(date -d "@$slot" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date -r "$slot" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo "$slot")
    local delta=$((slot - now))
    info "$label horodaté à $human_ts (avance +${delta}s)"
  else
    info "Impossible d'ajuster l'horodatage ($label): $rel"
  fi
}

ensure_scope_config(){
  [ -n "${SCOPE_CONFIG_PATH:-}" ] || return
  if [ -f "$SCOPE_CONFIG_PATH" ]; then
    return
  fi
  mkdir -p -- "$(dirname -- "$SCOPE_CONFIG_PATH")" 2>/dev/null || die "Impossible de créer $(dirname -- "$SCOPE_CONFIG_PATH")"
  cat <<'EOF' > "$SCOPE_CONFIG_PATH"
# SM_SCOPE_CONFIG.human@machine
# -----------------------------------------------------------------------------
# Ce fichier sert de point de rencontre entre l’intention humaine et la couche
# machine pour la gestion des plages --scope / --compress.
#
# Convention générale :
#   - Les blocs HUMAN_* sont des descriptions libres, lisibles par les humains.
#   - Les blocs MACHINE_* sont strictement structurés pour être parsés.
#   - Toute ligne débutant par "#" est ignorée par les parsers.
#   - Les clés machine utilisent snake_case, les valeurs restent ASCII.
#
# -----------------------------------------------------------------------------

HUMAN_SUMMARY:
  - Objet : documenter les fenêtres de collecte (scope), les ajustements manuels
    et l’état d’avancement des archives rapides vs complètes.
  - Mode d’édition : libre (texte court par puces), mais conserver des phrases
    concises pour faciliter le diff.

HUMAN_SCOPE_LOG:
  - Exemples :
      * 2025-11-06 13:27  --scope 1MIN  (archive rapide test + validation à suivre)
      * 2025-11-06 14:15  --scope 6HR   (couverture complète après purge)
  - Utiliser UTC ou préciser le fuseau en suffixe.
  - Optionnel : indiquer le hash de l’archive produite ou le chemin final.

HUMAN_NOTES:
  - Points d’attention retrouvés lors des audits (fichiers “forgotten”,
    exclusions volontairement maintenues, retours en arrière de mtime, etc.).
  - Préfigurer ici les décisions (ex. “attendre la reconstruction de utils/”).

# -----------------------------------------------------------------------------
# Section machine : format strict, destinée au parsing automatisé.
# Chaque bloc MACHINE_* doit être syntaxiquement correct.
# -----------------------------------------------------------------------------

MACHINE_META:
  version: 1
  manifest_forward_interval_sec: 300
  trusted_scan_epoch: 0
  pending_incomplete_archive: 0

MACHINE_SCOPE_WINDOWS:
  # Chaque entrée décrit une fenêtre effectivement scannée.
  # start / end : epoch en secondes.
  # tag         : identifiant unique (permet de relier à HUMAN_SCOPE_LOG).
  # status      : scanned|pending|forgotten
  # compress_requested / compress_effective : valeurs de --compress (AUTO, ALL, etc.)
  #
  # Exemple :
  # - tag: scope-20251106-1327
  #   start: 1730890020
  #   end:   1730890080
  #   status: scanned
  #   compress_requested: MIN
  #   compress_effective: SCOPE
  #   archive_path: cam@spark.explorez.ca_SM_SM_5_SM_SMART_20251106-132705.tar.gz
# MACHINE_SCOPE_WINDOWS_END

MACHINE_FORGOTTEN_PATHS:

MACHINE_PENDING_ACTIONS:

MACHINE_STATS:
  fast_total_seconds: 0
  full_total_seconds: 0
  fast_runs: 0
  full_runs: 0
  fast_pending_paths: []

# -----------------------------------------------------------------------------
# FIN DU FICHIER – ajouter vos notes humaines en bas si besoin, en gardant
# les sections machine regroupées pour faciliter le parsing.
EOF
  info "Fichier de configuration scopes initialisé: ${SCOPE_CONFIG_PATH:-}"
}

scope_config_record_window(){
  [ "$DRY_RUN" -eq 0 ] || return
  [ -n "${SCOPE_CONFIG_PATH:-}" ] || return
  [ -n "${SCOPE_WINDOW_MIN:-}" ] || return
  [ -n "${SCOPE_WINDOW_MAX:-}" ] || return
  if ! command -v python3 >/dev/null 2>&1; then
    info "Impossible d'actualiser ${SCOPE_CONFIG_RELATIVE:-}: python3 absent"
    return
  fi
  local start_epoch="$SCOPE_WINDOW_MIN"
  local end_epoch="$SCOPE_WINDOW_MAX"
  if [ "$end_epoch" -lt "$start_epoch" ]; then
    return
  fi
  local now_epoch
  now_epoch=$(date +%s)
  local tag
  tag="scope-$(date '+%Y%m%d-%H%M%S')"
  SCOPE_LAST_TAG="$tag"
  local archive_rel
  if [[ "$OUTPUT_PATH" == "$BASE_ABS"/* ]]; then
    archive_rel="${OUTPUT_PATH:-}"
    archive_rel="${archive_rel#"$BASE_ABS"/}"
  else
    archive_rel="$OUTPUT_PATH"
  fi
  SCOPE_LAST_ARCHIVE_REL="$archive_rel"
  local scope_spec_value="$SCOPE_SPEC"
  [ -n "$scope_spec_value" ] || scope_spec_value="-"
  local scope_spec_escaped
  scope_spec_escaped=$(printf '%s' "$scope_spec_value" | sed 's/"/\\"/g')
  SCOPE_LAST_SCOPE_SPEC="$scope_spec_value"
  local compress_requested="${COMPRESS_REQUESTED_MODE:-AUTO}"
  local compress_effective="${COMPRESS_EFFECTIVE_MODE:-SCOPE}"
  local block
  block=$(cat <<EOF
  - tag: $tag
    start: $start_epoch
    end: $end_epoch
    status: scanned
    scope_spec: "$scope_spec_escaped"
    compress_requested: "$compress_requested"
    compress_effective: "$compress_effective"
    archive_path: "$archive_rel"
    recorded_epoch: $now_epoch
EOF
)
  vinfo "Journalisation de la fenêtre --scope (${tag:-}) dans ${SCOPE_CONFIG_RELATIVE:-}"
  SCOPE_CONFIG_TAG="$tag" \
  SCOPE_CONFIG_BLOCK="$block" \
  SCOPE_CONFIG_PATH="$SCOPE_CONFIG_PATH" \
  python3 <<'PY'
import os, pathlib, sys
path = pathlib.Path(os.environ["SCOPE_CONFIG_PATH"])
marker = "# MACHINE_SCOPE_WINDOWS_END"
block = os.environ["SCOPE_CONFIG_BLOCK"].rstrip("\n")
tag = os.environ["SCOPE_CONFIG_TAG"]
if not path.exists():
    sys.exit(0)
text = path.read_text()
if tag in text:
    print(f"[info] Fenêtre déjà consignée dans {path.name}: {tag}")
    sys.exit(0)
if marker not in text:
    text += "\n" + marker + "\n"
idx = text.index(marker)
insertion = block + "\n"
# assurer un saut de ligne avant le bloc si nécessaire
if idx > 0 and text[idx-1] != "\n":
    insertion = "\n" + insertion
text = text[:idx] + insertion + text[idx:]
path.write_text(text)
print(f"[info] Fenêtre scope enregistrée ({tag}) dans {path.name}")
PY
}

evaluate_compress_policy(){
  FAST_ARCHIVE_REQUESTED=0
  local mode="${COMPRESS_MODE:-auto}"
  local mode_lower="${mode,,}"
  local requested="${COMPRESS_REQUESTED_MODE:-AUTO}"
  if [ -z "$mode_lower" ] || [ "$mode_lower" = "auto" ]; then
    COMPRESS_MODE="auto"
    COMPRESS_REQUESTED_MODE="AUTO"
    COMPRESS_EFFECTIVE_MODE="SCOPE"
    COMPRESS_REQUESTED_SPAN=0
    FAST_ARCHIVE_REQUESTED=0
    return
  fi
  local target_secs
  target_secs=$(compress_mode_seconds "$mode_lower")
  if [ "$target_secs" -eq -2 ]; then
    info "Mode --compress=${requested:-} inconnu, retour en auto."
    COMPRESS_MODE="auto"
    COMPRESS_REQUESTED_MODE="AUTO"
    COMPRESS_EFFECTIVE_MODE="SCOPE"
    COMPRESS_REQUESTED_SPAN=0
    FAST_ARCHIVE_REQUESTED=0
    return
  fi
  FAST_ARCHIVE_REQUESTED=1
  COMPRESS_REQUESTED_SPAN="$target_secs"
  local human_span
  human_span=$(human_duration "$SCOPE_TOTAL_SPAN")
  if [ "$target_secs" -gt 0 ]; then
    local human_target
    human_target=$(human_duration "$target_secs")
    if [ "$SCOPE_TOTAL_SPAN" -gt 0 ] && [ "$SCOPE_TOTAL_SPAN" -lt "$target_secs" ]; then
      info "--compress=${requested:-} (${human_target:-}) dépasse la fenêtre scannée (${human_span:-}); réduction à la fenêtre actuelle."
    else
      info "--compress=${requested:-} (${human_target:-}) enregistré (limite actuelle: fenêtre scannée)."
    fi
  elif [ "$target_secs" -eq -1 ]; then
    info "--compress=${requested:-} (ALL) enregistré — archive limitée à la fenêtre scannée tant que le mode ALL n'est pas spécialisé."
    COMPRESS_REQUESTED_SPAN=0
  else
    # target 0 => auto, déjà géré
    :
  fi
  COMPRESS_EFFECTIVE_MODE="SCOPE"
}

scope_config_set_pending(){
  local value="$1"
  [ -n "${SCOPE_CONFIG_PATH:-}" ] || return
  if ! command -v python3 >/dev/null 2>&1; then
    return
  fi
  SCOPE_CONFIG_PENDING_VALUE="$value" \
  SCOPE_CONFIG_PATH="$SCOPE_CONFIG_PATH" \
  python3 <<'PY'
import os, pathlib, sys
path = pathlib.Path(os.environ["SCOPE_CONFIG_PATH"])
value = os.environ.get("SCOPE_CONFIG_PENDING_VALUE")
if not path.exists():
    sys.exit(0)
text = path.read_text()
target = "pending_incomplete_archive:"
lines = text.splitlines()
for idx, line in enumerate(lines):
    stripped = line.lstrip()
    if stripped.startswith(target):
        indent = line[:len(line)-len(stripped)]
        lines[idx] = f"{indent}{target} {value}"
        break
else:
    sys.exit(0)
newline = "\n"
path.write_text(newline.join(lines) + (newline if text.endswith(newline) else ""))
PY
}

scope_log_add(){
  local reason="$1" path="$2"
  [ -z "$path" ] && return
  SCOPE_SKIP_LOG+=("$reason	$path")
}

load_previous_archive_metadata(){
  PREV_ARCHIVE_REL=""
  PREV_PAYLOAD_SIG=""
  [ -n "${ARCHIVE_REGISTRY_PATH:-}" ] || return
  [ -f "$ARCHIVE_REGISTRY_PATH" ] || return
  local meta
  meta=$(ARCHIVE_REGISTRY_PATH="$ARCHIVE_REGISTRY_PATH" python3 <<'PY'
import json, os
path = os.environ["ARCHIVE_REGISTRY_PATH"]
last = None
if os.path.exists(path):
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if not line:
                continue
            try:
                last = json.loads(line)
            except json.JSONDecodeError:
                continue
if last is None:
    print()
else:
    print("{}\t{}".format(last.get('path',''), last.get('payload_sig','')))
PY
  )
  meta=${meta:-}
  meta=${meta//$'\r'/}
  if [ -n "$meta" ]; then
    IFS=$'\t' read -r PREV_ARCHIVE_REL PREV_PAYLOAD_SIG <<<"$meta"
  fi
}

extract_archive_build_nav(){
  local archive="$1"
  [ -f "$archive" ] || die "Archive introuvable: $archive"
  cleanup_hydrate
  HYDRATE_TEMP_DIR=$(mktemp -d "$BASE_ABS/.hydrate.XXXXXX") || die "Impossible de créer un espace temporaire"
  tar -xzf "$archive" -C "$HYDRATE_TEMP_DIR" || {
    cleanup_hydrate
    die "Extraction impossible pour $archive"
  }
  HYDRATE_ROOT="$HYDRATE_TEMP_DIR/build_nav"
  [ -d "$HYDRATE_ROOT" ] || {
    cleanup_hydrate
    die "Archive $archive ne contient pas build_nav/"
  }
}

cleanup_hydrate(){
  if [ -n "${HYDRATE_TEMP_DIR:-}" ] && [ -d "$HYDRATE_TEMP_DIR" ]; then
    rm -rf "$HYDRATE_TEMP_DIR"
  fi
  HYDRATE_TEMP_DIR=""
  HYDRATE_ROOT=""
}

hydrate_copy_file(){
  local rel="$1" dest="$2" label="${3:-$rel}"
  [ -n "${HYDRATE_ROOT:-}" ] || die "hydrate_copy_file: aucune archive extraite"
  local src="$HYDRATE_ROOT/$rel"
  if [ -f "$src" ]; then
    mkdir -p -- "$(dirname -- "$dest")"
    cp -a -- "$src" "$dest"
    info "[hydrate] ${label:-} restauré."
  else
    info "[hydrate] ${label:-} absent de l'archive."
  fi
}

registry_print_entry(){
  local target="$1"
  [ -n "$target" ] || die "--registry-get requiert un identifiant"
  ensure_archive_registry
  [ -f "$ARCHIVE_REGISTRY_PATH" ] || die "Aucun registre d'archive pour $IDENTITY_TAG"
  ARCHIVE_REGISTRY_PATH="$ARCHIVE_REGISTRY_PATH" \
  REGISTRY_GET_ID="$target" \
  python3 <<'PY'
import json, os, sys
path = os.environ["ARCHIVE_REGISTRY_PATH"]
target = os.environ["REGISTRY_GET_ID"]
found = None
if os.path.exists(path):
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if not line:
                continue
            try:
                entry = json.loads(line)
            except json.JSONDecodeError:
                continue
            if entry.get("id") == target:
                found = entry
                break
if found is None:
    print(f"[info] Aucune entrée trouvée pour {target}.")
    sys.exit(0)
print(json.dumps(found, ensure_ascii=False))
PY
  exit 0
}

perform_promotion(){
  [ -n "$PROMOTE_ID" ] || die "--operation promote requiert --promote-id"
  ensure_archive_registry
  [ -f "$ARCHIVE_REGISTRY_PATH" ] || die "Aucun registre d'archive pour $IDENTITY_TAG"

  # Crownstrand AC coherence verification before promotion (GAP-5)
  if type verify_coherence_before_archive >/dev/null 2>&1 && [ "${SM_COHERENCE_CHECK:-1}" = "1" ]; then
    info "[promote] Vérification de la cohérence Crownstrand AC..."
    if ! verify_coherence_before_archive "${SM_COHERENCE_THRESHOLD:-0.75}"; then
      die "Promotion annulée: cohérence insuffisante"
    fi
  fi

  info "[promote] Recherche de l'archive ${PROMOTE_ID}..."
  local entry
  entry=$(PROMOTE_ID="$PROMOTE_ID" ARCHIVE_REGISTRY_PATH="$ARCHIVE_REGISTRY_PATH" python3 <<'PY'
import json, os, sys
target = os.environ["PROMOTE_ID"]
path = os.environ["ARCHIVE_REGISTRY_PATH"]
if not os.path.exists(path):
    sys.exit(0)
with open(path, encoding="utf-8") as fh:
    for line in fh:
        line = line.strip()
        if not line:
            continue
        try:
            entry = json.loads(line)
        except json.JSONDecodeError:
            continue
        if entry.get("id") == target:
            anon_path = entry.get("path", "")
            id_path = entry.get("identity_path", "")
            gen = entry.get("generation", 0)
            div = entry.get("divergence", 0)
            ver = entry.get("version", 0)
            payload = entry.get("payload_sig", "")
            print(f"{anon_path}\t{id_path}\t{gen}\t{div}\t{ver}\t{payload}")
            sys.exit(0)
sys.exit(0)
PY
  )
  entry=${entry:-}
  entry=${entry//$'\r'/}
  [ -n "$entry" ] || die "Archive $PROMOTE_ID introuvable dans le registre"

  local anon_rel id_rel entry_gen entry_div entry_ver entry_sig
  IFS=$'\t' read -r anon_rel id_rel entry_gen entry_div entry_ver entry_sig <<<"$entry"
  local promoted_archive="${BASE_ABS}/${id_rel:-$anon_rel}"

  [ -f "$promoted_archive" ] || die "Archive physique introuvable: $promoted_archive"

  info "[promote] Archive trouvée: gen=$entry_gen div=$entry_div ver=$entry_ver"

  # Find current mainline archive (same generation, div=0, highest version)
  local mainline_entry
  mainline_entry=$(ENTRY_GEN="$entry_gen" ARCHIVE_REGISTRY_PATH="$ARCHIVE_REGISTRY_PATH" python3 <<'PY'
import json, os, sys
target_gen = int(os.environ["ENTRY_GEN"])
path = os.environ["ARCHIVE_REGISTRY_PATH"]
mainline = None
max_ver = -1
if os.path.exists(path):
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if not line:
                continue
            try:
                entry = json.loads(line)
            except json.JSONDecodeError:
                continue
            if entry.get("generation", 0) == target_gen and entry.get("divergence", 0) == 0:
                ver = entry.get("version", 0)
                if ver > max_ver:
                    max_ver = ver
                    mainline = entry
if mainline:
    anon_path = mainline.get("path", "")
    id_path = mainline.get("identity_path", "")
    gen = mainline.get("generation", 0)
    div = mainline.get("divergence", 0)
    ver = mainline.get("version", 0)
    payload = mainline.get("payload_sig", "")
    print(f"{anon_path}\t{id_path}\t{gen}\t{div}\t{ver}\t{payload}")
sys.exit(0)
PY
  )
  mainline_entry=${mainline_entry:-}
  mainline_entry=${mainline_entry//$'\r'/}

  # Create temporary workspace for promotion
  local promote_workspace
  promote_workspace=$(mktemp -d "$BASE_ABS/.smpromotion.XXXXXX")
  trap "rm -rf '$promote_workspace'" EXIT

  local promoted_extract="$promote_workspace/promoted"
  local mainline_extract="$promote_workspace/mainline"
  local merged_dir="$promote_workspace/merged"

  mkdir -p "$promoted_extract" "$mainline_extract" "$merged_dir"

  # Extract promoted archive
  info "[promote] Extraction de l'archive promue..."
  tar -xzf "$promoted_archive" -C "$promoted_extract" || die "Échec extraction archive promue"

  local promoted_manifest="$promoted_extract/.smmanifest"
  [ -f "$promoted_manifest" ] || die "Manifest introuvable dans archive promue"

  # Extract mainline if exists
  local merge_needed=0
  if [ -n "$mainline_entry" ]; then
    local ml_anon ml_id ml_gen ml_div ml_ver ml_sig
    IFS=$'\t' read -r ml_anon ml_id ml_gen ml_div ml_ver ml_sig <<<"$mainline_entry"
    local mainline_archive="${BASE_ABS}/${ml_id:-$ml_anon}"

    if [ -f "$mainline_archive" ]; then
      info "[promote] Extraction de la ligne principale (gen=$ml_gen div=$ml_div ver=$ml_ver)..."
      tar -xzf "$mainline_archive" -C "$mainline_extract" || die "Échec extraction mainline"

      local mainline_manifest="$mainline_extract/.smmanifest"
      if [ -f "$mainline_manifest" ]; then
        merge_needed=1
      fi
    fi
  fi

  # Merge manifests
  if [ "$merge_needed" -eq 1 ]; then
    info "[promote] Fusion des manifestes..."

    # Detect conflicts using Python
    local conflicts_file="$promote_workspace/conflicts.txt"
    PROMOTED_MANIFEST="$promoted_manifest" \
    MAINLINE_MANIFEST="$mainline_manifest" \
    CONFLICTS_FILE="$conflicts_file" \
    python3 <<'PY'
import os, sys

promoted = os.environ["PROMOTED_MANIFEST"]
mainline = os.environ["MAINLINE_MANIFEST"]
conflicts_out = os.environ["CONFLICTS_FILE"]

# Parse manifests (format: checksum\tpath or path|||size|||checksum|||...)
def parse_manifest(path):
    entries = {}
    with open(path, encoding="utf-8") as fh:
        # Auto-detect separator
        sep = "\t"
        first_lines = []
        for _ in range(5):
            line = fh.readline()
            if line:
                first_lines.append(line)
                if "|||" in line and not line.strip().startswith("#"):
                    sep = "|||"
                    break
        fh.seek(0)  # Reset to beginning

        for line in fh:
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            parts = line.split(sep)
            if sep == "|||" and len(parts) >= 3:
                # Format: path|||size|||sha256|||...
                filepath = parts[0]
                checksum = parts[2] if len(parts) > 2 else ""
                entries[filepath] = checksum
            elif sep == "\t" and len(parts) >= 2:
                # Original format: path\tsize\tsha256\t...
                filepath = parts[0]
                checksum = parts[2] if len(parts) > 2 else parts[1]
                entries[filepath] = checksum
    return entries

promoted_files = parse_manifest(promoted)
mainline_files = parse_manifest(mainline)

# Detect conflicts: same path, different checksum
conflicts = []
for path in promoted_files:
    if path in mainline_files:
        if promoted_files[path] != mainline_files[path]:
            conflicts.append(f"{path}\t{mainline_files[path]}\t{promoted_files[path]}")

# Write conflicts
if conflicts:
    with open(conflicts_out, "w", encoding="utf-8") as fh:
        fh.write("# path\tmainline_checksum\tpromoted_checksum\n")
        for conflict in conflicts:
            fh.write(conflict + "\n")
    sys.exit(1)  # Signal conflicts detected
else:
    sys.exit(0)  # No conflicts
PY

    if [ $? -ne 0 ] && [ -f "$conflicts_file" ]; then
      local conflict_count
      conflict_count=$(grep -cv '^#' "$conflicts_file" || echo 0)

      if [ "$conflict_count" -gt 0 ]; then
        warn "⚠️  ${conflict_count:-0} conflit(s) détecté(s) lors de la fusion"
        warn "Fichiers en conflit:"
        grep -v '^#' "$conflicts_file" | awk -F'\t' '{print "  - " $1}' >&2

        echo ""
        echo "Options de résolution:"
        echo "  1) Utiliser la version promue (fork) pour tous les conflits"
        echo "  2) Utiliser la version mainline pour tous les conflits"
        echo "  3) Annuler la promotion"
        read -p "Votre choix [1-3]: " conflict_resolution

        case "$conflict_resolution" in
          1)
            info "[promote] Résolution: version promue prioritaire"
            ;;
          2)
            info "[promote] Résolution: version mainline prioritaire"
            # Copy mainline files over promoted for conflicts
            while IFS=$'\t' read -r path ml_sum prom_sum; do
              [[ "$path" =~ ^# ]] && continue
              local ml_file="$mainline_extract/$path"
              local merged_file="$merged_dir/$path"
              if [ -f "$ml_file" ]; then
                mkdir -p "$(dirname "$merged_file")"
                cp -a "$ml_file" "$merged_file"
              fi
            done < "$conflicts_file"
            ;;
          *)
            die "Promotion annulée par l'utilisateur"
            ;;
        esac
      fi
    fi

    # Merge: copy mainline first, then overlay promoted
    info "[promote] Copie de la ligne principale..."
    cp -a "$mainline_extract/"* "$merged_dir/" 2>/dev/null || true

    info "[promote] Application des changements promus..."
    cp -a "$promoted_extract/"* "$merged_dir/" 2>/dev/null || true

  else
    # No mainline, just use promoted directly
    info "[promote] Pas de ligne principale, utilisation de l'archive promue directement"
    cp -a "$promoted_extract/"* "$merged_dir/" 2>/dev/null || true
  fi

  # Create promoted archive at new generation
  local new_generation=$((entry_gen + 1))
  local new_timestamp
  new_timestamp=$(date '+%Y%m%d-%H%M%S')

  local promoted_archive_name
  if [ -n "$IDENTITY_TAG" ] && [ "$IDENTITY_TAG" != "ANONYMOUS" ]; then
    promoted_archive_name="archive-${IDENTITY_TAG}-${new_generation}.0.0-${new_timestamp}.tar.gz"
  else
    promoted_archive_name="archive-SM-${new_generation}.0.0-${new_timestamp}.tar.gz"
  fi

  local promoted_archive_path="$ARCHIVE_STORE_PATH/$promoted_archive_name"

  info "[promote] Création de l'archive promue: $promoted_archive_name"

  # Create archive from merged directory
  tar -czf "$promoted_archive_path" -C "$merged_dir" . || die "Échec création archive promue"

  # Register new archive
  info "[promote] Enregistrement de l'archive promue..."
  local prev_gen prev_div prev_ver
  prev_gen=$entry_gen
  prev_div=$entry_div
  prev_ver=$entry_ver

  GENERATION_INDEX=$new_generation
  DIVERGENCE_INDEX=0
  VERSION_INDEX=0

  append_archive_registry_entry "$promoted_archive_path"

  # Update state file
  STATE_BOOTSTRAP_PENDING=0
  STATE_FILE_WRITE "promote" "$MANIFEST_RELATIVE" "$OPERATION" "$GENERATION_INDEX" "$STATE_BOOTSTRAP_PENDING" "$DIVERGENCE_INDEX" "$VERSION_INDEX"

  info "✓ [promote] Promotion réussie!"
  info "  Archive source: gen=$prev_gen div=$prev_div ver=$prev_ver"
  info "  Nouvelle archive: gen=$GENERATION_INDEX div=$DIVERGENCE_INDEX ver=$VERSION_INDEX"
  info "  Chemin: $promoted_archive_name"

  exit 0
}

write_scope_log_file(){
  local outfile="$1"
  [ -n "$outfile" ] || return
  local count=${#SCOPE_SKIP_LOG[@]}
  if [ "$count" -le 0 ]; then
    rm -f "$outfile" 2>/dev/null || true
    return
  fi
  mkdir -p -- "$(dirname -- "$outfile")" 2>/dev/null || die "Impossible de créer $(dirname -- "$outfile")"
  local tmp
  tmp=$(mktemp_under_base smscope.XXXXXX)
  {
    printf '# reason\tpath\n'
    printf '%s\n' "${SCOPE_SKIP_LOG[@]}"
  } > "$tmp"
  commit_with_journal "$tmp" "$outfile"
}

ensure_archive_registry(){
  [ -n "${ARCHIVE_STORE_PATH:-}" ] || return
  mkdir -p -- "$ARCHIVE_STORE_PATH"
  local registry_dir
  registry_dir=$(dirname -- "$ARCHIVE_REGISTRY_PATH")
  mkdir -p -- "$registry_dir"
  if [ ! -f "$ARCHIVE_REGISTRY_PATH" ]; then
    : > "$ARCHIVE_REGISTRY_PATH"
  fi
}

append_archive_registry_entry(){
  local archive_path="$1"
  [ -n "${ARCHIVE_REGISTRY_PATH:-}" ] || return
  [ -f "$archive_path" ] || return
  ensure_archive_registry
  local rel_path="$archive_path"
  if [[ "$rel_path" == "$BASE_ABS/"* ]]; then
    rel_path="${rel_path#"$BASE_ABS"/}"
  fi
  local size sha epoch entry_id
  epoch=$(date +%s)
  size=$(stat -c %s "$archive_path" 2>/dev/null || stat -f %z "$archive_path" 2>/dev/null || echo 0)
  if command -v sha256sum >/dev/null 2>&1; then
    sha=$(sha256sum "$archive_path" | awk '{print $1}')
  elif command -v shasum >/dev/null 2>&1; then
    sha=$(shasum -a 256 "$archive_path" | awk '{print $1}')
  else
    sha=""
  fi
  entry_id="archive-${IDENTITY_TAG}-$(date '+%Y%m%d-%H%M%S')-$(printf '%06d' $RANDOM)"
  ARCHIVE_REGISTRY_PATH="$ARCHIVE_REGISTRY_PATH" \
  ARCHIVE_ENTRY_ID="$entry_id" \
  ARCHIVE_ENTRY_PATH="$rel_path" \
  ARCHIVE_ENTRY_SIZE="$size" \
  ARCHIVE_ENTRY_SHA="$sha" \
  ARCHIVE_ENTRY_GEN="$GENERATION_INDEX" \
  ARCHIVE_ENTRY_DIV="$ARCHIVE_DIVERGENCE" \
  ARCHIVE_ENTRY_VER="$ARCHIVE_VERSION" \
  ARCHIVE_ENTRY_EPOCH="$epoch" \
  ARCHIVE_ENTRY_OP="$STATE_CURRENT_OPERATION" \
  ARCHIVE_ENTRY_HOST="$USER_HOST_TAG" \
  ARCHIVE_ENTRY_PAYLOAD="$PAYLOAD_SIGNATURE" \
  ARCHIVE_ENTRY_IDENTITY="$ARCHIVE_IDENTITY_REL" \
  python3 <<'PY'
import json, os
path = os.environ["ARCHIVE_REGISTRY_PATH"]
entry = {
    "id": os.environ["ARCHIVE_ENTRY_ID"],
    "path": os.environ["ARCHIVE_ENTRY_PATH"],
    "size_bytes": int(os.environ.get("ARCHIVE_ENTRY_SIZE", "0") or 0),
    "sha256": os.environ.get("ARCHIVE_ENTRY_SHA", ""),
    "generation": int(os.environ.get("ARCHIVE_ENTRY_GEN", "0") or 0),
    "divergence": int(os.environ.get("ARCHIVE_ENTRY_DIV", "0") or 0),
    "version": int(os.environ.get("ARCHIVE_ENTRY_VER", "0") or 0),
    "created_epoch": int(os.environ.get("ARCHIVE_ENTRY_EPOCH", "0") or 0),
    "operation": os.environ.get("ARCHIVE_ENTRY_OP", "compress"),
    "host": os.environ.get("ARCHIVE_ENTRY_HOST", ""),
    "payload_sig": os.environ.get("ARCHIVE_ENTRY_PAYLOAD", ""),
    "identity_path": os.environ.get("ARCHIVE_ENTRY_IDENTITY", "")
}
with open(path, "a", encoding="utf-8") as fh:
    fh.write(json.dumps(entry, ensure_ascii=False) + "\n")
PY
  info "[registry] Archive consignée (${entry_id}) -> ${rel_path}"
}

list_archive_registry(){
  if [ -z "$ARCHIVE_REGISTRY_PATH" ]; then
    info "Aucun registre d'archive configuré pour cette identité."
    return
  fi
  ensure_archive_registry
  ARCHIVE_REGISTRY_PATH="$ARCHIVE_REGISTRY_PATH" \
  ARCHIVE_IDENTITY="$IDENTITY_TAG" \
  python3 <<'PY'
import json, os, sys, datetime
path = os.environ["ARCHIVE_REGISTRY_PATH"]
identity = os.environ.get("ARCHIVE_IDENTITY", "default")
entries = []
if os.path.exists(path):
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if not line:
                continue
            try:
                entries.append(json.loads(line))
            except json.JSONDecodeError:
                continue
if not entries:
    print(f"[info] Aucune archive enregistrée pour {identity}.")
    sys.exit(0)
entries.sort(key=lambda e: e.get("created_epoch", 0), reverse=True)
print(f"Archives anonymes pour {identity} ({len(entries)}):")
show = entries[:20]
for item in show:
    ts = item.get("created_epoch") or 0
    if ts:
        human = datetime.datetime.utcfromtimestamp(ts).strftime('%Y-%m-%d %H:%M:%SZ')
    else:
        human = 'n/d'
    gen = item.get("generation", 0)
    div = item.get("divergence", 0)
    ver = item.get("version", 0)
    size = item.get("size_bytes", '?')
    path_rel = item.get("path", '?')
    ident_rel = item.get("identity_path") or ''
    archive_id = item.get("id", 'n/a')
    if ident_rel:
        print(f"  - {archive_id} | gen {gen}.{div}.{ver} | {human} | size {size} | anon {path_rel} -> id {ident_rel}")
    else:
        print(f"  - {archive_id} | gen {gen}.{div}.{ver} | {human} | size {size} | {path_rel}")
if len(entries) > len(show):
    print(f"  ... {len(entries) - len(show)} autres archives enregistrées")
PY
}

declare -A REPAIR_HASH
declare -A REPAIR_MTIME
declare -A REPAIR_COUNT

register_skip(){
  local key
  for key in "$@"; do
    [ -n "$key" ] && SKIP_PATHS["$key"]=1
  done
}

register_skip_reason(){
  local path="$1" reason="$2"
  if [ -n "$path" ]; then
    SKIP_REASON["$path"]="$reason"
    register_skip "$path"
  fi
}

add_exclude_dir(){
  local dir="$1"
  local reason="${2:-user-exclude}"
  local existing
  for existing in "${EXCLUDE_DIRS[@]}"; do
    if [ "$existing" = "$dir" ]; then
      return
    fi
  done
  EXCLUDE_DIRS+=("$dir")
  register_skip_reason "$dir" "$reason"
}

process_excludes(){
  local raw rel abs
  for raw in "${EXCLUDE_LIST[@]}"; do
    [ -z "$raw" ] && continue
    if [[ "$raw" == /* ]]; then
      case "$raw" in
        "$BASE_ABS"/*) rel="${raw#"$BASE_ABS"/}";;
        *) info "Exclusion ignorée (hors base): $raw"; continue;;
      esac
    else
      rel="$raw"
    fi
    rel=$(sanitize_rel_path "$rel") || { info "Exclusion invalide ignorée: $raw"; continue; }
    rel=${rel%/}
    abs="$BASE_ABS/$rel"
    if [ -d "$abs" ]; then
      add_exclude_dir "$rel" "user-exclude"
      info "Exclusion répertoire: $rel"
    elif [ -f "$abs" ]; then
      register_skip_reason "$rel" "user-exclude"
      info "Exclusion fichier: $rel"
    else
      register_skip_reason "$rel" "user-exclude"
      info "Exclusion anticipée: $rel"
    fi
  done
}

add_include_dir(){
  local dir="${1%/}"
  local reason="${2:-user-include}"
  [ -z "$dir" ] && return
  if [ -n "${INCLUDE_DIR_SET[$dir]+x}" ]; then
    return
  fi
  INCLUDE_DIRS+=("$dir")
  INCLUDE_DIR_SET["$dir"]=1
  if [ "$reason" != "default" ]; then
    info "Répertoire forcé (include): $dir"
  fi
}

add_include_file(){
  local file="$1"
  if [ -n "${INCLUDE_FILE_SET[$file]+x}" ]; then
    return
  fi
  INCLUDE_FILES+=("$file")
  INCLUDE_FILE_SET["$file"]=1
  info "Fichier forcé (include): $file"
}

process_includes(){
  local raw rel abs
  for raw in "${INCLUDE_LIST[@]}"; do
    [ -z "$raw" ] && continue
    if [[ "$raw" == /* ]]; then
      case "$raw" in
        "$BASE_ABS"/*) rel="${raw#"$BASE_ABS"/}";;
        *) info "Include ignoré (hors base): $raw"; continue;;
      esac
    else
      rel="$raw"
    fi
    rel=$(sanitize_rel_path "$rel") || { info "Include invalide ignoré: $raw"; continue; }
    rel=${rel%/}
    abs="$BASE_ABS/$rel"
    if [ -d "$abs" ]; then
      add_include_dir "$rel"
    elif [ -f "$abs" ]; then
      add_include_file "$rel"
    else
      info "Chemin --include absent: $rel"
    fi
  done
}

auto_exclude_build_nav(){
  local rel="build_nav"
  local already=0 dir
  for dir in "${EXCLUDE_DIRS[@]}"; do
    if [ "$dir" = "$rel" ]; then
      already=1
      break
    fi
  done
  add_exclude_dir "$rel" "program-obsolete"
  if [ "$already" -eq 0 ]; then
    info "Exclusion automatique: ${rel}/"
  fi
}

month_name_to_number(){
  local name="${1,,}"
  name=${name:0:3}
  case "$name" in
    jan) echo 1;;
    feb) echo 2;;
    mar) echo 3;;
    apr) echo 4;;
    may) echo 5;;
    jun) echo 6;;
    jul) echo 7;;
    aug) echo 8;;
    sep) echo 9;;
    oct) echo 10;;
    nov) echo 11;;
    dec) echo 12;;
    *) echo 0;;
  esac
}

normalize_year(){
  local value="$1"
  if [[ "$value" =~ ^[0-9]{4}$ ]]; then
    echo "$value"
  elif [[ "$value" =~ ^[0-9]{2}$ ]]; then
    printf '%04d\n' $((2000 + 10#$value))
  else
    echo 0
  fi
}

parse_scope_amount(){
  local spec="$1"
  if [[ "$spec" =~ ^([0-9]+)(MIN|HR|DAY|MTH|YR)$ ]]; then
    local amount="${BASH_REMATCH[1]:-}"
    local unit="${BASH_REMATCH[2]:-}"
    case "$unit" in
      MIN) echo $((amount * 60));;
      HR) echo $((amount * 3600));;
      DAY) echo $((amount * 86400));;
      MTH) echo $((amount * 2592000));;
      YR) echo $((amount * 31536000));;
      *) echo 0;;
    esac
  else
    echo 0
  fi
}

resolve_scope_endpoint(){
  local tokens="$1"
  local base_epoch=$(date +%s)
  local datetime
  read -r target_year target_month target_day target_hour target_min target_sec \
    <<<"$(date -d "@$base_epoch" '+%Y %m %d %H %M %S')"
  local rest="$tokens"
  local token_regex='<([^:>]+):([^>]+)>(.*)'
  while [[ "$rest" =~ $token_regex ]]; do
    local key="${BASH_REMATCH[1]:-}"
    local value="${BASH_REMATCH[2]:-}"
    rest="${BASH_REMATCH[3]:-}"
    key="${key,,}"
    case "$key" in
      year)
        if [[ "$value" =~ ^-?current$ ]]; then
          :
        else
          local norm
          norm=$(normalize_year "$value")
          [ "$norm" -ne 0 ] && target_year="$norm"
        fi
        ;;
      month)
        if [[ "$value" =~ ^-?current$ ]]; then
          :
        else
          local month_num=0
          if [[ "$value" =~ ^[0-9]+$ ]]; then
            month_num=$((10#$value))
          else
            month_num=$(month_name_to_number "$value")
          fi
          if [ "$month_num" -ge 1 ] && [ "$month_num" -le 12 ]; then
            target_month=$(printf '%02d' "$month_num")
          fi
        fi
        ;;
      day)
        case "$value" in
          -today|-current) ;;
          -yesterday)
            base_epoch=$(date -d "@$base_epoch -1 day" +%s)
            read -r target_year target_month target_day target_hour target_min target_sec \
              <<<"$(date -d "@$base_epoch" '+%Y %m %d %H %M %S')"
            ;;
          [0-9]*)
            target_day=$(printf '%02d' $((10#$value)))
            ;;
        esac
        ;;
      hour)
        if [[ "$value" =~ ^-([0-9]+)HR$ ]]; then
          base_epoch=$(date -d "@$base_epoch -${BASH_REMATCH[1]:-} hours" +%s)
          read -r target_year target_month target_day target_hour target_min target_sec \
            <<<"$(date -d "@$base_epoch" '+%Y %m %d %H %M %S')"
        elif [[ "$value" =~ ^-?current$ ]]; then
          :
        elif [[ "$value" =~ ^[0-9]+$ ]]; then
          target_hour=$(printf '%02d' $((10#$value)))
        fi
        ;;
      minute|min)
        if [[ "$value" =~ ^[0-9]+$ ]]; then
          target_min=$(printf '%02d' $((10#$value)))
        fi
        ;;
      second|sec)
        if [[ "$value" =~ ^[0-9]+$ ]]; then
          target_sec=$(printf '%02d' $((10#$value)))
        fi
        ;;
      offset)
        if [[ "$value" =~ ^-([0-9]+)HR$ ]]; then
          base_epoch=$(date -d "@$base_epoch -${BASH_REMATCH[1]:-} hours" +%s)
          read -r target_year target_month target_day target_hour target_min target_sec \
            <<<"$(date -d "@$base_epoch" '+%Y %m %d %H %M %S')"
        fi
        ;;
      *)
        # interprétation générique: -12HR, -2DAY, etc.
        if [[ "$value" =~ ^-([0-9]+)(HR|DAY)$ ]]; then
          local amount="${BASH_REMATCH[1]:-}"
          local unit="${BASH_REMATCH[2]:-}"
          case "$unit" in
            HR) base_epoch=$(date -d "@$base_epoch -${amount} hours" +%s);;
            DAY) base_epoch=$(date -d "@$base_epoch -${amount} days" +%s);;
          esac
          read -r target_year target_month target_day target_hour target_min target_sec \
            <<<"$(date -d "@$base_epoch" '+%Y %m %d %H %M %S')"
        fi
        ;;
    esac
  done
  local formatted
  formatted=$(printf '%04d-%02d-%02d %02d:%02d:%02d' \
    "$target_year" "$target_month" "$target_day" "$target_hour" "$target_min" "$target_sec")
  date -d "$formatted" +%s
}

append_scope_window(){
  local start="$1" end="$2"
  if [ "$start" -gt "$end" ]; then
    local tmp="$start"
    start="$end"
    end="$tmp"
  fi
  SCOPE_STARTS+=("$start")
  SCOPE_ENDS+=("$end")
}

add_scope_spec_window(){
  local spec="$1"
  local now
  now=$(date +%s)
  if [ "${spec,,}" = "core" ]; then
    CORE_SCOPE_REQUESTED=1
    return
  fi
  if [ -z "$spec" ] || [ "$spec" = "-" ]; then
    append_scope_window 0 "$(date +%s)"
    return
  fi
  local duration
  duration=$(parse_scope_amount "$spec")
  if [ "$duration" -gt 0 ] 2>/dev/null; then
    append_scope_window $((now - duration)) "$now"
    return
  fi
  local range_regex='^(.*)>-<(.*)$'
  if [[ "$spec" =~ $range_regex ]]; then
    local start_tokens="${BASH_REMATCH[1]:-}>"
    local end_tokens="<${BASH_REMATCH[2]:-}"
    local start_epoch end_epoch
    start_epoch=$(resolve_scope_endpoint "$start_tokens")
    end_epoch=$(resolve_scope_endpoint "$end_tokens")
    append_scope_window "$start_epoch" "$end_epoch"
    return
  fi
  if [[ "$spec" =~ ^([A-Za-z]+)([0-9]{2,4})-today$ ]]; then
    local month=$(month_name_to_number "${BASH_REMATCH[1]:-}")
    local year=$(normalize_year "${BASH_REMATCH[2]:-}")
    if [ "$month" -ge 1 ] && [ "$year" -gt 0 ]; then
      local start_epoch
      start_epoch=$(date -d "$(printf '%04d-%02d-01' "$year" "$month") 00:00:00" +%s)
      append_scope_window "$start_epoch" "$now"
      return
    fi
  fi
  if [[ "$spec" =~ ^([A-Za-z]+)([0-9]{2,4})-([A-Za-z]+)([0-9]{2,4})$ ]]; then
    local smonth=$(month_name_to_number "${BASH_REMATCH[1]:-}")
    local syear=$(normalize_year "${BASH_REMATCH[2]:-}")
    local emonth=$(month_name_to_number "${BASH_REMATCH[3]:-}")
    local eyear=$(normalize_year "${BASH_REMATCH[4]:-}")
    if [ "$smonth" -ge 1 ] && [ "$emonth" -ge 1 ] && [ "$syear" -gt 0 ] && [ "$eyear" -gt 0 ]; then
      local start_epoch end_epoch
      start_epoch=$(date -d "$(printf '%04d-%02d-01' "$syear" "$smonth") 00:00:00" +%s)
      local end_day
      end_day=$(date -d "$(printf '%04d-%02d-01 +1 month -1 day' "$eyear" "$emonth")" +%d)
      end_epoch=$(date -d "$(printf '%04d-%02d-%02d' "$eyear" "$emonth" "$end_day") 23:59:59" +%s)
      append_scope_window "$start_epoch" "$end_epoch"
      return
    fi
  fi
  if [[ "$spec" =~ ^([A-Za-z]+)([0-9]{2,4})$ ]]; then
    local month=$(month_name_to_number "${BASH_REMATCH[1]:-}")
    local year=$(normalize_year "${BASH_REMATCH[2]:-}")
    if [ "$month" -ge 1 ] && [ "$year" -gt 0 ]; then
      local start_epoch
      start_epoch=$(date -d "$(printf '%04d-%02d-01' "$year" "$month") 00:00:00" +%s)
      append_scope_window "$start_epoch" "$now"
      return
    fi
  fi
  die "Format de scope invalide: $spec"
}

normalize_scope_specs(){
  SCOPE_STARTS=()
  SCOPE_ENDS=()
  local spec
  for spec in "${SCOPE_SPECS[@]}"; do
    add_scope_spec_window "$spec"
  done
  if [ "${#SCOPE_STARTS[@]}" -eq 0 ]; then
    add_scope_spec_window "-"
  fi
  SCOPE_HAS_WINDOWS="${#SCOPE_STARTS[@]}"
  local idx start end span
  SCOPE_TOTAL_SPAN=0
  if [ "$SCOPE_HAS_WINDOWS" -gt 0 ]; then
    SCOPE_WINDOW_MIN="${SCOPE_STARTS[0]:-0}"
    SCOPE_WINDOW_MAX="${SCOPE_ENDS[0]:-0}"
    local best_idx=0
    for idx in "${!SCOPE_STARTS[@]}"; do
      start="${SCOPE_STARTS[$idx]:-0}"
      end="${SCOPE_ENDS[$idx]:-0}"
      [ "$start" -lt "$SCOPE_WINDOW_MIN" ] && SCOPE_WINDOW_MIN="$start"
      [ "$end" -gt "$SCOPE_WINDOW_MAX" ] && SCOPE_WINDOW_MAX="$end"
      span=$(( end - start ))
      if [ "$span" -gt 0 ]; then
        SCOPE_TOTAL_SPAN=$(( SCOPE_TOTAL_SPAN + span ))
      fi
      if [ "$end" -gt "${SCOPE_ENDS[$best_idx]:-0}" ]; then
        best_idx="$idx"
      fi
    done
    SCOPE_REF_SECONDS=$(( ${SCOPE_ENDS[$best_idx]:-0} - ${SCOPE_STARTS[$best_idx]:-0} ))
    if [ "$SCOPE_REF_SECONDS" -le 0 ]; then
      SCOPE_REF_SECONDS=86400
    fi
  else
    SCOPE_WINDOW_MIN=0
    SCOPE_WINDOW_MAX=$(date +%s)
    SCOPE_REF_SECONDS=$((${SCOPE_WINDOW_MAX:-0} - ${SCOPE_WINDOW_MIN:-0}))
    SCOPE_TOTAL_SPAN=$SCOPE_REF_SECONDS
  fi
  SCOPE_SECONDS="$SCOPE_REF_SECONDS"
  CUTOFF="$SCOPE_WINDOW_MIN"
}

derive_archive_window(){
  ARCHIVE_WINDOW_MIN="$SCOPE_WINDOW_MIN"
  ARCHIVE_WINDOW_MAX="$SCOPE_WINDOW_MAX"
  ARCHIVE_WINDOW_ACTIVE=0
  ARCHIVE_WINDOW_OVERRIDE=0
  if [ "$CORE_SCOPE_REQUESTED" -eq 1 ]; then
    return
  fi
  local min_epoch="$ARCHIVE_WINDOW_MIN"
  local max_epoch="$ARCHIVE_WINDOW_MAX"
  if [ -z "$min_epoch" ] || [ "$min_epoch" -lt 0 ]; then
    min_epoch=0
  fi
  if [ -z "$max_epoch" ] || [ "$max_epoch" -le 0 ]; then
    max_epoch=$(date +%s)
  fi
  if [ "$COMPRESS_REQUESTED_SPAN" -gt 0 ] && [ "$max_epoch" -gt 0 ]; then
    local desired_start=$(( max_epoch - COMPRESS_REQUESTED_SPAN ))
    if [ "$desired_start" -lt 0 ]; then
      desired_start=0
    fi
    if [ "$desired_start" -gt "$min_epoch" ]; then
      min_epoch="$desired_start"
      ARCHIVE_WINDOW_OVERRIDE=1
    fi
  fi
  ARCHIVE_WINDOW_MIN="$min_epoch"
  ARCHIVE_WINDOW_MAX="$max_epoch"
  if [ "$ARCHIVE_WINDOW_MAX" -gt 0 ] && [ "$ARCHIVE_WINDOW_MAX" -gt "$ARCHIVE_WINDOW_MIN" ]; then
    ARCHIVE_WINDOW_ACTIVE=1
  fi
}

archive_window_allows_mtime(){
  local mtime="$1"
  if [ "$CORE_SCOPE_REQUESTED" -eq 1 ] || [ "$ARCHIVE_WINDOW_ACTIVE" -eq 0 ]; then
    return 0
  fi
  if [ "$ARCHIVE_WINDOW_MIN" -gt 0 ] && [ "$mtime" -lt "$ARCHIVE_WINDOW_MIN" ]; then
    return 1
  fi
  if [ "$ARCHIVE_WINDOW_MAX" -gt 0 ] && [ "$mtime" -gt "$ARCHIVE_WINDOW_MAX" ]; then
    return 1
  fi
  return 0
}

report_archive_window_override(){
  if [ "$ARCHIVE_WINDOW_OVERRIDE" -eq 0 ] || [ "$VERBOSE" -eq 0 ]; then
    return
  fi
  local span_seconds=$(( ${ARCHIVE_WINDOW_MAX:-0} - ${ARCHIVE_WINDOW_MIN:-0} ))
  if [ "$span_seconds" -lt 0 ]; then
    span_seconds=0
  fi
  local span_label
  span_label=$(human_duration "$span_seconds")
  info "[fast] Fenêtre d'archive contrainte à ${span_label} via --compress"
}

classify_scope_mtime(){
  local mtime="$1"
  if [ "$CORE_SCOPE_REQUESTED" -eq 1 ]; then
    echo "in"
    return
  fi
  if [ "${#SCOPE_STARTS[@]}" -eq 0 ]; then
    echo "in"
    return
  fi
  local idx start end
  for idx in "${!SCOPE_STARTS[@]}"; do
    start="${SCOPE_STARTS[$idx]:-0}"
    end="${SCOPE_ENDS[$idx]:-0}"
    if [ "$mtime" -ge "$start" ] && [ "$mtime" -le "$end" ]; then
      echo "in"
      return
    fi
  done
  if [ "$mtime" -lt "$SCOPE_WINDOW_MIN" ]; then
    echo "obsolete"
  elif [ "$mtime" -gt "$SCOPE_WINDOW_MAX" ]; then
    echo "future"
  else
    echo "gap"
  fi
}

declare -A SKIP_PATHS
declare -A SEEN_REL
declare -a CANDIDATE_REL=()
declare -a FILES_FROM_ARGS=()
declare -a LEGACY_MANIFEST_NAMES=()
declare -a DEFAULT_PRIMARY_DIRS=(CORE DOCS SPOKES)
declare -a include_rel
SMTREE_MODULE_AVAILABLE=0

info(){ echo "[info] $*"; }
warn(){ echo "[WARN] $*" >&2; }

_color(){ tput setaf "$1" 2>/dev/null || true; }
bold(){ tput bold 2>/dev/null || true; }
reset(){ tput sgr0 2>/dev/null || true; }

vinfo(){ [ "$VERBOSE" -eq 1 ] && echo "[INFO] $*"; }
vwarn(){ [ "$VERBOSE" -eq 1 ] && echo "[WARN] $*"; }

# Source Crownstrand bridge for coherence verification and formatting
BRIDGE_SCRIPT="${HOME:-/home/cam}/4liod/CORE/sm_crownstrand_bridge.3src"
if [ -f "$BRIDGE_SCRIPT" ]; then
  source "$BRIDGE_SCRIPT" || true
fi

die(){ echo "Erreur: $*" >&2; exit 1; }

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

get_mtime(){
  local target="$1"
  stat -c %Y "$target" 2>/dev/null || stat -f %m "$target" 2>/dev/null || echo 0
}

estimate_archive_bytes(){
  local total=0 rel size abs
  for rel in "${include_rel[@]}"; do
    size="${UPDATED_SIZE[$rel]:-}"
    if [ -z "$size" ] || [ "$size" -lt 0 ]; then
      case "$rel" in
        "$STAGE_NAME"/*)
          abs="$BASE_ABS/$rel"
          ;;
        *)
          abs="$BASE_ABS/$rel"
          ;;
      esac
      size=$(stat -c %s "$abs" 2>/dev/null || stat -f %z "$abs" 2>/dev/null || echo 0)
    fi
    total=$(( total + ${size:-0} ))
  done
  echo "$total"
}

compute_payload_signature(){
  PAYLOAD_SIGNATURE=""
  if [ ${#include_rel[@]} -eq 0 ]; then
    return
  fi
  local rel data
  data=$(printf '%s\n' "${include_rel[@]}" | LC_ALL=C sort | while IFS= read -r rel; do
    [ -z "$rel" ] && continue
    printf '%s\t%s\t%s\t%s\n' \
      "$rel" \
      "${UPDATED_HASH[$rel]:-${UPDATED_MD5[$rel]:-}}" \
      "${UPDATED_SIZE[$rel]:-0}" \
      "${UPDATED_MTIME[$rel]:-0}"
  done)
  if command -v sha256sum >/dev/null 2>&1; then
    PAYLOAD_SIGNATURE=$(printf '%s' "$data" | sha256sum | awk '{print $1}')
  elif command -v shasum >/dev/null 2>&1; then
    PAYLOAD_SIGNATURE=$(printf '%s' "$data" | shasum -a 256 | awk '{print $1}')
  else
    PAYLOAD_SIGNATURE=$(printf '%s' "$data" | cksum | awk '{print $1}')
  fi
}

get_hash(){
  local target="$1" hash=""
  if command -v sha256sum >/dev/null 2>&1; then
    hash=$(sha256sum "$target" | awk '{print $1}')
  fi
  printf '%s\n' "$hash"
}

get_md5(){
  local target="$1" hash=""
  if command -v md5sum >/dev/null 2>&1; then
    hash=$(md5sum "$target" | awk '{print $1}')
  fi
  printf '%s\n' "$hash"
}

human_bytes(){
  local bytes=${1:-0}
  awk -v bytes="$bytes" 'BEGIN{
    if (bytes < 0) bytes = 0;
    split("o Ko Mo Go To Po", units, " ");
    unit = 1;
    while (bytes >= 1024 && unit < length(units)) {
      bytes /= 1024;
      unit++;
    }
    if (unit == 1) {
      printf("%.0f %s", bytes, units[unit]);
    } else {
      printf("%.1f %s", bytes, units[unit]);
    }
  }'
}

hash_string(){
  local input="$1"
  if command -v sha256sum >/dev/null 2>&1; then
    printf '%s' "$input" | sha256sum | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    printf '%s' "$input" | shasum -a 256 | awk '{print $1}'
  elif command -v md5sum >/dev/null 2>&1; then
    printf '%s' "$input" | md5sum | awk '{print $1}'
  elif command -v cksum >/dev/null 2>&1; then
    printf '%s' "$input" | cksum | awk '{print $1}'
  else
    printf '%s' "$input" | awk '{print $0}'
  fi
}

human_time(){
  local epoch="$1"
  if [ -z "$epoch" ] || ! [[ "$epoch" =~ ^[0-9]+$ ]]; then
    echo "n/d"
    return
  fi
  date -d "@$epoch" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date -r "$epoch" 2>/dev/null || echo "$epoch"
}

human_duration(){
  local seconds="${1:-0}"
  if ! [[ "$seconds" =~ ^-?[0-9]+$ ]]; then
    echo "n/d"
    return
  fi
  if [ "$seconds" -lt 0 ]; then
    echo "n/d"
    return
  fi
  local s="$seconds"
  local result=""
  local value
  value=$((s / 86400))
  if [ "$value" -gt 0 ]; then
    result+="${value}d "
  fi
  s=$((s % 86400))
  value=$((s / 3600))
  if [ "$value" -gt 0 ] || [ -n "$result" ]; then
    result+="${value}h "
  fi
  s=$((s % 3600))
  value=$((s / 60))
  if [ "$value" -gt 0 ] || [ -n "$result" ]; then
    result+="${value}m "
  fi
  s=$((s % 60))
  result+="${s}s"
  echo "${result%" "}"
}

compress_mode_seconds(){
  local mode="${1:-auto}"
  local amount unit
  if [[ "$mode" =~ ^([0-9]+)(min|hr|day|mth|yr)$ ]]; then
    amount="${BASH_REMATCH[1]:-}"
    unit="${BASH_REMATCH[2]:-}"
    case "$unit" in
      min) echo $((amount * 60)); return;;
      hr) echo $((amount * 3600)); return;;
      day) echo $((amount * 86400)); return;;
      mth) echo $((amount * 2592000)); return;;
      yr) echo $((amount * 31536000)); return;;
    esac
  fi
  case "${mode,,}" in
    min) echo 60;;
    hr) echo 3600;;
    day) echo 86400;;
    mth) echo 2592000;;
    yr) echo 31536000;;
    all) echo -1;;
    auto|"") echo 0;;
    *) echo -2;;
  esac
}

collect_from_manifest_state(){
  if [ "$NO_STATS" -eq 0 ]; then
    FAST_SCAN_START=$(date +%s%N)
  fi
  clear_assoc_array SEEN_REL
  CANDIDATE_REL=()
  local rel
  for rel in "${!STATE_SIZE[@]}"; do
    [ -n "$rel" ] || continue
    if [ -n "${SKIP_PATHS[$rel]+x}" ]; then
      continue
    fi
    if [ -n "${SEEN_REL[$rel]+x}" ]; then
      continue
    fi
    local mtime="${STATE_MTIME[$rel]:-0}"
    if ! archive_window_allows_mtime "$mtime"; then
      continue
    fi
    SEEN_REL["$rel"]=1
    CANDIDATE_REL+=("$rel")
  done
  if [ "$NO_STATS" -eq 0 ]; then
    FAST_SCAN_SECONDS=$(( ( $(date +%s%N) - FAST_SCAN_START ) / 1000000 ))
  fi
}

load_dir_cache(){
  local file="$1"
  local mark="${2:-}"
  [ "$USE_CACHE" -eq 0 ] && return 0
  [ ! -f "$file" ] && return 0
  while IFS=$'\t' read -r dir hash mtime count; do
    [[ -z "$dir" ]] && continue
    [[ "$dir" = \#* ]] && continue
    CACHE_HASH_PREV["$dir"]="$hash"
    CACHE_MTIME_PREV["$dir"]="$mtime"
    CACHE_COUNT_PREV["$dir"]="$count"
  done < "$file"
  if [ -n "$mark" ]; then
    info "Squelette chargé (${mark}): ${file#"$BASE_ABS"/}"
  fi
}

generate_dir_cache(){
  if [ "$USE_CACHE" -eq 0 ]; then
    DIR_LINES=()
    DIR_MAX_MTIME=()
    DIR_COUNT=()
    CACHE_HASH_NEW=()
    CACHE_MTIME_NEW=()
    CACHE_COUNT_NEW=()
    return
  fi
  DIR_LINES=()
  DIR_MAX_MTIME=()
  DIR_COUNT=()
  CACHE_HASH_NEW=()
  CACHE_MTIME_NEW=()
  CACHE_COUNT_NEW=()
  local key dir size hash mtime entry sorted dir_hash
  for key in "${!UPDATED_SIZE[@]}"; do
    if [ "$key" = "$MANIFEST_RELATIVE" ] || [ "$key" = "$FULL_MANIFEST_RELATIVE" ] || [ "$key" = "$CACHE_RELATIVE" ]; then
      continue
    fi
    if skeleton_path_excluded "$key"; then
      CACHE_STATUS["$key"]="cache-excluded"
      continue
    fi
    dir=$(dirname -- "$key")
    [ -z "$dir" ] && dir="."
    if [ "$dir" = "/" ]; then
      dir="."
    fi
    size="${UPDATED_SIZE[$key]:-0}"
    hash="${UPDATED_HASH[$key]:-}"
    mtime="${UPDATED_MTIME[$key]:-0}"
    entry="$key	$size	$hash	$mtime"
    DIR_LINES["$dir"]+="$entry"$'\n'
    if [ -z "${DIR_MAX_MTIME[$dir]+x}" ] || [ "$mtime" -gt "${DIR_MAX_MTIME[$dir]}" ]; then
      DIR_MAX_MTIME["$dir"]="$mtime"
    fi
    DIR_COUNT["$dir"]=$(( ${DIR_COUNT["$dir"]:-0} + 1 ))
  done
  for dir in "${!DIR_LINES[@]}"; do
    sorted=$(printf '%s' "${DIR_LINES[$dir]}" | LC_ALL=C sort)
    dir_hash=$(hash_string "$sorted")
    CACHE_HASH_NEW["$dir"]="$dir_hash"
    CACHE_MTIME_NEW["$dir"]="${DIR_MAX_MTIME[$dir]:-0}"
    CACHE_COUNT_NEW["$dir"]="${DIR_COUNT[$dir]:-0}"
  done
}

write_dir_cache(){
  local outfile="$1"
  [ "$USE_CACHE" -eq 0 ] && return 0
  local tmp
  mkdir -p -- "$(dirname -- "$outfile")" 2>/dev/null || die "Impossible de créer $(dirname -- "$outfile")"
  tmp=$(mktemp -p "$(dirname -- "$outfile")" cache.XXXXXX)
  {
    printf '# dir\thash\tmax_mtime\tfilecount\n'
    printf '%s\n' "${!CACHE_HASH_NEW[@]}" | LC_ALL=C sort | while IFS= read -r dir; do
      printf '%s\t%s\t%s\t%s\n' \
        "$dir" \
        "${CACHE_HASH_NEW[$dir]:-}" \
        "${CACHE_MTIME_NEW[$dir]:-0}" \
        "${CACHE_COUNT_NEW[$dir]:-0}"
    done
  } > "$tmp"
  commit_with_journal "$tmp" "$outfile"
}

describe_dir_cache_delta(){
  if [ "$USE_CACHE" -eq 0 ]; then
    echo "Squelette désactivé (--no-cache)"
    return
  fi
  local total=${#CACHE_HASH_NEW[@]}
  local unchanged=0 updated=0 created=0 removed=0 dir hash
  for dir in "${!CACHE_HASH_NEW[@]}"; do
    hash="${CACHE_HASH_NEW[$dir]}"
    if [ -n "${CACHE_HASH_PREV[$dir]+x}" ]; then
      if [ "$hash" = "${CACHE_HASH_PREV[$dir]}" ]; then
        unchanged=$((unchanged + 1))
      else
        updated=$((updated + 1))
      fi
    else
      created=$((created + 1))
    fi
  done
  for dir in "${!CACHE_HASH_PREV[@]}"; do
    if [ -z "${CACHE_HASH_NEW[$dir]+x}" ]; then
      removed=$((removed + 1))
    fi
  done
  printf 'Squelette répertoires: %d total, %d invariants, %d modifiés, %d nouveaux, %d retirés\n' \
    "$total" "$unchanged" "$updated" "$created" "$removed"
}

clear_assoc_array(){
  local -n ref=$1
  local key
  for key in "${!ref[@]}"; do
    unset 'ref[$key]'
  done
}

cache_clean(){
  local removed_main=0 removed_dry=0
  vinfo "Nettoyage du squelette (cache_clean)"
  if [ -f "$CACHE_TARGET_PATH" ]; then
    vwarn "Suppression du squelette principal: éviter d'interrompre pendant cette étape."
    rm -f "$CACHE_TARGET_PATH" 2>/dev/null || true
    rm -f "${CACHE_TARGET_PATH}.partial" 2>/dev/null || true
    removed_main=1
    info "Squelette principal supprimé: ${CACHE_RELATIVE}"
  fi
  if [ -f "$CACHE_DRY_TARGET_PATH" ]; then
    vwarn "Suppression du squelette dry-run: interruption déconseillée."
    rm -f "$CACHE_DRY_TARGET_PATH" 2>/dev/null || true
    rm -f "${CACHE_DRY_TARGET_PATH}.partial" 2>/dev/null || true
    removed_dry=1
    info "Squelette dry-run supprimé: ${CACHE_DRY_RELATIVE}"
  fi
  clear_assoc_array CACHE_HASH_PREV
  clear_assoc_array CACHE_MTIME_PREV
  clear_assoc_array CACHE_COUNT_PREV
  clear_assoc_array CACHE_HASH_NEW
  clear_assoc_array CACHE_MTIME_NEW
  clear_assoc_array CACHE_COUNT_NEW
  clear_assoc_array CACHE_STATUS
  if [ "$removed_main" -eq 0 ]; then
    if [ "$FIRST_RUN_PURGED" -eq 1 ]; then
      info "Squelette principal déjà purgé à l'étape initiale."
    else
      info "Aucun squelette principal à supprimer."
    fi
  fi
  if [ "$removed_dry" -eq 0 ]; then
    info "Aucun squelette dry-run à supprimer."
  else
    :
  fi
  if [ "$FIRST_RUN_PURGED" -eq 1 ]; then
    info "Préparation d'un squelette vierge pour la nouvelle collecte."
  fi
}

build_cache_snapshot(){
  clear_assoc_array REPAIR_HASH
  clear_assoc_array REPAIR_MTIME
  clear_assoc_array REPAIR_COUNT
  local -A snap_lines=()
  local -A snap_max=()
  local -A snap_count=()
  local file rel dir size hash mtime entry legacy
  while IFS= read -r -d '' file; do
    rel="${file#./}"
    rel=$(sanitize_rel_path "$rel") || continue
    if [ "$rel" = "$MANIFEST_RELATIVE" ] || [ "$rel" = "$FULL_MANIFEST_RELATIVE" ] || [ "$rel" = "$CACHE_RELATIVE" ] || [ "$rel" = "$CACHE_DRY_RELATIVE" ]; then
      continue
    fi
    local legacy_skip=0 legacy
    for legacy in "${LEGACY_MANIFEST_NAMES[@]}"; do
      if [ "$rel" = "$legacy" ]; then
        legacy_skip=1
        break
      fi
    done
    if [ "$legacy_skip" -eq 1 ]; then
      continue
    fi
    case "$rel" in
      build_nav/*) continue;;
      */build_nav/*) continue;;
    esac
    if [ -n "${SKIP_PATHS[$rel]+x}" ]; then
      continue
    fi
    if skeleton_path_excluded "$rel"; then
      continue
    fi
    dir=$(dirname -- "$rel")
    [ -z "$dir" ] && dir="."
    [ "$dir" = "/" ] && dir="."
    size=$(get_size "$rel")
    hash=$(get_hash "$rel")
    mtime=$(get_mtime "$rel")
    entry="$rel	$size	$hash	$mtime"
    snap_lines["$dir"]+="$entry"$'\n'
    if [ -z "${snap_max[$dir]+x}" ] || [ "$mtime" -gt "${snap_max[$dir]}" ]; then
      snap_max["$dir"]="$mtime"
    fi
    snap_count["$dir"]=$(( ${snap_count["$dir"]:-0} + 1 ))
  done < <(find . -type f ! -xtype l -print0)
  for dir in "${!snap_lines[@]}"; do
    entry=$(printf '%s' "${snap_lines[$dir]}" | LC_ALL=C sort)
    hash=$(hash_string "$entry")
    REPAIR_HASH["$dir"]="$hash"
    REPAIR_MTIME["$dir"]="${snap_max[$dir]:-0}"
    REPAIR_COUNT["$dir"]="${snap_count[$dir]:-0}"
  done
}

cache_repair(){
  if [ "$USE_CACHE" -eq 0 ]; then
    info "--cache-repair ignoré car --no-cache est actif"
    return
  fi
  info "Vérification du cache répertoires…"
  build_cache_snapshot
  clear_assoc_array CACHE_STATUS
  local mismatched=0 unchanged=0 created=0 removed=0 dir
  for dir in "${!REPAIR_HASH[@]}"; do
    if [ -n "${CACHE_HASH_PREV[$dir]+x}" ]; then
      if [ "${CACHE_HASH_PREV[$dir]}" = "${REPAIR_HASH[$dir]}" ] && \
         [ "${CACHE_MTIME_PREV[$dir]:-0}" = "${REPAIR_MTIME[$dir]}" ] && \
         [ "${CACHE_COUNT_PREV[$dir]:-0}" = "${REPAIR_COUNT[$dir]}" ]; then
        unchanged=$((unchanged + 1))
      else
        mismatched=$((mismatched + 1))
      fi
    else
      created=$((created + 1))
    fi
  done
  for dir in "${!CACHE_HASH_PREV[@]}"; do
    if [ -z "${REPAIR_HASH[$dir]+x}" ]; then
      removed=$((removed + 1))
    fi
  done
  info "Analyse squelette: ${unchanged} stables, ${mismatched} divergents, ${created} nouveaux, ${removed} retirés."
  clear_assoc_array CACHE_HASH_PREV
  clear_assoc_array CACHE_MTIME_PREV
  clear_assoc_array CACHE_COUNT_PREV
  clear_assoc_array CACHE_HASH_NEW
  clear_assoc_array CACHE_MTIME_NEW
  clear_assoc_array CACHE_COUNT_NEW
  for dir in "${!REPAIR_HASH[@]}"; do
    CACHE_HASH_PREV["$dir"]="${REPAIR_HASH[$dir]}"
    CACHE_MTIME_PREV["$dir"]="${REPAIR_MTIME[$dir]}"
    CACHE_COUNT_PREV["$dir"]="${REPAIR_COUNT[$dir]}"
    CACHE_HASH_NEW["$dir"]="${REPAIR_HASH[$dir]}"
    CACHE_MTIME_NEW["$dir"]="${REPAIR_MTIME[$dir]}"
    CACHE_COUNT_NEW["$dir"]="${REPAIR_COUNT[$dir]}"
  done
  write_dir_cache "$CACHE_TARGET_PATH"
  if [ "$DRY_RUN" -eq 1 ]; then
    write_dir_cache "$CACHE_DRY_TARGET_PATH"
    info "Squelette dry-run rafraîchi: ${CACHE_DRY_RELATIVE}"
  else
    rm -f "$CACHE_DRY_TARGET_PATH" 2>/dev/null || true
  fi
  info "Squelette principal rafraîchi: ${CACHE_RELATIVE}"
}

register_cache_prune_dir(){
  local dir="$1"
  CACHE_PRUNE_SET["$dir"]=1
  CACHE_PRUNE_LIST+=("$dir")
}

cache_has_pruned_ancestor(){
  local dir="$1"
  while [[ "$dir" == */* ]]; do
    dir="${dir%/*}"
    if [ -n "${CACHE_PRUNE_SET[$dir]+x}" ]; then
      return 0
    fi
  done
  return 1
}

include_dir_selected(){
  local dir="$1"
  local current="$dir"
  while true; do
    if [ -n "${INCLUDE_DIR_SET[$current]+x}" ]; then
      return 0
    fi
    case "$current" in
      ""|".") break;;
      */*) current="${current%/*}";;
      *) current="."; break;;
    esac
  done
  [ -n "${INCLUDE_DIR_SET["."]+x}" ]
}

prepare_cache_prune_list(){
  local key
  for key in "${!CACHE_PRUNE_SET[@]}"; do
    unset 'CACHE_PRUNE_SET[$key]'
  done
  CACHE_PRUNE_LIST=()
  if [ "$USE_CACHE" -eq 0 ]; then
    return
  fi
  if [ "$FORCE_FIRST_RUN" -eq 1 ]; then
    return
  fi
  if [ ${#FILES_FROM_ARGS[@]} -gt 0 ]; then
    return
  fi
  if [ ${#CACHE_HASH_PREV[@]} -eq 0 ]; then
    return
  fi
  if [ "$SIMULATION_STALE" -eq 1 ]; then
    return
  fi
  local dir prev_mtime dir_mtime abs
  for dir in "${!CACHE_HASH_PREV[@]}"; do
    [ -z "$dir" ] && continue
    [ "$dir" = "." ] && continue
    case "$dir" in
      build_nav|build_nav/*|*/build_nav|*/build_nav/*) continue;;
    esac
    if include_dir_selected "$dir"; then
      continue
    fi
    abs="$BASE_ABS/$dir"
    if [ ! -d "$abs" ]; then
      continue
    fi
    prev_mtime="${CACHE_MTIME_PREV[$dir]:-0}"
    dir_mtime=$(stat -c %Y "$abs" 2>/dev/null || stat -f %m "$abs" 2>/dev/null || echo 0)
    [ "$dir_mtime" -eq 0 ] && continue
    if [ "$dir_mtime" -le "$prev_mtime" ]; then
      if cache_has_pruned_ancestor "$dir"; then
        continue
      fi
      register_cache_prune_dir "$dir"
    fi
  done
}

announce_cache_prune(){
  local count=${#CACHE_PRUNE_LIST[@]}
  if [ "$count" -le 0 ]; then
    return
  fi
  local limit=8
  local display=("${CACHE_PRUNE_LIST[@]:0:limit}")
  local message="Répertoires réutilisés via squelette (${count}): ${display[*]}"
  if [ "$count" -gt "$limit" ]; then
    message+=" …"
  fi
  info "$message"
}

report_cached_files(){
  if [ "$USE_CACHE" -eq 0 ]; then
    info "Squelette désactivé (--no-cache)"
    return
  fi
  local limit=8 listed=0 path state
  local cached_count=0 caching_count=0 uncached_count=0
  local -a preview=()
  for path in "${!CACHE_STATUS[@]}"; do
    state="${CACHE_STATUS[$path]}"
    case "$state" in
      cached)
        cached_count=$((cached_count + 1))
        if [ "$listed" -lt "$limit" ]; then
          preview+=("$path")
          listed=$((listed + 1))
        fi
        ;;
      caching)
        caching_count=$((caching_count + 1))
        ;;
      uncached)
        uncached_count=$((uncached_count + 1))
        ;;
    esac
  done
  if [ "$cached_count" -gt 0 ]; then
    local message="Fichiers réutilisés via squelette (${cached_count})"
    if [ ${#preview[@]} -gt 0 ]; then
      local joined
      joined=$(printf '%s, ' "${preview[@]}")
      joined=${joined%, }
      message+=" : ${joined}"
      if [ "$cached_count" -gt "${#preview[@]}" ]; then
        message+=" …"
      fi
    fi
    info "$message"
  fi
  if [ "$caching_count" -gt 0 ]; then
    info "Fichiers en cours d’ajout au squelette : ${caching_count}"
  fi
  if [ "$uncached_count" -gt 0 ]; then
    info "Fichiers recalculés (squelette invalidé) : ${uncached_count}"
  fi
}

status_label(){
  case "$1" in
    cached) echo "cached";;
    caching) echo "caching";;
    uncached) echo "uncached";;
    skipped-exclude) echo "obsolete";;
    skipped-scope) echo "skipped";;
    obsolete-scope) echo "obsolete";;
    obsolete-program) echo "obsolete";;
    manual) echo "manual";;
    skeleton) echo "skeleton";;
    model) echo "model";;
    doc) echo "doc";;
    core) echo "core";;
    missing) echo "missing";;
    dry-manifest) echo "meta";;
    cache-excluded) echo "config";;
    *) echo "$1";;
  esac
}

report_skip_summary(){
  local path status warn_count=0 info_count=0
  local -A seen_program=()
  for path in "${!CACHE_STATUS[@]}"; do
    status="${CACHE_STATUS[$path]}"
    case "$status" in
      skipped-exclude)
        info_count=$((info_count + 1))
        info "Exclusion appliquée (utilisateur): $path"
        ;;
      obsolete-program)
        local key="${path%%/*}"
        [ -z "$key" ] && key="$path"
        if [ -z "${seen_program[$key]+x}" ]; then
          seen_program["$key"]=1
          info_count=$((info_count + 1))
          info "Exclusion programmée (build_nav): ${key}/"
        fi
        ;;
      obsolete-scope)
        warn_count=$((warn_count + 1))
        scope_log_add "${SKIP_REASON[$path]:-obsolete}" "$path"
        ;;
      skipped-scope)
        warn_count=$((warn_count + 1))
        scope_log_add "${SKIP_REASON[$path]:-skipped}" "$path"
        ;;
      cache-excluded)
        info_count=$((info_count + 1))
        info "Exclusion squelette (configuration): $path"
        ;;
    esac
  done
  if [ "$SIMULATION_STALE" -eq 1 ]; then
    echo "[info] Simulation obsolète : relancer sans --dry-run pour rafraîchir l'inventaire."
  fi
  if [ "$WARM_INIT" -eq 1 ]; then
    echo "[info] Initialisation chaude détectée : exécuter smcompress.sh --initialize pour un inventaire complet."
  fi
  local missing
  for missing in "${CORE_MISSING[@]}"; do
    echo "[info] Fichier essentiel manquant: $missing"
  done
  local skip_count=${#SCOPE_SKIP_LOG[@]}
  if [ "$skip_count" -gt 0 ]; then
    if [ "$DRY_RUN" -eq 1 ]; then
      write_scope_log_file "$SCOPE_LOG_DRY_TARGET_PATH"
      info "Fichiers ignorés (scope) consignés (${skip_count}): ${SCOPE_LOG_DRY_RELATIVE}"
    else
      write_scope_log_file "$SCOPE_LOG_TARGET_PATH"
      info "Fichiers ignorés (scope) consignés (${skip_count}): ${SCOPE_LOG_RELATIVE}"
      rm -f "$SCOPE_LOG_DRY_TARGET_PATH" 2>/dev/null || true
    fi
  else
    if [ "$DRY_RUN" -eq 1 ]; then
      rm -f "$SCOPE_LOG_DRY_TARGET_PATH" 2>/dev/null || true
    else
      rm -f "$SCOPE_LOG_TARGET_PATH" 2>/dev/null || true
    fi
  fi
}

check_simulation_staleness(){
  [ "$DRY_RUN" -eq 1 ] || return
  [ "$SCOPE_REF_SECONDS" -gt 0 ] || return
  [ "$SIMULATION_REF_TIMESTAMP" -gt 0 ] || return
  local now
  now=$(date +%s)
  SIMULATION_AGE=$(( now - SIMULATION_REF_TIMESTAMP ))
  if [ "$SIMULATION_AGE" -lt 0 ]; then
    SIMULATION_AGE=0
  fi
  if [ "$SCOPE_REF_SECONDS" -gt 0 ]; then
    SIMULATION_RATIO=$(( SIMULATION_AGE * 100 / SCOPE_REF_SECONDS ))
  else
    SIMULATION_RATIO=0
  fi
  local age_human
  age_human=$(human_time "$SIMULATION_REF_TIMESTAMP")
  info "Dernière simulation: ${age_human} (âge ${SIMULATION_AGE}s, ratio ${SIMULATION_RATIO}%% de la fenêtre)"
  if [ "$SIMULATION_AGE" -ge "$SCOPE_REF_SECONDS" ]; then
    SIMULATION_STALE=1
    echo "[info] Attention: l'âge de la simulation dépasse la fenêtre --scope ; certains fichiers peuvent être obsolètes."
  elif [ "$SIMULATION_RATIO" -ge 80 ]; then
    echo "[info] Avertissement: la simulation précédente approche la limite de la fenêtre --scope."
  fi
}

apply_manifest_template(){
  local raw="$1"
  raw=$(apply_identity_template "$raw")
  sanitize_rel_path "$raw"
}

load_manifest(){
  local manifest_file="$1"
  [ ! -f "$manifest_file" ] && return 0

  # GAP-7: Auto-detect separator (tab or |||)
  local sep=$'\t'
  if head -n 5 "$manifest_file" 2>/dev/null | grep -q '|||'; then
    sep='|||'
  fi

  if [ "$sep" = '|||' ]; then
    # Parse ||| notation (split on | then group by 3)
    while IFS= read -r line; do
      [[ -z "$line" ]] && continue
      [[ "$line" = \#* ]] && continue
      # Split on single | and extract fields at positions 0,3,6,9
      IFS='|' read -ra parts <<< "$line"
      entry_path="${parts[0]}"
      entry_size="${parts[3]}"
      entry_hash="${parts[6]}"
      entry_mtime="${parts[9]}"
      STATE_SIZE["$entry_path"]="$entry_size"
      STATE_HASH["$entry_path"]="$entry_hash"
      STATE_MTIME["$entry_path"]="$entry_mtime"
      CACHE_STATUS["$entry_path"]="cached"
    done < "$manifest_file"
  else
    # Parse tab-separated (original format)
    while IFS=$'\t' read -r entry_path entry_size entry_hash entry_mtime; do
      [[ -z "$entry_path" ]] && continue
      [[ "$entry_path" = \#* ]] && continue
      STATE_SIZE["$entry_path"]="$entry_size"
      STATE_HASH["$entry_path"]="$entry_hash"
      STATE_MTIME["$entry_path"]="$entry_mtime"
      CACHE_STATUS["$entry_path"]="cached"
    done < "$manifest_file"
  fi

  for path in "${!STATE_SIZE[@]}"; do
    UPDATED_SIZE["$path"]="${STATE_SIZE[$path]}"
    UPDATED_HASH["$path"]="${STATE_HASH[$path]}"
    UPDATED_MD5["$path"]='-'
    UPDATED_MTIME["$path"]="${STATE_MTIME[$path]}"
  done
}

load_full_manifest(){
  local manifest_file="$1"
  [ ! -f "$manifest_file" ] && return 0

  # GAP-7: Auto-detect separator (tab or |||)
  local sep=$'\t'
  if head -n 5 "$manifest_file" 2>/dev/null | grep -q '|||'; then
    sep='|||'
  fi

  if [ "$sep" = '|||' ]; then
    # Parse ||| notation (split on | then group by 3)
    while IFS= read -r line; do
      [[ -z "$line" ]] && continue
      [[ "$line" = \#* ]] && continue
      # Split on single | and extract fields at positions 0,3,6,9,12
      IFS='|' read -ra parts <<< "$line"
      entry_path="${parts[0]}"
      entry_size="${parts[3]}"
      entry_sha="${parts[6]}"
      entry_md5="${parts[9]}"
      entry_mtime="${parts[12]}"
      STATE_SIZE["$entry_path"]="${STATE_SIZE[$entry_path]:-$entry_size}"
      STATE_HASH["$entry_path"]="${STATE_HASH[$entry_path]:-$entry_sha}"
      STATE_MTIME["$entry_path"]="${STATE_MTIME[$entry_path]:-$entry_mtime}"
      CACHE_STATUS["$entry_path"]="${CACHE_STATUS[$entry_path]:-cached}"
      UPDATED_SIZE["$entry_path"]="${UPDATED_SIZE[$entry_path]:-$entry_size}"
      UPDATED_HASH["$entry_path"]="${UPDATED_HASH[$entry_path]:-$entry_sha}"
      UPDATED_MD5["$entry_path"]="${UPDATED_MD5[$entry_path]:-$entry_md5}"
      UPDATED_MTIME["$entry_path"]="${UPDATED_MTIME[$entry_path]:-$entry_mtime}"
    done < "$manifest_file"
  else
    # Parse tab-separated (original format)
    while IFS=$'\t' read -r entry_path entry_size entry_sha entry_md5 entry_mtime; do
      [[ -z "$entry_path" ]] && continue
      [[ "$entry_path" = \#* ]] && continue
      STATE_SIZE["$entry_path"]="${STATE_SIZE[$entry_path]:-$entry_size}"
      STATE_HASH["$entry_path"]="${STATE_HASH[$entry_path]:-$entry_sha}"
      STATE_MTIME["$entry_path"]="${STATE_MTIME[$entry_path]:-$entry_mtime}"
      CACHE_STATUS["$entry_path"]="${CACHE_STATUS[$entry_path]:-cached}"
      UPDATED_SIZE["$entry_path"]="${UPDATED_SIZE[$entry_path]:-$entry_size}"
      UPDATED_HASH["$entry_path"]="${UPDATED_HASH[$entry_path]:-$entry_sha}"
      UPDATED_MD5["$entry_path"]="${UPDATED_MD5[$entry_path]:-$entry_md5}"
      UPDATED_MTIME["$entry_path"]="${UPDATED_MTIME[$entry_path]:-$entry_mtime}"
    done < "$manifest_file"
  fi
}

write_manifest(){
  local outfile="$1"
  local tmp
  local sep=$'\t'  # Default separator

  # GAP-7: Support ||| notation if enabled
  if [ "${SM_NOTATION_MODE:-standard}" = "crownstrand" ]; then
    sep='|||'
  fi

  mkdir -p -- "$(dirname -- "$outfile")" 2>/dev/null || die "Impossible de créer $(dirname -- "$outfile")"
  tmp=$(mktemp -p "$(dirname -- "$outfile")" manifest.XXXXXX)
  {
    if [ "$sep" = '|||' ]; then
      printf '# path|||size|||sha256|||mtime\n'
    else
      printf '# path\tsize\tsha256\tmtime\n'
    fi
    printf '%s\n' "${!UPDATED_SIZE[@]}" | LC_ALL=C sort | while IFS= read -r key; do
      printf '%s%s%s%s%s%s%s\n' \
        "$key" \
        "$sep" \
        "${UPDATED_SIZE[$key]:-0}" \
        "$sep" \
        "${UPDATED_HASH[$key]:-}" \
        "$sep" \
        "${UPDATED_MTIME[$key]:-0}"
    done
  } > "$tmp"
  commit_with_journal "$tmp" "$outfile"
}

write_full_manifest_file(){
  local outfile="$1"
  local tmp
  local sep=$'\t'  # Default separator

  # GAP-7: Support ||| notation if enabled
  if [ "${SM_NOTATION_MODE:-standard}" = "crownstrand" ]; then
    sep='|||'
  fi

  mkdir -p -- "$(dirname -- "$outfile")" 2>/dev/null || die "Impossible de créer $(dirname -- "$outfile")"
  tmp=$(mktemp_under_base smfull.XXXXXX)
  {
    if [ "$sep" = '|||' ]; then
      printf '# path|||size|||sha256|||md5|||mtime\n'
    else
      printf '# path\tsize\tsha256\tmd5\tmtime\n'
    fi
    printf '%s\n' "${!UPDATED_SIZE[@]}" | LC_ALL=C sort | while IFS= read -r key; do
      local size sha md5 mtime
      size="${UPDATED_SIZE[$key]:-0}"
      sha="${UPDATED_HASH[$key]:-}"
      md5="${UPDATED_MD5[$key]:-}"
      mtime="${UPDATED_MTIME[$key]:-0}"
      if [ -z "$sha" ] || [ "$sha" = "-" ]; then
        if [ -f "$key" ]; then
          sha=$(get_hash "$key")
        else
          sha="-"
        fi
      fi
      if [ -z "$md5" ] || [ "$md5" = "-" ]; then
        if [ -f "$key" ]; then
          md5=$(get_md5 "$key")
        else
          md5="-"
        fi
      fi
      printf '%s%s%s%s%s%s%s%s%s\n' \
        "$key" \
        "$sep" \
        "$size" \
        "$sep" \
        "$sha" \
        "$sep" \
        "$md5" \
        "$sep" \
        "$mtime"
    done
  } > "$tmp"
  commit_with_journal "$tmp" "$outfile"
}

stage_init(){
  if [ -n "${STAGE_DIR:-}" ]; then
    return
  fi
  STAGE_DIR=$(mktemp -d "$BASE_ABS/.smstage.XXXXXX")
  STAGE_NAME=$(basename "$STAGE_DIR")
  STAGE_TRANSFORM_OPTS=(
    --transform "s#^$STAGE_NAME/build_nav/#build_nav/#"
    --transform "s#^$STAGE_NAME/README.md#README.md#"
  )
}

stage_add_file(){
  local src="$1" dest="$2" label="$3"
  [ -f "$src" ] || return
  stage_init
  mkdir -p "$STAGE_DIR/$(dirname "$dest")"
  cp -a "$src" "$STAGE_DIR/$dest"
  local rel="$STAGE_NAME/$dest"
  include_rel+=("$rel")
  CACHE_STATUS["$rel"]="$label"
}

stage_write_content(){
  local dest="$1" label="$2" content="$3"
  stage_init
  mkdir -p "$STAGE_DIR/$(dirname "$dest")"
  printf '%b' "$content" > "$STAGE_DIR/$dest"
  local rel="$STAGE_NAME/$dest"
  include_rel+=("$rel")
  CACHE_STATUS["$rel"]="$label"
}

add_build_nav_file(){
  local src="$1"
  local dest="$2"
  local label="${3:-model}"
  [ -f "$src" ] || return
  dest=${dest#./}
  stage_add_file "$src" "build_nav/$dest" "$label"
}

confirm_first_run(){
  local prompt="ATTENTION: --first-run va purger les manifestes et le squelette existants pour l'identité '$IDENTITY_TAG'. Continuer ? [yes/NO] "
  local answer
  printf "%s" "$prompt" >&2
  if ! read -r answer < /dev/tty 2>/dev/null; then
    read -r answer || answer=""
  fi
  answer=${answer,,}
  if [ "$answer" != "yes" ]; then
    echo "[info] --first-run annulé."
    exit 0
  fi
}

confirm_reset_generation(){
  local prompt="ATTENTION: --reset-generation remettra à zéro le compteur d'archives pour l'identité '$IDENTITY_TAG'. Continuer ? [yes/NO] "
  local answer
  printf "%s" "$prompt" >&2
  if ! read -r answer < /dev/tty 2>/dev/null; then
    read -r answer || answer=""
  fi
  answer=${answer,,}
  if [ "$answer" != "yes" ]; then
    echo "[info] --reset-generation annulé."
    exit 0
  fi
  RESET_GENERATION_CONFIRMED=1
}

smtree_on_initialize_flag(){
  CACHE_CLEAN=1
  FORCE_FIRST_RUN=1
  info "Initialisation complète demandée (--initialize)"
}

smtree_configure_fast_initialize(){
  FAST_INITIALIZE_MODE=0
  if [ "$INITIALIZE" -eq 1 ] && [ "$STATE_BOOTSTRAP_PENDING" -eq 1 ] && \
     [ -f "$CACHE_TARGET_PATH" ] && [ -f "$TARGET_MANIFEST_PATH" ] && \
     [ -f "$FULL_MANIFEST_TARGET_PATH" ]; then
    FAST_INITIALIZE_MODE=1
    CACHE_CLEAN=0
    CACHE_REPAIR=0
    FORCE_FIRST_RUN=0
    info "[initialize] Mode rapide: squelette/manifeste existants réutilisés."
  fi
}

smtree_handle_first_run(){
  local prompt="ATTENTION: --first-run va purger les manifestes et le squelette existants pour l'identité '$IDENTITY_TAG'. Continuer ? [yes/NO] "
  local answer
  printf "%s" "$prompt" >&2
  if ! read -r answer < /dev/tty 2>/dev/null; then
    read -r answer || answer=""
  fi
  answer=${answer,,}
  if [ "$answer" != "yes" ]; then
    echo "[info] --first-run annulé."
    exit 0
  fi
  CACHE_CLEAN=1
  FORCE_FIRST_RUN=1
  info "Purge des artefacts existants (manifeste + squelette)..."
  vwarn "Purge en cours: interrompre ici peut laisser les manifestes/squelettes incomplets."
  local path
  for path in \
    "$TARGET_MANIFEST_PATH" \
    "$FULL_MANIFEST_TARGET_PATH" \
    "$CACHE_TARGET_PATH" \
    "$MANIFEST_DRY_TARGET_PATH" \
    "$FULL_MANIFEST_DRY_TARGET_PATH" \
    "$SCOPE_LOG_TARGET_PATH" \
    "$SCOPE_LOG_DRY_TARGET_PATH"
  do
    [ -z "$path" ] && continue
    rm -f "$path" 2>/dev/null || true
    rm -f "${path}.partial" 2>/dev/null || true
  done
  FIRST_RUN_PURGED=1
}

commit_with_journal(){
  local src="${1:-}" dest="${2:-}"
      [ -n "$src" ] && [ -n "$dest" ] || die "commit_with_journal: src/dest manquants"
  local partial="${dest}.partial"
  rm -f "$partial"
  mv -- "${src}" "$partial"
  mv -- "$partial" "$dest"
}

detect_partial_journals(){
  local flagged=0 path
  for path in "$TARGET_MANIFEST_PATH" "$FULL_MANIFEST_TARGET_PATH" "$CACHE_TARGET_PATH" "$SCOPE_LOG_TARGET_PATH"; do
    [ -z "$path" ] && continue
    if [ -f "${path}.partial" ]; then
      info "Initialisation précédente incomplète détectée (${path}.partial)"
      flagged=1
    fi
  done
  if [ "$flagged" -eq 1 ]; then
    WARM_INIT=1
  fi
}

load_scope_stats(){
  FAST_PENDING_ENTRIES=()
  [ -n "${SCOPE_CONFIG_PATH:-}" ] || return
  [ -f "$SCOPE_CONFIG_PATH" ] || return
  if readarray -t _stats < <(SCOPE_CONFIG_PATH="$SCOPE_CONFIG_PATH" python3 - <<'PY'
import os, pathlib, re
path = pathlib.Path(os.environ["SCOPE_CONFIG_PATH"])
text = path.read_text()
def grab(name):
    m = re.search(rf"{name}:\s*([0-9]+)", text)
    return m.group(1) if m else "0"
print(f"FAST_STATS_TOTAL={grab('fast_total_seconds')}")
print(f"FULL_STATS_TOTAL={grab('full_total_seconds')}")
print(f"FAST_STATS_RUNS={grab('fast_runs')}")
print(f"FULL_STATS_RUNS={grab('full_runs')}")
print(f"PENDING_INCOMPLETE_ARCHIVE={grab('pending_incomplete_archive')}")
pending = []
block = None
match = re.search(r"fast_pending_paths:\s*(\[\]|(?:\n(?:\s+-\s.*\n?)*))", text)
if match:
    block = match.group(1)
if block and block.strip() != "[]":
    for line in block.splitlines():
        line = line.strip()
        if line.startswith("- "):
            pending.append(line[2:].strip())
for entry in pending:
    print(f"FAST_PENDING_ENTRY={entry}")
PY
); then
    for line in "${_stats[@]}"; do
      case "$line" in
        FAST_STATS_TOTAL=*) FAST_STATS_TOTAL="${line#*=}";;
        FULL_STATS_TOTAL=*) FULL_STATS_TOTAL="${line#*=}";;
        FAST_STATS_RUNS=*) FAST_STATS_RUNS="${line#*=}";;
        FULL_STATS_RUNS=*) FULL_STATS_RUNS="${line#*=}";;
        PENDING_INCOMPLETE_ARCHIVE=*) PENDING_INCOMPLETE_ARCHIVE="${line#*=}";;
        FAST_PENDING_ENTRY=*) FAST_PENDING_ENTRIES+=("${line#*=}");;
      esac
    done
  fi
}

save_scope_stats(){
  [ "$NO_STATS" -eq 0 ] || return
  [ -n "${SCOPE_CONFIG_PATH:-}" ] || return
  [ -f "$SCOPE_CONFIG_PATH" ] || return
  FAST_STATS_TOTAL="${FAST_STATS_TOTAL:-0}"
  FULL_STATS_TOTAL="${FULL_STATS_TOTAL:-0}"
  FAST_STATS_RUNS="${FAST_STATS_RUNS:-0}"
  FULL_STATS_RUNS="${FULL_STATS_RUNS:-0}"
  FAST_STATS_TOTAL_VALUE="$FAST_STATS_TOTAL" \
  FULL_STATS_TOTAL_VALUE="$FULL_STATS_TOTAL" \
  FAST_STATS_RUNS_VALUE="$FAST_STATS_RUNS" \
  FULL_STATS_RUNS_VALUE="$FULL_STATS_RUNS" \
  SCOPE_CONFIG_PATH="$SCOPE_CONFIG_PATH" \
python3 <<'PY'
import os, pathlib, re
path = pathlib.Path(os.environ["SCOPE_CONFIG_PATH"])
text = path.read_text()
fields = {
    "fast_total_seconds": os.environ["FAST_STATS_TOTAL_VALUE"],
    "full_total_seconds": os.environ["FULL_STATS_TOTAL_VALUE"],
    "fast_runs": os.environ["FAST_STATS_RUNS_VALUE"],
    "full_runs": os.environ["FULL_STATS_RUNS_VALUE"],
}
for field, value in fields.items():
    pattern = re.compile(rf"({field}:\s*)([0-9]+)")
    text, count = pattern.subn(lambda m, v=value: f"{m.group(1)}{v}", text, count=1)
path.write_text(text)
PY
}

scope_config_write_pending_entries(){
  [ -n "${SCOPE_CONFIG_PATH:-}" ] || return
  if ! command -v python3 >/dev/null 2>&1; then
    return
  fi
  local pending_data=""
  if [ ${#FAST_PENDING_ENTRIES[@]} -gt 0 ]; then
    pending_data=$(printf '%s\n' "${FAST_PENDING_ENTRIES[@]}")
  fi
  FAST_PENDING_DATA="$pending_data" \
  SCOPE_CONFIG_PATH="$SCOPE_CONFIG_PATH" \
python3 <<'PY'
import os, pathlib, re
path = pathlib.Path(os.environ["SCOPE_CONFIG_PATH"])
text = path.read_text()
raw = os.environ.get("FAST_PENDING_DATA", "")
entries = [line.strip() for line in raw.splitlines() if line.strip()]
if entries:
    repl = "fast_pending_paths:\n" + "\n".join(f"  - {line}" for line in entries)
else:
    repl = "fast_pending_paths: []"
pattern = re.compile(r"^\s*fast_pending_paths:\s*(\[\]|(?:\n(?:\s+-\s.*\n?)*))", re.MULTILINE)
if pattern.search(text):
    text = pattern.sub(repl, text, count=1)
else:
    text = text.replace("MACHINE_STATS:", "MACHINE_STATS:\n" + repl, 1)
path.write_text(text)
PY
}

scope_config_append_pending_entry(){
  local tag="$1" scope="$2" archive="$3"
  [ -n "$tag" ] || return
  local serialized="${tag}|${scope:-"-"}|${archive:-"-"}"
  local -a updated=()
  local entry
  for entry in "${FAST_PENDING_ENTRIES[@]}"; do
    local existing="${entry%%|*}"
    if [ "$existing" = "$tag" ]; then
      continue
    fi
    updated+=("$entry")
  done
  updated+=("$serialized")
  FAST_PENDING_ENTRIES=("${updated[@]}")
  local count=${#FAST_PENDING_ENTRIES[@]}
  if [ "$count" -gt 10 ]; then
    local start=$((count - 10))
    FAST_PENDING_ENTRIES=("${FAST_PENDING_ENTRIES[@]:$start:10}")
  fi
  scope_config_write_pending_entries
}

scope_config_clear_pending_entries(){
  FAST_PENDING_ENTRIES=()
  scope_config_write_pending_entries
}

report_scan_stats(){
  local store="${1:-0}"
  [ "$NO_STATS" -eq 0 ] || return
  local ms=0
  if [ "$FAST_ARCHIVE_MODE" -eq 1 ]; then
    ms="${FAST_SCAN_SECONDS:-0}"
    if [ "$ms" -le 0 ]; then
      return
    fi
    if [ "$VERBOSE" -eq 1 ]; then
FAST_MS="$ms" FULL_TOTAL="$FULL_STATS_TOTAL" FULL_RUNS="$FULL_STATS_RUNS" python3 <<'PY'
import os
fast_ms = int(os.environ.get("FAST_MS", "0"))
full_total = int(os.environ.get("FULL_TOTAL", "0"))
full_runs = int(os.environ.get("FULL_RUNS", "0"))
fast_sec = fast_ms / 1000.0
if full_runs > 0:
    avg_full = full_total / float(full_runs)
    gain = avg_full - fast_sec
    print(f"[INFO] Stat scan rapide : {fast_sec:.3f}s | moyenne scan complet {avg_full:.3f}s (gain estimé {gain:+.3f}s, historique {full_runs} runs)")
else:
    print(f"[INFO] Stat scan rapide : {fast_sec:.3f}s | aucun historique complet enregistré.")
PY
    fi
    if [ "$store" -eq 1 ] && [ "$NO_STATS" -eq 0 ]; then
      local sec=$(( (ms + 999) / 1000 ))
      [ "$sec" -lt 1 ] && sec=1
      FAST_STATS_TOTAL=$((FAST_STATS_TOTAL + sec))
      FAST_STATS_RUNS=$((FAST_STATS_RUNS + 1))
      save_scope_stats
    fi
  else
    ms="${FULL_SCAN_SECONDS:-0}"
    if [ "$ms" -le 0 ]; then
      return
    fi
    if [ "$VERBOSE" -eq 1 ]; then
      FULL_MS="$ms" FAST_TOTAL="$FAST_STATS_TOTAL" FAST_RUNS="$FAST_STATS_RUNS" python3 <<'PY'
import os
full_ms = int(os.environ.get("FULL_MS", "0"))
fast_total = int(os.environ.get("FAST_TOTAL", "0"))
fast_runs = int(os.environ.get("FAST_RUNS", "0"))
full_sec = full_ms / 1000.0
if fast_runs > 0:
    avg_fast = fast_total / float(fast_runs)
    delta = full_sec - avg_fast
    print(f"[INFO] Stat scan complet : {full_sec:.3f}s | moyenne scan rapide {avg_fast:.3f}s (écart {delta:+.3f}s, historique {fast_runs} runs)")
else:
    print(f"[INFO] Stat scan complet : {full_sec:.3f}s | aucun historique rapide enregistré.")
PY
    fi
    if [ "$store" -eq 1 ] && [ "$NO_STATS" -eq 0 ]; then
      local sec=$(( (ms + 999) / 1000 ))
      [ "$sec" -lt 1 ] && sec=1
      FULL_STATS_TOTAL=$((FULL_STATS_TOTAL + sec))
      FULL_STATS_RUNS=$((FULL_STATS_RUNS + 1))
      save_scope_stats
    fi
  fi
}

warn_pending_fast_archives(){
  if [ "$PENDING_INCOMPLETE_ARCHIVE" -ne 1 ]; then
    return
  fi
  echo "[warn] Archive rapide précédente en attente de validation complète."
  if [ ${#FAST_PENDING_ENTRIES[@]} -eq 0 ]; then
    info "  (Aucune entrée détaillée — exécuter un --scope complet pour confirmer.)"
    return
  fi
  info "  Fenêtres rapides à confirmer :"
  local entry tag scope archive
  for entry in "${FAST_PENDING_ENTRIES[@]}"; do
    IFS='|' read -r tag scope archive <<<"$entry"
    info "    • ${tag} (scope=${scope:-'-'}, archive=${archive:-'-'})"
  done
}

ensure_core_file(){
  local rel="$1" label="$2"
  if [ -f "$rel" ]; then
    local found=0
    local item
    for item in "${include_rel[@]}"; do
      if [ "$item" = "$rel" ]; then
        found=1
        break
      fi
    done
    if [ "$found" -eq 0 ]; then
      include_rel+=("$rel")
    fi
    CACHE_STATUS["$rel"]="$label"
  else
    CORE_MISSING+=("$rel")
  fi
}
mktemp_under_base(){
  local template="$1" tmp
  if tmp=$(mktemp -p "$BASE_ABS" "$template" 2>/dev/null); then
    printf '%s\n' "$tmp"
  else
    tmp=$(mktemp -t "$template" 2>/dev/null)
    if [ -z "$tmp" ]; then
      tmp=$(mktemp "$template")
    fi
    printf '%s\n' "$tmp"
  fi
}

STATE_FILE_WRITE(){
  local op="$1" manifest="$2" operation_tag="$3" generation="${4:-$GENERATION_INDEX}"
  local bootstrap_flag="${5:-$STATE_BOOTSTRAP_PENDING}"
  local divergence="${6:-$DIVERGENCE_INDEX}"
  local version="${7:-$VERSION_INDEX}"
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
    printf 'timestamp=%s\n' "$(date +%s)"
    printf 'generation=%s\n' "$generation"
    printf 'bootstrap_pending=%s\n' "$bootstrap_flag"
    printf 'divergence=%s\n' "$divergence"
    printf 'version=%s\n' "$version"
  } > "$tmp"
  mv "$tmp" "$STATE_FILE"
}

STATE_FILE_READ(){
  local path="$1"
  [ -f "$path" ] || return
  while IFS='=' read -r key value; do
    case "$key" in
      last_operation) STATE_LAST_OPERATION="$value";;
      timestamp) STATE_LAST_TIMESTAMP="$value";;
      generation) GENERATION_INDEX=${value:-0};;
      bootstrap_pending) STATE_BOOTSTRAP_PENDING=${value:-0};;
      divergence) DIVERGENCE_INDEX=${value:-0};;
      version) VERSION_INDEX=${value:-0};;
    esac
  done < "$path"
}

collect_first_run(){
  if [ "$NO_STATS" -eq 0 ]; then
    FULL_SCAN_START=$(date +%s%N)
  fi
  while IFS= read -r -d '' file; do
    rel="${file#./}"
    [ -z "$rel" ] && continue
    add_candidate_rel "$rel"
  done < <(find . -maxdepth 1 -type f ! -xtype l -print0)
  for primary in "${DEFAULT_PRIMARY_DIRS[@]}"; do
    if [ -d "$primary" ]; then
      while IFS= read -r -d '' file; do
        add_candidate_rel "$file"
      done < <(find "$primary" -type f ! -xtype l -print0)
    fi
  done
  if [ "$NO_STATS" -eq 0 ]; then
    FULL_SCAN_SECONDS=$(( ( $(date +%s%N) - FULL_SCAN_START ) / 1000000 ))
  fi
}

collect_incremental(){
  local find_cmd=(find .)
  if [ "$NO_STATS" -eq 0 ]; then
    FULL_SCAN_START=$(date +%s%N)
  fi
  if [ ${#CACHE_PRUNE_LIST[@]} -gt 0 ]; then
    local dir
    for dir in "${CACHE_PRUNE_LIST[@]}"; do
      [ -z "$dir" ] && continue
      find_cmd+=( -path "./$dir" -prune -o )
    done
  fi
  find_cmd+=( -type f ! -xtype l \
    ! -path './build_nav/*' \
    ! -path '*/build_nav/*' \
    -print0 )
  while IFS= read -r -d '' file; do
    add_candidate_rel "${file#./}"
  done < <("${find_cmd[@]}")
  if [ "$NO_STATS" -eq 0 ]; then
    FULL_SCAN_SECONDS=$(( ( $(date +%s%N) - FULL_SCAN_START ) / 1000000 ))
  fi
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
      "$BASE_ABS"|"$BASE_ABS"/*) ;;
      *) continue;;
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

add_candidate_rel(){
  local rel="$1"
  rel=$(sanitize_rel_path "$rel") || return
  case "$rel" in
    .*|*/.*) return;;
    build_nav|build_nav/*|*/build_nav|*/build_nav/*)
      CACHE_STATUS["$rel"]="obsolete-program"
      return
      ;;
  esac

  # Apply scope tag filters (hidden/not-hidden markings)
  # OPTIMIZATION: Skip filtering entirely if no rules configured (checked once at startup)
  if [ "${SCOPE_FILTERING_ENABLED:-1}" -eq 1 ]; then
    if declare -f should_include_path &>/dev/null; then
      if ! should_include_path "$rel"; then
        CACHE_STATUS["$rel"]="skipped-scope-hidden"
        return
      fi
    fi
  fi

  local dir
  for dir in "${EXCLUDE_DIRS[@]}"; do
    if [ "$rel" = "$dir" ] || [[ "$rel" == "$dir/"* ]]; then
      local base_reason="${SKIP_REASON[$dir]:-${SKIP_REASON[$rel]}}"
      case "$base_reason" in
        program-obsolete) CACHE_STATUS["$rel"]="obsolete-program";;
        user-exclude) CACHE_STATUS["$rel"]="skipped-exclude";;
        *) CACHE_STATUS["$rel"]="skipped";;
      esac
      return
    fi
  done
  if [ -n "${SKIP_PATHS[$rel]+x}" ]; then
    local reason="${SKIP_REASON[$rel]:-skip}"
    case "$reason" in
      user-exclude) CACHE_STATUS["$rel"]="skipped-exclude";;
      scope-expired) CACHE_STATUS["$rel"]="obsolete-scope";;
      program-obsolete) CACHE_STATUS["$rel"]="obsolete-program";;
      dry-manifest) ;;
      cache-file) ;;
      *) CACHE_STATUS["$rel"]="skipped";;
    esac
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

while [ $# -gt 0 ]; do
  case "$1" in
    -C) shift; BASE_DIR="${1:-.}";;
    -o|--output) shift; OUTPUT_NAME="${1:-}";;
    --identity) shift; IDENTITY_OVERRIDE="${1:-}"; IDENTITY_EXPLICIT=1;;
    --manifest) shift; MANIFEST_CUSTOM="${1:-}";;
    --scope) shift; SCOPE_SPEC="${1:-}"; SCOPE_SPECS+=("$SCOPE_SPEC");;
    --compress)
      if [ $# -ge 2 ]; then
        NEXT_COMPRESS_ARG="$2"
        if [[ "$NEXT_COMPRESS_ARG" != -* ]]; then
          shift
          COMPRESS_REQUESTED_MODE="$1"
        else
          COMPRESS_REQUESTED_MODE="auto"
        fi
        unset NEXT_COMPRESS_ARG
      else
        COMPRESS_REQUESTED_MODE="auto"
      fi
      COMPRESS_MODE="${COMPRESS_REQUESTED_MODE,,}"
      COMPRESS_REQUESTED_MODE="${COMPRESS_REQUESTED_MODE^^}"
      ;;
    --operation) shift; OPERATION="${1:-auto}";;
    --promote-id) shift; PROMOTE_ID="${1:-}";;
    --registry-get) shift; REGISTRY_GET_ID="${1:-}";;
    --exclude) shift; EXCLUDE_LIST+=("${1:-}");;
    --cache-clean) CACHE_CLEAN=1;;
    --cache-repair) CACHE_REPAIR=1;;
    --cache-exclude-config) shift; CACHE_EXCLUDE_CONFIG="${1:-}";;
    --no-cache) USE_CACHE=0;;
    --no-scope)
      # Check if next argument is a path (doesn't start with -)
      if [[ -n "${2:-}" && ! "${2:-}" =~ ^- ]]; then
        shift
        NO_SCOPE_PATHS+=("$1")
      else
        NO_SCOPE_DISABLE_ALL=1
      fi
      ;;
    --first-run) FIRST_RUN=1;;
    --reset-generation) RESET_GENERATION=1;;
    --initialize) INITIALIZE=1;;
    --recursive-archive) INCLUDE_RECURSIVE_ARCHIVE=1;;
    --dry-run) DRY_RUN=1;;
    --verbose) VERBOSE=1;;
    --no-stat) NO_STATS=1;;
    --list-archives) LIST_ARCHIVES=1;;
    --) shift; FILES_FROM_ARGS+=("$@"); break;;
    -*) die "Option inconnue: $1";;
    *) FILES_FROM_ARGS+=("$1");;
  esac
  shift
done

if [ ${#SCOPE_SPECS[@]} -eq 0 ]; then
  SCOPE_SPEC="-"
  SCOPE_SPECS+=("$SCOPE_SPEC")
else
  SCOPE_SPEC="${SCOPE_SPECS[$(( ${#SCOPE_SPECS[@]} - 1 ))]}"
fi

if [ "$VERBOSE" -eq 0 ]; then
  NO_STATS=1
fi

CORE_MISSING=()
SCOPE_SKIP_LOG=()

STATE_CURRENT_OPERATION="compress"
if [ "$FIRST_RUN" -eq 1 ]; then
  STATE_CURRENT_OPERATION="first-run"
elif [ "$INITIALIZE" -eq 1 ]; then
  STATE_CURRENT_OPERATION="initialize"
fi

BASE_ABS=$(cd "$BASE_DIR" 2>/dev/null && pwd) || die "Répertoire introuvable: $BASE_DIR"
pushd "$BASE_ABS" >/dev/null || die "Impossible de se placer dans $BASE_ABS"
trap 'popd >/dev/null' EXIT

SMTREE_MODULE_PATH="$BASE_ABS/CORE/smtree.3src"
if [ -f "$SMTREE_MODULE_PATH" ]; then
  # shellcheck disable=SC1090
  if source "$SMTREE_MODULE_PATH"; then
    SMTREE_MODULE_AVAILABLE=1
  fi
fi

SCOPE_CONFIG_PATH="$BASE_ABS/$SCOPE_CONFIG_RELATIVE"
ensure_scope_config
load_scope_stats
vinfo "Mode --verbose actif"
warn_pending_fast_archives

load_skeleton_exclude_patterns "$CACHE_EXCLUDE_CONFIG"
if [ -f "$SKELETON_EXCLUDE_CONFIG_PATH" ]; then
  config_display="$SKELETON_EXCLUDE_CONFIG_PATH"
  if [[ "$config_display" == "$BASE_ABS/"* ]]; then
    config_display="${config_display#"$BASE_ABS"/}"
  fi
  info "Squelette: motifs exclus (${#SKELETON_EXCLUDE_PATTERNS[@]}) depuis ${config_display}"
else
  info "Squelette: motifs exclus (${#SKELETON_EXCLUDE_PATTERNS[@]}) (défaut)"
fi

if [ -n "${IDENTITY_OVERRIDE:-}" ]; then
  IDENTITY_INPUT="$IDENTITY_OVERRIDE"
else
  IDENTITY_INPUT="SM"
  default_state_id=$(sanitize_identity "$IDENTITY_INPUT")
  default_state_path="$BASE_ABS/identity_${default_state_id}_state"
  if [ ! -f "$default_state_path" ]; then
    host_identity="${current_user}@${current_host}"
    host_state_id=$(sanitize_identity "$host_identity")
    host_state_path="$BASE_ABS/identity_${host_state_id}_state"
    if [ -f "$host_state_path" ]; then
      IDENTITY_INPUT="$host_identity"
    fi
  fi
fi

if [ "$IDENTITY_EXPLICIT" -eq 0 ]; then
  ANON_ARCHIVE_MODE=1
else
  ANON_ARCHIVE_MODE=0
fi

IDENTITY_TAG=$(sanitize_identity "$IDENTITY_INPUT")
MODEL_TAG="$IDENTITY_TAG"
USER_HOST_TAG=$(sanitize_identity "${current_user}@${current_host}")
DEFAULT_MANIFEST_NAME="SM_${IDENTITY_TAG}.tsv"
DEFAULT_FULL_MANIFEST_NAME="SM_FULL_${IDENTITY_TAG}.tsv"
DEFAULT_CACHE_NAME="SM_SKELETON_${IDENTITY_TAG}.tsv"
DEFAULT_SCOPE_LOG_NAME="SM_SCOPE_${IDENTITY_TAG}.log"
STATE_BASENAME="identity_${IDENTITY_TAG}_state"

# Handle --no-scope: two modes
if [ "$NO_SCOPE_DISABLE_ALL" -eq 1 ]; then
  # Mode 1: --no-scope (no argument) - disable entire scope system
  SCOPE_FILTERING_ENABLED=0
  echo "[scope] --no-scope (disable all): scope system completely disabled" >&2
else
  # Mode 2: Normal scope processing or --no-scope PATH

  # Convert --no-scope PATH entries to hidden:PATH scope specs
  for no_scope_path in "${NO_SCOPE_PATHS[@]}"; do
    SCOPE_SPECS+=("hidden:$no_scope_path")
    echo "[scope] --no-scope '$no_scope_path': marking as hidden" >&2
  done

  # Load scope configuration for this identity
  if declare -f load_scope_config &>/dev/null; then
    load_scope_config
    # OPTIMIZATION: Check ONCE if filtering is needed (not per-file!)
    if declare -f check_if_scope_filtering_needed &>/dev/null; then
      check_if_scope_filtering_needed
    fi
  fi

  # Parse scope arguments (separate tags from time specs)
  if declare -f parse_scope_arguments &>/dev/null; then
    if ! parse_scope_arguments; then
      die "Failed to parse --scope arguments"
    fi
  fi
fi

LEGACY_MANIFEST_NAMES=(
  "SM_${IDENTITY_TAG}.tsv"
  "SM_${IDENTITY_TAG}"
  "SAFE_MANIFEST_${IDENTITY_TAG}.tsv"
  "SAFE_MANIFEST_${IDENTITY_TAG}"
  "SAFE_MANIFEST.tsv"
  "SAFE_MANIFEST"
)

apply_manifest(){
  local raw="$1"
  raw=$(apply_identity_template "$raw")
  sanitize_rel_path "$raw"
}

if [ -n "${MANIFEST_CUSTOM:-}" ]; then
  if [[ "$MANIFEST_CUSTOM" == /* ]]; then
    case "$MANIFEST_CUSTOM" in
      "$BASE_ABS"/*)
        MANIFEST_RELATIVE="${MANIFEST_CUSTOM:-}"
        MANIFEST_RELATIVE="${MANIFEST_RELATIVE#"$BASE_ABS"/}"
        ;;
      *) die "Le manifeste doit appartenir à $BASE_ABS" ;;
    esac
  else
    MANIFEST_RELATIVE=$(apply_manifest "$MANIFEST_CUSTOM") || die "Chemin manifeste invalide: $MANIFEST_CUSTOM"
  fi
else
  MANIFEST_RELATIVE="$DEFAULT_MANIFEST_NAME"
fi

TARGET_MANIFEST_PATH="$BASE_ABS/$MANIFEST_RELATIVE"
STATE_FILE="$BASE_ABS/$STATE_BASENAME"
STATE_FILE_READ "$STATE_FILE"
STATE_BOOTSTRAP_PENDING=${STATE_BOOTSTRAP_PENDING:-0}
DIVERGENCE_INDEX=${DIVERGENCE_INDEX:-0}
VERSION_INDEX=${VERSION_INDEX:-0}
ARCHIVE_DIVERGENCE=$DIVERGENCE_INDEX
ARCHIVE_VERSION=$VERSION_INDEX

if [ "$INITIALIZE" -eq 1 ]; then
  smtree_on_initialize_flag
fi

ARCHIVE_IDENTITY_DIR_REL="$ARCHIVE_REGISTRY_ROOT/$IDENTITY_TAG"
ARCHIVE_STORE_REL="$ARCHIVE_IDENTITY_DIR_REL/archives"
ARCHIVE_STORE_PATH="$BASE_ABS/$ARCHIVE_STORE_REL"
ARCHIVE_REGISTRY_REL="$ARCHIVE_IDENTITY_DIR_REL/registry.jsonl"
ARCHIVE_REGISTRY_PATH="$BASE_ABS/$ARCHIVE_REGISTRY_REL"
ensure_archive_registry
load_previous_archive_metadata

if [ -n "${REGISTRY_GET_ID:-}" ]; then
  registry_print_entry "$REGISTRY_GET_ID"
fi

if [ "$OPERATION" = "promote" ]; then
  perform_promotion
fi

if [ "$LIST_ARCHIVES" -eq 1 ]; then
  list_archive_registry
  exit 0
fi

if [ "$RESET_GENERATION" -eq 1 ]; then
  confirm_reset_generation
  RESET_GENERATION_PREVIOUS="$GENERATION_INDEX"
  if [ "$DRY_RUN" -eq 0 ] && [ -f "$STATE_FILE" ]; then
    reset_backup="${STATE_FILE}.pre-reset.$(date '+%Y%m%d-%H%M%S')"
    cp -a -- "$STATE_FILE" "$reset_backup"
    if [[ "$reset_backup" == "$BASE_ABS/"* ]]; then
      info "[reset] Copie de l'état précédent: ${reset_backup#"$BASE_ABS"/}"
    else
      info "[reset] Copie de l'état précédent: $reset_backup"
    fi
  fi
  GENERATION_INDEX=0
  GENERATION_NEXT=0
  GENERATION_INCREMENT_PENDING=0
  DIVERGENCE_INDEX=0
  DIVERGENCE_NEXT=0
  DIVERGENCE_INCREMENT_PENDING=0
  VERSION_INDEX=0
  VERSION_NEXT=0
  VERSION_INCREMENT_PENDING=0
  RESET_GENERATION_APPLIED=1
  info "[reset] Compteur d'archive remis à zéro pour '$IDENTITY_TAG' (ancien index: ${RESET_GENERATION_PREVIOUS})"
fi
GENERATION_NEXT=$GENERATION_INDEX
if [ -n "${STATE_LAST_OPERATION:-}" ]; then
  echo "[info] Dernière opération enregistrée: $STATE_LAST_OPERATION"
  if [ -n "${STATE_LAST_TIMESTAMP:-}" ]; then
    echo "[info] Horodatage précédent: $(date -d "@${STATE_LAST_TIMESTAMP}" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo "$STATE_LAST_TIMESTAMP")"
  fi
  if [ "$STATE_LAST_OPERATION" != "extract" ] && [ "$OPERATION" = "auto" ]; then
    echo "[info] Conseil: exécuter smextract avant une nouvelle compression si nécessaire."
  fi
fi

OPERATION=$(to_lower "$OPERATION")
OPERATION=${OPERATION:-}
OPERATION=${OPERATION//_/-}
case "$OPERATION" in
  auto) ;;
  new-user|new-server)
    FORCE_FIRST_RUN=1
    MANIFEST_RELATIVE="SM_${IDENTITY_TAG}.tsv"
    TARGET_MANIFEST_PATH="$BASE_ABS/$MANIFEST_RELATIVE"
    ;;
  new-manifest)
    FORCE_FIRST_RUN=1
    if [ -z "${MANIFEST_CUSTOM:-}" ]; then
      MANIFEST_RELATIVE="SM_${IDENTITY_TAG}_$(date '+%Y%m%d-%H%M%S').tsv"
    else
      MANIFEST_RELATIVE=$(apply_manifest "$MANIFEST_CUSTOM") || die "Chemin manifeste invalide: $MANIFEST_CUSTOM"
    fi
    TARGET_MANIFEST_PATH="$BASE_ABS/$MANIFEST_RELATIVE"
    ;;
  fork)
    FORCE_FIRST_RUN=1
    [ -n "${MANIFEST_CUSTOM:-}" ] || die "L'opération fork requiert --manifest <nom>"
    MANIFEST_RELATIVE=$(apply_manifest "$MANIFEST_CUSTOM") || die "Chemin manifeste invalide: $MANIFEST_CUSTOM"
    TARGET_MANIFEST_PATH="$BASE_ABS/$MANIFEST_RELATIVE"
    ;;
  copy)
    [ -n "${MANIFEST_CUSTOM:-}" ] || die "L'opération copy requiert --manifest <nom>"
    MANIFEST_RELATIVE=$(apply_manifest "$MANIFEST_CUSTOM") || die "Chemin manifeste invalide: $MANIFEST_CUSTOM"
    TARGET_MANIFEST_PATH="$BASE_ABS/$MANIFEST_RELATIVE"
    COPY_TO_SOURCE=1
    ;;
  mirror)
    [ -n "${MANIFEST_CUSTOM:-}" ] || die "L'opération mirror requiert --manifest <nom>"
    MANIFEST_RELATIVE=$(apply_manifest "$MANIFEST_CUSTOM") || die "Chemin manifeste invalide: $MANIFEST_CUSTOM"
    TARGET_MANIFEST_PATH="$BASE_ABS/$MANIFEST_RELATIVE"
    COPY_TO_SOURCE=1
    MIRROR_TO_SOURCE=1
    ;;
  promote)
    OPERATION="promote"
    STAGE_PROMOTION=1
    ;;
  *)
    die "Opération inconnue: $OPERATION"
    ;;
esac

full_manifest_dir=$(dirname -- "$MANIFEST_RELATIVE")
if [ "$full_manifest_dir" = "." ]; then
  FULL_MANIFEST_RELATIVE="$DEFAULT_FULL_MANIFEST_NAME"
else
  FULL_MANIFEST_RELATIVE="$full_manifest_dir/$DEFAULT_FULL_MANIFEST_NAME"
fi
FULL_MANIFEST_TARGET_PATH="$BASE_ABS/$FULL_MANIFEST_RELATIVE"
if [ "$full_manifest_dir" = "." ]; then
  CACHE_RELATIVE="$DEFAULT_CACHE_NAME"
  CACHE_DRY_RELATIVE="${DEFAULT_CACHE_NAME}.dryrun"
else
  CACHE_RELATIVE="$full_manifest_dir/$DEFAULT_CACHE_NAME"
  CACHE_DRY_RELATIVE="$full_manifest_dir/${DEFAULT_CACHE_NAME}.dryrun"
fi
CACHE_TARGET_PATH="$BASE_ABS/$CACHE_RELATIVE"
CACHE_DRY_TARGET_PATH="$BASE_ABS/$CACHE_DRY_RELATIVE"
if [ "$full_manifest_dir" = "." ]; then
  SCOPE_LOG_RELATIVE="$DEFAULT_SCOPE_LOG_NAME"
  SCOPE_LOG_DRY_RELATIVE="${DEFAULT_SCOPE_LOG_NAME}.dryrun"
else
  SCOPE_LOG_RELATIVE="$full_manifest_dir/$DEFAULT_SCOPE_LOG_NAME"
  SCOPE_LOG_DRY_RELATIVE="$full_manifest_dir/${DEFAULT_SCOPE_LOG_NAME}.dryrun"
fi
SCOPE_LOG_TARGET_PATH="$BASE_ABS/$SCOPE_LOG_RELATIVE"
SCOPE_LOG_DRY_TARGET_PATH="$BASE_ABS/$SCOPE_LOG_DRY_RELATIVE"
MANIFEST_DRY_RELATIVE="$MANIFEST_RELATIVE.dryrun"
FULL_MANIFEST_DRY_RELATIVE="$FULL_MANIFEST_RELATIVE.dryrun"
MANIFEST_DRY_TARGET_PATH="$BASE_ABS/$MANIFEST_DRY_RELATIVE"
FULL_MANIFEST_DRY_TARGET_PATH="$BASE_ABS/$FULL_MANIFEST_DRY_RELATIVE"

smtree_configure_fast_initialize

FIRST_RUN_PURGED=0
if [ "$FIRST_RUN" -eq 1 ]; then
  smtree_handle_first_run
fi

process_excludes
detect_nxmot_dirs
for nx_dir in "${NX_INCLUDE_DIRS[@]}"; do
  sanitized=$(sanitize_rel_path "$nx_dir" 2>/dev/null) || continue
  if [ -d "$BASE_ABS/$sanitized" ]; then
    add_include_dir "$sanitized" "nxmot"
  fi
done
for default_dir in "${DEFAULT_INCLUDE_DIRS[@]}"; do
  sanitized=$(sanitize_rel_path "$default_dir" 2>/dev/null) || continue
  if [ -d "$BASE_ABS/$sanitized" ]; then
    add_include_dir "$sanitized" "default"
  fi
done
process_includes
auto_exclude_build_nav
normalize_scope_specs
detect_partial_journals
evaluate_compress_policy
derive_archive_window
report_archive_window_override

if [ "$CACHE_CLEAN" -eq 1 ]; then
  cache_clean
fi

if [ "$CACHE_REPAIR" -eq 1 ]; then
  cache_repair
fi

# Déterminer manifeste source (si existant)
if [ "$FORCE_FIRST_RUN" -eq 0 ]; then
  potentials=()
  potentials+=("$TARGET_MANIFEST_PATH")
  potentials+=("$BASE_ABS/$DEFAULT_MANIFEST_NAME")
  for legacy in "${LEGACY_MANIFEST_NAMES[@]}"; do
    potentials+=("$BASE_ABS/$legacy")
  done
  declare -A _seen=()
  for candidate in "${potentials[@]}"; do
    [ -z "$candidate" ] && continue
    if [ -n "${_seen[$candidate]+x}" ]; then
      continue
    fi
    _seen[$candidate]=1
    if [ -f "$candidate" ]; then
      SOURCE_MANIFEST_PATH="$candidate"
      break
    fi
  done
  unset _seen potentials candidate
else
  SOURCE_MANIFEST_PATH=""
fi

register_skip "$MANIFEST_RELATIVE"
register_skip "$FULL_MANIFEST_RELATIVE"
register_skip "$CACHE_RELATIVE"
register_skip "$CACHE_DRY_RELATIVE"
register_skip "$SCOPE_LOG_RELATIVE"
register_skip "$SCOPE_LOG_DRY_RELATIVE"
register_skip_reason "$MANIFEST_DRY_RELATIVE" "dry-manifest"
register_skip_reason "$FULL_MANIFEST_DRY_RELATIVE" "dry-manifest"
register_skip_reason "$SCOPE_LOG_DRY_RELATIVE" "scope-log"
for legacy in "${LEGACY_MANIFEST_NAMES[@]}"; do
  register_skip "$legacy"
done
if [ -f "$CACHE_TARGET_PATH" ]; then
  load_dir_cache "$CACHE_TARGET_PATH" "primé"
fi
if [ "$DRY_RUN" -eq 1 ] && [ -f "$CACHE_DRY_TARGET_PATH" ]; then
  load_dir_cache "$CACHE_DRY_TARGET_PATH" "dry-run"
fi

if [ "$DRY_RUN" -eq 1 ] && [ -f "$MANIFEST_DRY_TARGET_PATH" ]; then
  load_manifest "$MANIFEST_DRY_TARGET_PATH"
  if [ -f "$FULL_MANIFEST_DRY_TARGET_PATH" ]; then
    load_full_manifest "$FULL_MANIFEST_DRY_TARGET_PATH"
  fi
  SIMULATION_REF_PATH="$MANIFEST_DRY_TARGET_PATH"
  SIMULATION_REF_SOURCE="dry-run"
  SIMULATION_REF_TIMESTAMP=$(stat -c %Y "$MANIFEST_DRY_TARGET_PATH" 2>/dev/null || stat -f %m "$MANIFEST_DRY_TARGET_PATH" 2>/dev/null || echo 0)
fi

if [ -n "${SOURCE_MANIFEST_PATH:-}" ]; then
  load_manifest "$SOURCE_MANIFEST_PATH"
  if [ -z "${SIMULATION_REF_PATH:-}" ]; then
    SIMULATION_REF_PATH="$SOURCE_MANIFEST_PATH"
    SIMULATION_REF_SOURCE="primary"
    SIMULATION_REF_TIMESTAMP=$(stat -c %Y "$SOURCE_MANIFEST_PATH" 2>/dev/null || stat -f %m "$SOURCE_MANIFEST_PATH" 2>/dev/null || echo 0)
  fi
fi

if [ -f "$FULL_MANIFEST_TARGET_PATH" ]; then
  load_full_manifest "$FULL_MANIFEST_TARGET_PATH"
fi

if [ -z "${SIMULATION_REF_PATH:-}" ]; then
  WARM_INIT=1
fi

prepare_cache_prune_list
announce_cache_prune

FAST_SCAN_SECONDS=0
FULL_SCAN_SECONDS=0

if [ "$FAST_ARCHIVE_REQUESTED" -eq 1 ]; then
  if [ "$FORCE_FIRST_RUN" -eq 0 ] && [ -n "${SOURCE_MANIFEST_PATH:-}" ] && [ "$WARM_INIT" -eq 0 ] && [ ${#FILES_FROM_ARGS[@]} -eq 0 ]; then
    FAST_ARCHIVE_MODE=1
    COMPRESS_EFFECTIVE_MODE="FAST"
    info "[fast] Archivage rapide via manifeste (aucun scan disque)."
    vwarn "Mode rapide actif : exécuter une collecte complète ultérieurement pour valider les fichiers oubliés."
  else
    FAST_ARCHIVE_MODE=0
    vinfo "Archivage rapide indisponible (first-run ou aucun manifeste fiable)."
  fi
else
  FAST_ARCHIVE_MODE=0
fi
vinfo "Mode --compress demandé: ${COMPRESS_REQUESTED_MODE}, effectif: ${COMPRESS_EFFECTIVE_MODE}"

if [ ${#FILES_FROM_ARGS[@]} -gt 0 ]; then
  vinfo "Collecte ciblée via chemins explicites"
  collect_from_args "${FILES_FROM_ARGS[@]}"
else
  if [ "$FORCE_FIRST_RUN" -eq 1 ] || [ -z "${SOURCE_MANIFEST_PATH:-}" ]; then
    vinfo "Collecte initiale (first run) — scan complet"
    collect_first_run
  elif [ "$FAST_INITIALIZE_MODE" -eq 1 ]; then
    vinfo "Collecte rapide (initialisation) via manifeste existant"
    collect_from_manifest_state
  elif [ "$FAST_ARCHIVE_MODE" -eq 1 ]; then
    vinfo "Collecte rapide depuis le manifeste (pas de find .)"
    collect_from_manifest_state
  else
    vinfo "Collecte incrémentale — scan des fichiers sous ${BASE_ABS}"
    collect_incremental
  fi
fi

if [ ${#CANDIDATE_REL[@]} -eq 0 ]; then
  if [ "$DRY_RUN" -eq 1 ]; then
    report_scan_stats 0
  else
    report_scan_stats 1
  fi
  info "Aucun fichier éligible trouvé."
  exit 0
fi

check_simulation_staleness

include_rel=()
for rel in "${CANDIDATE_REL[@]}"; do
  if [ -n "${SKIP_PATHS[$rel]+x}" ]; then
    continue
  fi
  if [ ! -f "$rel" ]; then
    continue
  fi
  mtime=$(get_mtime "$rel")
  scope_state=""
  if [ "$WARM_INIT" -eq 1 ]; then
    scope_state="in"
  else
    scope_state=$(classify_scope_mtime "$mtime")
  fi
  case "$scope_state" in
    in) ;;
    obsolete)
      if [ "$SIMULATION_STALE" -eq 1 ]; then
        CACHE_STATUS["$rel"]="obsolete-scope"
        SKIP_REASON["$rel"]="scope-expired"
      else
        CACHE_STATUS["$rel"]="skipped-scope"
        SKIP_REASON["$rel"]="scope-gap"
      fi
      continue
      ;;
    future|gap)
      CACHE_STATUS["$rel"]="skipped-scope"
      SKIP_REASON["$rel"]="scope-gap"
      continue
      ;;
  esac
  if ! archive_window_allows_mtime "$mtime"; then
    CACHE_STATUS["$rel"]="skipped-scope"
    if [ "$ARCHIVE_WINDOW_OVERRIDE" -eq 1 ]; then
      SKIP_REASON["$rel"]="compress-window"
    else
      SKIP_REASON["$rel"]="scope-window"
    fi
    continue
  fi
  size=$(get_size "$rel")
  hash=$(get_hash "$rel")
  md5=$(get_md5 "$rel")
  old_size="${STATE_SIZE[$rel]:-}"
  old_hash="${STATE_HASH[$rel]:-}"
  old_mtime="${STATE_MTIME[$rel]:-}"
  include_flag=0
  if [ "$scope_state" = "in" ]; then
    include_flag=1
  elif [ -z "$old_size" ] && [ -z "$old_hash" ] && [ -z "$old_mtime" ]; then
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
  UPDATED_MD5["$rel"]="$md5"
  UPDATED_MTIME["$rel"]="$mtime"
  TOTAL_SELECTED_BYTES=$((TOTAL_SELECTED_BYTES + size))
  if [ -n "${STATE_SIZE[$rel]+x}" ]; then
    if [ -n "$hash" ] && [ -n "$old_hash" ] && [ "$hash" = "$old_hash" ]; then
      CACHE_STATUS["$rel"]="cached"
    else
      CACHE_STATUS["$rel"]="uncached"
    fi
  else
    CACHE_STATUS["$rel"]="caching"
  fi
done

if [ ${#include_rel[@]} -eq 0 ]; then
  info "Aucun nouveau fichier à compresser (scope ou manifeste à jour)."
  exit 0
fi

if [ "$DRY_RUN" -eq 0 ] && { [ "$INITIALIZE" -eq 1 ] || [ "$FIRST_RUN" -eq 1 ]; }; then
  GENERATION_NEXT=$((GENERATION_INDEX + 1))
  GENERATION_INCREMENT_PENDING=1
else
  GENERATION_NEXT=$GENERATION_INDEX
fi

DIVERGENCE_NEXT=$DIVERGENCE_INDEX
VERSION_NEXT=$VERSION_INDEX
DIVERGENCE_INCREMENT_PENDING=0
VERSION_INCREMENT_PENDING=0
if [ "$DRY_RUN" -eq 0 ] && [ "$FIRST_RUN" -eq 1 ]; then
  if [ "$DIVERGENCE_INDEX" -ne 0 ] || [ "$VERSION_INDEX" -ne 0 ]; then
    DIVERGENCE_NEXT=0
    VERSION_NEXT=0
    DIVERGENCE_INCREMENT_PENDING=1
    VERSION_INCREMENT_PENDING=1
  fi
elif [ "$DRY_RUN" -eq 0 ] && [ "$INITIALIZE" -eq 1 ]; then
  if [ "$DIVERGENCE_INDEX" -eq 0 ]; then
    DIVERGENCE_NEXT=1
    VERSION_NEXT=0
    DIVERGENCE_INCREMENT_PENDING=1
    VERSION_INCREMENT_PENDING=1
  else
    VERSION_NEXT=$((VERSION_INDEX + 1))
    VERSION_INCREMENT_PENDING=1
  fi
fi

CORE_ONLY_MODE=0
if [ "$CORE_SCOPE_REQUESTED" -eq 1 ]; then
  CORE_ONLY_MODE=1
elif [ "$DRY_RUN" -eq 0 ] && [ "$INITIALIZE" -eq 1 ]; then
  CORE_ONLY_MODE=1
elif [ "$DRY_RUN" -eq 0 ] && [ "$GENERATION_INDEX" -eq 0 ] && [ "$GENERATION_INCREMENT_PENDING" -eq 1 ]; then
  CORE_ONLY_MODE=1
fi

if [ -z "${OUTPUT_NAME:-}" ]; then
  if [ "$ANON_ARCHIVE_MODE" -eq 1 ] && [ -n "${ARCHIVE_STORE_REL:-}" ]; then
    timestamp=$(date '+%Y%m%d-%H%M%S')
    OUTPUT_NAME="$ARCHIVE_STORE_REL/anon_${IDENTITY_TAG}_${timestamp}_$(printf '%06d' $RANDOM).tar.gz"
  else
    counter_label=""
    if [ "$GENERATION_NEXT" -gt 0 ]; then
      counter_label="${GENERATION_NEXT}"
    fi
    mid_parts=("$MODEL_TAG" "$IDENTITY_TAG")
    if [ -n "$counter_label" ]; then
      mid_parts+=("$counter_label")
    elif [ "$CORE_ONLY_MODE" -eq 1 ]; then
      mid_parts+=("core")
    fi
    mid_join=$(IFS=_; echo "${mid_parts[*]}")
    timestamp=$(date '+%Y%m%d-%H%M%S')
    OUTPUT_NAME="${USER_HOST_TAG}_${mid_join}_SM_SMART_${timestamp}.tar.gz"
  fi
fi
if [[ "$OUTPUT_NAME" != /* ]]; then
  OUTPUT_PATH="$BASE_ABS/$OUTPUT_NAME"
else
  OUTPUT_PATH="$OUTPUT_NAME"
fi

if [[ "$OUTPUT_PATH" == "$BASE_ABS/"* ]]; then
  OUTPUT_REL="${OUTPUT_PATH:-}"
  OUTPUT_REL="${OUTPUT_REL#"$BASE_ABS"/}"
else
  OUTPUT_REL="$OUTPUT_PATH"
fi
ARCHIVE_IDENTITY_REL="$OUTPUT_REL"

mkdir -p -- "$(dirname -- "$OUTPUT_PATH")"

if [ -e "$OUTPUT_PATH" ] && [ "$DRY_RUN" -eq 0 ]; then
  die "L'archive existe déjà: $OUTPUT_PATH"
else
  if [ "$CORE_ONLY_MODE" -eq 1 ] && [ "$DRY_RUN" -eq 0 ]; then
    echo "[info] attention: une archive SMART pour ${mid_join:-} pourrait déjà exister. Utilisez --output pour éviter un doublon si nécessaire."
  fi
fi

if [ "$DRY_RUN" -eq 1 ]; then
  info "[dry-run] écriture manifeste complet: $FULL_MANIFEST_TARGET_PATH"
else
  vwarn "Écriture du manifeste complet: interruption pourrait laisser un fichier partiel."
  write_full_manifest_file "$FULL_MANIFEST_TARGET_PATH"
  if [ -f "$TARGET_MANIFEST_PATH" ] && [ -f "$FULL_MANIFEST_TARGET_PATH" ]; then
    WARM_INIT=0
  fi
  align_manifest_timestamp "$FULL_MANIFEST_RELATIVE" "Manifeste complet"
fi

if [ "$CORE_ONLY_MODE" -eq 0 ]; then
  add_build_nav_file "$MANIFEST_RELATIVE" "$(basename "$MANIFEST_RELATIVE")" "model"
  add_build_nav_file "$FULL_MANIFEST_RELATIVE" "$(basename "$FULL_MANIFEST_RELATIVE")" "model"
fi
add_build_nav_file "$CACHE_TARGET_PATH" "$(basename "$CACHE_RELATIVE")" "skeleton"
add_build_nav_file "$SCOPE_CONFIG_RELATIVE" "$SCOPE_CONFIG_RELATIVE" "config"
add_build_nav_file "$STATE_FILE" "$(basename "$STATE_FILE")" "model"
generate_dir_cache
cache_summary=$(describe_dir_cache_delta)

ensure_core_file "smcompress.sh" "core"
ensure_core_file "smextract.sh" "core"

if [ "$DRY_RUN" -eq 0 ]; then
  vwarn "Écriture du manifeste principal: éviter d'interrompre."
  write_manifest "$TARGET_MANIFEST_PATH"
  align_manifest_timestamp "$MANIFEST_RELATIVE" "Manifeste principal"
  if [ "$USE_CACHE" -eq 1 ]; then
    vwarn "Mise à jour du squelette: interruption risquée."
    write_dir_cache "$CACHE_TARGET_PATH"
    info "Squelette sauvegardé: ${CACHE_RELATIVE}"
    if [ -f "$CACHE_DRY_TARGET_PATH" ]; then
      rm -f "$CACHE_DRY_TARGET_PATH"
      info "Squelette dry-run nettoyé."
    fi
  else
    if [ -f "$CACHE_DRY_TARGET_PATH" ]; then
      rm -f "$CACHE_DRY_TARGET_PATH"
    fi
  fi
  if [ -f "$MANIFEST_DRY_TARGET_PATH" ]; then
    rm -f "$MANIFEST_DRY_TARGET_PATH"
  fi
  if [ -f "$FULL_MANIFEST_DRY_TARGET_PATH" ]; then
    rm -f "$FULL_MANIFEST_DRY_TARGET_PATH"
  fi
  scope_config_record_window
  if [ "$FAST_ARCHIVE_MODE" -eq 1 ]; then
    scope_config_set_pending 1
    if [ -n "$SCOPE_LAST_TAG" ]; then
      scope_config_append_pending_entry "$SCOPE_LAST_TAG" "$SCOPE_LAST_SCOPE_SPEC" "$SCOPE_LAST_ARCHIVE_REL"
    fi
  else
    scope_config_set_pending 0
    scope_config_clear_pending_entries
  fi
  report_scan_stats 1
else
  if [ "$USE_CACHE" -eq 1 ] && [ -n "$CACHE_DRY_RELATIVE" ]; then
    write_dir_cache "$CACHE_DRY_TARGET_PATH"
    info "Squelette dry-run enregistré: ${CACHE_DRY_RELATIVE}"
  fi
fi
info "$cache_summary"

if [ -f "$TARGET_MANIFEST_PATH" ] && [ -f "$FULL_MANIFEST_TARGET_PATH" ]; then
  WARM_INIT=0
fi

if [ -f "DOCS/SM_ARCHIVING_METHODS.md" ]; then
  add_build_nav_file "DOCS/SM_ARCHIVING_METHODS.md" "DOCS/SM_ARCHIVING_METHODS.md" "doc"
fi
if [ -f "smextract.sh" ]; then
  add_build_nav_file "smextract.sh" "smextract.sh" "core"
fi
if [ -f "smcompress.sh" ]; then
  add_build_nav_file "smcompress.sh" "smcompress.sh" "core"
fi

if [ -n "$ANON_ORIGIN_REL" ]; then
  stage_write_content "build_nav/refs/origin.json" "meta" "{\"anonymous\": \"${ANON_ORIGIN_REL}\", \"identity\": \"${ARCHIVE_IDENTITY_REL:-$ANON_ORIGIN_REL}\"}\n"
fi

if [ "$DRY_RUN" -eq 0 ]; then
  readme_text=$'# Crownstrand Snapshot\n\nCe paquet contient le modèle (manifestes), le squelette (index) et les scripts SM. Consultez build_nav/DOCS/SM_ARCHIVING_METHODS.md pour la documentation complète.\n'
  stage_write_content "build_nav/README.md" "core" "$readme_text"
  if [ "$GENERATION_INCREMENT_PENDING" -eq 1 ]; then
    GENERATION_INDEX=$GENERATION_NEXT
    GENERATION_INCREMENT_PENDING=0
  fi
  if [ "$DIVERGENCE_INCREMENT_PENDING" -eq 1 ]; then
    DIVERGENCE_INDEX=$DIVERGENCE_NEXT
    DIVERGENCE_INCREMENT_PENDING=0
  fi
  if [ "$VERSION_INCREMENT_PENDING" -eq 1 ]; then
    VERSION_INDEX=$VERSION_NEXT
    VERSION_INCREMENT_PENDING=0
  fi
  ARCHIVE_DIVERGENCE=$DIVERGENCE_INDEX
  ARCHIVE_VERSION=$VERSION_INDEX
fi

if [ "$CORE_ONLY_MODE" -eq 1 ]; then
  declare -a _filtered_core=()
  for rel in "${include_rel[@]}"; do
    status="${CACHE_STATUS[$rel]}"
    case "$status" in
      core|doc)
        _filtered_core+=("$rel")
        ;;
    esac
  done
  include_rel=("${_filtered_core[@]}")
fi

if [ ${#INCLUDE_FILES[@]} -gt 0 ]; then
  for rel in "${INCLUDE_FILES[@]}"; do
    if [ ! -f "$rel" ]; then
      info "Chemin --include ignoré (absent): $rel"
      continue
    fi
    found=0
    for item in "${include_rel[@]}"; do
      if [ "$item" = "$rel" ]; then
        found=1
        break
      fi
    done
    if [ "$found" -eq 0 ]; then
      include_rel+=("$rel")
      UPDATED_SIZE["$rel"]=$(get_size "$rel")
      UPDATED_HASH["$rel"]=$(get_hash "$rel")
      UPDATED_MD5["$rel"]=$(get_md5 "$rel")
      UPDATED_MTIME["$rel"]=$(get_mtime "$rel")
    fi
    CACHE_STATUS["$rel"]="manual"
  done
fi

if [ "$INCLUDE_RECURSIVE_ARCHIVE" -eq 0 ]; then
  declare -a _filtered_recursive=()
  declare -a _removed_recursive=()
  for rel in "${include_rel[@]}"; do
    case "$rel" in
      *.tar|*.tar.gz|*.tgz|*.tar.bz2|*.tbz|*.tar.xz|*.txz)
        if [ -n "$STAGE_NAME" ] && [[ "$rel" == "$STAGE_NAME"/\* ]]; then
          _filtered_recursive+=("$rel")
        else
          _removed_recursive+=("$rel")
        fi
        ;;
      *)
        _filtered_recursive+=("$rel")
        ;;
    esac
  done
  include_rel=("${_filtered_recursive[@]}")
  if [ ${#_removed_recursive[@]} -gt 0 ]; then
    info "Archives récursives exclues: ${_removed_recursive[*]}"
  fi
fi

report_cached_files
report_skip_summary

if [ -n "$SOURCE_MANIFEST_PATH" ] && [ "$SOURCE_MANIFEST_PATH" != "$TARGET_MANIFEST_PATH" ]; then
  if [ "$COPY_TO_SOURCE" -eq 1 ]; then
    mkdir -p -- "$(dirname -- "$SOURCE_MANIFEST_PATH")" 2>/dev/null || die "Impossible de créer $(dirname -- "$SOURCE_MANIFEST_PATH")"
    cp -a -- "$TARGET_MANIFEST_PATH" "$SOURCE_MANIFEST_PATH"
    if [ "$MIRROR_TO_SOURCE" -eq 1 ]; then
      info "Manifeste miroir mis à jour: ${SOURCE_MANIFEST_PATH:-}"
    else
      info "Manifeste copié vers ${SOURCE_MANIFEST_PATH:-}"
    fi
  else
    info "Manifeste migré vers ${MANIFEST_RELATIVE} (ancien: ${SOURCE_MANIFEST_PATH:-})"
  fi
fi

declare -A __sm_seen_paths=()
declare -a __sm_unique_list=()
for rel in "${include_rel[@]}"; do
  [ -z "$rel" ] && continue
  if [ -z "${__sm_seen_paths[$rel]+x}" ]; then
    __sm_unique_list+=("$rel")
    __sm_seen_paths[$rel]=1
  fi
done
include_rel=("${__sm_unique_list[@]}")
unset __sm_seen_paths __sm_unique_list

compute_payload_signature
if [ "$DRY_RUN" -ne 1 ] && [ -n "$PAYLOAD_SIGNATURE" ] && [ -n "$PREV_PAYLOAD_SIG" ] && [ "$PAYLOAD_SIGNATURE" = "$PREV_PAYLOAD_SIG" ]; then
  info "[skip] Signature identique à l'archive précédente (${PAYLOAD_SIGNATURE}); aucune archive générée."
  scope_config_set_pending 0
  scope_config_clear_pending_entries
  exit 0
fi

TOTAL_ARCHIVE_BYTES=$(estimate_archive_bytes)

if [ "$DRY_RUN" -eq 1 ]; then
  info "Mode simulation — aucune écriture."
  printf 'Archive cible: %s\n' "$OUTPUT_PATH"
  printf 'Manifeste: %s\n' "$TARGET_MANIFEST_PATH"
  printf 'Fichiers inclus (%d):\n' "${#include_rel[@]}"
  for rel in "${include_rel[@]}"; do
    status="${CACHE_STATUS[$rel]:-unknown}"
    label=$(status_label "$status")
    printf '  [%s] %s\n' "$label" "$rel"
  done
  if [ "$USE_CACHE" -eq 1 ]; then
    printf 'Squelette cible: %s\n' "$CACHE_TARGET_PATH"
    # Journal déjà écrit plus haut via write_dir_cache.
  fi
  printf 'Taille totale estimée: %s octets (~%s)\n' "$TOTAL_ARCHIVE_BYTES" "$(human_bytes "$TOTAL_ARCHIVE_BYTES")"
  report_cached_files
  report_skip_summary
  report_scan_stats 0
  exit 0
fi

list_file=$(mktemp_under_base smcompress.XXXXXX)
cleanup_artifacts(){
  rm -f "$list_file"
  if [ -n "$STAGE_DIR" ] && [ -d "$STAGE_DIR" ]; then
    rm -rf "$STAGE_DIR"
  fi
  STAGE_DIR=""
  STAGE_NAME=""
  STAGE_TRANSFORM_OPTS=()
}
trap 'cleanup_artifacts; popd >/dev/null' EXIT

: > "$list_file"
vinfo "Préparation de l'archive (${#include_rel[@]} fichiers sélectionnés)"
for rel in "${include_rel[@]}"; do
  printf '%s\0' "$rel" >> "$list_file"
done

# Crownstrand AC coherence verification (GAP-5)
if type verify_coherence_before_archive >/dev/null 2>&1 && [ "${SM_COHERENCE_CHECK:-1}" = "1" ]; then
  vinfo "Vérification de la cohérence Crownstrand AC..."
  if ! verify_coherence_before_archive "${SM_COHERENCE_THRESHOLD:-0.8}" >/dev/null 2>&1; then
    vwarn "Archivage annulé suite à vérification de cohérence"
    cleanup_artifacts
    exit 1
  fi
fi

tar_cmd=(tar -czf "$OUTPUT_PATH")
if [ -n "$STAGE_NAME" ]; then
  tar_cmd+=("${STAGE_TRANSFORM_OPTS[@]}")
fi
tar_cmd+=(-C "$BASE_ABS" --null -T "$list_file")

vwarn "Compression de l'archive (${OUTPUT_PATH}) en cours — interrompre ici peut laisser un fichier corrompu."
if ! "${tar_cmd[@]}"; then
  cleanup_artifacts
  die "Échec de création de l'archive"
fi

cleanup_artifacts
trap 'popd >/dev/null' EXIT

if [ "$ANON_ARCHIVE_MODE" -eq 1 ]; then
  ANON_ORIGIN_REL="$OUTPUT_REL"
  append_archive_registry_entry "$OUTPUT_PATH"
else
  ensure_archive_registry
  if [ -n "$ARCHIVE_STORE_REL" ]; then
    anon_now_tag=$(date '+%Y%m%d-%H%M%S')
    # Use identity tag as prefix instead of hardcoded "anon_"
    anon_copy_name="${IDENTITY_TAG}_${IDENTITY_TAG}_${anon_now_tag}_$(printf '%06d' $RANDOM).tar.gz"
    anon_copy_rel="$ARCHIVE_STORE_REL/$anon_copy_name"
    anon_copy_path="$BASE_ABS/$anon_copy_rel"
    mkdir -p -- "$ARCHIVE_STORE_PATH"
    cp -a -- "$OUTPUT_PATH" "$anon_copy_path"
    info "[registry] Copie anonyme générée: ${anon_copy_rel}"
    # Save and restore ARCHIVE_IDENTITY_REL (no 'local' outside function)
    saved_identity_rel="$ARCHIVE_IDENTITY_REL"
    ARCHIVE_IDENTITY_REL="$OUTPUT_REL"
    append_archive_registry_entry "$anon_copy_path"
    ARCHIVE_IDENTITY_REL="$saved_identity_rel"
    ANON_ORIGIN_REL="$anon_copy_rel"
  fi
fi

BOOTSTRAP_NEXT=0
if [ "$FIRST_RUN" -eq 1 ]; then
  BOOTSTRAP_NEXT=1
elif [ "$INITIALIZE" -eq 1 ]; then
  if [ "$FAST_INITIALIZE_MODE" -eq 1 ]; then
    BOOTSTRAP_NEXT=0
  elif [ "$FORCE_FIRST_RUN" -eq 1 ]; then
    BOOTSTRAP_NEXT=1
  fi
fi
STATE_BOOTSTRAP_PENDING="$BOOTSTRAP_NEXT"
STATE_FILE_WRITE "$STATE_CURRENT_OPERATION" "$MANIFEST_RELATIVE" "$OPERATION" "$GENERATION_INDEX" "$BOOTSTRAP_NEXT" "$DIVERGENCE_INDEX" "$VERSION_INDEX"

info "Archive créée: $OUTPUT_PATH"
printf 'Fichiers stockés (%d):\n' "${#include_rel[@]}"
for rel in "${include_rel[@]}"; do
  status="${CACHE_STATUS[$rel]:-unknown}"
  label=$(status_label "$status")
  printf '  [%s] %s\n' "$label" "$rel"
done
printf 'Taille totale estimée: %s octets (~%s)\n' "$TOTAL_ARCHIVE_BYTES" "$(human_bytes "$TOTAL_ARCHIVE_BYTES")"
