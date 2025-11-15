# Performance Comparison Report - smcompress.sh
## Système Actuel vs Système Rapide (1.5 min)

**Date**: 2025-11-11
**Système**: 4liod.3src.com

---

## 1. RÉSUMÉ EXÉCUTIF

### Problème Observé
- **Système actuel**: smcompress --first-run prend **82+ minutes**
- **Système cible**: même opération complète en **1.5 minutes**
- **Ratio de lenteur**: **55x plus lent**

### Cause Identifiée
**Latences bash/système catastrophiques** sur les opérations de base:
- stat(): 2.316 ms (devrait être <0.3 ms) → **~8x plus lent**
- basename: 3.311 ms (devrait être <0.1 ms) → **~33x plus lent**
- Subshell: 3.089 ms (devrait être <0.5 ms) → **~6x plus lent**
- Array operations: 2.425 ms (devrait être <0.1 ms) → **~24x plus lent**

---

## 2. CONFIGURATION SYSTÈME

### Hardware
```
CPU: Intel Xeon X5650 @ 2.67GHz (2010)
Cores: 24 (12 physical + HT)
RAM: 157 GB (largement suffisant)
Load: 0.00, 0.20, 0.68 (très faible - pas de contention)
```

### Stockage
```
Filesystem: ZFS (rpool/ROOT/4liod)
Capacity: 736 GB total, 127 GB used (18%)
Mount: /
Type: ZFS avec compression/snapshots possibles
```

### Latences Mesurées

| Opération | Temps Mesuré | Temps Normal | Ratio |
|-----------|--------------|--------------|-------|
| stat() | 2.316 ms | <0.3 ms | 8x |
| basename | 3.311 ms | <0.1 ms | 33x |
| test -f | 0.066 ms | <0.05 ms | 1.3x |
| cat 16KB | 1.610 ms | <0.5 ms | 3x |
| ls root | 7.050 ms | <1 ms | 7x |
| Array append | 2.425 ms | <0.1 ms | 24x |
| Regex match | 2.458 ms | <0.5 ms | 5x |
| Subshell | 3.089 ms | <0.5 ms | 6x |

### Performance find (OK)

| Répertoire | Fichiers | Temps | ms/fichier |
|------------|----------|-------|------------|
| CORE/ | 446 | 5 ms | 0.011 ms |
| DOCS/ | 199 | 4 ms | 0.020 ms |
| SPOKES/ | 14,405 | 134 ms | 0.009 ms |

**Conclusion**: `find` n'est PAS le problème. Le traitement post-find est le goulot.

---

## 3. ANALYSE DE collect_first_run()

### Fichiers à Traiter
```bash
# collect_first_run() scanne:
Racine (maxdepth 1): ~606 fichiers
CORE/: 446 fichiers
DOCS/: 199 fichiers
SPOKES/: 14,405 fichiers
────────────────────────────────────
TOTAL: 15,656 fichiers
```

### Traitement par Fichier

Pour chaque fichier, `add_candidate_rel()` effectue probablement:
```bash
1. basename "$rel"                   →  3.311 ms
2. stat "$file"                      →  2.316 ms
3. Pattern matching (×N)             →  2.458 ms × N
4. Array operations (×N)             →  2.425 ms × N
5. Subshell calls (×M)               →  3.089 ms × M
6. Autres checks (exclusions, etc.)  →  ? ms
```

**Estimation minimale** (basename + stat + 1 regex + 1 array):
```
3.311 + 2.316 + 2.458 + 2.425 = 10.51 ms/fichier
```

**Temps total estimé**:
```
15,656 fichiers × 10.51 ms = 164,544 ms = 164 secondes = 2.7 minutes
```

**Temps observé**: 82+ minutes

**Conclusion**: `add_candidate_rel()` fait probablement **30-50 opérations par fichier**, pas juste 4.

---

## 4. EXTRAPOLATION POUR SYSTÈME RAPIDE

### Si bash operations 10x plus rapides:
```
stat: 0.23 ms
basename: 0.33 ms
regex: 0.25 ms
array: 0.24 ms
─────────────
Total: ~1.05 ms/fichier

15,656 fichiers × 1.05 ms = 16.4 secondes
```

**Mais**: Avec 30-50 opérations par fichier:
```
15,656 × 1.05 ms × 30 = 493 secondes = 8.2 minutes
```

**Observation système rapide**: 1.5 minutes

**Conclusion**: Le système rapide doit:
1. Avoir des opérations bash **5-10x plus rapides** (CPU moderne + SSD rapide)
2. **OU** avoir moins de fichiers à traiter
3. **OU** avoir une version optimisée de `add_candidate_rel()`

---

## 5. CAUSES POSSIBLES DES LATENCES

### 5.1 CPU Ancien (Xeon X5650 - 2010)
- Architecture Westmere (15 ans)
- Fréquence: 2.67 GHz (vs 3.5-5 GHz modernes)
- IPC (Instructions Per Cycle) inférieur aux CPU récents
- Cache L3: 12 MB partagé (vs 16-64 MB modernes)

**Impact estimé**: 2-3x plus lent qu'un CPU 2024

### 5.2 ZFS Metadata Overhead
ZFS peut avoir des latences élevées sur:
- stat() si beaucoup de snapshots
- Métadonnées si fragmentation
- Small file operations

**Vérifications suggérées**:
```bash
# Nombre de snapshots (impact sur stat)
zfs list -t snapshot | wc -l

# Fragmentation
zpool status rpool

# ARC cache stats
arc_summary | grep -A 5 "ARC Size"

# Dataset properties
zfs get all rpool/ROOT/4liod | grep -E "compression|atime|snapdir"
```

### 5.3 bash Subshell Overhead
Chaque opération bash comme `basename` ou `$(...)` crée des processus:
- fork/exec overhead
- IPC overhead
- Context switch overhead

Sur CPU lent + latence système élevée, cet overhead domine.

---

## 6. RECOMMANDATIONS D'OPTIMISATION

### 6.1 Court Terme (Workarounds)

**Option A: Exclure répertoires inutiles**
```bash
# Si manual_generated_session_symlink_to_web_sites/ n'est pas nécessaire
# Ajouter à DEFAULT_PRIMARY_DIRS uniquement ce qui est requis
# (actuellement: CORE DOCS SPOKES - correct)
```

**Option B: Utiliser mode fast-archive**
```bash
# Après le premier --first-run, utiliser:
smcompress.sh --fast-archive  # Utilise manifeste existant
```

**Option C: Réduire la portée avec --scope**
```bash
# Collecter seulement fichiers récents
smcompress.sh --scope 1HOUR
smcompress.sh --scope 6HOUR
```

### 6.2 Moyen Terme (Optimisations Code)

**Optimisation 1: Remplacer basename par manipulation string**
```bash
# AVANT (lent):
name=$(basename "$file")

# APRÈS (rapide):
name="${file##*/}"
```
**Gain estimé**: 3 ms → 0.01 ms per call

**Optimisation 2: Cacher les résultats de stat**
```bash
# Utiliser stat une seule fois et extraire tout ce qui est nécessaire
read -r mtime size perms < <(stat -c "%Y %s %a" "$file")
```
**Gain estimé**: 3× 2.316 ms → 1× 2.316 ms

**Optimisation 3: Éviter subshells**
```bash
# AVANT:
result=$(some_function "$arg")

# APRÈS:
some_function "$arg"
result="$?"  # Si seulement exit code nécessaire
```

**Optimisation 4: Batch array operations**
```bash
# AVANT:
for file in ...; do
  ARRAY+=("$file")
done

# APRÈS:
ARRAY=("${initial_items[@]}" "${new_items[@]}")  # Une seule opération
```

### 6.3 Long Terme (Infrastructure)

**Option A: Upgrade Hardware**
- CPU moderne (AMD Ryzen/EPYC ou Intel 12th gen+)
- NVMe SSD (vs ZFS avec potentiel latence)
- **Gain attendu**: 5-10x

**Option B: Migrer vers système de fichiers plus simple**
- ext4 ou XFS (moins de overhead que ZFS)
- **Gain attendu**: 2-3x sur metadata operations

**Option C: Réécrire partie critique en langage compilé**
- Rust/Go pour file scanning + filtering
- Appeler depuis bash seulement pour logique high-level
- **Gain attendu**: 10-100x sur partie réécrite

---

## 7. TESTS COMPARATIFS À EXÉCUTER

### Sur l'autre système (1.5 min):

```bash
# Copier le script benchmark
scp benchmark_latency.sh user@fast-system:/path/to/4liod/

# Exécuter
cd /path/to/4liod
./benchmark_latency.sh

# Comparer les résultats
scp user@fast-system:/path/to/4liod/benchmark_results_*.txt ./
```

### Métriques clés à comparer:

| Métrique | Système Actuel | Système Rapide | Ratio |
|----------|----------------|----------------|-------|
| stat() ms | 2.316 | ? | ? |
| basename ms | 3.311 | ? | ? |
| subshell ms | 3.089 | ? | ? |
| CPU model | Xeon X5650 2010 | ? | ? |
| Filesystem | ZFS | ? | ? |
| find SPOKES ms | 134 | ? | ? |

---

## 8. DIAGNOSTIC IMMÉDIAT

### Vérifier ZFS overhead:

```bash
# 1. Snapshots (impact stat latency)
echo "Snapshots count:"
zfs list -t snapshot | wc -l

# 2. Fragmentation
echo "Pool status:"
zpool status rpool | grep -A 3 "scan:"

# 3. ARC efficiency
echo "ARC cache:"
arc_summary 2>/dev/null | grep -E "Hit Rate|Size" || echo "arc_summary not available"

# 4. Dataset properties
echo "ZFS properties:"
zfs get compression,atime,snapdir,xattr rpool/ROOT/4liod

# 5. I/O stats during smcompress
echo "Monitoring I/O (30 sec):"
iostat -x 5 6
```

### Profiler smcompress en cours:

```bash
# Attacher strace (voir syscalls lents)
sudo strace -p 6447 -c -f 2>&1 | head -50

# Voir où le CPU est utilisé
sudo perf top -p 6447
```

---

## 9. CONCLUSION

### Problème Principal
**Latences système 8-33x supérieures à la normale** sur opérations bash de base (stat, basename, subshells).

### Causes Probables (ordre d'importance)
1. **CPU ancien** (Xeon 2010) → 2-3x plus lent
2. **ZFS metadata overhead** → 2-3x plus lent
3. **Overhead bash/fork sur CPU lent** → 2-3x plus lent
4. **Effet cumulatif**: 2×2×2 = **8x plus lent**

### Avec code non-optimisé (30-50 ops/fichier)
**8x baseline lenteur × 30-50 operations = facteur 240-400x théorique**

### Observation (55x)
Le système est **relativement efficace** malgré les handicaps hardware!

### Actions Recommandées (Priorité)
1. ✅ **Immédiat**: Utiliser --fast-archive après premier scan
2. ⚠️ **Court terme**: Optimiser basename/subshells dans code
3. 🔧 **Moyen terme**: Profiler ZFS, considérer tuning
4. 💰 **Long terme**: Upgrade hardware si opération fréquente

---

**Rapport généré**: 2025-11-11
**Prochaine étape**: Exécuter benchmark_latency.sh sur système rapide (1.5 min)
