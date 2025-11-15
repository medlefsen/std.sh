# RDPATH - Trace Complète et Recoins Cachés
## Cartographie exhaustive de la racine du projet ROMiii-ALIOD

**Date**: 2025-11-10
**Branch**: claude/sandbox-merge-search-011CUyL2CbudLUQwSGSnkgdK
**Référence**: [CLAUDE.md](CLAUDE.md), [paths.inc](paths.inc), [do.3src](CORE/do.3src)

> *"Suivre RDPATH jusqu'à ses moindres recoins, même ceux qui n'existent pas encore"*

---

## Table des Matières

1. [Définition de RDPATH](#1-définition-de-rdpath)
2. [Sources et Références](#2-sources-et-références)
3. [Chemins EXISTANTS](#3-chemins-existants)
4. [Chemins DÉFINIS mais NON CRÉÉS](#4-chemins-définis-mais-non-créés)
5. [Chemins IMPLICITES (recoins cachés)](#5-chemins-implicites-recoins-cachés)
6. [Chemins POTENTIELS (n'existent pas encore)](#6-chemins-potentiels-nexistent-pas-encore)
7. [Diagramme Complet](#7-diagramme-complet)
8. [Analyse des Gaps](#8-analyse-des-gaps)
9. [Recommandations](#9-recommandations)

---

## 1. Définition de RDPATH

### 1.1 Définition Primaire

**Localisation**: `CORE/do.3src:9`, `paths.inc:35-43`

```bash
# do.3src:9
export RDPATH="${RDPATH:-$(pwd)}"

# paths.inc:35-43
if [[ -z "${RDPATH}" ]]; then
    # Try to detect from script location
    if [[ -n "${BASH_SOURCE[0]}" ]]; then
        RDPATH="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    else
        RDPATH="$(pwd)"
    fi
fi
export RDPATH
```

**Valeur actuelle**: `/home/user/4liod`

### 1.2 Sémantique

- **RDPATH** = **R**oot **D**irectory **PATH**
- **Nature**: Variable d'environnement globale
- **Type**: String (chemin absolu) OU Array (dans certains contextes de do.3src)
- **Scope**: Exportée globalement
- **Mutabilité**: Définie une fois au démarrage, persistante

### 1.3 Utilisation comme Array (do.3src)

**Localisation**: `do.3src:243-266`

```bash
# RDPATH peut être un tableau contenant plusieurs chemins de projets
readarray -d '' LOWRDPATH < <(realpath ...)
RDPATH=( "${RDPATH[@]}" "${LOWRDPATH[@]}" )

# Accès:
${RDPATH[0]}  # Premier chemin (racine principale)
${RDPATH[1]}  # Deuxième chemin (projet destination)
${RDPATH[@]}  # Tous les chemins
```

**Pattern d'utilisation**:
- `RDPATH[0]` = Racine du projet principal
- `RDPATH[1+]` = Projets additionnels ou destinations

---

## 2. Sources et Références

### 2.1 Fichiers définissant RDPATH

| Fichier | Ligne | Type | Description |
|---------|-------|------|-------------|
| `CORE/do.3src` | 9 | Export | Définition primaire avec fallback pwd |
| `do` (symlink) | 9 | Export | Copie identique |
| `paths.inc` | 35-43 | Export | Définition avec détection auto |
| `scope.inc` | 39-41, 47 | Usage | Source color/constants/paths depuis RDPATH |
| `queue.inc` | ? | Usage | Utilise RDPATH pour QUEUE_BASE |
| `queue.4liod` | 10 | Usage | `QUEUE_BASE="$RDPATH/queues"` |
| `strand4_conductor.inc` | 37-53 | Usage | Source tous les modules depuis RDPATH |
| `strand5_conductor.inc` | ? | Usage | Identique à strand4 |
| `strand6_conductor.inc` | ? | Usage | Identique à strand4 |
| `strand7_conductor.inc` | ? | Usage | Identique à strand4 |

### 2.2 Fichiers utilisant RDPATH (non exhaustif)

- `do.3src` - 50+ références
- `queue.4liod` - 5+ références
- `utilities.inc` - Références multiples
- `has.3src` - Références
- `gw.3src*` - Plusieurs variantes
- Tous les `strand*_conductor.inc` - Sourcing de modules

---

## 3. Chemins EXISTANTS

### 3.1 Chemins Réels (vérifiés le 2025-11-10)

```
$RDPATH/
├── 1A/                          # ❓ Non documenté dans paths.inc
├── 2RL/                         # ❓ Non documenté dans paths.inc
│   └── 4LIOD/
├── 3SRC/                        # ✓ Existe, non dans paths.inc mais utilisé
│   └── 6SPIKES/
│       └── 12TETRAHEDRONS/
├── 4LIOD/                       # ❓ Non documenté dans paths.inc
├── 5CRYPT/                      # ❓ Non documenté dans paths.inc
│   └── 10CRYPTOSAFE/
├── CORE/                        # ✓ Défini dans paths.inc:61 (CORE_PATH)
│   └── phase_iE_stubs/
├── DOCS/                        # ✓ Défini dans paths.inc:64 (DOCS_PATH)
│   ├── ADR/                     # ✓ Défini dans paths.inc:183 (ADR_PATH)
│   ├── TEAM_H/                  # ✓ Défini dans paths.inc:186 (TEAM_H_PATH)
│   ├── TEAM_W3/                 # ✓ Défini dans paths.inc:187 (TEAM_W3_PATH)
│   └── docs/
├── SPOKES/                      # ❓ Non documenté dans paths.inc (archive extracted)
│   ├── 0_GROUND_THEORY/
│   ├── 1_META_MICRO_BRIDGE/
│   ├── 1_THEORY/
│   ├── 2_MACRO_MESO_FOUNDATIONS/
│   ├── 2_TRIANGLE_THEORY/
│   ├── 3_CONTEXT_SYSTEM/
│   ├── 3_LINUX_DISTRIBUTIONS/
│   ├── 4_ADR_REFACTORING/
│   ├── 4_MICRO_META_FEEDBACK/
│   ├── 5_APPLIED_MATHEMATICS/
│   ├── 5_INTENTIONS/
│   ├── 6_DEBIAN_OPERATIONS/
│   ├── 6_DEBIAN_SYSTEMS/
│   ├── 7_INCOMPLETE_SYSTEMS/
│   ├── 8_ARCHAEOLOGICAL/
│   ├── 9_KERNEL/
│   ├── 9_KERNEL_THEORY/
│   ├── 10_TERMINALS/
│   ├── 10_THEORETICAL_PHYSICS/
│   ├── 12_WEB_OS/
│   ├── 13_GEOMETRY/
│   ├── 14_TERMINALS_MOLECULAR/
│   ├── 25_ARCHAEOLOGY_ANTHROPOLOGY/
│   └── 28_KNOWLEDGE_SYSTEMS/
├── build_nav/                   # ❓ Non documenté dans paths.inc (Crownstrand)
│   └── DOCS/
├── scripts/                     # ❓ Non documenté dans paths.inc
└── tests/                       # ❓ Non documenté dans paths.inc
    └── sbmerge/
```

**Statistiques**:
- **Chemins définis ET existants**: 5 (CORE, DOCS, ADR, TEAM_H, TEAM_W3)
- **Chemins existants NON définis**: 9+ (1A, 2RL, 3SRC, 4LIOD, 5CRYPT, SPOKES, build_nav, scripts, tests)
- **Total chemins existants niveau 1**: 14

---

## 4. Chemins DÉFINIS mais NON CRÉÉS

### 4.1 Chemins de paths.inc (absents physiquement)

```
$RDPATH/
├── ARCHIVE/                     # ✗ Défini paths.inc:65 (ARCHIVE_PATH)
├── arc/                         # ✗ Défini paths.inc:63 (ARC_PATH)
├── 1R/                          # ✗ Défini paths.inc:72 (ONE_R_PATH)
│   ├── 3SRC/                    # ✗ Défini paths.inc:75 (ONE_R_3SRC_PATH)
│   ├── 4LIOD/                   # ✗ Défini paths.inc:76 (ONE_R_4LIOD_PATH)
│   └── LIBS/                    # ✗ Défini paths.inc:77 (ONE_R_LIBS_PATH)
├── 0CORE/                       # ✗ Défini paths.inc:62 (ZERO_CORE_PATH)
├── queues/                      # ✗ Défini paths.inc:97 (QUEUE_BASE)
│   ├── cache/                   # ✗ Défini paths.inc:100 (QUEUE_CACHE)
│   ├── triangles/               # ✗ Défini paths.inc:101 (QUEUE_TRIANGLES)
│   ├── sessions/                # ✗ Défini paths.inc:102 (QUEUE_SESSIONS)
│   └── projects/                # ✗ Défini paths.inc:103 (QUEUE_PROJECTS)
├── conductor/                   # ✗ Défini paths.inc:110 (CONDUCTOR_BASE)
│   ├── nursery/                 # ✗ Défini paths.inc:113 (TRIANGLE_NURSERY)
│   ├── gallery/                 # ✗ Défini paths.inc:114 (STRUCTURE_GALLERY)
│   ├── patterns/                # ✗ Défini paths.inc:115 (PATTERN_LIBRARY)
│   └── evolution.log            # ✗ Défini paths.inc:116 (EVOLUTION_LOG)
├── .sessions/                   # ✗ Défini paths.inc:123 (SESSION_DIR)
├── haskell/                     # ✗ Défini paths.inc:130 (HASKELL_BASE)
│   ├── src/                     # ✗ Défini paths.inc:133 (HASKELL_SRC)
│   └── build/                   # ✗ Défini paths.inc:134 (HASKELL_BUILD)
├── scope/                       # ✗ Défini paths.inc:141 (SCOPE_PATH)
│   ├── triangles.reg            # ✗ Défini paths.inc:144 (SCOPE_TRIANGLES_REG)
│   ├── projects.reg             # ✗ Défini paths.inc:145 (SCOPE_PROJECTS_REG)
│   ├── sessions/                # ✗ Défini scope.inc:51 (SESSION_SCOPE)
│   ├── project_queue/           # ✗ Défini scope.inc:52 (PROJECT_QUEUE)
│   └── matrix_300x300.dat       # ✗ Défini scope.inc:49 (MATRIX_FILE)
├── PIC/                         # ✗ Défini paths.inc:152 (PIC_PATH)
│   ├── pre/                     # ✗ Défini paths.inc:155 (PIC_PRECURSOR_PATH)
│   ├── int/                     # ✗ Défini paths.inc:156 (PIC_INTERMEDIARY_PATH)
│   └── con/                     # ✗ Défini paths.inc:157 (PIC_CONTEMPORARY_PATH)
├── PHASE_STATE/                 # ✗ Défini paths.inc:164 (PHASE_STATE_PATH)
├── dna_computational/           # ✗ Défini paths.inc:171 (DNA_COMPUTATIONAL_PATH)
│   ├── upstream_functions.dna   # ✗ Défini paths.inc:174 (DNA_UPSTREAM)
│   ├── downstream_functions.dna # ✗ Défini paths.inc:175 (DNA_DOWNSTREAM)
│   └── computational_dna.manifest # ✗ Défini paths.inc:176 (DNA_MANIFEST)
├── logs/                        # ✗ Défini paths.inc:194 (LOG_BASE)
│   ├── error.log                # ✗ Défini paths.inc:197 (LOG_ERROR)
│   ├── debug.log                # ✗ Défini paths.inc:198 (LOG_DEBUG)
│   └── access.log               # ✗ Défini paths.inc:199 (LOG_ACCESS)
├── tmp/                         # ✗ Défini paths.inc:206 (TMP_BASE)
│   └── locks/                   # ✗ Défini paths.inc:209 (LOCK_DIR)
└── backups/                     # ✗ Défini paths.inc:216 (BACKUP_BASE)
```

**Statistiques**:
- **Chemins définis mais manquants**: 33+
- **Fichiers définis mais manquants**: 7+

---

## 5. Chemins IMPLICITES (recoins cachés)

### 5.1 Chemins référencés dans do.3src mais non dans paths.inc

```
$RDPATH/
├── doc/                         # Référencé do.3src:722,734,738,739
├── trash/                       # Référencé do.3src:738,822,824,831,832
├── projects/                    # Référencé queue.4liod:306,307
├── $NPNAME.3src/                # Pattern dynamique do.3src:802-827
│   └── trash/                   # Sous-trash par projet
├── cache.4liod                  # Fichier référencé do.3src:22,46,97,519
├── flavor.4liod                 # Fichier référencé do.3src:46
├── color.inc                    # Fichier référencé do.3src:47
└── command.inc                  # Fichier référencé do.3src:47
```

### 5.2 Chemins impliqués par CONDUCTOR_BASE

**Localisation**: `do.3src:10`

```bash
[[ -z "$CONDUCTOR_BASE" ]] && export CONDUCTOR_BASE="$RDPATH/conductor"
```

**Implication**: Toute la hiérarchie `conductor/` est créée dynamiquement:
```
$RDPATH/conductor/
├── nursery/         # Triangle nursery
├── gallery/         # Structure gallery
├── patterns/        # Pattern library
└── evolution.log    # Evolution tracking
```

### 5.3 Chemins impliqués par SCOPE_BASE

**Localisation**: `scope.inc:47-52`

```bash
SCOPE_BASE="${SCOPE_BASE:-${RDPATH}/scope}"
MATRIX_FILE="$SCOPE_BASE/matrix_${MATRIX_SIZE}x${MATRIX_SIZE}.dat"
TRIANGLE_REGISTRY="$SCOPE_BASE/triangles.reg"
SESSION_SCOPE="$SCOPE_BASE/sessions"
PROJECT_QUEUE="$SCOPE_BASE/project_queue"
```

**Implication**:
```
$RDPATH/scope/
├── matrix_300x300.dat     # Matrice 300×300 pour triangles
├── triangles.reg          # Registre des triangles
├── sessions/              # Sessions de scope
└── project_queue/         # Queue de projets
```

### 5.4 Chemins impliqués par CACHE

**Localisation**: `paths.inc:84-90`

```bash
export CACHE_BASE="${CACHE_BASE:-${HOME}/.cache/3src}"
export CACHE_DB="${CACHE_BASE}/locate.db"
export CACHE_TRIANGLES="${CACHE_BASE}/triangles"
export CACHE_SESSIONS="${CACHE_BASE}/sessions"
export CACHE_LOCK="${CACHE_BASE}/.lock"
```

**Implication**: Cache externe à RDPATH dans `~/.cache/3src/`:
```
~/.cache/3src/
├── locate.db         # Base de données locate
├── triangles/        # Cache de triangles
├── sessions/         # Cache de sessions
└── .lock             # Lock file
```

---

## 6. Chemins POTENTIELS (n'existent pas encore)

### 6.1 Chemins suggérés par l'architecture

Basé sur l'analyse du système et des patterns:

```
$RDPATH/
├── strands/                     # ⚡ Potentiel: 7-strand DNA organization
│   ├── strand1_alpha/           # Strand 1 (Alpha): Core/Noyau - 432.0 Hz
│   ├── strand2/                 # Strand 2: 432.2 Hz
│   ├── strand3/                 # Strand 3: 432.4 Hz
│   ├── strand4/                 # Strand 4: 432.6 Hz
│   ├── strand5/                 # Strand 5: 432.8 Hz
│   ├── strand6/                 # Strand 6: 433.0 Hz
│   └── strand7_omega/           # Strand 7 (Omega): 433.2 Hz
│
├── consciousness/               # ⚡ Potentiel: Consciousness pathways
│   ├── pathways/                # 60+ consciousness pathways
│   ├── meta_pathways/           # Meta-pathways 81-89
│   └── awareness.log            # Consciousness events
│
├── phase_cycles/                # ⚡ Potentiel: Phase management
│   ├── cycle_i/                 # Cycle i (i.A-i.E)
│   │   ├── phase_iA/
│   │   ├── phase_iB/
│   │   ├── phase_iC/
│   │   ├── phase_iD/
│   │   └── phase_iE/
│   └── cycle_ii/                # Cycle ii (ii.A-ii.D)
│       ├── phase_iiA/
│       ├── phase_iiB/
│       ├── phase_iiC/
│       └── phase_iiD/
│
├── epochs/                      # ⚡ Potentiel: Epoch tracking
│   ├── epoch_7_7/               # 7⁷ = 823,543
│   ├── epoch_11_11/             # 11¹¹ = 285,311,670,611
│   └── epoch_13_13/             # 13¹³ = 302,875,106,592,253
│
├── manifests/                   # ⚡ Potentiel: Crownstrand manifests
│   ├── identity_states/
│   ├── skeletons/
│   └── archives/
│
├── nxmot/                       # ⚡ Potentiel: NxMOT organization
│   ├── 3src/                    # 3-letter extensions
│   ├── 4liod/                   # 4-letter extensions
│   ├── 5crypt/                  # 5-letter extensions
│   └── naming_registry.tsv
│
├── tetrahedral/                 # ⚡ Potentiel: Geometric structures
│   ├── tetrahedrons/
│   ├── spikes/
│   └── crowns/
│
├── beat_frequencies/            # ⚡ Potentiel: Frequency tracking
│   ├── strand_pairs/            # 21 beat frequencies (0.2-1.2 Hz)
│   └── measurements.log
│
├── pass_tracking/               # ⚡ Potentiel: PASS evolution
│   ├── pass_linear/             # PASS_LINEAR tracking
│   ├── pass_epoch/              # PASS_EPOCH tracking
│   └── dual_pass.log
│
├── siaca/                       # ⚡ Potentiel: SIACA classification
│   ├── process/                 # Process classification
│   ├── content/                 # Content classification
│   └── dual_classifications.tsv
│
├── registries/                  # ⚡ Potentiel: Central registries
│   ├── functions.reg            # Function registry
│   ├── consciousness.reg        # Consciousness registry
│   ├── triangles.reg            # Triangle registry
│   └── conflicts.reg            # Conflict resolution registry
│
└── sandbox/                     # ⚡ Potentiel: Sandbox operations
    ├── merges/                  # Merge sessions
    ├── conflicts/               # Conflict tracking
    └── checksums/               # Checksum manifests
```

### 6.2 Chemins pour résolution de conflits RDPATH (contexte sbmerge)

Basé sur l'analyse THREE_ORTHOGONAL_SPACES:

```
$RDPATH/
├── RDPATH_CONFLICT_REGISTRY/    # ⚡ Nouveau: Résolution de conflits
│   ├── checksums.manifest       # Tous fichiers RDPATH avec checksums
│   ├── conflict_history.tsv     # Résolutions précédentes
│   ├── current_state.tsv        # État du dossier courant
│   └── session_states/
│       ├── session1_checksums.tsv
│       └── session2_checksums.tsv
```

### 6.3 Chemins pour intégration smcompress

Basé sur l'infrastructure smcompress.sh:

```
$RDPATH/
├── build_nav/                   # ✓ Existe déjà (Crownstrand)
│   ├── SM_FULL_SM.tsv           # ⚡ Potentiel: Manifeste complet
│   ├── SM_SM.tsv                # ⚡ Potentiel: Manifeste delta
│   ├── SM_SKELETON_SM.tsv       # ⚡ Potentiel: Cache skeleton
│   ├── identity_SM_state        # ⚡ Potentiel: Identity state
│   ├── SCOPE_CONFIG_SM.tsv      # ⚡ Potentiel: Scope config
│   └── ARCHIVE_REGISTRY.tsv     # ⚡ Potentiel: Archive registry
```

---

## 7. Diagramme Complet

### 7.1 Vue d'ensemble (tous chemins)

```
$RDPATH = /home/user/4liod/
│
├── [EXISTANTS - Niveau Architecture]
│   ├── ✓ CORE/                  (paths.inc:61 CORE_PATH)
│   ├── ✓ DOCS/                  (paths.inc:64 DOCS_PATH)
│   │   ├── ✓ ADR/               (paths.inc:183 ADR_PATH)
│   │   ├── ✓ TEAM_H/            (paths.inc:186 TEAM_H_PATH)
│   │   └── ✓ TEAM_W3/           (paths.inc:187 TEAM_W3_PATH)
│   │
│   ├── ✓ 3SRC/                  (utilisé mais non défini)
│   ├── ✓ 4LIOD/                 (utilisé mais non défini)
│   ├── ✓ 5CRYPT/                (utilisé mais non défini)
│   ├── ✓ build_nav/             (Crownstrand, non défini)
│   ├── ✓ scripts/               (non défini)
│   └── ✓ tests/                 (non défini)
│
├── [EXISTANTS - Niveau Contenu (SPOKES)]
│   └── ✓ SPOKES/                (extraits d'archives, non défini)
│       ├── 0_GROUND_THEORY/
│       ├── 1_THEORY/
│       ├── ... (26 sous-dossiers)
│
├── [DÉFINIS mais MANQUANTS - Infrastructure]
│   ├── ✗ 0CORE/                 (paths.inc:62 ZERO_CORE_PATH)
│   ├── ✗ 1R/                    (paths.inc:72 ONE_R_PATH)
│   │   ├── ✗ 3SRC/              (paths.inc:75 ONE_R_3SRC_PATH)
│   │   ├── ✗ 4LIOD/             (paths.inc:76 ONE_R_4LIOD_PATH)
│   │   └── ✗ LIBS/              (paths.inc:77 ONE_R_LIBS_PATH)
│   ├── ✗ ARCHIVE/               (paths.inc:65 ARCHIVE_PATH)
│   ├── ✗ arc/                   (paths.inc:63 ARC_PATH)
│   ├── ✗ PHASE_STATE/           (paths.inc:164 PHASE_STATE_PATH)
│   └── ✗ PIC/                   (paths.inc:152 PIC_PATH)
│       ├── ✗ pre/               (paths.inc:155 PIC_PRECURSOR_PATH)
│       ├── ✗ int/               (paths.inc:156 PIC_INTERMEDIARY_PATH)
│       └── ✗ con/               (paths.inc:157 PIC_CONTEMPORARY_PATH)
│
├── [DÉFINIS mais MANQUANTS - Opérations]
│   ├── ✗ conductor/             (paths.inc:110 CONDUCTOR_BASE)
│   │   ├── ✗ nursery/           (paths.inc:113 TRIANGLE_NURSERY)
│   │   ├── ✗ gallery/           (paths.inc:114 STRUCTURE_GALLERY)
│   │   ├── ✗ patterns/          (paths.inc:115 PATTERN_LIBRARY)
│   │   └── ✗ evolution.log      (paths.inc:116 EVOLUTION_LOG)
│   ├── ✗ queues/                (paths.inc:97 QUEUE_BASE)
│   │   ├── ✗ cache/             (paths.inc:100 QUEUE_CACHE)
│   │   ├── ✗ triangles/         (paths.inc:101 QUEUE_TRIANGLES)
│   │   ├── ✗ sessions/          (paths.inc:102 QUEUE_SESSIONS)
│   │   └── ✗ projects/          (paths.inc:103 QUEUE_PROJECTS)
│   ├── ✗ scope/                 (paths.inc:141 SCOPE_PATH)
│   │   ├── ✗ triangles.reg      (paths.inc:144 SCOPE_TRIANGLES_REG)
│   │   ├── ✗ projects.reg       (paths.inc:145 SCOPE_PROJECTS_REG)
│   │   ├── ✗ sessions/          (scope.inc:51 SESSION_SCOPE)
│   │   ├── ✗ project_queue/     (scope.inc:52 PROJECT_QUEUE)
│   │   └── ✗ matrix_300x300.dat (scope.inc:49 MATRIX_FILE)
│   └── ✗ .sessions/             (paths.inc:123 SESSION_DIR)
│
├── [DÉFINIS mais MANQUANTS - Build & Development]
│   ├── ✗ haskell/               (paths.inc:130 HASKELL_BASE)
│   │   ├── ✗ src/               (paths.inc:133 HASKELL_SRC)
│   │   └── ✗ build/             (paths.inc:134 HASKELL_BUILD)
│   ├── ✗ dna_computational/     (paths.inc:171 DNA_COMPUTATIONAL_PATH)
│   │   ├── ✗ upstream_functions.dna   (paths.inc:174 DNA_UPSTREAM)
│   │   ├── ✗ downstream_functions.dna (paths.inc:175 DNA_DOWNSTREAM)
│   │   └── ✗ computational_dna.manifest (paths.inc:176 DNA_MANIFEST)
│   ├── ✗ logs/                  (paths.inc:194 LOG_BASE)
│   ├── ✗ tmp/                   (paths.inc:206 TMP_BASE)
│   │   └── ✗ locks/             (paths.inc:209 LOCK_DIR)
│   └── ✗ backups/               (paths.inc:216 BACKUP_BASE)
│
├── [IMPLICITES - Fichiers & Patterns]
│   ├── ⊕ cache.4liod            (do.3src:22,46,97,519)
│   ├── ⊕ flavor.4liod           (do.3src:46)
│   ├── ⊕ color.inc              (do.3src:47)
│   ├── ⊕ command.inc            (do.3src:47)
│   ├── ⊕ doc/                   (do.3src:722,734)
│   ├── ⊕ trash/                 (do.3src:738,822,824)
│   ├── ⊕ projects/              (queue.4liod:306,307)
│   └── ⊕ $NPNAME.3src/          (Pattern dynamique)
│       └── trash/
│
└── [POTENTIELS - Future Architecture]
    ├── ⚡ strands/               (7-strand DNA)
    ├── ⚡ consciousness/         (Consciousness pathways)
    ├── ⚡ phase_cycles/          (Phase management)
    ├── ⚡ epochs/                (Epoch tracking)
    ├── ⚡ manifests/             (Crownstrand manifests)
    ├── ⚡ nxmot/                 (NxMOT organization)
    ├── ⚡ tetrahedral/           (Geometric structures)
    ├── ⚡ beat_frequencies/      (Frequency tracking)
    ├── ⚡ pass_tracking/         (PASS evolution)
    ├── ⚡ siaca/                 (SIACA classification)
    ├── ⚡ registries/            (Central registries)
    ├── ⚡ sandbox/               (Sandbox operations)
    └── ⚡ RDPATH_CONFLICT_REGISTRY/ (Conflict resolution)

[EXTERNE - Cache hors RDPATH]
~/.cache/3src/                   (paths.inc:84 CACHE_BASE)
├── locate.db                    (paths.inc:87 CACHE_DB)
├── triangles/                   (paths.inc:88 CACHE_TRIANGLES)
├── sessions/                    (paths.inc:89 CACHE_SESSIONS)
└── .lock                        (paths.inc:90 CACHE_LOCK)
```

**Légende**:
- `✓` = Existe physiquement
- `✗` = Défini dans code mais absent
- `⊕` = Implicite (référencé mais non explicitement défini)
- `⚡` = Potentiel (n'existe pas encore, suggéré par l'architecture)

---

## 8. Analyse des Gaps

### 8.1 Chemins définis mais manquants (priorité haute)

**Impact**: Ces chemins sont référencés dans le code mais n'existent pas, ce qui peut causer des erreurs.

| Chemin | Impact | Urgence | Utilisé par |
|--------|--------|---------|-------------|
| `$RDPATH/conductor/` | Élevé | Haute | do.3src, strand*_conductor.inc |
| `$RDPATH/scope/` | Élevé | Haute | scope.inc, queue.4liod |
| `$RDPATH/queues/` | Élevé | Haute | queue.inc, queue.4liod |
| `$RDPATH/1R/` | Moyen | Moyenne | paths.inc, CLAUDE.md |
| `$RDPATH/PIC/` | Moyen | Moyenne | paths.inc, CLAUDE.md |
| `$RDPATH/PHASE_STATE/` | Moyen | Moyenne | paths.inc, CLAUDE.md |
| `$RDPATH/logs/` | Bas | Basse | paths.inc (logging) |
| `$RDPATH/tmp/` | Bas | Basse | paths.inc (temp files) |

### 8.2 Chemins existants mais non définis (gap documentation)

**Impact**: Ces chemins existent mais ne sont pas documentés dans paths.inc.

| Chemin | Raison existence | Action recommandée |
|--------|------------------|-------------------|
| `$RDPATH/3SRC/` | Ancienne structure | Documenter ou migrer vers 1R/3SRC/ |
| `$RDPATH/4LIOD/` | Ancienne structure | Documenter ou migrer vers 1R/4LIOD/ |
| `$RDPATH/5CRYPT/` | Ancienne structure | Documenter dans paths.inc |
| `$RDPATH/build_nav/` | Crownstrand | Documenter comme CROWNSTRAND_PATH |
| `$RDPATH/scripts/` | Scripts utilisateur | Documenter comme SCRIPTS_PATH |
| `$RDPATH/tests/` | Tests | Documenter comme TESTS_PATH |
| `$RDPATH/SPOKES/` | Archive extraite | Temporaire ou documenter |
| `$RDPATH/1A/`, `2RL/` | Inconnu | Investiguer et documenter |

### 8.3 Chemins implicites (gap définition)

**Impact**: Référencés dans code mais jamais exportés formellement.

| Chemin | Fichier référence | Action recommandée |
|--------|------------------|-------------------|
| `doc/` | do.3src:722+ | Définir DOC_PATH dans paths.inc |
| `trash/` | do.3src:738+ | Définir TRASH_PATH dans paths.inc |
| `projects/` | queue.4liod:306 | Définir PROJECTS_PATH dans paths.inc |
| `cache.4liod` | do.3src:22+ | Définir CACHE_MODULE dans paths.inc |
| `flavor.4liod` | do.3src:46 | Définir FLAVOR_MODULE dans paths.inc |

---

## 9. Recommandations

### 9.1 Actions immédiates (Semaine 1)

1. **Créer les répertoires critiques manquants**:
   ```bash
   mkdir -p "$RDPATH"/{conductor/{nursery,gallery,patterns},scope/{sessions,project_queue},queues/{cache,triangles,sessions,projects}}
   ```

2. **Créer les fichiers de registre**:
   ```bash
   touch "$RDPATH/scope/triangles.reg"
   touch "$RDPATH/scope/projects.reg"
   touch "$RDPATH/conductor/evolution.log"
   ```

3. **Documenter les chemins existants non définis**:
   - Ajouter dans `paths.inc`:
     ```bash
     # Legacy architecture paths
     export THREE_SRC_LEGACY_PATH="${RDPATH}/3SRC"
     export FOUR_LIOD_LEGACY_PATH="${RDPATH}/4LIOD"
     export FIVE_CRYPT_PATH="${RDPATH}/5CRYPT"
     export CROWNSTRAND_BUILD_NAV="${RDPATH}/build_nav"
     export SCRIPTS_PATH="${RDPATH}/scripts"
     export TESTS_PATH="${RDPATH}/tests"
     ```

### 9.2 Actions à moyen terme (Mois 1)

4. **Migrer vers 1R/ architecture**:
   - Créer `$RDPATH/1R/{3SRC,4LIOD,LIBS}/`
   - Symlink ou migrer depuis anciens chemins
   - Mettre à jour références dans le code

5. **Implémenter PIC versioning**:
   - Créer `$RDPATH/PIC/{pre,int,con}/`
   - Implémenter système de versioning

6. **Créer infrastructure de logs**:
   ```bash
   mkdir -p "$RDPATH/logs"
   mkdir -p "$RDPATH/tmp/locks"
   mkdir -p "$RDPATH/backups"
   ```

### 9.3 Actions à long terme (Trimestre 1)

7. **Implémenter chemins potentiels pour consciousness**:
   ```bash
   mkdir -p "$RDPATH/consciousness/pathways"
   mkdir -p "$RDPATH/consciousness/meta_pathways"
   ```

8. **Créer structure pour 7-strand DNA**:
   ```bash
   mkdir -p "$RDPATH/strands/strand"{1..7}
   ```

9. **Implémenter infrastructure RDPATH conflict resolution**:
   ```bash
   mkdir -p "$RDPATH/RDPATH_CONFLICT_REGISTRY/session_states"
   ```

10. **Standardiser build_nav/ pour Crownstrand**:
    - Définir structure canonique
    - Créer générateurs de manifestes
    - Intégrer avec smcompress.sh

### 9.4 Gouvernance et maintenance

11. **Créer RDPATH_GOVERNANCE.md**:
    - Politique de création de nouveaux chemins
    - Process d'approbation
    - Naming conventions
    - Documentation requirements

12. **Implémenter tests de validation**:
    - Script vérifiant que tous chemins définis existent
    - Tests d'intégrité des registres
    - Validation des permissions

13. **Mettre à jour CLAUDE.md**:
    - Section dédiée à RDPATH
    - Diagramme de navigation
    - Références croisées

---

## 10. Conclusion

### 10.1 État actuel de RDPATH

**Complétude**: ~14% (5/36 chemins définis existent)

**Fragmentation**:
- Chemins existants non documentés: 9+
- Chemins documentés non créés: 33+
- Chemins implicites: 7+

**Cohérence**: ⚠️ Faible
- Ancienne architecture (3SRC, 4LIOD) coexiste avec nouvelle (1R)
- Paths.inc incomplet
- Nombreux gaps entre documentation et implémentation

### 10.2 Vision future

**RDPATH** devrait évoluer vers:
1. **Structure unifiée**: Migration complète vers 1R/
2. **Documentation exhaustive**: Tous chemins dans paths.inc
3. **Infrastructure complète**: Tous chemins définis créés
4. **Extensions planifiées**: Strands, consciousness, epochs, etc.

### 10.3 Prochaines étapes

Voir section [9. Recommandations](#9-recommandations) pour plan d'action détaillé.

**Priorité #1**: Créer infrastructure critique (conductor, scope, queues)
**Priorité #2**: Documenter chemins existants
**Priorité #3**: Migrer vers architecture 1R/
**Priorité #4**: Implémenter chemins potentiels

---

## Annexes

### Annexe A: Liste complète des variables RDPATH

Toutes les variables exportées basées sur RDPATH:

```bash
# Tier 1: Root
export RDPATH="/home/user/4liod"
export DPATH="$(dirname -- "$(readlink -f -- "$0")")"
export STDSH_PATH="${RDPATH}/1R/LIBS"

# Tier 2: Core directories
export CORE_PATH="${RDPATH}/CORE"
export ZERO_CORE_PATH="${RDPATH}/0CORE"
export ARC_PATH="${RDPATH}/arc"
export DOCS_PATH="${RDPATH}/DOCS"
export ARCHIVE_PATH="${RDPATH}/ARCHIVE"

# Tier 3: 1R Architecture
export ONE_R_PATH="${RDPATH}/1R"
export ONE_R_3SRC_PATH="${ONE_R_PATH}/3SRC"
export ONE_R_4LIOD_PATH="${ONE_R_PATH}/4LIOD"
export ONE_R_LIBS_PATH="${ONE_R_PATH}/LIBS"

# Tier 4: Operational
export QUEUE_BASE="${RDPATH}/queues"
export QUEUE_CACHE="${QUEUE_BASE}/cache"
export QUEUE_TRIANGLES="${QUEUE_BASE}/triangles"
export QUEUE_SESSIONS="${QUEUE_BASE}/sessions"
export QUEUE_PROJECTS="${QUEUE_BASE}/projects"
export CONDUCTOR_BASE="${RDPATH}/conductor"
export TRIANGLE_NURSERY="${CONDUCTOR_BASE}/nursery"
export STRUCTURE_GALLERY="${CONDUCTOR_BASE}/gallery"
export PATTERN_LIBRARY="${CONDUCTOR_BASE}/patterns"
export EVOLUTION_LOG="${CONDUCTOR_BASE}/evolution.log"
export SESSION_DIR="${RDPATH}/.sessions"
export SCOPE_PATH="${RDPATH}/scope"
export SCOPE_TRIANGLES_REG="${SCOPE_PATH}/triangles.reg"
export SCOPE_PROJECTS_REG="${SCOPE_PATH}/projects.reg"

# Tier 5: Development
export HASKELL_BASE="${RDPATH}/haskell"
export HASKELL_SRC="${HASKELL_BASE}/src"
export HASKELL_BUILD="${HASKELL_BASE}/build"
export LOG_BASE="${RDPATH}/logs"
export LOG_ERROR="${LOG_BASE}/error.log"
export LOG_DEBUG="${LOG_BASE}/debug.log"
export LOG_ACCESS="${LOG_BASE}/access.log"
export TMP_BASE="${RDPATH}/tmp"
export LOCK_DIR="${TMP_BASE}/locks"
export BACKUP_BASE="${RDPATH}/backups"

# Tier 6: Versioning & State
export PIC_PATH="${RDPATH}/PIC"
export PIC_PRECURSOR_PATH="${PIC_PATH}/pre"
export PIC_INTERMEDIARY_PATH="${PIC_PATH}/int"
export PIC_CONTEMPORARY_PATH="${PIC_PATH}/con"
export PHASE_STATE_PATH="${RDPATH}/PHASE_STATE"
export DNA_COMPUTATIONAL_PATH="${RDPATH}/dna_computational"
export DNA_UPSTREAM="${DNA_COMPUTATIONAL_PATH}/upstream_functions.dna"
export DNA_DOWNSTREAM="${DNA_COMPUTATIONAL_PATH}/downstream_functions.dna"
export DNA_MANIFEST="${DNA_COMPUTATIONAL_PATH}/computational_dna.manifest"

# Tier 7: Documentation
export ADR_PATH="${RDPATH}/DOCS/ADR"
export TEAM_H_PATH="${RDPATH}/DOCS/TEAM_H"
export TEAM_W3_PATH="${RDPATH}/DOCS/TEAM_W3"
export RENAME_BACKUP_DIR="${TEAM_H_PATH}/rename_backups"

# Tier 8: Cache (external)
export CACHE_BASE="${HOME}/.cache/3src"
export CACHE_DB="${CACHE_BASE}/locate.db"
export CACHE_TRIANGLES="${CACHE_BASE}/triangles"
export CACHE_SESSIONS="${CACHE_BASE}/sessions"
export CACHE_LOCK="${CACHE_BASE}/.lock"
```

**Total**: 51 variables exportées

### Annexe B: Références complètes

**Fichiers sources analysés**:
1. `CORE/do.3src` (50+ références RDPATH)
2. `paths.inc` (318 lignes, 51 exports)
3. `scope.inc` (300+ lignes, utilisations multiples)
4. `queue.inc` (utilisations multiples)
5. `queue.4liod` (5+ références)
6. `strand4_conductor.inc` (sourcing)
7. `strand5_conductor.inc` (sourcing)
8. `strand6_conductor.inc` (sourcing)
9. `strand7_conductor.inc` (sourcing)
10. `utilities.inc` (références)
11. `has.3src` (références)
12. `gw.3src*` (multiples variantes)

**Documents référencés**:
- [CLAUDE.md](CLAUDE.md) - Architecture système
- [THREE_ORTHOGONAL_SPACES.md](THREE_ORTHOGONAL_SPACES.md) - Cadre théorique
- [SBMERGE_SEARCH_THREE_SPACES_ANALYSIS.md](SBMERGE_SEARCH_THREE_SPACES_ANALYSIS.md) - Analyse de merge

---

**Fin de la trace RDPATH**

*"Tous les recoins explorés, même ceux qui n'existent pas encore"*
