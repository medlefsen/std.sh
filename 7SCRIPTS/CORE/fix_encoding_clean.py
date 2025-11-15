#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
fix_encoding_clean.py - Simple UTF-8 mojibake fixer
Fixes double-encoded UTF-8 characters in text files
"""

import sys
import os
import shutil
from pathlib import Path
from datetime import datetime

def fix_encoding(text):
    """Fix encoding issues by re-encoding latin1 as utf-8"""
    try:
        # Try to encode as latin-1 then decode as utf-8
        # This fixes the most common mojibake pattern
        fixed = text.encode('latin-1').decode('utf-8')
        return fixed
    except (UnicodeEncodeError, UnicodeDecodeError):
        # If that doesn't work, return original
        return text

def process_file(filepath, root_dir, backup_dir, dry_run=False):
    """Process a single file"""
    try:
        # Read file
        with open(filepath, 'r', encoding='utf-8', errors='replace') as f:
            content = f.read()

        # Try to fix
        fixed_content = fix_encoding(content)

        # Check if anything changed
        if content == fixed_content:
            return None  # No changes needed

        if dry_run:
            print(f"[DRY-RUN] Would fix: {filepath}")
            return filepath

        # Create backup (preserve directory structure relative to root_dir)
        if backup_dir:
            try:
                rel_path = filepath.relative_to(root_dir)
                backup_path = backup_dir / rel_path
                backup_path.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(filepath, backup_path)
            except ValueError:
                # If filepath not relative to root_dir, skip backup
                pass

        # Write back
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(fixed_content)

        print(f"[FIXED] {filepath}")
        return filepath

    except Exception as e:
        print(f"[ERROR] {filepath}: {e}", file=sys.stderr)
        return None

def main():
    if len(sys.argv) < 2 or '--help' in sys.argv:
        print("Usage: fix_encoding_clean.py <directory> [--dry-run]")
        print("\nFixes UTF-8 mojibake in .3src, .4liod, .sh, .md files")
        sys.exit(0)

    root_dir = Path(sys.argv[1]).resolve()
    dry_run = '--dry-run' in sys.argv

    # Create backup directory
    backup_dir = None
    if not dry_run:
        backup_dir = root_dir / f".encoding_backups_{datetime.now().strftime('%Y%m%d_%H%M%S')}"
        backup_dir.mkdir(parents=True, exist_ok=True)
        print(f"[INFO] Backup directory: {backup_dir}")

    print(f"[INFO] Processing: {root_dir}")
    print(f"[INFO] Dry run: {dry_run}")
    print()

    # File patterns to process
    patterns = ['*.3src', '*.4liod', '*.sh', '*.md', '*.txt', '*.inc', '*.conf']

    total = 0
    fixed = 0

    for pattern in patterns:
        for filepath in root_dir.rglob(pattern):
            # Skip backup directories and hidden files
            if filepath.is_file() and not filepath.name.startswith('.'):
                # Skip if file is in a backup directory
                if '.encoding_backups_' in str(filepath):
                    continue

                total += 1
                result = process_file(filepath, root_dir, backup_dir, dry_run)
                if result:
                    fixed += 1

                # Progress indicator
                if total % 50 == 0:
                    print(f"[PROGRESS] Processed: {total} files...")

    print()
    print(f"[SUMMARY]")
    print(f"  Total files: {total}")
    print(f"  Files fixed: {fixed}")
    print(f"  Files skipped: {total - fixed}")

    if not dry_run and backup_dir:
        print(f"  Backup: {backup_dir}")

    print()

if __name__ == '__main__':
    main()
