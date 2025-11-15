# Three-Way Merge Quick Start Guide
## 5-Minute Introduction to Geometric Merge Topology

**Version**: 1.0.0
**Last Updated**: 2025-11-10

---

## 🎯 What Is This?

Traditional Git merges are **2-dimensional**: `working_dir ↔ remote`

Our system adds a **3rd dimension**: `git ↔ sandbox ↔ RDPATH`

This creates a **geometric merge space** where conflicts are resolved using **Triangle Theory** and **centroid calculation**, finding the optimal transformation center automatically.

---

## 🚀 Basic Usage

### 1. First Time: Select Your Clone Path

When you run `sbmerge.sh`, you'll see:

```
╔════════════════════════════════════════════════════╗
║  Clone Path Selection                              ║
╚════════════════════════════════════════════════════╝

Choose clone path mode:
  1) auto   - Automatic path in RDPATH (recommended)
  2) custom - Specify custom base path
  3) tmp    - Traditional /tmp (legacy mode)

Your choice [1]:
```

**Recommendation**: Choose `1` (auto) unless you have specific requirements.

### 2. Path Structure

Your clone will be created in a structured format:

```
$RDPATH/sandbox/session-<name>/repo-<gen>.<branch>.<ver>/
```

**Example**:
```
/var/www/3src/src/vendor/4liod/sandbox/session-my-feature/repo-001.main.000/
```

**Explanation**:
- `session-my-feature`: Your session name
- `repo-001`: Generation counter (increments each clone)
- `main`: Git branch name
- `000`: Version counter (for snapshots)

### 3. Your First Three-Way Merge

```bash
# Clone repository with auto path selection
./sbmerge.sh https://github.com/user/repo.git main

# Make changes in the sandbox
cd /path/to/sandbox/session-XXX/repo-YYY.main.000/
# ... edit files ...

# The system will detect:
# - Git committed state (authoritative)
# - Your sandbox changes (experimental)
# - RDPATH mirror state (project-integrated)

# Geometric triangulation finds optimal merge base automatically
```

---

## 🔍 What Happens During Merge?

### Phase D (Disk): Collection
```
[Phase D] Collecting sources (2D disk projection)...
  ✓ Git: 342 files
  ✓ Sandbox: 345 files (+3 new)
  ✓ RDPATH: 343 files (+1 modified)
```

### Phase C (Cone): Rotation
```
[Phase C] Rotating to 3D cone space...
  ✓ Conflict detection: 3-way matrix analysis
  ✓ Pattern: 111 (all three sources differ)
  ✓ Conflicts found: 12 three-way, 5 two-way
```

### Phase P (Pliage): Folding
```
[Phase P] Folding geometry for optimal merge...
  ✓ Centroid calculated: X = 343.67 lines
  ✓ Optimal base: git (distance² = 2.78)
  ✓ Triangulation complete
```

### Phase R (Roulement): Rolling
```
[Phase R] Rolling to final convergence...
  ✓ Auto-resolved: 15/17 conflicts
  ✓ Manual required: 2 files
  ✓ PASS_LINEAR: 19 → 20
```

---

## 📊 Understanding Conflict Detection

The system uses **3-bit binary encoding** to classify conflicts:

| Pattern | Git | Sandbox | RDPATH | Conflict Type |
|---------|-----|---------|--------|---------------|
| `000`   | ❌  | ❌      | ❌     | Missing everywhere |
| `001`   | ❌  | ❌      | ✓      | RDPATH only |
| `010`   | ❌  | ✓       | ❌     | Sandbox only |
| `011`   | ❌  | ✓       | ✓      | 2-way (sandbox vs rdpath) |
| `100`   | ✓   | ❌      | ❌     | Git only |
| `101`   | ✓   | ❌      | ✓      | 2-way (git vs rdpath) |
| `110`   | ✓   | ✓       | ❌     | 2-way (git vs sandbox) |
| `111`   | ✓   | ✓       | ✓      | **3-way conflict** ⚠️ |

**Pattern 111 (three-way conflict)** requires geometric triangulation:

1. Calculate centroid: `X = (lines_git + lines_sandbox + lines_rdpath) / 3`
2. Compute distances: `distance² = (lines_source - X)²`
3. Select optimal base: `argmin(distance²)`
4. Use `diff3` with selected base

---

## 🔧 Advanced Features

### Repository Registry

All clones are tracked in `.sbmerge_registry/repos.registry`:

```bash
# List all tracked repositories
grep "^[^#]" .sbmerge_registry/repos.registry

# Format: repo_id|remote_url|clone_path|session|created|accessed
my-feature-001|https://github.com/user/repo.git|/path/to/clone|my-feature|2025-11-10T12:00:00|2025-11-10T14:30:00
```

### Transition Proofs

Every merge creates a **cryptographic proof** in `.proofs/`:

```bash
# List all proofs
ls -lh .proofs/

# Example: state_sandbox_19_to_20_20251110_143022.tar.gz
# Contains:
# - All changed files
# - Transition manifest (FROM_PASS, TO_PASS, checksums)
# - Statistics (conflict counts, resolution times)
```

**Verify a proof**:
```bash
# Extract and check manifest
tar -xzf .proofs/state_sandbox_19_to_20_*.tar.gz transition_manifest.txt
cat transition_manifest.txt
```

### Permutation Learning

The system learns optimal merge paths from history:

```bash
# View permutation statistics
cat .sbmerge_registry/permutations.db

# Format: session|merge_path|3way|2way|auto|manual|time|timestamp
# Example: my-feature|git→sandbox→rdpath|3|2|4|1|45.2|2025-11-10T14:30:00
```

**Scoring** (lower is better):
```
score = (3-way_conflicts × 10) + (2-way_conflicts × 5) + (time_seconds / 10)
```

After ~10 merges, the system recommends the best path automatically.

---

## 🎓 Geometric Concepts Explained

### Triangle Theory (C'GG'C)

Your three sources form a **quadrilateral** in merge space:

```
       C' (Git committed)
      /  \
     /    \
    /      \
   G ────── G' (Sandbox working, RDPATH candidate)
    \      /
     \    /
      \  /
       C (Base commit)
```

The **transformation center X** is calculated using the **X Caracterization formula**:

```
X = (G₂·C₁ - C₂·G₁) / [(C₁ - G₁) + (G₂ - C₂)]
```

In practice, we approximate X as the **centroid** (average of all three):

```
X = (lines_git + lines_sandbox + lines_rdpath) / 3
```

### DCPR Framework

**D**isk-**C**one-**P**liage-**R**oulement transformation cycle:

1. **D (Disk)**: Collect sources in 2D projection
2. **C (Cone)**: Rotate to 3D conflict space
3. **P (Pliage)**: Fold geometry for optimal base
4. **R (Roulement)**: Roll to final convergence

This maps to physics concepts:
- **Disk**: Horizontal plane (x,y)
- **Cone**: Add vertical axis (z)
- **Pliage**: Folding operation (topology)
- **Roulement**: Rolling motion (continuous transformation)

---

## 💡 Tips & Best Practices

### When to Use Three-Way Merge

✅ **Use when**:
- Working on experimental features in sandbox
- Need to sync with project-integrated RDPATH
- Multiple sources have diverged
- Want optimal conflict resolution automatically

❌ **Don't use when**:
- Simple two-way merge is sufficient
- Only one source has changed
- Not working within 3src ecosystem

### Path Selection Recommendations

- **auto**: Best for 3src developers (uses RDPATH)
- **custom**: For non-standard project layouts
- **tmp**: For quick experiments or legacy compatibility

### Session Naming

Choose descriptive session names:
```bash
# Good
session-user-auth-feature
session-database-migration
session-api-refactor

# Bad
session-test
session-tmp
session-1
```

Sessions persist across runs and help organize work.

---

## 🐛 Troubleshooting

### "RDPATH not detected"

**Cause**: Not in 3src environment or RDPATH not set

**Solution**:
```bash
# Check RDPATH
echo $RDPATH

# If empty, source environment
source ~/4liod/1R/activate_env.sh

# Or choose "custom" mode and specify path
```

### "Three-way conflicts require manual resolution"

**Cause**: Geometric triangulation couldn't auto-resolve

**Solution**:
1. Open the conflicted file
2. Look for `<<<<<<< ======= >>>>>>>` markers
3. Manually merge the three versions
4. Remove conflict markers
5. Continue merge

### "PASS increment failed"

**Cause**: owns.3src not found in expected locations

**Solution**:
```bash
# Locate owns.3src
find ~/4liod -name "owns.3src" -type f

# If found, update OWNS_SCRIPT_PATH in script
# If not found, this is a warning only (non-critical)
```

---

## 📚 Further Reading

- **Theory**: `THREE_WAY_MERGE_TOPOLOGY.md` (complete mathematical framework)
- **Design**: `SANDBOX_PATH_SELECTION_DESIGN.md` (architecture decisions)
- **Implementation**: `COMPLETE_IMPLEMENTATION_SUMMARY.md` (all 6 phases)
- **Readiness**: `PRODUCTION_READINESS_CHECKLIST.md` (deployment guide)

---

## 🎯 Quick Command Reference

```bash
# Start new session with auto path
./sbmerge.sh <repo_url> <branch>

# Resume existing session
./sbmerge.sh --resume <session_name>

# List all sessions
cat .sbmerge_registry/repos.registry | grep -v "^#"

# View permutation statistics
cat .sbmerge_registry/permutations.db | column -t -s'|'

# Verify transition proof
tar -tzf .proofs/state_*.tar.gz  # List contents
tar -xzf .proofs/state_*.tar.gz transition_manifest.txt  # Extract manifest

# Check current PASS value
grep "^PASS_LINEAR=" ~/4liod/CORE/owns.3src

# Syntax validation
bash -n sbmerge.sh
```

---

## 🌟 Key Takeaways

1. **Three sources**: Git, Sandbox, RDPATH form a geometric merge space
2. **Centroid calculation**: Finds optimal transformation center automatically
3. **DCPR phases**: Disk→Cone→Pliage→Roulement transformation cycle
4. **Cryptographic proofs**: Every transition is tamper-evident
5. **Learning system**: Permutation analysis improves over time
6. **owns.3src integration**: Evolutionary PASS tracking
7. **Backward compatible**: Legacy /tmp mode still works

---

**Welcome to geometric merge intelligence!** 🚀

For questions or issues, consult the full documentation or review session proofs in `.proofs/`.
