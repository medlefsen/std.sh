#!/usr/bin/env bash
# diagnose_zfs.sh - Diagnostic ZFS pour identifier overhead

echo "╔════════════════════════════════════════════════════════════╗"
echo "║  Diagnostic ZFS - Impact sur Performance                  ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo

# ============================================================================
# 1. SNAPSHOTS (impact stat latency)
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo "1. SNAPSHOTS ANALYSIS"
echo "════════════════════════════════════════════════════════════"
echo

snapshot_count=$(zfs list -t snapshot 2>/dev/null | wc -l)
((snapshot_count--))  # Remove header line

echo "Total snapshots: $snapshot_count"
echo

if [[ $snapshot_count -gt 100 ]]; then
  echo "⚠️  WARNING: $snapshot_count snapshots detected"
  echo "   High snapshot count can slow down stat() operations"
  echo "   Each stat must check all snapshots for file metadata"
  echo
elif [[ $snapshot_count -gt 20 ]]; then
  echo "ℹ️  MODERATE: $snapshot_count snapshots"
  echo "   Some impact on stat() latency expected"
  echo
else
  echo "✅ OK: $snapshot_count snapshots (minimal impact)"
  echo
fi

# List snapshots for 4liod dataset
echo "Snapshots for rpool/ROOT/4liod:"
zfs list -t snapshot -r rpool/ROOT/4liod 2>/dev/null | head -20
snapshot_4liod=$(zfs list -t snapshot -r rpool/ROOT/4liod 2>/dev/null | tail -n +2 | wc -l)
echo "... ($snapshot_4liod snapshots total for 4liod)"
echo

# ============================================================================
# 2. FRAGMENTATION
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo "2. POOL FRAGMENTATION"
echo "════════════════════════════════════════════════════════════"
echo

zpool list rpool 2>/dev/null
echo

# Get fragmentation percentage
frag=$(zpool list -Ho frag rpool 2>/dev/null)
echo "Fragmentation: $frag"
echo

if [[ "${frag%%%}" -gt 50 ]]; then
  echo "⚠️  WARNING: High fragmentation ($frag)"
  echo "   Consider: zpool scrub rpool"
  echo
elif [[ "${frag%%%}" -gt 30 ]]; then
  echo "ℹ️  MODERATE: $frag fragmentation"
  echo
else
  echo "✅ OK: Low fragmentation"
  echo
fi

# ============================================================================
# 3. POOL STATUS & HEALTH
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo "3. POOL STATUS"
echo "════════════════════════════════════════════════════════════"
echo

zpool status rpool 2>/dev/null | head -30
echo

# ============================================================================
# 4. ARC CACHE EFFICIENCY
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo "4. ARC CACHE STATISTICS"
echo "════════════════════════════════════════════════════════════"
echo

if command -v arc_summary &>/dev/null; then
  arc_summary 2>/dev/null | grep -A 10 "ARC Size"
  echo
  arc_summary 2>/dev/null | grep -A 5 "Hit Rate"
  echo
else
  # Manual ARC stats
  echo "ARC Stats from /proc/spl/kstat/zfs/arcstats:"
  if [[ -f /proc/spl/kstat/zfs/arcstats ]]; then
    arc_size=$(awk '/^size/ {print $3}' /proc/spl/kstat/zfs/arcstats)
    arc_hits=$(awk '/^hits/ {print $3}' /proc/spl/kstat/zfs/arcstats)
    arc_misses=$(awk '/^misses/ {print $3}' /proc/spl/kstat/zfs/arcstats)

    arc_size_mb=$((arc_size / 1024 / 1024))
    total_requests=$((arc_hits + arc_misses))

    if [[ $total_requests -gt 0 ]]; then
      hit_rate=$(awk "BEGIN {printf \"%.2f\", ($arc_hits / $total_requests) * 100}")
      echo "  ARC Size: ${arc_size_mb} MB"
      echo "  Hits: $arc_hits"
      echo "  Misses: $arc_misses"
      echo "  Hit Rate: ${hit_rate}%"
      echo

      if (( $(echo "$hit_rate < 80" | bc -l) )); then
        echo "⚠️  WARNING: Low hit rate (${hit_rate}%)"
        echo "   More RAM for ARC could help"
      else
        echo "✅ OK: Good hit rate (${hit_rate}%)"
      fi
    fi
  else
    echo "⚠️  Cannot read ARC stats (file not found)"
  fi
fi
echo

# ============================================================================
# 5. DATASET PROPERTIES (4liod)
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo "5. DATASET PROPERTIES (rpool/ROOT/4liod)"
echo "════════════════════════════════════════════════════════════"
echo

zfs get compression,atime,snapdir,xattr,dedup,sync,recordsize,acltype rpool/ROOT/4liod 2>/dev/null
echo

# Check atime (big performance impact if enabled)
atime=$(zfs get -H -o value atime rpool/ROOT/4liod 2>/dev/null)
if [[ "$atime" == "on" ]]; then
  echo "⚠️  WARNING: atime=on"
  echo "   Every file read updates access time (extra write)"
  echo "   Recommendation: zfs set atime=off rpool/ROOT/4liod"
  echo
else
  echo "✅ OK: atime=$atime (no unnecessary writes)"
  echo
fi

# Check compression
compression=$(zfs get -H -o value compression rpool/ROOT/4liod 2>/dev/null)
echo "Compression: $compression"
if [[ "$compression" == "off" ]]; then
  echo "ℹ️  Compression disabled (no CPU overhead, but more disk I/O)"
else
  echo "ℹ️  Compression enabled (CPU overhead for compression/decompression)"
fi
echo

# Check dedup (HUGE performance impact)
dedup=$(zfs get -H -o value dedup rpool/ROOT/4liod 2>/dev/null)
if [[ "$dedup" == "on" ]]; then
  echo "⚠️  WARNING: dedup=on"
  echo "   Deduplication has MASSIVE performance impact"
  echo "   Requires lots of RAM and slows down all operations"
  echo "   Recommendation: Disable unless absolutely necessary"
  echo
else
  echo "✅ OK: dedup=$dedup (no dedup overhead)"
  echo
fi

# ============================================================================
# 6. I/O STATISTICS
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo "6. REAL-TIME I/O PERFORMANCE TEST"
echo "════════════════════════════════════════════════════════════"
echo

# Test metadata operations (like smcompress does)
echo "Testing stat() performance on 1000 files..."
test_dir="/var/www/3src/src/vendor/4liod/CORE"
if [[ -d "$test_dir" ]]; then
  count=0
  start=$(date +%s%N)

  while IFS= read -r -d '' file && [[ $count -lt 1000 ]]; do
    stat "$file" > /dev/null 2>&1
    ((count++))
  done < <(find "$test_dir" -type f -print0)

  end=$(date +%s%N)
  duration_ms=$(( (end - start) / 1000000 ))
  per_file=$(awk "BEGIN {printf \"%.3f\", $duration_ms / $count}")

  echo "  Files tested: $count"
  echo "  Total time: ${duration_ms} ms"
  echo "  Per file: ${per_file} ms"
  echo

  if (( $(echo "$per_file > 2" | bc -l) )); then
    echo "⚠️  SLOW: stat() is taking ${per_file} ms per file"
    echo "   Normal: <0.3 ms"
    echo "   Possible causes: ZFS snapshots, fragmentation, slow disks"
  elif (( $(echo "$per_file > 1" | bc -l) )); then
    echo "ℹ️  MODERATE: stat() taking ${per_file} ms per file"
  else
    echo "✅ OK: stat() latency is acceptable"
  fi
else
  echo "⚠️  Test directory not found: $test_dir"
fi
echo

# ============================================================================
# 7. DISK PERFORMANCE
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo "7. UNDERLYING DISK INFO"
echo "════════════════════════════════════════════════════════════"
echo

zpool status rpool | grep -A 20 "config:"
echo

# ============================================================================
# 8. RECOMMENDATIONS
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo "8. OPTIMIZATION RECOMMENDATIONS"
echo "════════════════════════════════════════════════════════════"
echo

echo "Based on findings above:"
echo

if [[ "$atime" == "on" ]]; then
  echo "1. ⚡ HIGH PRIORITY: Disable atime"
  echo "   Command: zfs set atime=off rpool/ROOT/4liod"
  echo "   Impact: Reduces write operations on every file read"
  echo
fi

if [[ $snapshot_count -gt 50 ]]; then
  echo "2. ⚡ HIGH PRIORITY: Reduce snapshot count"
  echo "   Current: $snapshot_count snapshots"
  echo "   Command: zfs destroy rpool/ROOT/4liod@<snapshot-name>"
  echo "   Impact: Improves stat() performance"
  echo
fi

if [[ "${frag%%%}" -gt 40 ]]; then
  echo "3. 🔧 MEDIUM PRIORITY: Address fragmentation"
  echo "   Current: $frag"
  echo "   Command: zpool scrub rpool"
  echo "   Impact: Better sequential read/write performance"
  echo
fi

if [[ "$dedup" == "on" ]]; then
  echo "4. 🔥 CRITICAL: Disable deduplication"
  echo "   Command: zfs set dedup=off rpool/ROOT/4liod"
  echo "   Note: Already-dedup'd data stays dedup'd"
  echo "   Impact: MASSIVE performance improvement"
  echo
fi

echo "5. 💡 CONSIDERATION: ARC Tuning"
echo "   Current RAM: 157 GB (plenty available)"
echo "   ZFS will automatically use available RAM for ARC"
echo "   No action needed unless hit rate is very low"
echo

echo "════════════════════════════════════════════════════════════"
echo "Diagnostic Complete!"
echo "════════════════════════════════════════════════════════════"
