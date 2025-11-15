#!/usr/bin/env bash
# optimize_zfs_quick.sh - Version rapide (skip les benchmarks lents)

set -euo pipefail

echo "╔════════════════════════════════════════════════════════════╗"
echo "║  ZFS Quick Optimization (without slow benchmarks)         ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo

# Check root
if [[ $EUID -ne 0 ]]; then
   echo "⚠️  This script must be run as root"
   echo "   Usage: sudo ./optimize_zfs_quick.sh"
   exit 1
fi

echo "════════════════════════════════════════════════════════════"
echo "CURRENT STATE"
echo "════════════════════════════════════════════════════════════"
echo

# Show current state
echo "Dataset: rpool/ROOT/4liod"
zfs get atime,compression,sync rpool/ROOT/4liod
echo

snapshot_count=$(zfs list -t snapshot -r rpool/ROOT/4liod 2>/dev/null | tail -n +2 | wc -l)
echo "Snapshots for 4liod: $snapshot_count"
echo

# ============================================================================
# OPTIMIZATION 1: DISABLE ATIME
# ============================================================================

echo "════════════════════════════════════════════════════════════"
echo "OPTIMIZATION 1: Disable atime"
echo "════════════════════════════════════════════════════════════"
echo

current_atime=$(zfs get -H -o value atime rpool/ROOT/4liod)
echo "Current atime: $current_atime"
echo

if [[ "$current_atime" == "on" ]]; then
  echo "⚡ This will execute: zfs set atime=off rpool/ROOT/4liod"
  echo
  echo "What does this do?"
  echo "  - Disables access time tracking on file reads"
  echo "  - Eliminates write operations when reading files"
  echo "  - Expected gain: 2-3x faster"
  echo "  - SAFE: 99% of programs don't use atime"
  echo
  read -p "Disable atime? [Y/n] " -n 1 -r
  echo
  if [[ $REPLY =~ ^[Yy]$ ]] || [[ -z $REPLY ]]; then
    zfs set atime=off rpool/ROOT/4liod
    echo "✅ atime disabled"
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
  echo "⚠️  High snapshot count detected!"
  echo "   Impact: stat() must check $snapshot_count snapshots per file"
  echo

  echo "Cleanup strategies:"
  echo
  echo "A) Keep last 30 days (RECOMMENDED)"
  echo "   - Deletes: daily/weekly/monthly older than 30 days"
  echo "   - Safe: keeps recent backups"
  echo
  echo "B) Keep monthly only (AGGRESSIVE)"
  echo "   - Deletes: frequent/hourly/daily/weekly"
  echo "   - Keeps: ~10 monthly snapshots"
  echo
  echo "C) Manual (you delete yourself)"
  echo
  echo "D) Skip"
  echo

  read -p "Choose strategy [A/B/C/D]: " -n 1 -r cleanup_choice
  echo
  echo

  case "$cleanup_choice" in
    [Aa])
      echo "🧹 Strategy A: Keep last 30 days"
      echo

      cutoff_epoch=$(($(date +%s) - 30*24*60*60))
      cutoff_date=$(date -d "@$cutoff_epoch" +%Y-%m-%d)

      echo "Cutoff date: $cutoff_date"
      echo
      echo "Preview (first 20 snapshots to delete):"
      zfs list -t snapshot -r rpool/ROOT/4liod -o name,creation 2>/dev/null | \
        awk -v cutoff="$cutoff_epoch" 'NR>1 && $2 < cutoff {print $1}' | \
        grep -E "(daily|weekly|monthly)" | head -20

      delete_count=$(zfs list -t snapshot -r rpool/ROOT/4liod -o name,creation 2>/dev/null | \
        awk -v cutoff="$cutoff_epoch" 'NR>1 && $2 < cutoff {print $1}' | \
        grep -E "(daily|weekly|monthly)" | wc -l)
      echo "... (total: ${delete_count} snapshots)"
      echo

      read -p "Proceed with deletion? [y/N] " -n 1 -r
      echo
      if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "Deleting snapshots..."
        zfs list -t snapshot -r rpool/ROOT/4liod -o name,creation 2>/dev/null | \
          awk -v cutoff="$cutoff_epoch" 'NR>1 && $2 < cutoff {print $1}' | \
          grep -E "(daily|weekly|monthly)" | \
          while read snapshot; do
            echo "  → $snapshot"
            zfs destroy "$snapshot"
          done
        echo "✅ Snapshots deleted"
      else
        echo "⏭️  Skipped"
      fi
      ;;

    [Bb])
      echo "🧹 Strategy B: Keep monthly only"
      echo

      echo "Preview (first 20 to delete):"
      zfs list -t snapshot -r rpool/ROOT/4liod -o name 2>/dev/null | \
        tail -n +2 | grep -v "monthly" | head -20

      delete_count=$(zfs list -t snapshot -r rpool/ROOT/4liod -o name 2>/dev/null | \
        tail -n +2 | grep -v "monthly" | wc -l)
      echo "... (total: ${delete_count} snapshots)"
      echo

      read -p "Proceed? [y/N] " -n 1 -r
      echo
      if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "Deleting snapshots..."
        zfs list -t snapshot -r rpool/ROOT/4liod -o name 2>/dev/null | \
          tail -n +2 | grep -v "monthly" | \
          while read snapshot; do
            echo "  → $snapshot"
            zfs destroy "$snapshot"
          done
        echo "✅ Snapshots deleted"
      else
        echo "⏭️  Skipped"
      fi
      ;;

    [Cc])
      echo "📋 Manual deletion"
      echo
      echo "List all snapshots:"
      echo "  zfs list -t snapshot -r rpool/ROOT/4liod"
      echo
      echo "Delete specific snapshot:"
      echo "  zfs destroy rpool/ROOT/4liod@snapshot-name"
      echo
      echo "Delete all older than date (e.g., 2025-06-01):"
      echo "  zfs list -t snapshot -r rpool/ROOT/4liod -o name,creation | \\"
      echo "    awk '\$2 < 1717200000 {print \$1}' | \\"
      echo "    xargs -n1 zfs destroy"
      ;;

    *)
      echo "⏭️  Skipping snapshot cleanup"
      ;;
  esac
else
  echo "✅ Snapshot count acceptable ($snapshot_count)"
fi
echo

# ============================================================================
# SUMMARY
# ============================================================================

echo "════════════════════════════════════════════════════════════"
echo "OPTIMIZATION COMPLETE"
echo "════════════════════════════════════════════════════════════"
echo

new_atime=$(zfs get -H -o value atime rpool/ROOT/4liod)
new_snapshot_count=$(zfs list -t snapshot -r rpool/ROOT/4liod 2>/dev/null | tail -n +2 | wc -l)

echo "Changes:"
echo "  atime: $current_atime → $new_atime"
echo "  snapshots: $snapshot_count → $new_snapshot_count"
echo

if [[ "$new_atime" == "off" ]] || [[ $new_snapshot_count -lt $snapshot_count ]]; then
  echo "✅ Optimizations applied!"
  echo
  echo "Expected improvement:"
  if [[ "$new_atime" == "off" && $new_snapshot_count -lt 30 ]]; then
    echo "  - Combined: 5-10x faster"
    echo "  - smcompress: 82 min → 8-15 min (estimated)"
  elif [[ "$new_atime" == "off" ]]; then
    echo "  - atime disabled: 2-3x faster"
    echo "  - smcompress: 82 min → 27-40 min (estimated)"
  elif [[ $new_snapshot_count -lt 30 ]]; then
    echo "  - Snapshots reduced: 3-5x faster"
    echo "  - smcompress: 82 min → 16-27 min (estimated)"
  fi
else
  echo "ℹ️  No changes applied"
fi
echo

echo "════════════════════════════════════════════════════════════"
echo "Next Steps:"
echo "════════════════════════════════════════════════════════════"
echo
echo "1. Test smcompress performance:"
echo "   time ./smcompress.sh --first-run --identity 3src --verbose"
echo
echo "2. After first run, use fast mode:"
echo "   ./smcompress.sh --fast-archive --identity 3src"
echo
echo "════════════════════════════════════════════════════════════"
