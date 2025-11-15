# Crownstrand Deduplication & Menu Systems Inventory
**Date**: 2025-11-09
**Purpose**: Comprehensive inventory for archive_dedup.sh Crownstrand integration
**Branch**: claude/crownstrand-archive-dedup-011CUvrEr11Wsv8p4BmGejxL

---

## 1. Deduplication Scripts Inventory

### 1.1 Archive Deduplication
| Script | Location | Purpose | Status |
|--------|----------|---------|--------|
| `archive_dedup.sh` | `/` (root) | **NEW** - Crownstrand-aware archive deduplication with interactive/batch modes | Active Development |
| `archive_dedup.sh` | `/scripts/` | Possible duplicate or older version | **TODO**: Verify relationship |

### 1.2 File Deduplication
| Script | Location | Purpose | Features |
|--------|----------|---------|----------|
| `deduplicate_encoding_aware.3src` | `/` (root) | Encoding-aware file deduplication | - Idempotent encoding normalization<br>- SHA256 hashing<br>- Python encoding fix integration |
| `verify_duplicates.sh` | `/` (root) | Safe verification before deletions | - Directory comparison (diff -rq)<br>- MD5 hash verification<br>- Report generation<br>- **NO DELETIONS** (analysis only) |

### 1.3 Related Scripts
| Script | Location | Purpose |
|--------|----------|---------|
| `modupgrade.3src` | `/3SRC/6SPIKES/12TETRAHEDRONS/` | Module upgrade (not dedup) |

---

## 2. Menu System Scripts Inventory

### 2.1 Core WM (Window Manager) Scripts - CORE/

**Category A: Core Functionality**
| Script | Purpose | Priority |
|--------|---------|----------|
| `wm.3src` | Main window manager entry point | ⭐⭐⭐⭐⭐ |
| `wmcore.3src` | Core WM functionality | ⭐⭐⭐⭐⭐ |
| `wminjection.3src` | **INJECTION MECHANISM** | ⭐⭐⭐⭐⭐ |
| `wmbuild.3src` | Menu building/generation | ⭐⭐⭐⭐⭐ |

**Category B: Matrix & Display**
| Script | Purpose |
|--------|---------|
| `wmatrix.3src` | Matrix display system |
| `wmatrix-refactionized.3src` | Refactored matrix |
| `wmatrix_diagnostic.3src` | Matrix diagnostics |
| `wmatrix_furrow.3src` | Matrix furrow pattern |
| `wmatrix_strand_wrapper.3src` | Strand wrapper for matrix |

**Category C: System Maintenance**
| Script | Purpose |
|--------|---------|
| `wmcheck.3src` | System checks |
| `wmclean.3src` | Cleanup operations |
| `wmcleanup.3src` | Extended cleanup |
| `wmcorrect.3src` | Correction mechanisms |
| `wmconfig.3src` | Configuration management |

**Category D: Enhanced Variants**
| Script | Purpose |
|--------|---------|
| `wmcore_auto_healing.3src` | Self-healing mechanisms |
| `wmcore_fixed.3src` | Fixed version |
| `wmcore_intelligent_bootstrap.3src` | Intelligent bootstrapping |
| `wmcore_minimal.3src` | Minimal core |
| `wmcore_signature_integrated.3src` | Signature integration |

**Category E: Interface & I/O**
| Script | Purpose |
|--------|---------|
| `wmconsole.3src` | Console interface |
| `wmprompt.3src` | Prompt system |
| `wmviewer.3src` | Viewing interface |
| `wmpipe.3src` | Pipe operations |

**Category F: Utilities**
| Script | Purpose |
|--------|---------|
| `wminit.3src` | Initialization |
| `wmqueue.3src` | Queue management |
| `wmqueue-demo.3src` | Queue demo |
| `wmrewrite.3src` | Rewrite engine |
| `wmsentry.3src` | Sentry/monitoring |
| `wmstrand.3src` | Strand operations |
| `wmsyntax.3src` | Syntax handling |
| `wmtest.3src` | Testing framework |
| `wmuser.3src` | User management |
| `wmlocale.3src` | Locale/i18n |

### 2.2 Menu Command Scripts
| Script | Location | Purpose |
|--------|----------|---------|
| `menus_command.3src` | `/CORE/` | Menu command system |
| `menus_command.3src` | `/5CRYPT/` | Encrypted menu commands |
| `kmenu.3src` | `/CORE/` | K-menu system |
| `kmenu_enhanced.3src` | `/CORE/` | Enhanced K-menu |

### 2.3 6SPIKES WM Scripts (Potentially Deprecated)
Located in `/3SRC/6SPIKES/`:
- `wmatrix.3src`
- `wmbuild.3src`
- `wmcheck.3src`
- `wmclean.3src`
- `wmcleanup.3src`
- `wmconsole.3src`
- `wmcorrect.3src`
- `wminit.3src`
- `wminjection.3src`
- `wmpipe.3src`
- `wmqueue.3src`
- `wmrewrite.3src`
- `wmsyntax.3src`
- `wmtest.3src`
- `wmuser.3src`

**Note**: These appear to be older versions or experimental variants. CORE/ versions are canonical.

### 2.4 Menu Vector Scripts
| Script | Location | Purpose |
|--------|----------|---------|
| `postvector.3src` | `/CORE/` | Post-vector processing |
| `postvector.3src` | `/3SRC/` | (duplicate/variant) |
| `postvector.3src` | `/5CRYPT/` | (encrypted variant) |
| `selection_menu.3src` | `/3SRC/6SPIKES/12TETRAHEDRONS/` | Selection menu system |

---

## 3. Crownstrand Archive Structure

### 3.1 Crownstrand Native Archives
**Detection Signature**: Presence of `build_nav/` directory

**build_nav/** structure (DOCS-centric):
```
build_nav/
├── SM_SM.tsv                    # Main manifest
├── SM_FULL_SM.tsv               # Full manifest
├── SM_SKELETON_SM.tsv           # Skeleton index
├── SM_SCOPE_CONFIG.human@machine # Scope configuration
├── identity_SM_state            # Identity state
├── refs/
│   └── origin.json              # Archive metadata
├── DOCS/
│   └── SM_ARCHIVING_METHODS.md  # Documentation
├── smextract.sh                 # Extraction script
├── smcompress.sh                # Compression script
└── README.md                    # Archive readme
```

### 3.2 Traditional Archives
**Detection Signature**: Presence of `CORE/smtree.3src` (integrity checking)

**Note**: `smtree.3src` does not currently exist but is mentioned as a potential CORE-centric integrity mechanism to contrast with build_nav's DOCS-centric approach.

### 3.3 build_nav vs smtree.3src Distinction

| Aspect | build_nav/ | CORE/smtree.3src |
|--------|-----------|------------------|
| **Focus** | DOCS-centric (documentation, navigation, metadata) | CORE-centric (code integrity, validation) |
| **Purpose** | Archive navigation and metadata | Integrity checking and validation |
| **Location** | Archive root level | CORE/ directory |
| **Status** | Implemented (smcompress.sh) | Conceptual (not yet implemented) |
| **Overlap** | **TODO**: Document overlap areas | **TODO**: Document overlap areas |

**Overlap Areas to Document**:
1. Both may contain file listings/manifests
2. Both involve checksums/hashes
3. Both track file states
4. Integration points?
5. Validation handoff?

---

## 4. Integration Points for archive_dedup.sh

### 4.1 Immediate Priorities

1. **Archive Nativity Detection**
   - Check for `build_nav/` → Crownstrand
   - Check for `CORE/smtree.3src` → Traditional (when implemented)
   - Fall back to heuristics

2. **Manifest Integration**
   - Parse `build_nav/SM_SM.tsv` and `SM_FULL_SM.tsv`
   - Use manifests to validate duplicates
   - Cross-reference with skeleton index

3. **wminjection.3src Integration**
   - Study injection mechanism
   - Identify injection points for archive_dedup
   - Plan integration protocol

### 4.2 Menu System Integration (Future)

**Orthogonality Analysis Required**:
- How do wminjection.3src, wmbuild.3src relate?
- What is the menu generation protocol?
- Can we mathematize the menu structure for dynamic generation?
- Where does archive_dedup fit in the menu hierarchy?

**TODO**: Read wminjection.3src and wmbuild.3src to understand patterns

---

## 5. Next Steps

### 5.1 Immediate (This Session)
- [ ] Read CORE/wminjection.3src
- [ ] Read CORE/wmbuild.3src
- [ ] Document wminjection mechanism
- [ ] Begin archive nativity detection implementation

### 5.2 Phase 1 Implementation
- [ ] Archive nativity detection
- [ ] Filesystem duplicate checking
- [ ] Auto-prompt filling with spinner

### 5.3 Phase 2 Implementation
- [ ] --split-duplicatas option
- [ ] Manifest integration
- [ ] Report generation

### 5.4 Phase 3 Integration
- [ ] wminjection integration
- [ ] Menu system integration
- [ ] Orthogonality mathematization

---

## 6. Open Questions

1. **scripts/archive_dedup.sh**: Is this a duplicate of root-level archive_dedup.sh? Need to compare.

2. **build_nav vs smtree.3src overlap**: What are the exact overlap areas? How should they interact?

3. **6SPIKES vs CORE wm scripts**: Are 6SPIKES versions deprecated? When to use which?

4. **postvector.3src**: Why three copies (CORE, 3SRC, 5CRYPT)? Different purposes?

5. **Dynamic menu generation**: What mathematical model for orthogonality? Graph theory? Category theory?

6. **find_missing_md.sh**: This script doesn't exist yet. Need to create it?

---

**End of Inventory**
