# Strategic Manifest (SM) Archiving — Comparative Overview

## Context
- **Goal**: maintain deterministic two-way flows between `smextract` and `smcompress` while preserving identity-specific manifests.
- **Identity layer**: every run binds to an identity codename (`--identity`, default `SM`, fallback to previous state or `user@host`).
- **Manifest lineage**: dual manifests `SM_<identity>.tsv` (diff decisions) + `SM_FULL_<identity>.tsv` (full dataset with size/sha256/md5/mtime) plus migration paths (`--manifest`, operations).
- **State guard**: alternating extract ↔ compress cycles recorded in `identity_<identity>_state`.
- **Auto-discovery**: `smextract` peut détecter l’archive `identity_<identity>_smcompress_*.tar.gz` la plus récente lorsque aucun nom n’est fourni.
- **Coverage**: par défaut les scripts SM prennent les fichiers à la racine ainsi que `CORE/`, `DOCS/`, `SPOKES/` et tout répertoire respectant la convention **NxMOT** (ex: `1R`, `4pine`, `12-archives`) — toujours hors `build_nav/` et liens symboliques.
- **Dry-run feedback**: `smcompress --dry-run` affiche la taille totale estimée (bytes + format humain) pour anticiper le volume de l’archive ; les tailles du manifeste existant sont réutilisées ou supposées nulles pour les créations.
- **Squelette (ancien cache)**: `smcompress` génère `SM_SKELETON_<identity>.tsv` (hash agrégé, mtime max, nombre de fichiers par dossier) et signale combien de répertoires sont restés inchangés ; les répertoires stables sont élagués du `find` lorsque le squelette est actif. `--dry-run` écrit en parallèle `SM_SKELETON_<identity>.tsv.dryrun` pour préparer les mesures sans toucher au squelette principal.
- **Marquage cache**: lors d’un run, un résumé liste (échantillon + total) des fichiers dont les métadonnées proviennent du cache courant, pour valider visuellement la réutilisation.
- **Maintenance du squelette**: `--cache-clean` supprime les instantanés avant exécution (utile après des déplacements massifs) et `--cache-repair` reconstruit/valide le squelette en recalculant les empreintes de toute l’arborescence, avec rapport sur les divergences.
- **Simulations persistées**: chaque `--dry-run` produit `SM_<identity>.tsv.dryrun` + `SM_FULL_<identity>.tsv.dryrun` ; lors d’une simulation suivante ces manifestes sont rechargés, évitant de re-hasher les fichiers et permettant de comparer l’âge de la simulation au `--scope` actif.
- **Nomenclature SMART**: les archives générées sans `--output` suivent `user@host_<model>_<identity>_<+N>_SM_SMART_YYYYmmdd-HHMMSS.tar.gz`. `<model>` vaut le codename (SM par défaut) et `<+N>` reflète le compteur d’initialisations (absent pour la génération initiale).
- **Obsolescence & exclusions**: le moteur calcule le ratio `âge de la simulation / scope` et avertit si la fenêtre est dépassée ou proche; les fichiers ignorés par péremption ou par politique (`build_nav`, `--exclude`) sont marqués `[obsolete]`, tandis que ceux en dehors d’une fenêtre future sont listés `[skipped]`, toujours avec journalisation explicite.
- **Filtrage ciblé**: `--exclude <chemin>` peut être répété pour ignorer des fichiers ou répertoires précis ; ces chemins restent visibles dans les rapports afin de conserver la traçabilité des exclusions.
- **Forçage ciblé**: `--include <chemin>` force l’inclusion d’un fichier ou d’un répertoire (ainsi que le désactivation du prunage squelette pour ce chemin).
- **Fenêtres temporelles enrichies**: `--scope` accepte dorénavant plusieurs spécifications cumulées (`6HR`, `2DAY`, `-` pour 24h glissantes, ou encore des gabarits `<day:-yesterday><hour:-12HR>-<day:-today><hour:-current>` et des raccourcis type `nov2025-today`). Un scope spécial `core` limite la capture aux fichiers essentiels (`[core]` + `[doc]`).
- **Scope journaling**: les fichiers ignorés pour cause de fenêtre temporelle sont consignés dans `SM_SCOPE_<identity>.log` (et `.log.dryrun` en simulation) afin d’éviter de saturer la sortie standard tout en conservant la traçabilité.
- **Warm initialise**: lorsque aucun manifeste n’est disponible, `smcompress` signale une “initialisation chaude” et recommande `--initialize` (qui déclenche un balayage complet en vidant les caches). Ce signalement reste présent tant qu’aucun run réel n’a consolidé les manifestes.
- **Mode sans squelette**: `--no-cache` désactive le squelette (ancien cache) pour forcer une relecture exhaustive sans prunage ; utile pour vérification ponctuelle ou avant un `--initialize`.
- **Journalisation anti-crash**: manifestes et squelette sont écrits via des fichiers `.partial`; s’ils subsistent au lancement suivant, le script détecte qu’une initialisation précédente a été interrompue.
- **Initialisation forcée**: `--first-run` (avec confirmation interactive) purge manifestes et squelette avant de relancer un balayage complet, pratique après un crash ou un changement majeur d’identité.
- **Archives récursives**: les fichiers `*.tar`, `*.tar.gz`, etc., sont exclus par défaut de l’archive SMART; ajoutez `--recursive-archive` pour les inclure explicitement.

## Method Summary
### SM (Strategic Manifest) workflow
- **Components**: `smextract.sh`, `smcompress.sh`.
- **Highlights**:
  - Identity-aware manifests (`SM_<identity>.tsv`).
  - Operations (`auto`, `new-user`, `new-server`, `new-manifest`, `fork`, `copy`, `mirror`).
  - Scope filtering (`--scope 6HR`, etc.) and phase heuristics (`data` vs `pile`).
  - Dry-run simulation preserves state.
  - Conflict detection via state files and manifest placeholders.
  - Secondary manifest (`SM_FULL_<identity>.tsv`) captures every file’s metadata (size, sha256, md5, mtime) to accelerate rename/duplication checks.
  - Auto-selection of the latest `identity_<identity>_smcompress_*.tar.gz` archive when `smextract` is run without argument.
- **Pros**:
  - Predictable round-trip with manifest introspection.
  - Supports multiple hosts/users without clashing (identity codename).
  - Fine-grained operations enable forks/mirrors safely.
  - Shared manifest format (tab-separated with size/hash/mtime) eases integration with diff tooling.
- **Cons**:
  - Requires manifests to stay in sync; corruption needs manual repair.
  - Slight runtime overhead (hashing / metadata).
  - Learning curve (identity + operation matrix).

### Alternative Methods (reference catalogue)
| Méthode | Description | Avantages | Inconvénients |
| --- | --- | --- | --- |
| `tar` simple | `tar czf archive.tar.gz *` / `tar xzf archive.tar.gz` | Minimal, ubiquitaire | Pas de manifeste, pas de contrôle de flux, écrase tout |
| `rsync` | Synchronisation incrémentale (ex: `rsync -av --delete`) | Rapide, delta efficient, conserve attributs | Pas de traçabilité manifest, dépend des deux chemins accessibles |
| `git` archive | Git repo + `git bundle` ou `git archive` | Historique complet, diff intégré | Nécessite workflow Git, moins adapté aux gros binaires |
| `restic`/`borg` | Backups dédupliqués chiffrés | Résilience, snapshots multiples | Systèmes dédiés, manifeste interne opaque |
| `cpio` + manifest perso | Couplage d’un script `find`/`cpio` et d’une table CSV | Simplicité comparable | Gestion des identités/manifests à coder soi-même |
| `zip` avec indexes | Zip + fichier `manifest.json` à la main | Compatible Windows | Pas d’heuristique phase, fragile sans discipline |

### Pourquoi conserver les méthodes alternatives dans la documentation ?
- Facilite la migration si SM ne suffit pas.
- Permet d’évaluer le ROI par rapport aux besoins (ex: rapidité vs. vérifiabilité).
- Donne un langage commun pour discuter avec d’autres équipes/outils.

## Intentions opérationnelles
1. **Embryon SM**: identitaire + manifest + état → base solide.
2. **Extension**: brancher comparateurs (`diff`, `sha256sum`) et orchestrateurs (`--operation mirror`).
3. **Documentation**: cette page sert de référence rapide pour choisir la méthode adaptée à chaque contexte (production vs laboratoire).
4. **Cache d’arborescences**: envisager un cache par répertoire (hash + mtime) pour éviter le rescannage complet quand un sous-arbre n’a pas bougé ; compatible avec les manifests actuels, mais à valider pour ne pas masquer des mouvements/renommages subtils.
