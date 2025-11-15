#!/usr/bin/env python3
# fix_encoding_simple.py - Simple UTF-8 encoding fixer
# Fixes mojibake (double-encoded UTF-8) in text files

import sys
import os
import shutil
from pathlib import Path
from datetime import datetime

# Common mojibake patterns and their fixes
REPLACEMENTS = {
    # French accents
    'Ã©': 'é',
    'Ã¨': 'è',
    'Ã ': 'à',
    'Ã§': 'ç',
    'Ã´': 'ô',
    'Ã®': 'î',
    'Ã»': 'û',
    'Ã«': 'ë',
    'Ã¯': 'ï',
    'Ãª': 'ê',
    'Ã¢': 'â',
    'Ã‰': 'É',
    'Ã€': 'À',
    'Ã‡': 'Ç',
    'Ã"': 'Ô',
    'Ãˆ': 'È',

    # Arrows and special characters
    'â†"': '↔',
    'â†'': '→',
    'â†\u0090': '→',

    # Emojis
    'ðŸ§¬': '🧬',
    'ðŸ"—': '🔗',

    # Checkmarks and symbols
    'âœ"': '✓',
    'âœ\u0093': '✓',

    # Quotes and dashes
    'â€™': ''',
    'â€œ': '"',
    'â€\u009d': '"',
    'â€"': '–',
    'â€\u0094': '—',
    'â€¦': '…',

    # Special symbols
    'â„¢': '™',
    'Â©': '©',
    'Â®': '®',
    'Â°': '°',
    'Â±': '±',
    'Âµ': 'µ',
    'Ã—': '×',
    'Ã·': '÷',

    # Mathematical symbols
    'â‰¤': '≤',
    'â‰¥': '≥',
    'â‰ ': '≠',
    'â‰ˆ': '≈',
    'âˆž': '∞',
    'âˆˆ': '∈',
    'âˆ€': '∀',
    'âˆƒ': '∃',
    'âˆ…': '∅',
    'âŠ‚': '⊂',
    'âŠ†': '⊆',
    'âˆª': '∪',
    'âˆ©': '∩',

    # Box drawing
    'â•"': '╔',
    'â•š': '╚',
    'â•—': '╗',
    'â•': '╝',
    'â•'': '║',
    'â•\u0090': '═',
    'â•£': '╣',
    'â• ': '╠',
    'â•¬': '╬',
    'â•¦': '╦',
    'â•©': '╩',

    # Additional common patterns
    'Å"': 'œ',
}

def fix_encoding(text):
    """Fix encoding issues in text"""
    for wrong, right in REPLACEMENTS.items():
        text = text.replace(wrong, right)
    return text

def process_file(filepath, backup_dir, dry_run=False):
    """Process a single file"""
    try:
        # Read file
        with open(filepath, 'r', encoding='utf-8', errors='replace') as f:
            content = f.read()

        # Check if fixes needed
        needs_fix = any(wrong in content for wrong in REPLACEMENTS.keys())

        if not needs_fix:
            return None  # No issues

        if dry_run:
            print(f"[DRY-RUN] Would fix: {filepath}")
            return filepath

        # Create backup
        if backup_dir:
            backup_path = backup_dir / filepath.relative_to(filepath.parents[len(filepath.parents)-1])
            backup_path.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(filepath, backup_path)

        # Fix content
        fixed_content = fix_encoding(content)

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
        print("Usage: fix_encoding_simple.py <directory> [--dry-run]")
        print("\nFixes UTF-8 mojibake in .3src, .4liod, .sh, .md files")
        sys.exit(0)

    root_dir = Path(sys.argv[1])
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
            if filepath.is_file():
                total += 1
                result = process_file(filepath, backup_dir, dry_run)
                if result:
                    fixed += 1

    print()
    print(f"[SUMMARY]")
    print(f"  Total files: {total}")
    print(f"  Files fixed: {fixed}")
    print(f"  Files skipped: {total - fixed}")

    if not dry_run and backup_dir:
        print(f"\n  Backup: {backup_dir}")

    print()

if __name__ == '__main__':
    main()
