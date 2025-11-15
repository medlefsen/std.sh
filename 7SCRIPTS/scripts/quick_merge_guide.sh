#!/bin/bash
# Quick Merge Guide - sbmerge.sh without git operations
# Purpose: Fast conflict detection and merge into current directory

echo "════════════════════════════════════════════════════════════════"
echo "  QUICK MERGE: Sandbox → Current Directory (Skip Git)"
echo "════════════════════════════════════════════════════════════════"
echo ""

# SCENARIO 1: You have a sandbox archive, want to merge into current dir
echo "━━━ SCENARIO 1: Merge archive into /home/3src/4liod ━━━"
echo ""
echo "Command:"
echo "  ./scripts/sbmerge.sh \\"
echo "    --auto-base /home/3src/4liod \\"
echo "    --skip-git-operations \\"
echo "    your_archive.tar.gz"
echo ""
echo "What happens:"
echo "  1. Extracts archive to /tmp/sandbox_extract.XXXXXX"
echo "  2. Creates repo at: /home/3src/4liod/sandbox/session-default/repo-001.main.000"
echo "  3. Shows conflict report with SB classifications"
echo "  4. Prompts for merge confirmation"
echo "  5. Safety check warns about external directory"
echo "  6. Merges on confirmation"
echo ""

# SCENARIO 2: Already have archive extracted, want fast diff
echo "━━━ SCENARIO 2: Already extracted, show conflicts now ━━━"
echo ""
echo "Command:"
echo "  ./scripts/sbmerge.sh \\"
echo "    --resume \\"
echo "    --repo-path /home/3src/4liod/sandbox/session-default/repo-001.main.000 \\"
echo "    --sandbox-path /tmp/sandbox_extract.DUotiz"
echo ""
echo "What happens:"
echo "  1. Loads existing session configuration"
echo "  2. Skips git clone (repo already exists)"
echo "  3. Shows conflict report immediately"
echo "  4. Ready to merge"
echo ""

# SCENARIO 3: Absolute fastest (bypass all git)
echo "━━━ SCENARIO 3: Fastest possible (dangerous!) ━━━"
echo ""
echo "Command:"
echo "  ./scripts/sbmerge.sh \\"
echo "    --fast-merge \\"
echo "    --target-dir /home/3src/4liod \\"
echo "    --auto-resolve \\"
echo "    your_archive.tar.gz"
echo ""
echo "⚠️  WARNING: This will:"
echo "  • Skip all git operations"
echo "  • Auto-resolve conflicts based on SB classification"
echo "  • Merge immediately without review"
echo "  • Use for trusted archives only!"
echo ""

# What you'll see
echo "════════════════════════════════════════════════════════════════"
echo "  EXPECTED OUTPUT (After Bug Fix)"
echo "════════════════════════════════════════════════════════════════"
cat << 'EXPECTED'

[info] Detecting 3src environment...
[info] ⚠ Using current directory (skipped slow detection): /home/3src/4liod

[1] Auto (3src ecosystem) - RECOMMENDED
    → Uses $RDPATH with automatic discovery
    → Will search for 3src environment

Choice [1-3, default=1]: 1
[info] Using auto mode: /home/3src/4liod
[DEBUG] Creating GIT_CLONE_DIR...
[DEBUG] GIT_CLONE_DIR created: /home/3src/4liod/sandbox/session-default/repo-001.main.000

  Safety Check: /home/3src/4liod/sandbox/session-default/repo-001.main.000
  Phase: Ready/Set (advisory mode)
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

╔═══════════════════════════════════════════════════════╗
║  ⚠️  WARNING: External directory (not sandbox-managed)║
╚═══════════════════════════════════════════════════════╝

Target: /home/3src/4liod/sandbox/session-default/repo-001.main.000
This directory was not created by sbmerge.sh

💡 Advisory: This external directory will be modified when you reach Go phase.

Continue with this path? [Y/n] Y
[info] Path accepted. You can review/backup before Go phase.

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Conflict Analysis (SB Classification Enhanced)
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Files with conflicts:

  - build_nav/smcompress.sh [SBATA vs SBAIA]
      sandbox:   1.2M (1231230b) - 13 November 2025 14:23 [sandbox_extract.DUotiz]
      repo:      1.1M (1156890b) - 12 November 2025 18:45 [repo-001.main.000]
      → Classification suggests: Keep sandbox version (SBATA > SBAIA)
      → Note: Archive SBATA files before overwriting

  - scripts/sbmerge.sh [SBDTA vs SBATA]
      sandbox:   245K (251234b) - 13 November 2025 15:10 [sandbox_extract.DUotiz]
      repo:      243K (248901b) - 13 November 2025 12:00 [repo-001.main.000]
      → Classification suggests: Keep repo version (SBDTA > SBATA)
      → Note: Repo file is authoritative (SBDTA)

Proceed with merge? [y/N]

EXPECTED

echo ""
echo "════════════════════════════════════════════════════════════════"
echo "  FLAGS CHEAT SHEET"
echo "════════════════════════════════════════════════════════════════"
echo ""
echo "  --auto-base PATH      : Use auto mode with custom base path"
echo "  --skip-git-operations : Skip all git init/clone/commit steps"
echo "  --fast-merge          : Skip conflict review (auto-resolve)"
echo "  --auto-resolve        : Use SB classification for decisions"
echo "  --resume              : Continue existing session"
echo "  --repo-path PATH      : Specify existing repo location"
echo "  --sandbox-path PATH   : Specify extracted sandbox location"
echo "  --dry-run             : Show what would happen (no changes)"
echo ""
echo "════════════════════════════════════════════════════════════════"
