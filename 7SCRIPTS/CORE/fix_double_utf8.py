#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
fix_double_utf8.py - Fix double UTF-8 encoding
Fixes files that were UTF-8 encoded twice
"""

import sys
import shutil
from pathlib import Path
from datetime import datetime

def fix_double_utf8(text):
    """
    Fix double UTF-8 encoding by:
    text (mojibake string) -> encode as latin-1 -> decode as UTF-8 (correct text)

    Example: "GÃ©" -> encode as latin-1 gives b'\\xc3\\xa9' -> decode as UTF-8 gives "é"

    Some characters can't be encoded as latin-1, so we fix what we can.
    """
    try:
        # Try the simple approach first
        fixed = text.encode('latin-1').decode('utf-8')
        return fixed
    except UnicodeEncodeError:
        # Some characters can't be encoded as latin-1
        # Fix character by character
        result = []
        i = 0
        while i < len(text):
            char = text[i]
            try:
                # Try to fix this character
                fixed_char = char.encode('latin-1').decode('utf-8')
                result.append(fixed_char)
            except (UnicodeEncodeError, UnicodeDecodeError):
                # Can't fix this character, keep original
                result.append(char)
            i += 1
        return ''.join(result)
    except UnicodeDecodeError:
        # If decoding fails, return original
        return text

def process_file(filepath, root_dir, backup_dir, dry_run=False):
    """Process a single file"""
    try:
        # Read as bytes first
        with open(filepath, 'rb') as f:
            raw_data = f.read()

        # Try to decode as UTF-8
        try:
            original_text = raw_data.decode('utf-8')
        except UnicodeDecodeError:
            # Not valid UTF-8, skip
            return None

        # Try to fix
        try:
            fixed_text = fix_double_utf8(original_text)
        except Exception:
            # Can't fix, skip
            return None

        # Check if anything changed
        if original_text == fixed_text:
            return None

        if dry_run:
            print(f"[DRY-RUN] Would fix: {filepath}")
            return filepath

        # Create backup
        if backup_dir:
            try:
                rel_path = filepath.relative_to(root_dir)
                backup_path = backup_dir / rel_path
                backup_path.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(filepath, backup_path)
            except ValueError:
                pass

        # Write fixed content
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(fixed_text)

        print(f"[FIXED] {filepath}")
        return filepath

    except Exception as e:
        print(f"[ERROR] {filepath}: {e}", file=sys.stderr)
        return None

def main():
    if len(sys.argv) < 2 or '--help' in sys.argv:
        print("Usage: fix_double_utf8.py <directory> [--dry-run]")
        print("\nFixes double UTF-8 encoding in text files")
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

    # File patterns
    patterns = ['*.3src', '*.4liod', '*.sh', '*.md', '*.txt', '*.inc', '*.conf']

    total = 0
    fixed = 0

    for pattern in patterns:
        for filepath in root_dir.rglob(pattern):
            if filepath.is_file() and not filepath.name.startswith('.'):
                # Skip backup directories
                if '.encoding_backups_' in str(filepath):
                    continue

                total += 1
                result = process_file(filepath, root_dir, backup_dir, dry_run)
                if result:
                    fixed += 1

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
