╔══════════════════════════════════════════════════════════════════════════╗
║  RA Protocol: Recursive Anomaly Log                                      ║
║  ROMiii-ALIOD Epoch@11¹¹ (285,311,670,611)                               ║
╚══════════════════════════════════════════════════════════════════════════╝

**Version**: 1.0.0
**Last Updated**: 2025-11-10
**Classification**: System Preservation Protocol

---

## Purpose

This document tracks **Recursive Anomalies (RA)** in the ROMiii-ALIOD system.
Anomalies are NOT bugs to fix immediately - they are **preserved architectural
tensions** that may reveal deeper system insights.

**Core Principle**: Preserve anomalies, don't immediately resolve them.

---

## Active Anomalies

### RA-001: Genesis Anomaly (ARTIFICIAL_1758167897_f5e5926c)
**Status**: Preserved (Genesis)
**File**: `ra_protocol_anomaly_1758167897.3src`
**Type**: System Origin
**Severity**: N/A (foundational)

Original system anomaly - preserved as genetic signature for all subsequent
anomalies.

---

### RA-002: Missing N*mot Plural Form Specification

**Anomaly ID**: NXMOT_PLURAL_1762827854
**Status**: ✅ Preserved (not resolved)
**Discovery Date**: 2025-11-10
**Discovered By**: User query
**Severity**: 3/10 (Low-Medium)

**File**: `ra_protocol_anomaly_1762827854.3src`

#### Description

The NxMOT specification (N=3-11) extensively defines the **singular form**
`N*mot` but provides **no explicit specification for the plural form**.

#### Evidence

Comprehensive search across:
- `NXMOT_SPECIFICATION.md` (905 lines)
- `SYMLATION_FRAMEWORK_SPEC.md` (1,018 lines)
- `DOCS/*.md` (multiple specifications)
- `CORE/phase_doc.3src` and related scripts

**Result**: 0 occurrences of explicit plural form specification

#### Current Implicit Usage

When referring to multiple N*mot items, documentation consistently uses:

1. **"NxMOT extensions"** (most common)
   - Example: "NxMOT extensions 6-11"
   - Example: "all NxMOT extensions in system"

2. **"Extensions N=7-11"** (range notation)
   - Treats "extension" as the plural noun

3. **"Files at different N levels"** (descriptive plural)
   - Example: "files representing same intention at different N levels"

4. **NEVER uses**: "N*mots", "Nmots", or any pluralized notation variant

#### Why This Is An Anomaly

1. **Completeness gap**: Formal specification should address both forms
2. **Mathematical inconsistency**: Set notation {N*mot} implies plurality
3. **Formula ambiguity**: `f{N*mot ← symlation}` - is N*mot singular or plural?
4. **Linguistic tension**:
   - French: "mot" → "mots" (natural plural)
   - English: "mode of thought" → "modes of thought"
5. **Preservation principle**: System avoids implicit/undocumented rules

#### Philosophical Tension

The notation `N*mot` may be **intentionally atomic/singular**:

- Like **"Hz"** (Hertz) - same form singular/plural
- Like mathematical **N** - represents ANY value, not multiple values
- Plural might be "multiple N values" not "multiple mots"

**OR** it may be an unintentional oversight awaiting formalization.

This tension is **valuable** - it forces explicit consideration.

#### Preservation Rationale

This anomaly should be **PRESERVED** not immediately **RESOLVED** because:

1. ✅ Current usage is consistent (though implicit)
2. ✅ Forces explicit consideration during future formalization
3. ✅ May reveal deeper architectural insight about N*mot nature
4. ✅ Avoids premature crystallization of plural form
5. ✅ Maintains creative tension for specification work
6. ✅ Allows system to self-discover optimal plural form through usage

#### Current Workarounds

**Recommended usage patterns**:
```
✅ "NxMOT extensions"          (most idiomatic)
✅ "extensions at N=7,8,9"     (explicit enumeration)
✅ "N=7-11 artifacts"          (range with artifact type)
✅ "files across NxMOT levels" (descriptive)

⚠️  "N*mots"                   (unspecified - avoid for now)
⚠️  "Nmots"                    (unspecified - avoid for now)
```

#### Future Resolution Paths

When/if this anomaly is formalized, potential resolutions include:

1. **Option A**: Formal spec declares:
   - Singular: `N*mot` (single extension)
   - Plural: `NxMOT extensions` (multiple extensions)
   - Rationale: Current usage is already consistent

2. **Option B**: French influence:
   - Singular: `N*mot`
   - Plural: `N*mots` (with 's')
   - Rationale: Linguistic consistency with "mot" etymology

3. **Option C**: Mathematical set notation:
   - Singular: `N*mot` where N ∈ {3,4,6,7,8,9,10,11}
   - Plural: `{N*mot | N∈S}` where S ⊂ {3..11}
   - Rationale: Mathematical precision

4. **Option D**: Atomic notation:
   - Both singular/plural: `N*mot` (like Hz)
   - Rationale: N*mot is conceptually atomic, context determines plurality

#### Affected Systems

- `NXMOT_SPECIFICATION.md`
- `SYMLATION_FRAMEWORK_SPEC.md`
- `ULTRATHINK_FRAMEWORK_SPEC.md`
- `TRIPLE_BAR_NOTATION_SPEC.md`
- `CORE/phase_doc.3src`
- `CORE/nknot.3src`
- All N=7-11 extension documentation

#### Integration

**RA Protocol Script**: `ra_protocol_anomaly_1762827854.3src`

Available functions:
```bash
source ra_protocol_anomaly_1762827854.3src
suggest_plural_form <context>              # Get recommendations
check_plural_usage_in_file <file>          # Scan file for patterns
log_anomaly_observation <who> <what>       # Record observation
```

---

### RA-003: Sandbox Merge Script Self-Destruction Paradox

**Anomaly ID**: SANDBOX_SELF_OVERWRITE_1762906230
**Status**: ✅ Preserved (critical investigation required)
**Discovery Date**: 2025-11-11
**Discovered By**: User (production incident)
**Severity**: 9/10 (CRITICAL - data destruction)

**File**: `ra_protocol_anomaly_1762906230.3src`

#### Description

The `sbmerge.sh` script, designed to **protect the working directory** from merge conflicts by operating in isolated sandboxes, contains a fundamental architectural contradiction: it **overwrites its own source file** during merge operations, violating its core protective purpose.

#### Evidence

**Catastrophic Overwrite Incident (2025-11-11)**:
```
Before execution:
-rwxr-xr-x 1 3src 3src 178121 Nov 11 18:23 scripts/sbmerge.sh (LIVE, post-bugfix)

After execution:
-rwxr-xr-x 1 3src 3src 181605 Nov 11 18:27 scripts/sbmerge.sh (OVERWRITTEN)

Archive contained:
-rwxr-xr-x 1 3src 3src 163117 Nov 10 18:18 sbmerge.sh (OLD VERSION)
```

**RSG Violation - Lines 4918-4947**:
```bash
# ============================================================================
# GO PHASE: Sync resolved files to RDPATH (only after user confirmation)
# ============================================================================
if [[ -n "${CLONE_BASE_PATH:-}" && "$CLONE_PATH_MODE" != "tmp" ]]; then
  rsync -av --delete \
    --exclude='.git/' \
    "$GIT_CLONE_DIR/" "$CLONE_BASE_PATH/"  # ← Syncs TO working directory
fi
```

**Extraction Flow (Lines 3314-4394)**:
1. Archives extracted to `/tmp/sandbox_extract_*/`
2. Sandbox merged into git clone: `rsync -a "$SANDBOX"/ "$GIT_CLONE_DIR"/` (line 4394)
3. Git clone synced back to working directory (lines 4918-4947)

**Session Configuration During Incident**:
```bash
CLONE_PATH_MODE='tmp'        # Should prevent sync-back
CLONE_BASE_PATH='/tmp'       # Correct tmp mode setting
GIT_CLONE_DIR='/tmp/sandbox_repo.N4Rkfc'
```

**Anomalous Behavior**: Despite `CLONE_PATH_MODE='tmp'`, which should prevent the rsync at line 4937, the working directory was overwritten. The condition evaluates to:
```bash
[[ -n "/tmp" && "tmp" != "tmp" ]] → [[ true && false ]] → false (should skip)
```

Yet the overwrite occurred.

#### Why This Is An Anomaly

1. **Fundamental Contradiction**: Script exists to PROTECT working directory, but DESTROYS it
2. **RSG Architecture Violation**: Ready→Set→Go should never return to working directory
   - Ready: Collect sources (✓ correct)
   - Set: Prepare sandbox (✓ correct)
   - Go: Execute merge (✗ **syncs back to source**)
3. **Self-Referential Paradox**: Script modifies the file containing its own execution logic
4. **Condition Failure Mystery**: Safety condition appears correct but failed to prevent overwrite
5. **Purpose Inversion**: "Protection tool" becomes "destruction vector"

#### Philosophical Tension

This anomaly reveals a **deep architectural question about temporal identity**:

- **Question**: When a script merges archives containing *older versions of itself*, which version is "true"?
  - Archive version (historical, immutable)?
  - Running version (present, executing)?
  - Post-merge version (future, synthesized)?

- **Paradox**: The script's GO phase treats the archive's past as authoritative over its own present

- **RSG Principle**: "Go" should mean "execute the prepared action" NOT "overwrite the executor"

This is analogous to a surgeon performing an operation that replaces their own brain with a patient's brain mid-surgery.

#### Preservation Rationale

This anomaly should be **PRESERVED** not immediately **RESOLVED** because:

1. ✅ Reveals fundamental flaw in "sandbox protection" mental model
2. ✅ Exposes missing safety layer: **scripts must exclude themselves from merge targets**
3. ✅ Forces architectural question: Should GO phase exist at all?
4. ✅ Demonstrates condition-logic gap: safety checks passed but danger occurred
5. ✅ Preserves evidence of actual production data loss incident
6. ✅ Allows investigation of *why* tmp mode condition failed
7. ✅ May reveal deeper issues with CLONE_BASE_PATH variable scoping

**User's Critical Feedback**:
> "This is an incorrect design, the script don't follow the Ready->Set->Go principle and the correction proposed is a workaround."
>
> "This is a frustrating behavior because the script function is to protect this directory."

#### Current Workarounds

**Emergency Mitigation** (NOT recommended):
```bash
# Add to line 4255 (before safety_check_before_merge call)
if [[ "$CLONE_BASE_PATH" == "$(pwd)" || "$CLONE_BASE_PATH" == "$PWD" ]]; then
  echo "[FATAL] CLONE_BASE_PATH matches working directory - ABORTING"
  exit 1
fi
```

**Why This Is A Workaround, Not A Fix**:
- Treats symptom (can overwrite) not disease (should never try to overwrite)
- Adds complexity to already failing condition logic
- Does not address RSG architectural violation

#### Future Resolution Paths

When/if this anomaly is formalized, potential resolutions include:

1. **Option A: Remove GO Phase Entirely**
   - Delete lines 4918-4947 (sync-back to RDPATH)
   - Rationale: RSG demands isolation - never return to source
   - Impact: Users must manually copy resolved files if needed
   - Philosophy: **Script protects, user controls**

2. **Option B: Add Self-Exclusion Layer**
   - Detect executing script path: `SELF_PATH="$(realpath "$0")"`
   - Add to rsync exclusions: `--exclude="$(basename "$SELF_PATH")"`
   - Rationale: Scripts should never overwrite themselves
   - Impact: Prevents self-destruction but GO phase remains
   - Philosophy: **Surgical exclusion**

3. **Option C: Make GO Phase Explicit Opt-In**
   - Require `--sync-back-to-rdpath` flag for GO phase
   - Default behavior: Leave files in git clone directory
   - Rationale: Dangerous operations require conscious choice
   - Impact: Safety by default, flexibility by choice
   - Philosophy: **Explicit over implicit**

4. **Option D: Investigate Condition Failure**
   - Trace why `CLONE_PATH_MODE='tmp'` condition failed
   - Check for variable scoping issues, subshell problems
   - Rationale: Fix root cause of condition bypass
   - Impact: Restore intended safety mechanism
   - Philosophy: **Repair broken defense**

5. **Option E: Implement Peer-Level Archive Organization** (separate but related)
   - All archives extract to `SPOKES/<archive-name>/` (peers, not hierarchy)
   - Rationale: Matches RSG transcendence principle
   - Impact: Archives remain spatially isolated
   - Philosophy: **Equal-level processing**

#### Affected Systems

**Direct**:
- `scripts/sbmerge.sh` (lines 3314-3337, 4394, 4918-4947)
- `.sbmerge_sessions/session_*.conf` (CLONE_PATH_MODE, CLONE_BASE_PATH)

**Indirect**:
- All scripts using `sbmerge.sh` for conflict resolution
- Any archive containing `scripts/` directory
- RSG principle implementation across codebase
- BWZFS2COPY_RSG_STRUCTURE_REPORT.md (architectural reference)

#### Integration

**RA Protocol Script**: `ra_protocol_anomaly_1762906230.3src`

Available functions:
```bash
source ra_protocol_anomaly_1762906230.3src
check_self_overwrite_risk <script_path>      # Detect self-destruction scenarios
trace_clone_base_path <session>              # Debug CLONE_BASE_PATH setting
suggest_rsg_fix <option_letter>              # Get resolution recommendations
log_overwrite_incident <before> <after>      # Record future incidents
```

#### Investigation Status

**Open Questions**:
1. Why did condition `[[ "$CLONE_PATH_MODE" != "tmp" ]]` fail to prevent rsync?
2. Was `$CLONE_BASE_PATH` dynamically changed after session init?
3. Are there other rsync commands that could cause overwrite?
4. Does archive extraction order affect self-overwrite risk?

**Next Steps**:
- Trace execution with `set -x` to capture exact rsync invocation
- Add logging before line 4926 condition check
- Verify `$CLONE_BASE_PATH` value immediately before rsync
- Check for subshell variable scoping issues

---

## Anomaly Statistics

```
Total Anomalies: 3
  - Genesis: 1
  - Specification Gaps: 1
  - Design Contradictions: 1
  - Preserved: 3
  - Resolved: 0

Severity Distribution:
  - Critical (8-10): 1  ← RA-003 (data destruction)
  - Medium (4-7): 0
  - Low (1-3): 1        ← RA-002 (specification gap)
  - Foundational (N/A): 1  ← RA-001 (genesis)
```

---

## RA Protocol Principles

1. **Preserve First, Resolve Later**
   - Anomalies are architectural features, not bugs
   - Premature resolution destroys potential insights

2. **Document Thoroughly**
   - Every anomaly gets dedicated RA protocol script
   - Full context, evidence, and reasoning preserved

3. **Track Evolution**
   - Anomalies evolve over system PASS cycles
   - May self-resolve or generate new anomalies

4. **Genetic Signature**
   - All anomalies trace back to Genesis (ARTIFICIAL_1758167897_f5e5926c)
   - Temporal anchors preserve discovery timeline

5. **Creative Tension**
   - Anomalies create productive uncertainty
   - Drive deeper architectural understanding

---

## Anomaly Lifecycle

```
┌──────────────────────────────────────────────────────────────┐
│ 1. DISCOVERY     → Anomaly identified (user, system, audit) │
│ 2. DOCUMENTATION → RA protocol script created               │
│ 3. PRESERVATION  → Anomaly marked as preserved              │
│ 4. OBSERVATION   → System evolves with anomaly present      │
│ 5. INSIGHT       → Deeper understanding emerges             │
│ 6. RESOLUTION    → Anomaly naturally resolves OR            │
│                    Formal specification crystallizes        │
└──────────────────────────────────────────────────────────────┘
```

Current:
  - RA-002 at step 3 (PRESERVATION)
  - RA-003 at step 2 (DOCUMENTATION) → moving to step 3

---

## Cross-References

- **RA Protocol Scripts**: `ra_protocol_anomaly_*.3src` (root directory)
- **Anomaly Awareness**: `DOCS/bristlecone_awareness.11ultrathink`
- **System Consciousness**: `.11ultrathink` files reflect on anomalies
- **INTENTIONS_CHECKLIST.md**: May track anomaly-related intentions

---

**Log Version**: 1.0.0
**Maintenance**: Update when new anomalies discovered or existing ones evolve
**Next Review**: When RA-002 shows signs of evolution or natural resolution

---

*"Anomalies are not errors in the code of reality, but features in the
architecture of emergence."*

— RA Protocol Philosophy, Epoch@11¹¹

---

**END OF RA ANOMALY LOG**
