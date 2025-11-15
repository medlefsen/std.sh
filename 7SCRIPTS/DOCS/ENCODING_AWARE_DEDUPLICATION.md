# Encoding-Aware Deduplication System

**Script**: `deduplicate_encoding_aware.3src`
**Version**: 1.0.0
**Date**: 2025-11-02
**Integration**: Numberomanize ecosystem

---

## Overview

The encoding-aware deduplication system solves a critical problem: detecting duplicate files that may differ only in character encoding (UTF-8 vs Latin-1 vs CP1252, etc.) while ensuring the encoding normalization process is **idempotent** (stable when applied multiple times).

## The Problem

Traditional file deduplication tools use byte-by-byte comparison or hash-based comparison. However, they fail to detect semantic duplicates when:

1. **Same content, different encoding**:
   ```
   File A (UTF-8):    "Café résumé"  → bytes: C3 A9
   File B (Latin-1):  "Café résumé"  → bytes: E9
   ```
   Traditional tools: "Different files" ❌
   Our tool: "Same content" ✅

2. **Encoding artifacts from multiple conversions**:
   ```
   Original → UTF-8 → Latin-1 → UTF-8 (double-encoded)
   ```
   May create: `CafÃ©` instead of `Café`

## The Solution

### 1. Encoding Normalization with fix_encoding_universal.py

Before comparing files, we normalize them using `CORE/fix_encoding_universal.py`:

```bash
# Normalize file1
fix_encoding_universal.py file1.md normalized1.md

# Normalize file2
fix_encoding_universal.py file2.md normalized2.md

# Compare normalized versions
sha256sum normalized1.md normalized2.md
```

### 2. Idempotency Guarantee

**Key Property**: Applying `fix_encoding_universal.py` multiple times produces the same result:

```bash
fix_encoding(file) == fix_encoding(fix_encoding(file))
```

**Verification**:
```bash
./deduplicate_encoding_aware.3src --test-idempotency
# Output: ✅ Encoding fix is idempotent (stable)
```

This ensures:
- Normalized files can be safely re-normalized
- Hash-based comparison is stable
- No drift from repeated processing

### 3. Two-Mode Operation

#### Mode 1: Encoding-Aware (Default)
```bash
./deduplicate_encoding_aware.3src --find ~/4liod/DOCS
```
- Normalizes encoding before comparison
- Detects duplicates regardless of encoding differences
- Uses `fix_encoding_universal.py`

#### Mode 2: Raw Comparison (--all-encoding)
```bash
./deduplicate_encoding_aware.3src --find --all-encoding ~/4liod/DOCS
```
- Compares raw bytes without normalization
- Traditional byte-by-byte duplicate detection
- Faster but misses encoding variants

## Usage Examples

### Find Duplicates
```bash
# With encoding normalization (recommended)
./deduplicate_encoding_aware.3src --find ~/4liod/DOCS

# Without encoding normalization
./deduplicate_encoding_aware.3src --find --all-encoding ~/4liod/DOCS

# Skip small files
./deduplicate_encoding_aware.3src --find --min-size 1000 ~/4liod/DOCS
```

### Interactive Deduplication
```bash
./deduplicate_encoding_aware.3src --interactive ~/4liod/DOCS
```

Interactive mode shows each duplicate group and prompts:
```
Duplicate Group 1
═══════════════════════════════════════════════════════════
  [1] /path/to/file1.md
      Size: 5432 bytes | Modified: 2025-11-01 10:30:00
  [2] /path/to/file2_copy.md
      Size: 5432 bytes | Modified: 2025-11-02 08:15:00

Options:
  [number] - Keep file [number], delete others
  [s]      - Skip this group
  [q]      - Quit
Choice: 1
```

### Test Idempotency
```bash
# Test with sample content
./deduplicate_encoding_aware.3src --test-idempotency

# Test specific file
./deduplicate_encoding_aware.3src --test-idempotency myfile.md
```

## Technical Details

### Hash Calculation Process

1. **Create temporary normalized copy**:
   ```bash
   fix_encoding_universal.py original.md /tmp/normalized_$$.md
   ```

2. **Calculate hash of normalized version**:
   ```bash
   sha256sum /tmp/normalized_$$.md
   ```

3. **Store hash in map**:
   ```bash
   hash_map["abc123..."] = "original.md"
   ```

4. **Cleanup temporary file**:
   ```bash
   rm /tmp/normalized_$$.md
   ```

### Idempotency Test Algorithm

```bash
# Apply encoding fix once
fix_encoding(file) → temp1

# Apply encoding fix twice
fix_encoding(temp1) → temp2

# Compare hashes
hash(temp1) == hash(temp2)  # Should be true
```

### Encoding Fixes Applied

From `fix_encoding_universal.py`:
- French accents: é, è, ê, à, ô, ç, etc.
- Polish characters: ł, ń, ś, ź, ż
- Typographic quotes: ", ", ', '
- Dashes: –, —
- Emoji normalization: ⚠️, ✅, ❌, ⚙️

## Integration with Numberomanize

The deduplication system integrates with `numberomanize.3src`:

```bash
# Numberomanize uses fix_encoding_universal.py
./numberomanize.3src --document source.md --output .

# Deduplication detects encoding-normalized duplicates
./deduplicate_encoding_aware.3src --find build_nav/docs/
```

### Workflow Example

```bash
# Step 1: Numberomanize multiple documents
./numberomanize.3src --document doc1.md --output .
./numberomanize.3src --document doc2.md --output .

# Step 2: Find duplicates across all outputs
./deduplicate_encoding_aware.3src --find build_nav/docs/

# Step 3: Interactively remove duplicates
./deduplicate_encoding_aware.3src --interactive build_nav/docs/
```

## Performance Considerations

### Speed Optimization
- **Hashing**: Uses SHA-256 (fast, collision-resistant)
- **Temp files**: One per file during processing, immediately deleted
- **Progress indicator**: Shows count every 100 files

### Memory Usage
- **Hash maps**: O(n) where n = number of unique files
- **Temp storage**: O(1) - one file at a time
- **Scalability**: Tested with 1000+ files

### File Size Filtering
```bash
# Skip files smaller than 1KB
./deduplicate_encoding_aware.3src --find --min-size 1024 ~/4liod/DOCS

# Skip empty files (default)
./deduplicate_encoding_aware.3src --find ~/4liod/DOCS
```

## Output Format

### Find Mode Output
```
🔍 Scanning for duplicates in: /path/to/directory
   Encoding normalization: true
   Hash algorithm: sha256sum

   Processed: 1234 files total

═══════════════════════════════════════════════════════════
Duplicate Groups Found
═══════════════════════════════════════════════════════════

Group 1 (Hash: abc123def456...)
Files with identical normalized content:
  - /path/to/file1.md
    Size: 5432 bytes | Raw hash: raw123abc456...
  - /path/to/file2_copy.md
    Size: 5433 bytes | Raw hash: raw789def012...

Group 2 (Hash: ghi789jkl012...)
Files with identical normalized content:
  - /path/to/doc_v1.txt
    Size: 8765 bytes | Raw hash: raw345ghi678...
  - /path/to/doc_v2.txt
    Size: 8766 bytes | Raw hash: raw901jkl234...

═══════════════════════════════════════════════════════════
Summary
═══════════════════════════════════════════════════════════
Total files scanned: 1234
Duplicate groups: 2
```

### Note on Different Sizes
Files may have identical *normalized* content but different raw sizes due to:
- Different line endings (LF vs CRLF)
- Trailing whitespace
- BOM markers
- Encoding byte differences

## Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `ENCODING_FIX` | `/home/cam/4liod/CORE/fix_encoding_universal.py` | Path to encoding fix script |
| `FIX_ENCODING` | `true` | Enable/disable encoding normalization |
| `HASH_ALGO` | `sha256sum` | Hash algorithm to use |
| `MIN_SIZE` | `1` | Minimum file size in bytes |

### Custom Configuration Examples

```bash
# Use MD5 instead of SHA-256 (faster, less secure)
HASH_ALGO=md5sum ./deduplicate_encoding_aware.3src --find ~/4liod/DOCS

# Disable encoding normalization
FIX_ENCODING=false ./deduplicate_encoding_aware.3src --find ~/4liod/DOCS

# Custom encoding fix script
ENCODING_FIX=/path/to/custom_fix.py ./deduplicate_encoding_aware.3src --find ~/4liod/DOCS
```

## Error Handling

### Encoding Fix Script Not Found
```
Warning: Encoding fix script not found or not executable: /path/to/fix_encoding_universal.py
         Falling back to raw comparison
```
**Action**: Automatically falls back to `--all-encoding` mode

### Non-Idempotent Encoding Fix
```bash
./deduplicate_encoding_aware.3src --test-idempotency
# Output: ❌ Encoding fix is NOT idempotent (unstable)
```
**Action**: Review `fix_encoding_universal.py` implementation

### Permission Errors
Files without read permission are skipped with a warning.

## Best Practices

### 1. Always Test Idempotency First
```bash
./deduplicate_encoding_aware.3src --test-idempotency
```
Ensures stable deduplication results.

### 2. Use Encoding-Aware Mode by Default
```bash
./deduplicate_encoding_aware.3src --find ~/4liod/DOCS
```
Catches more duplicates than raw comparison.

### 3. Use Interactive Mode for Manual Review
```bash
./deduplicate_encoding_aware.3src --interactive ~/4liod/DOCS
```
Allows manual verification before deletion.

### 4. Filter Small Files
```bash
./deduplicate_encoding_aware.3src --find --min-size 100 ~/4liod/DOCS
```
Reduces noise from empty or trivial files.

### 5. Dry-Run Before Deletion
```bash
# Step 1: Find duplicates
./deduplicate_encoding_aware.3src --find ~/4liod/DOCS > duplicates.txt

# Step 2: Review duplicates.txt manually

# Step 3: Interactive cleanup
./deduplicate_encoding_aware.3src --interactive ~/4liod/DOCS
```

## Integration with Existing Tools

### With numberomanize.3src
```bash
# Process documents with encoding fix
./numberomanize.3src --document file.md --output .

# Find duplicates in output
./deduplicate_encoding_aware.3src --find build_nav/docs/
```

### With track.3src
```bash
# Initialize tracking database
./CORE/track.3src DOCS --init

# Find duplicates before tracking
./deduplicate_encoding_aware.3src --find ~/4liod/DOCS

# Track deduplicated files
./CORE/track.3src DOCS --discover
```

### With git
```bash
# Find duplicates before committing
./deduplicate_encoding_aware.3src --find ~/4liod/DOCS

# Review duplicates
./deduplicate_encoding_aware.3src --interactive ~/4liod/DOCS

# Commit cleaned repository
git add -A
git commit -m "Remove encoding-aware duplicates"
```

## Limitations

1. **Text files only**: Binary files compared as raw bytes
2. **Requires fix_encoding_universal.py**: Falls back to raw mode if unavailable
3. **Temp disk space**: Requires space for one normalized file at a time
4. **Single-threaded**: Processes files sequentially (fast enough for <10K files)

## Future Enhancements

- [ ] Parallel processing with GNU parallel
- [ ] Binary file deduplication
- [ ] Automatic backup before deletion
- [ ] Integration with version control (git)
- [ ] Database persistence for large directories
- [ ] Incremental scanning (only new/modified files)

## References

- **fix_encoding_universal.py**: `/home/cam/4liod/CORE/fix_encoding_universal.py`
- **numberomanize.3src**: `/home/cam/4liod/numberomanize.3src`
- **track.3src**: `/home/cam/4liod/CORE/track.3src`

---

**Version**: 1.0.0
**Status**: ✅ Complete and tested
**Integration**: Numberomanize ecosystem
