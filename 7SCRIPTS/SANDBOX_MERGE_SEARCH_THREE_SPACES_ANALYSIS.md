# Analyse des Trois Espaces Orthogonaux
## Comparaison: sbmerge.sh vs smcompress.sh

**Date**: 2025-11-10
**Branch**: claude/sandbox-merge-search-011CUyL2CbudLUQwSGSnkgdK
**Contexte**: Résolution de conflits RDPATH bidirectionnelle et sécuritaire
**Référence théorique**: [THREE_ORTHOGONAL_SPACES.md](THREE_ORTHOGONAL_SPACES.md)

---

## Résumé Exécutif

### Question initiale:
> "Dans scripts/sbmerge.sh, est-ce que nous implémentons une recherche dans le dossier courant pour savoir si un fichier existe et est pareil dans les conflits?"

### Réponse:
**NON**, actuellement `sbmerge.sh` ne fait **PAS** de recherche dans le dossier courant.

### Découvertes principales:
1. **sbmerge.sh** compare uniquement deux sessions (binaire via `cmp -s`)
2. **smcompress.sh** utilise checksums, manifestes, et filtrage temporel
3. Les deux scripts partagent des similitudes architecturales dans les **trois espaces orthogonaux**
4. Une architecture 3-way (current ↔ session1 ↔ session2) est nécessaire pour RDPATH

---

## Table des Matières

1. [SHAPE - Structure / Géométrie / Topologie](#1-shape-structure--géométrie--topologie)
2. [FLOW - Dynamique / Processus / Évolution](#2-flow-dynamique--processus--évolution)
3. [CODE - Règles / Logique / Sémantique](#3-code-règles--logique--sémantique)
4. [Similitudes entre les Trois Espaces](#4-similitudes-entre-les-trois-espaces)
5. [Analyse pour RDPATH](#5-analyse-pour-rdpath---résolution-bidirectionnelle)
6. [Architecture Proposée](#6-architecture-proposée---merge-bidirectionnel-sécuritaire)
7. [Implémentation](#7-implémentation---fonction-de-merge-améliorée)
8. [Conclusion](#8-conclusion---réponse-à-la-question-initiale)

---

## 1. SHAPE (Structure / Géométrie / Topologie)

### 1.1 sbmerge.sh - SHAPE

**Structures de données principales**:
- `PRUNE_PATTERNS[]` - Patterns d'exclusion
- `PROCESSED_ARCHIVES[]` - Archives déjà traitées
- `PENDING_ARCHIVES[]` - Archives en attente
- Session files (*.conf) - État persistant
- Git clone directories - Structures de fichiers

**Hiérarchie géométrique**:
```
SESSION_DIR/
  └── session_<name>.conf
      ├── GIT_CLONE_DIR (référence)
      ├── GIT_REMOTE
      └── PRUNE_PATTERNS[]

GIT_CLONE_DIR/
  ├── Fichiers source
  └── Historique git
```

**Topologie de conflit**:
```
Session 1 (base)     Session 2 (source)
   ├── file_a           ├── file_a (different)  → CONFLIT
   ├── file_b           ├── file_c (nouveau)    → Pas de conflit
   └── file_d           └── file_d (identique)  → Pas de conflit
```

**Localisation**: `scripts/sbmerge.sh:18-21, 948-1123`

### 1.2 smcompress.sh - SHAPE

**Structures de données principales**:
- Manifestes TSV (SM_FULL_SM.tsv, SM_SM.tsv)
- Squelettes (SM_SKELETON_SM.tsv) - Cache
- Identity state files
- Archive registry
- Scope configuration

**Hiérarchie géométrique**:
```
build_nav/
  ├── SM_FULL_SM.tsv (manifeste complet)
  ├── SM_SM.tsv (manifeste delta)
  ├── SM_SKELETON_SM.tsv (cache)
  ├── identity_SM_state (métadonnées)
  └── SCOPE_CONFIG_SM.tsv (fenêtres temporelles)
```

**Topologie de checksum**:
```
Fichier → Checksum (MD5/SHA256)
   ↓
Manifeste (path, size, mtime, checksum)
   ↓
Comparaison: Current ↔ Previous
```

**Localisation**: `smcompress.sh` (112 fonctions, ~2500+ lignes)

---

## 2. FLOW (Dynamique / Processus / Évolution)

### 2.1 sbmerge.sh - FLOW

**Pipeline principal**:
```
1. Load sessions
2. Compare file trees
3. Detect conflicts (cmp -s)
4. Prompt user decision
5. Merge (rsync)
6. Save session
```

**Transitions d'état**:
```
INIT → LOAD_SESSION → COMPARE → DETECT_CONFLICTS → RESOLVE → MERGE → SAVE
```

**Flux de détection de conflit** (`scripts/sbmerge.sh:1019-1030`):
```bash
while IFS= read -r -d '' file; do
  local rel="${file#$s2_clone/}"
  local target="$s1_clone/$rel"
  if [ -f "$target" ]; then
    if ! cmp -s "$file" "$target"; then
      conflicts+=("$rel")  # CONFLIT DÉTECTÉ
    fi
  fi
done < <(find "$s2_clone" -type f -print0)
```

**Observations critiques**:
- ❌ Pas de référence au dossier courant
- ❌ Pas de checksum
- ❌ Pas de vérification temporelle (mtime)
- ❌ Pas de vérification de taille

### 2.2 smcompress.sh - FLOW

**Pipeline principal**:
```
1. Parse arguments
2. Initialize identity/manifest
3. Build/load skeleton cache
4. Collect files (with temporal filtering)
5. Compute checksums
6. Update manifest
7. Create archive
8. Register in archive registry
```

**Transitions d'état**:
```
INIT → IDENTIFY → CACHE_LOAD → COLLECT → HASH → MANIFEST_UPDATE → COMPRESS → REGISTER
```

**Flux de checksum**:
```bash
# Pour chaque fichier collecté
checksum=$(compute_hash "$file")
manifest_entry="$path\t$size\t$mtime\t$checksum"
# Compare avec manifeste précédent
if previous_checksum != current_checksum; then
  # CHANGEMENT DÉTECTÉ
fi
```

**Observations critiques**:
- ✓ Checksums MD5/SHA256
- ✓ Filtrage temporel (scope windows)
- ✓ Métadonnées complètes (size, mtime, checksum)
- ✓ Cache pour performance (skeleton)

---

## 3. CODE (Règles / Logique / Sémantique)

### 3.1 sbmerge.sh - CODE

**Règles de résolution de conflit** (`scripts/sbmerge.sh:1044-1064`):
```bash
case "$conflict_choice" in
  1)
    echo "[info] Keeping base versions for conflicts"
    # Remove conflicting files from source before merge
    for path in "${conflicts[@]}"; do
      rm -f "$s2_clone/$path"
    done
    ;;
  2)
    echo "[info] Keeping source versions for conflicts"
    # Will overwrite during rsync
    ;;
  3)
    echo "[info] Merge cancelled"
    return
    ;;
  *)
    echo "[error] Invalid choice"
    return
    ;;
esac
```

**Invariants**:
- Un conflit = même chemin relatif, contenu différent
- Comparaison binaire stricte (`cmp -s`)
- **Pas de vérification de dates** ⚠️
- **Pas de vérification de taille** ⚠️
- **Pas de checksum** ⚠️

**Protocoles**:
- Session persistence (save/load)
- Git remote validation
- Pattern merging (union)

### 3.2 smcompress.sh - CODE

**Règles de validation**:
```bash
# Règle temporelle (scope)
if mtime in scope_window; then
  include_file
fi

# Règle d'exclusion
if path matches exclude_pattern; then
  skip_file
fi

# Règle NxMOT (voir CLAUDE.md)
if is_nxmot_name "$dir"; then
  # Traitement spécial pour 3src/4liod/etc.
fi
```

**Invariants**:
- Checksum = identité du fichier
- Manifeste = source de vérité
- Scope temporal = filtre inclusif
- Identity = namespace unique

**Protocoles**:
- Manifest versioning (slots)
- Archive registration
- Skeleton caching
- Checksum computation

---

## 4. Similitudes entre les Trois Espaces

### 4.1 SHAPE - Similitudes géométriques

| Aspect | sbmerge.sh | smcompress.sh | Similitude |
|--------|------------------|---------------|------------|
| **Hiérarchie de fichiers** | Git clone trees | Archive content + build_nav | ✓ Les deux gèrent des arbres de fichiers |
| **État persistant** | Session .conf files | Manifests + identity_state | ✓ Les deux sauvegardent l'état |
| **Métadonnées** | Session metadata | Archive registry | ✓ Les deux trackent les métadonnées |
| **Patterns d'exclusion** | PRUNE_PATTERNS[] | --exclude patterns | ✓ Les deux filtrent des chemins |

### 4.2 FLOW - Similitudes de processus

| Phase | sbmerge.sh | smcompress.sh | Similitude |
|-------|------------------|---------------|------------|
| **Initialisation** | load_session() | Parse args + initialize identity | ✓ Setup initial |
| **Collection** | find files in clones | collect files with scope filter | ✓ Parcours de fichiers |
| **Comparaison** | cmp -s (binary compare) | checksum comparison | ✓ Détection de différences |
| **Décision** | User prompt (interactive) | Auto/manifest rules | ⚠ Différent: interactif vs automatique |
| **Persistance** | save_session() | update manifest + register archive | ✓ Sauvegarde de l'état |

### 4.3 CODE - Similitudes de règles

| Règle | sbmerge.sh | smcompress.sh | Similitude |
|-------|------------------|---------------|------------|
| **Identité de fichier** | Contenu binaire (cmp) | Checksum (MD5/SHA256) | ✓ Les deux détectent l'identité |
| **Exclusion** | PRUNE_PATTERNS | --exclude patterns | ✓ Les deux filtrent des paths |
| **Temporalité** | ❌ Absent | --scope temporal windows | ⚠ **Seulement smcompress** |
| **Versioning** | Git commits | Manifest slots | ✓ Les deux trackent l'évolution |
| **NxMOT awareness** | ❌ Absent | is_nxmot_name() | ⚠ **Seulement smcompress** |

---

## 5. Analyse pour RDPATH - Résolution Bidirectionnelle

### 5.1 Ce qui manque dans sbmerge.sh

**SHAPE (Structure)**:
- ❌ Pas de checksum storage
- ❌ Pas de manifest de référence
- ❌ Pas de registry des résolutions précédentes

**FLOW (Process)**:
- ❌ **Pas de recherche dans le dossier courant** ← Question initiale
- ❌ Pas de comparaison temporelle (mtime)
- ❌ Pas de détection automatique de version "correcte"
- ❌ Pas de comparaison 3-way (current ↔ s1 ↔ s2)

**CODE (Rules)**:
- ❌ **Pas de règles basées sur les dates** (important selon utilisateur)
- ❌ **Pas de règles basées sur la taille** (indicateur qualitatif)
- ❌ **Pas de checksums pour fichiers binaires** (nécessaire)
- ❌ Pas de validation bidirectionnelle (current dir ↔ sessions)

### 5.2 Ce que smcompress.sh peut apporter

**SHAPE**:
- ✓ Manifestes pour tracking checksums
- ✓ Identity state pour métadonnées
- ✓ Skeleton cache pour performance
- ✓ Archive registry pour historique

**FLOW**:
- ✓ Checksum computation pipeline
- ✓ Temporal filtering (mtime-based)
- ✓ Auto-detection via manifests
- ✓ NxMOT-aware processing

**CODE**:
- ✓ Checksum validation rules
- ✓ Temporal scope rules
- ✓ Manifest-based truth source
- ✓ NxMOT awareness (3src/4liod)

---

## 6. Architecture Proposée - Merge Bidirectionnel Sécuritaire

### 6.1 SHAPE (Nouvelle structure)

```
RDPATH_CONFLICT_REGISTRY/
  ├── checksums.manifest         # Tous fichiers RDPATH avec checksums
  ├── conflict_history.tsv       # Résolutions précédentes
  ├── current_state.tsv          # État du dossier courant
  └── session_states/
      ├── session1_checksums.tsv # Checksums session 1
      └── session2_checksums.tsv # Checksums session 2
```

**Format TSV**:
```
path\thash\tsize\tmtime\tsource
```

### 6.2 FLOW (Nouveau pipeline)

```
1. INIT: Load sessions + current directory
   ↓
2. CHECKSUM: Compute checksums for:
   - Current directory files (RDPATH)
   - Session 1 files
   - Session 2 files
   ↓
3. COMPARE (3-way):
   - current ↔ session1
   - current ↔ session2
   - session1 ↔ session2
   ↓
4. DETECT conflicts:
   - Same path, different checksums
   - Record: (path, current_hash, s1_hash, s2_hash,
              current_mtime, s1_mtime, s2_mtime,
              current_size, s1_size, s2_size)
   ↓
5. AUTO-RESOLVE where possible:
   - If current_hash == s1_hash: Keep current (already resolved)
   - If current_hash == s2_hash: Keep current (already resolved)
   - If s1_hash == s2_hash: No conflict (identical)
   ↓
6. PROMPT user for remaining conflicts:
   - Show: path, dates, sizes, checksums
   - Options:
     [1] Keep current (if exists)
     [2] Keep session1
     [3] Keep session2
     [4] Keep newest (by mtime)  ← Important
     [5] Keep largest (by size)  ← Indicateur qualitatif
     [6] Manual inspection
     [sr] Skip this file
   ↓
7. MERGE with verified checksums
   ↓
8. UPDATE registry
```

### 6.3 CODE (Nouvelles règles)

#### Règle 1: Identité par checksum (binaires)
```bash
if file_is_binary "$path" || ! crownstrand_trackable "$path"; then
  identity_method="checksum"
  hash=$(md5sum "$path" | cut -d' ' -f1)
fi
```

#### Règle 2: Identité par contenu (texte trackable)
```bash
if crownstrand_trackable "$path"; then
  identity_method="crownstrand"
  # Utiliser mécanismes Crownstrand (owns.3src, etc.)
fi
```

#### Règle 3: Temporalité (dates)
```bash
compare_dates() {
  local current_mtime="$1"
  local s1_mtime="$2"
  local s2_mtime="$3"

  # Le plus récent a priorité (présomption)
  if [[ $current_mtime -gt $s1_mtime ]] && [[ $current_mtime -gt $s2_mtime ]]; then
    echo "current"
  elif [[ $s1_mtime -gt $s2_mtime ]]; then
    echo "session1"
  else
    echo "session2"
  fi
}
```

#### Règle 4: Taille (indicateur qualitatif)
```bash
compare_sizes() {
  local current_size="$1"
  local s1_size="$2"
  local s2_size="$3"

  # La taille ne détermine pas la vérité, mais informe
  # Utile pour détecter: truncation, expansion, corruption
  if [[ $current_size -eq 0 ]] && [[ $s1_size -gt 0 ]]; then
    echo "warn: current is empty, session1 has content"
  fi

  if [[ $current_size -eq 0 ]] && [[ $s2_size -gt 0 ]]; then
    echo "warn: current is empty, session2 has content"
  fi

  # Retourner la différence pour analyse
  echo "size_diff: current=$current_size s1=$s1_size s2=$s2_size"
}
```

#### Règle 5: Bidirectionnalité sécuritaire
```bash
resolve_conflict_safe() {
  local path="$1"
  local current_hash="${2:-}"
  local s1_hash="$3"
  local s2_hash="$4"

  # Vérifier si current directory a déjà la solution
  if [[ -n "$current_hash" ]]; then
    if [[ "$current_hash" == "$s1_hash" ]]; then
      echo "auto-resolved: current == session1"
      return 0
    elif [[ "$current_hash" == "$s2_hash" ]]; then
      echo "auto-resolved: current == session2"
      return 0
    fi
  fi

  # Vérifier si sessions sont identiques
  if [[ "$s1_hash" == "$s2_hash" ]]; then
    echo "no-conflict: sessions identical"
    return 0
  fi

  # Conflict réel: nécessite intervention
  echo "conflict: manual resolution required"
  return 1
}
```

---

## 7. Implémentation - Fonction de merge améliorée

### 7.1 Nouvelle fonction: `resolve_conflicts_with_checksums()`

**Localisation proposée**: `scripts/sbmerge.sh` (nouvelle fonction avant `merge_sessions()`)

```bash
resolve_conflicts_with_checksums() {
  local s1_clone="$1"
  local s2_clone="$2"
  local current_dir="${3:-.}"  # Dossier courant (défaut: .)

  echo "[info] Computing checksums for conflict resolution..."

  # 1. Compute checksums for all three sources
  local temp_dir=$(mktemp -d)
  local current_checksums="$temp_dir/current.tsv"
  local s1_checksums="$temp_dir/s1.tsv"
  local s2_checksums="$temp_dir/s2.tsv"

  # Current directory (RDPATH)
  if [[ -d "$current_dir" ]]; then
    echo "[info] Scanning current directory: $current_dir"
    find "$current_dir" -type f -print0 | while IFS= read -r -d '' file; do
      local rel="${file#$current_dir/}"
      local hash=$(md5sum "$file" | cut -d' ' -f1)
      local size=$(stat -f%z "$file" 2>/dev/null || stat -c%s "$file")
      local mtime=$(stat -f%m "$file" 2>/dev/null || stat -c%Y "$file")
      echo -e "$rel\t$hash\t$size\t$mtime" >> "$current_checksums"
    done
  else
    echo "[warn] Current directory not found: $current_dir (will skip current comparison)"
    touch "$current_checksums"  # Create empty file
  fi

  # Session 1
  echo "[info] Scanning session 1: $s1_clone"
  find "$s1_clone" -type f -print0 | while IFS= read -r -d '' file; do
    local rel="${file#$s1_clone/}"
    local hash=$(md5sum "$file" | cut -d' ' -f1)
    local size=$(stat -f%z "$file" 2>/dev/null || stat -c%s "$file")
    local mtime=$(stat -f%m "$file" 2>/dev/null || stat -c%Y "$file")
    echo -e "$rel\t$hash\t$size\t$mtime" >> "$s1_checksums"
  done

  # Session 2
  echo "[info] Scanning session 2: $s2_clone"
  find "$s2_clone" -type f -print0 | while IFS= read -r -d '' file; do
    local rel="${file#$s2_clone/}"
    local hash=$(md5sum "$file" | cut -d' ' -f1)
    local size=$(stat -f%z "$file" 2>/dev/null || stat -c%s "$file")
    local mtime=$(stat -f%m "$file" 2>/dev/null || stat -c%Y "$file")
    echo -e "$rel\t$hash\t$size\t$mtime" >> "$s2_checksums"
  done

  echo "[info] Checksums computed. Analyzing conflicts..."

  # 2. Three-way comparison
  local conflicts_file="$temp_dir/conflicts.tsv"
  local auto_resolved_file="$temp_dir/auto_resolved.tsv"

  # Find all unique paths across all sources
  {
    cut -f1 "$current_checksums" 2>/dev/null || true
    cut -f1 "$s1_checksums" 2>/dev/null || true
    cut -f1 "$s2_checksums" 2>/dev/null || true
  } | sort -u | while read -r path; do
    # Skip empty lines
    [[ -z "$path" ]] && continue

    # Get checksums for this path from all sources
    local current_entry=$(grep "^${path}\t" "$current_checksums" 2>/dev/null || echo "")
    local s1_entry=$(grep "^${path}\t" "$s1_checksums" 2>/dev/null || echo "")
    local s2_entry=$(grep "^${path}\t" "$s2_checksums" 2>/dev/null || echo "")

    local current_hash=$(echo "$current_entry" | cut -f2)
    local s1_hash=$(echo "$s1_entry" | cut -f2)
    local s2_hash=$(echo "$s2_entry" | cut -f2)

    # Skip if only in one session (not a conflict between sessions)
    [[ -z "$s1_entry" || -z "$s2_entry" ]] && continue

    # Check for conflicts between sessions
    if [[ "$s1_hash" != "$s2_hash" ]]; then
      # Conflict detected between sessions
      if [[ -n "$current_hash" ]] && [[ "$current_hash" == "$s1_hash" || "$current_hash" == "$s2_hash" ]]; then
        # Auto-resolved: current matches one session
        echo -e "$path\tauto\t$current_hash\t$s1_hash\t$s2_hash" >> "$auto_resolved_file"
      else
        # Real conflict: requires user input
        echo -e "$path\tmanual\t${current_hash:-NONE}\t$s1_hash\t$s2_hash\t${current_entry:-NONE}\t$s1_entry\t$s2_entry" >> "$conflicts_file"
      fi
    fi
  done

  # 3. Report auto-resolved
  if [[ -f "$auto_resolved_file" ]] && [[ -s "$auto_resolved_file" ]]; then
    echo
    echo "[info] ✓ Auto-resolved conflicts (current dir matches one session):"
    while IFS=$'\t' read -r path status current_hash s1_hash s2_hash; do
      if [[ "$current_hash" == "$s1_hash" ]]; then
        echo "  ✓ $path (current == session1)"
      else
        echo "  ✓ $path (current == session2)"
      fi
    done < "$auto_resolved_file"
    echo
  fi

  # 4. Prompt for manual conflicts
  if [[ -f "$conflicts_file" ]] && [[ -s "$conflicts_file" ]]; then
    echo
    echo "[warn] ⚠ Manual resolution required for $(wc -l < "$conflicts_file") conflict(s):"
    echo

    local conflict_count=0
    while IFS=$'\t' read -r path status current_hash s1_hash s2_hash current_entry s1_entry s2_entry; do
      ((conflict_count++))
      echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
      echo "Conflict #$conflict_count: $path"
      echo

      # Show current (if exists)
      if [[ "$current_hash" != "NONE" ]]; then
        local current_size=$(echo "$current_entry" | cut -f3)
        local current_mtime=$(echo "$current_entry" | cut -f4)
        local current_date=$(date -d "@$current_mtime" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date -r "$current_mtime" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo "$current_mtime")
        echo "  Current:  hash=$current_hash  size=$current_size  date=$current_date"
      else
        echo "  Current:  NOT FOUND"
      fi

      # Show session1
      local s1_size=$(echo "$s1_entry" | cut -f3)
      local s1_mtime=$(echo "$s1_entry" | cut -f4)
      local s1_date=$(date -d "@$s1_mtime" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date -r "$s1_mtime" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo "$s1_mtime")
      echo "  Session1: hash=$s1_hash  size=$s1_size  date=$s1_date"

      # Show session2
      local s2_size=$(echo "$s2_entry" | cut -f3)
      local s2_mtime=$(echo "$s2_entry" | cut -f4)
      local s2_date=$(date -d "@$s2_mtime" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date -r "$s2_mtime" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo "$s2_mtime")
      echo "  Session2: hash=$s2_hash  size=$s2_size  date=$s2_date"

      echo
      echo "  Options:"
      if [[ "$current_hash" != "NONE" ]]; then
        echo "    [1] Keep current"
      fi
      echo "    [2] Keep session1"
      echo "    [3] Keep session2"
      echo "    [4] Keep newest (by mtime)"
      echo "    [5] Keep largest (by size)"
      echo "    [6] Show diff (manual inspection)"
      echo "    [sr] Skip this file"
      echo
      read -rp "  → Your choice: " choice

      case "$choice" in
        1)
          if [[ "$current_hash" != "NONE" ]]; then
            echo "  ✓ Keeping current"
            # TODO: Implement action
          else
            echo "  ✗ Current not available, please choose another option"
          fi
          ;;
        2)
          echo "  ✓ Keeping session1"
          # TODO: Implement action
          ;;
        3)
          echo "  ✓ Keeping session2"
          # TODO: Implement action
          ;;
        4)
          # Auto-select newest by mtime
          local newest="session1"
          if [[ "$current_hash" != "NONE" ]] && [[ $current_mtime -gt $s1_mtime ]] && [[ $current_mtime -gt $s2_mtime ]]; then
            newest="current"
          elif [[ $s2_mtime -gt $s1_mtime ]]; then
            newest="session2"
          fi
          echo "  ✓ Keeping newest: $newest"
          # TODO: Implement action
          ;;
        5)
          # Auto-select largest by size
          local largest="session1"
          if [[ "$current_hash" != "NONE" ]] && [[ $current_size -gt $s1_size ]] && [[ $current_size -gt $s2_size ]]; then
            largest="current"
          elif [[ $s2_size -gt $s1_size ]]; then
            largest="session2"
          fi
          echo "  ✓ Keeping largest: $largest"
          # TODO: Implement action
          ;;
        6)
          echo "  → Showing diff..."
          # TODO: Implement diff viewer
          if [[ "$current_hash" != "NONE" ]]; then
            echo "    Diff: current ↔ session1"
            # diff -u "$current_dir/$path" "$s1_clone/$path" | head -50
          fi
          echo "    Diff: session1 ↔ session2"
          # diff -u "$s1_clone/$path" "$s2_clone/$path" | head -50
          ;;
        sr)
          echo "  → Skipped"
          ;;
        *)
          echo "  ✗ Invalid choice, skipping"
          ;;
      esac
      echo
    done < "$conflicts_file"
  else
    echo "[info] ✓ No manual conflicts detected!"
  fi

  # Cleanup
  rm -rf "$temp_dir"
}
```

### 7.2 Intégration dans `merge_sessions()`

Modifier la fonction `merge_sessions()` dans `scripts/sbmerge.sh:948-1123`:

```bash
merge_sessions() {
  # ... (code existant jusqu'à la ligne 1018) ...

  # REMPLACER les lignes 1019-1065 par:

  # Call new 3-way conflict resolution
  resolve_conflicts_with_checksums "$s1_clone" "$s2_clone" "."

  # ... (continuer avec le code existant ligne 1067+) ...
}
```

---

## 8. Conclusion - Réponse à la question initiale

### Question:
> "Dans scripts/sbmerge.sh, est-ce que nous implémentons une recherche dans le dossier courant pour savoir si un fichier existe et est pareil dans les conflits?"

### Réponse:
**NON**, actuellement `sbmerge.sh` (ligne 1019-1030) ne fait **PAS** de recherche dans le dossier courant.

### Preuve (code actuel):
```bash
# scripts/sbmerge.sh:1019-1030
echo "[info] Checking for conflicts between sessions..."
local conflicts=()
while IFS= read -r -d '' file; do
  local rel="${file#$s2_clone/}"
  local target="$s1_clone/$rel"  # ← Compare seulement session1 vs session2
  if [ -f "$target" ]; then
    if ! cmp -s "$file" "$target"; then
      conflicts+=("$rel")
    fi
  fi
done < <(find "$s2_clone" -type f -print0)
# ← Aucune référence au dossier courant (.)
```

### Ce qui manque (identifié via les trois espaces):

**SHAPE**:
- ❌ Pas de structure pour stocker checksums
- ❌ Pas de référence au dossier courant

**FLOW**:
- ❌ Pas de pipeline de comparaison 3-way (current ↔ s1 ↔ s2)
- ❌ Pas de calcul de checksum

**CODE**:
- ❌ Pas de règles basées sur:
  - **Dates (mtime)** - très important selon l'utilisateur
  - **Taille** - indicateur qualitatif
  - **Checksums** - nécessaire pour binaires/Crownstrand
  - **Bidirectionnalité** (current dir ↔ sessions)

### Ce que smcompress.sh peut apporter:
- ✓ Infrastructure de checksums/manifestes (**SHAPE**)
- ✓ Pipeline de validation temporelle (**FLOW**)
- ✓ Règles de comparaison sophistiquées (**CODE**)

### Architecture proposée:
Fonction `resolve_conflicts_with_checksums()` qui:
1. **Compute checksums** pour: current + session1 + session2
2. **Compare 3-way** pour détecter auto-résolutions
3. **Auto-resolve** où le dossier courant a déjà une version identique
4. **Prompt utilisateur** avec infos complètes (hash, date, taille)
5. **Applique résolution** de manière sécuritaire

---

## 9. Prochaines Étapes

### 9.1 Implémentation

- [ ] Ajouter fonction `resolve_conflicts_with_checksums()` dans `scripts/sbmerge.sh`
- [ ] Modifier `merge_sessions()` pour utiliser la nouvelle fonction
- [ ] Tester avec RDPATH réel
- [ ] Valider checksums pour binaires vs texte

### 9.2 Intégration Crownstrand

- [ ] Détecter fichiers trackables par Crownstrand (3src, 4liod, etc.)
- [ ] Intégrer `owns.3src` pour évolution tracking
- [ ] Respecter NxMOT naming (via `smcompress.sh:is_nxmot_name()`)
- [ ] Enregistrer résolutions dans consciousness system

### 9.3 Documentation

- [ ] Mettre à jour `scripts/README.md` avec nouvelle architecture
- [ ] Documenter format TSV des manifestes
- [ ] Créer guide utilisateur pour résolution de conflits
- [ ] Ajouter exemples dans CLAUDE.md

---

## 10. Références

### Documents liés:
- [THREE_ORTHOGONAL_SPACES.md](THREE_ORTHOGONAL_SPACES.md) - Cadre théorique
- [CLAUDE.md](CLAUDE.md) - Architecture système
- [smcompress.sh](smcompress.sh) - Système de checksums/manifestes
- [scripts/sbmerge.sh](scripts/sbmerge.sh) - Script à améliorer

### Code clé:
- `scripts/sbmerge.sh:1019-1030` - Détection de conflits actuelle (2-way)
- `scripts/sbmerge.sh:1044-1064` - Résolution de conflits actuelle
- `smcompress.sh:is_nxmot_name()` - Détection NxMOT
- `smcompress.sh` - Pipeline de checksums complet

---

**Fin de l'analyse**

*"SHAPE ⊥ FLOW ⊥ CODE - Three orthogonal dimensions where all existence unfolds"*
