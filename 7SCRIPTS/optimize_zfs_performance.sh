#!/usr/bin/env bash
# optimize_zfs_performance.sh - Apply ZFS optimizations for smcompress.sh performance
#
# CRITICAL FINDINGS:
# - 1,480 total snapshots (76 for 4liod dataset)
# - atime=on causing write on every file read
# - stat() taking 2.688 ms per file (should be <0.3 ms)
#
# Expected improvement: 5-10x faster after optimizations

set -euo pipefail

echo "╔════════════════════════════════════════════════════════════╗"
echo "║  ZFS Performance Optimization for smcompress.sh           ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo

# ============================================================================
# SAFETY CHECKS
# ============================================================================

if [[ $EUID -ne 0 ]]; then
   echo "⚠️  This script must be run as root (for zfs commands)"
   echo "   Usage: sudo ./optimize_zfs_performance.sh"
   exit 1
fi

echo "════════════════════════════════════════════════════════════"
echo "CURRENT STATE"
echo "════════════════════════════════════════════════════════════"
echo

# Show current state
echo "Dataset: rpool/ROOT/4liod"
echo "Current properties:"
zfs get atime,compression,sync rpool/ROOT/4liod
echo

snapshot_count=$(zfs list -t snapshot -r rpool/ROOT/4liod 2>/dev/null | tail -n +2 | wc -l)
echo "Snapshots for 4liod: $snapshot_count"
echo

# Test current stat performance
echo "Current stat() performance:"
test_dir="/var/www/3src/src/vendor/4liod/CORE"
count=0
start=$(date +%s%N)
while IFS= read -r -d '' file && [[ $count -lt 100 ]]; do
  stat "$file" > /dev/null 2>&1
  ((count++))
done < <(find "$test_dir" -type f -print0 2>/dev/null)
end=$(date +%s%N)
duration_ms=$(( (end - start) / 1000000 ))
per_file=$(awk "BEGIN {printf \"%.3f\", $duration_ms / $count}")
echo "  Tested: $count files"
echo "  Current: ${per_file} ms/file"
echo

# ============================================================================
# OPTIMIZATION 1: DISABLE ATIME
# ============================================================================

echo "════════════════════════════════════════════════════════════"
echo "OPTIMIZATION 1: Disable atime (access time updates)"
echo "════════════════════════════════════════════════════════════"
echo

current_atime=$(zfs get -H -o value atime rpool/ROOT/4liod)
echo "Current atime: $current_atime"
echo

if [[ "$current_atime" == "on" ]]; then
  echo "⚡ Applying fix: zfs set atime=off rpool/ROOT/4liod"
  echo
  read -p "   Disable atime? This is SAFE and recommended. [Y/n] " -n 1 -r
  echo
  if [[ $REPLY =~ ^[Yy]$ ]] || [[ -z $REPLY ]]; then
    zfs set atime=off rpool/ROOT/4liod
    echo "✅ atime disabled"
    echo "   Impact: No more write operations on file reads"
    echo "   Expected improvement: 2-3x faster on file-heavy operations"
  else
    echo "⏭️  Skipped"
  fi
else
  echo "✅ atime already disabled"
fi
echo

# ============================================================================
# OPTIMIZATION 2: SNAPSHOT CLEANUP
# ============================================================================

echo "════════════════════════════════════════════════════════════"
echo "OPTIMIZATION 2: Snapshot Cleanup"
echo "════════════════════════════════════════════════════════════"
echo

echo "Total snapshots for 4liod: $snapshot_count"
echo

if [[ $snapshot_count -gt 20 ]]; then
  echo "⚠️  High snapshot count detected ($snapshot_count snapshots)"
  echo "   Each stat() must traverse snapshot metadata"
  echo

  echo "Available cleanup strategies:"
  echo

  echo "A) Keep only recent snapshots (last 30 days)"
  echo "   Deletes: daily/weekly/monthly snapshots older than 30 days"
  echo "   Keeps: frequent (last 15 min), hourly (last 24h), daily (last 30d)"
  echo

  echo "B) Keep only monthly snapshots"
  echo "   Deletes: frequent, hourly, daily, weekly"
  echo "   Keeps: monthly snapshots only"
  echo

  echo "C) Manual selection"
  echo "   Review and select which snapshots to keep/delete"
  echo

  echo "D) Skip snapshot cleanup"
  echo

  read -p "Choose cleanup strategy [A/B/C/D]: " -n 1 -r cleanup_choice
  echo
  echo

  case "$cleanup_choice" in
    [Aa])
      echo "🧹 Strategy A: Keep last 30 days"
      echo

      # Calculate cutoff date (30 days ago)
      cutoff_epoch=$(($(date +%s) - 30*24*60*60))
      cutoff_date=$(date -d "@$cutoff_epoch" +%Y-%m-%d)

      echo "Cutoff date: $cutoff_date"
      echo
      echo "Snapshots to DELETE:"
      zfs list -t snapshot -r rpool/ROOT/4liod -o name,creation | \
        awk -v cutoff="$cutoff_epoch" '$2 < cutoff {print $1}' | \
        grep -E "(daily|weekly|monthly)" | head -20
      delete_count=$(zfs list -t snapshot -r rpool/ROOT/4liod -o name,creation | \
        awk -v cutoff="$cutoff_epoch" '$2 < cutoff {print $1}' | \
        grep -E "(daily|weekly|monthly)" | wc -l)
      echo "... (${delete_count} snapshots to delete)"
      echo

      read -p "Proceed with deletion? [y/N] " -n 1 -r
      echo
      if [[ $REPLY =~ ^[Yy]$ ]]; then
        zfs list -t snapshot -r rpool/ROOT/4liod -o name,creation | \
          awk -v cutoff="$cutoff_epoch" '$2 < cutoff {print $1}' | \
          grep -E "(daily|weekly|monthly)" | \
          while read snapshot; do
            echo "  Deleting: $snapshot"
            zfs destroy "$snapshot"
          done
        echo "✅ Old snapshots deleted"
      else
        echo "⏭️  Skipped"
      fi
      ;;

    [Bb])
      echo "🧹 Strategy B: Keep monthly only"
      echo

      echo "Snapshots to DELETE (non-monthly):"
      zfs list -t snapshot -r rpool/ROOT/4liod -o name | \
        tail -n +2 | \
        grep -v "monthly" | head -20
      delete_count=$(zfs list -t snapshot -r rpool/ROOT/4liod -o name | \
        tail -n +2 | grep -v "monthly" | wc -l)
      echo "... (${delete_count} snapshots to delete)"
      echo

      read -p "Proceed with deletion? [y/N] " -n 1 -r
      echo
      if [[ $REPLY =~ ^[Yy]$ ]]; then
        zfs list -t snapshot -r rpool/ROOT/4liod -o name | \
          tail -n +2 | \
          grep -v "monthly" | \
          while read snapshot; do
            echo "  Deleting: $snapshot"
            zfs destroy "$snapshot"
          done
        echo "✅ Non-monthly snapshots deleted"
      else
        echo "⏭️  Skipped"
      fi
      ;;

    [Cc])
      echo "📋 Manual selection"
      echo
      echo "Recent snapshots:"
      zfs list -t snapshot -r rpool/ROOT/4liod | head -30
      echo
      echo "To delete manually:"
      echo "  zfs destroy rpool/ROOT/4liod@<snapshot-name>"
      echo
      echo "To delete all auto-snapshots older than date:"
      echo "  zfs list -t snapshot -r rpool/ROOT/4liod | grep 'YYYY-MM' | awk '{print \$1}' | xargs -n1 zfs destroy"
      ;;

    *)
      echo "⏭️  Skipping snapshot cleanup"
      ;;
  esac
else
  echo "✅ Snapshot count acceptable ($snapshot_count snapshots)"
fi
echo

# ============================================================================
# OPTIMIZATION 3: RE-TEST PERFORMANCE
# ============================================================================

echo "════════════════════════════════════════════════════════════"
echo "PERFORMANCE RE-TEST"
echo "════════════════════════════════════════════════════════════"
echo

echo "Testing stat() performance after optimizations..."
count=0
start=$(date +%s%N)
while IFS= read -r -d '' file && [[ $count -lt 100 ]]; do
  stat "$file" > /dev/null 2>&1
  ((count++))
done < <(find "$test_dir" -type f -print0 2>/dev/null)
end=$(date +%s%N)
duration_ms_after=$(( (end - start) / 1000000 ))
per_file_after=$(awk "BEGIN {printf \"%.3f\", $duration_ms_after / $count}")

echo "  Tested: $count files"
echo "  After optimization: ${per_file_after} ms/file"
echo

if (( $(echo "$per_file_after < $per_file" | bc -l) )); then
  improvement=$(awk "BEGIN {printf \"%.1f\", ($per_file / $per_file_after)}")
  echo "✅ IMPROVEMENT: ${improvement}x faster!"
else
  echo "ℹ️  Performance unchanged (may need snapshot cleanup)"
fi
echo

# ============================================================================
# SUMMARY
# ============================================================================

echo "════════════════════════════════════════════════════════════"
echo "OPTIMIZATION SUMMARY"
echo "════════════════════════════════════════════════════════════"
echo

echo "Applied optimizations:"
new_atime=$(zfs get -H -o value atime rpool/ROOT/4liod)
new_snapshot_count=$(zfs list -t snapshot -r rpool/ROOT/4liod 2>/dev/null | tail -n +2 | wc -l)

echo "  atime: $current_atime → $new_atime"
echo "  snapshots: $snapshot_count → $new_snapshot_count"
echo

echo "Performance:"
echo "  Before: ${per_file} ms/file"
echo "  After: ${per_file_after} ms/file"
echo

# Extrapolate to full smcompress run
total_files=15656
estimated_before=$(awk "BEGIN {printf \"%.1f\", ($total_files * $per_file * 30) / 60000}")
estimated_after=$(awk "BEGIN {printf \"%.1f\", ($total_files * $per_file_after * 30) / 60000}")

echo "Estimated smcompress --first-run time (15,656 files):"
echo "  Before: ~${estimated_before} minutes"
echo "  After: ~${estimated_after} minutes"
echo

if (( $(echo "$estimated_after < 10" | bc -l) )); then
  echo "✅ Target achieved: Under 10 minutes!"
elif (( $(echo "$estimated_after < $estimated_before * 0.5" | bc -l) )); then
  echo "✅ Significant improvement: 50%+ faster"
else
  echo "ℹ️  Further optimization may be needed"
  echo "   Consider: Hardware upgrade, different filesystem, or code optimization"
fi
echo

echo "════════════════════════════════════════════════════════════"
echo "Next Steps:"
echo "════════════════════════════════════════════════════════════"
echo
echo "1. Run smcompress again and measure actual improvement:"
echo "   time ./smcompress.sh --first-run --identity 3src --verbose"
echo
echo "2. After first run, use fast mode:"
echo "   ./smcompress.sh --fast-archive --identity 3src"
echo
echo "3. For comparison with other system, run on fast system:"
echo "   scp benchmark_latency.sh user@fast-system:/path/"
echo
echo "════════════════════════════════════════════════════════════"
