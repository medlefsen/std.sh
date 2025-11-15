#!/usr/bin/env bash
# benchmark_latency.sh - Diagnostic de performance pour smcompress.sh
# Identifie les goulots d'étranglement du système

set -euo pipefail

BENCHMARK_DIR="/var/www/3src/src/vendor/4liod"
RESULTS_FILE="$BENCHMARK_DIR/benchmark_results_$(date +%Y%m%d-%H%M%S).txt"

echo "╔════════════════════════════════════════════════════════════╗"
echo "║  Benchmark de Latence Système - smcompress.sh            ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo
echo "Résultats: $RESULTS_FILE"
echo

# ============================================================================
# Helper functions
# ============================================================================

benchmark() {
  local name="$1"
  local iterations="${2:-1000}"
  shift 2

  local start end duration_ms
  start=$(date +%s%N)

  for ((i=0; i<iterations; i++)); do
    "$@" > /dev/null 2>&1
  done

  end=$(date +%s%N)
  duration_ms=$(( (end - start) / 1000000 ))
  local per_op=$(awk "BEGIN {printf \"%.3f\", $duration_ms / $iterations}")

  printf "%-40s: %8d ms total | %10s ms/op (%d ops)\n" "$name" "$duration_ms" "$per_op" "$iterations"
  printf "%-40s: %8d ms total | %10s ms/op (%d ops)\n" "$name" "$duration_ms" "$per_op" "$iterations" >> "$RESULTS_FILE"
}

single_benchmark() {
  local name="$1"
  shift

  local start end duration_ms
  start=$(date +%s%N)
  "$@" > /dev/null 2>&1
  end=$(date +%s%N)
  duration_ms=$(( (end - start) / 1000000 ))

  printf "%-40s: %8d ms\n" "$name" "$duration_ms"
  printf "%-40s: %8d ms\n" "$name" "$duration_ms" >> "$RESULTS_FILE"
}

# ============================================================================
# 1. HARDWARE & SYSTEM INFO
# ============================================================================

{
  echo "════════════════════════════════════════════════════════════"
  echo "1. INFORMATIONS SYSTÈME"
  echo "════════════════════════════════════════════════════════════"
  echo
  echo "Hostname: $(hostname)"
  echo "Date: $(date)"
  echo "Uptime: $(uptime)"
  echo
  echo "--- CPU ---"
  grep "model name" /proc/cpuinfo | head -1
  echo "Cores: $(nproc)"
  echo "Load average: $(cat /proc/loadavg)"
  echo
  echo "--- Memory ---"
  free -h
  echo
  echo "--- Disk (4liod mount) ---"
  df -h "$BENCHMARK_DIR"
  echo
  echo "--- Disk Type ---"
  lsblk -o NAME,SIZE,TYPE,MOUNTPOINT,FSTYPE | grep -E "NAME|$(df "$BENCHMARK_DIR" | tail -1 | awk '{print $1}' | sed 's|/dev/||')" || echo "Info non disponible"
  echo
} | tee "$RESULTS_FILE"

echo "════════════════════════════════════════════════════════════"
echo "2. TESTS DE LATENCE"
echo "════════════════════════════════════════════════════════════"
echo "" | tee -a "$RESULTS_FILE"

# ============================================================================
# 2. FILE SYSTEM LATENCY
# ============================================================================

echo "--- 2.1 Latence Système de Fichiers ---" | tee -a "$RESULTS_FILE"

# Test stat() system call
TEST_FILE="$BENCHMARK_DIR/CLAUDE.md"
benchmark "stat (fichier existant)" 1000 stat "$TEST_FILE"

# Test file existence check
benchmark "test -f (existence)" 1000 test -f "$TEST_FILE"

# Test file read
benchmark "cat petit fichier (16 KB)" 100 cat "$BENCHMARK_DIR/RA_ANOMALY_LOG.md"

# Test directory listing
benchmark "ls -1 (racine 4liod)" 100 ls -1 "$BENCHMARK_DIR"

echo "" | tee -a "$RESULTS_FILE"

# ============================================================================
# 3. FIND COMMAND PERFORMANCE
# ============================================================================

echo "--- 2.2 Performance de 'find' ---" | tee -a "$RESULTS_FILE"

cd "$BENCHMARK_DIR"

# Find in small directory
single_benchmark "find CORE/ -type f" find CORE -type f

# Find in medium directory
single_benchmark "find DOCS/ -type f" find DOCS -type f

# Find in large directory (SPOKES - 14,405 files)
single_benchmark "find SPOKES/ -type f" find SPOKES -type f

# Find with -print0 (used by smcompress)
single_benchmark "find CORE/ -type f -print0" bash -c "find CORE -type f -print0 | wc -c"

# Find with exclusions (like smcompress does)
single_benchmark "find avec exclusions (build_nav)" bash -c "find CORE -type f ! -path '*/build_nav/*' -print0 | wc -c"

echo "" | tee -a "$RESULTS_FILE"

# ============================================================================
# 4. BASH OPERATIONS
# ============================================================================

echo "--- 2.3 Opérations Bash ---" | tee -a "$RESULTS_FILE"

# Array operations
benchmark "Array append" 1000 bash -c 'a=(); a+=(element)'

# String operations
benchmark "basename" 1000 bash -c 'basename /path/to/file.txt'

# Pattern matching
benchmark "Pattern matching [[ =~ ]]" 1000 bash -c '[[ "test.3src" =~ \.3src$ ]]'

# Subshell
benchmark "Subshell execution" 1000 bash -c '(true)'

echo "" | tee -a "$RESULTS_FILE"

# ============================================================================
# 5. REALISTIC SIMULATION (smcompress pattern)
# ============================================================================

echo "--- 2.4 Simulation Réaliste (pattern smcompress) ---" | tee -a "$RESULTS_FILE"

# Simulate add_candidate_rel() processing per file
simulate_file_processing() {
  local file="$1"
  local rel="${file#./}"
  [[ -z "$rel" ]] && return
  [[ "$rel" =~ ^build_nav/ ]] && return
  [[ "$rel" =~ \.backup$ ]] && return
  basename "$rel" > /dev/null
  stat "$file" > /dev/null 2>&1
}

# Test on 100 files from CORE
echo "Test sur 100 fichiers CORE (simulation add_candidate_rel):" | tee -a "$RESULTS_FILE"
start=$(date +%s%N)
count=0
while IFS= read -r -d '' file && [[ $count -lt 100 ]]; do
  simulate_file_processing "$file"
  ((count++))
done < <(find CORE -type f -print0 2>/dev/null)
end=$(date +%s%N)
duration_ms=$(( (end - start) / 1000000 ))
per_file=$(awk "BEGIN {printf \"%.3f\", $duration_ms / $count}")
printf "  100 fichiers traités: %d ms total | %s ms/fichier\n" "$duration_ms" "$per_file" | tee -a "$RESULTS_FILE"

# Extrapolate to full dataset
total_files=$(find . -type f 2>/dev/null | wc -l)
estimated_time=$(awk "BEGIN {printf \"%.1f\", ($total_files * $per_file) / 60000}")
printf "  Extrapolation pour %d fichiers: ~%s minutes\n" "$total_files" "$estimated_time" | tee -a "$RESULTS_FILE"

echo "" | tee -a "$RESULTS_FILE"

# ============================================================================
# 6. DISK I/O PERFORMANCE
# ============================================================================

echo "--- 2.5 Performance Disque I/O ---" | tee -a "$RESULTS_FILE"

# Sequential read test
TMP_FILE="/tmp/benchmark_read_$$"
dd if=/dev/zero of="$TMP_FILE" bs=1M count=100 2>/dev/null

start=$(date +%s%N)
dd if="$TMP_FILE" of=/dev/null bs=1M 2>/dev/null
end=$(date +%s%N)
duration_ms=$(( (end - start) / 1000000 ))
throughput=$(awk "BEGIN {printf \"%.2f\", 100 / ($duration_ms / 1000)}")
printf "  Sequential read (100 MB): %d ms | %s MB/s\n" "$duration_ms" "$throughput" | tee -a "$RESULTS_FILE"

rm -f "$TMP_FILE"

# Random file access pattern (simulate find + stat)
echo "  Test accès aléatoires (1000 fichiers):" | tee -a "$RESULTS_FILE"
start=$(date +%s%N)
count=0
while IFS= read -r -d '' file && [[ $count -lt 1000 ]]; do
  stat "$file" > /dev/null 2>&1
  ((count++))
done < <(find . -type f -print0 2>/dev/null | head -c 100000)
end=$(date +%s%N)
duration_ms=$(( (end - start) / 1000000 ))
per_file=$(awk "BEGIN {printf \"%.3f\", $duration_ms / $count}")
printf "    %d fichiers stat: %d ms | %s ms/fichier\n" "$count" "$duration_ms" "$per_file" | tee -a "$RESULTS_FILE"

echo "" | tee -a "$RESULTS_FILE"

# ============================================================================
# 7. COMPARISON SUMMARY
# ============================================================================

echo "════════════════════════════════════════════════════════════" | tee -a "$RESULTS_FILE"
echo "3. ANALYSE COMPARATIVE" | tee -a "$RESULTS_FILE"
echo "════════════════════════════════════════════════════════════" | tee -a "$RESULTS_FILE"
echo "" | tee -a "$RESULTS_FILE"

total_files=$(find . -type f 2>/dev/null | wc -l)
echo "Total fichiers dans 4liod: $total_files" | tee -a "$RESULTS_FILE"
echo "" | tee -a "$RESULTS_FILE"

echo "Pour comparer avec l'autre système:" | tee -a "$RESULTS_FILE"
echo "  1. Exécuter ce script sur l'autre système" | tee -a "$RESULTS_FILE"
echo "  2. Comparer les valeurs ms/fichier dans la section 2.4" | tee -a "$RESULTS_FILE"
echo "  3. Comparer les throughput disque (MB/s)" | tee -a "$RESULTS_FILE"
echo "  4. Comparer les latences stat/find" | tee -a "$RESULTS_FILE"
echo "" | tee -a "$RESULTS_FILE"

echo "Système actuel:" | tee -a "$RESULTS_FILE"
echo "  - smcompress --first-run en cours depuis: 82+ minutes" | tee -a "$RESULTS_FILE"
echo "  - Système cible: 1.5 minutes" | tee -a "$RESULTS_FILE"
echo "  - Ratio de lenteur: ~55x" | tee -a "$RESULTS_FILE"
echo "" | tee -a "$RESULTS_FILE"

echo "════════════════════════════════════════════════════════════" | tee -a "$RESULTS_FILE"
echo "Benchmark terminé!" | tee -a "$RESULTS_FILE"
echo "Résultats complets: $RESULTS_FILE" | tee -a "$RESULTS_FILE"
echo "════════════════════════════════════════════════════════════" | tee -a "$RESULTS_FILE"
