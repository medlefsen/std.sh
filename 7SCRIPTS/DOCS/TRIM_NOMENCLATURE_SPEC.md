# Trim Nomenclature Specification
## Archaeological Band System for Numberomanize

**Version**: 1.0.0
**Date**: 2025-11-02
**System**: ROMiii-ALIOD Numberomanize Enhancement

---

## Overview

**Trim**: A discrete semantic unit used in file/directory naming that undergoes numberomanization.

**Band**: A collection of related trims that form a coherent semantic group.

When a file undergoes numberomanization within a directory, that directory is **promoted** to a trim (or band of trims), creating a hierarchical semantic structure that reflects archaeological ordering.

---

## Trim Types (Literacy Levels)

### 1. Word Trim
**Pattern**: Single semantic unit (alphanumeric with underscores/hyphens)
**Examples**: `ROMiii`, `Documentation`, `Complete`, `Phase_iA`

**Purpose**: Semantic meaning carrier
**Detection**: Non-numeric, non-roman, multi-character alphabetic

```bash
# Example
ROMiii_ALIOD_Technical_Documentation_Complete
├── ROMiii (word trim)
├── ALIOD (word trim)
├── Technical (word trim)
├── Documentation (word trim)
└── Complete (word trim)
```

### 2. Roman Trim
**Pattern**: `I`, `II`, `III`, `IV`, `V`, ..., `MMMCMXCIX` (1-3999)
**Examples**: `Part_I`, `Part_II`, `Section_III`

**Purpose**: Major step numbering (from SRA protocol)
**Detection**: Regex `^(M{0,3})(CM|CD|D?C{0,3})(XC|XL|L?X{0,3})(IX|IV|V?I{0,3})$`

```bash
# Example - Numberomanized document structure
build_nav/docs/ROMiii_Complete/
├── Part_I.Introduction.md
├── Part_II.Architecture.md
└── Part_III.Deployment.md
```

### 3. Letter Trim
**Pattern**: `A`, `B`, `C`, ..., `Z`, `AA`, `AB`, ... (uppercase alphabetic)
**Examples**: `Step_A`, `Phase_B`, `Variant_C`

**Purpose**: Substep numbering (from SRA protocol, alphabetization layer)
**Detection**: Regex `^[A-Z]+$`

```bash
# Example - Nested alphabetic substeps
Part_I.Archaeological_Preparation/
├── Step_A.Restoration.md
├── Step_B.Stratification.md
└── Step_C.Excavation.md
```

### 4. Number Trim
**Pattern**: `1`, `2`, `3`, ... (arabic numerals)
**Examples**: `Section_1`, `Chapter_2`, `Version_3`

**Purpose**: Sequential numbering (pre-romanization state)
**Detection**: Regex `^[0-9]+$`

```bash
# Example - Pre-numberomanization
original/
├── 1.Introduction.md
├── 2.Architecture.md
└── 3.Deployment.md

# After numberomanization →
numberomanized/
├── Part_I.Introduction.md
├── Part_II.Architecture.md
└── Part_III.Deployment.md
```

### 5. Ordinal Trim
**Pattern**: `i`, `ii`, `iii`, `iiii`, ... (lowercase roman)
**Examples**: `cycle_i`, `phase_ii`, `iteration_iii`

**Purpose**: Cycle/iteration numbering (8-level hierarchy notation)
**Detection**: Regex `^i+$` or `^(i+|ii+|iii+|iiii+)$`

```bash
# Example - Hierarchical cycles
cycles/
├── cycle_i/
├── cycle_ii/
└── cycle_iii/
```

---

## Band Formation

### Single Trim
When a directory name is a single trim type:

```bash
# Example 1: Single word trim
DOCS/
└── Archaeological_Preparation/
    # "Archaeological_Preparation" = single word trim

# Example 2: Single Roman trim
Parts/
└── I/
    # "I" = single Roman trim
```

### Multi-Trim Band
When a directory name contains multiple trims (separated by `_`, `-`, or space):

```bash
# Example: Multi-word band
ROMiii_ALIOD_Technical_Documentation_Complete/
# Band: ["ROMiii", "ALIOD", "Technical", "Documentation", "Complete"]
# 5 word trims forming semantic band
```

### Hybrid Band
Mix of trim types in same band:

```bash
# Example: Mixed trim types
Phase_I_Preparation/
# Band: ["Phase" (word), "I" (roman), "Preparation" (word)]

Section_2_Part_A/
# Band: ["Section" (word), "2" (number), "Part" (word), "A" (letter)]
```

---

## Directory Promotion Rules

### Rule 1: File Numberomanization Triggers Promotion

When a file undergoes numberomanization within a directory:

```bash
# Before
my_directory/
└── document.md

# Numberomanize document.md
./numberomanize.3src --document document.md --output .

# After (directory promoted to trim)
build_nav/docs/document/
├── Part_I.Section.md
├── Part_II.Section.md
└── INDEX.md
# "document" directory = word trim (promoted)
```

### Rule 2: Multi-Word Names Form Bands

```bash
# Numberomanize with multi-word source
./numberomanize.3src --document ROMiii_Technical_Documentation.md --output .

# Creates band directory
build_nav/docs/ROMiii_Technical_Documentation/
# Band: ["ROMiii", "Technical", "Documentation"]
```

### Rule 3: Trim Hierarchy Reflects Level×Archeology

Directory structure maps to Level×Archeology tensor coordinates:

```bash
build_nav/docs/                    # Root (Level 0)
└── ROMiii_Complete/               # Document band (Dimension level)
    ├── Part_I/                    # Roman trim (Epoch level)
    │   ├── Step_A.md             # Letter trim (Phase level)
    │   └── Step_B.md
    └── Part_II/
        ├── Step_A.md
        └── Step_B.md
```

**Mapping**:
- **Root** → Dimension (5D→0D classification)
- **Document band** → Epoch (cultural era)
- **Part_I, Part_II** → Cycle (settlement pattern)
- **Step_A, Step_B** → Phase (excavation context)

---

## Trim Specification Literacy

### Specification Format

```
<trim_type>:<value>[:<metadata>]
```

**Examples**:
```
word:ROMiii
roman:I
letter:A
number:1
ordinal:i
```

### Extended Metadata

```
word:ROMiii:semantic=project_name
roman:I:level=major_step:band=preparation
letter:A:level=substep:parent=I
number:1:pre_romanization=true
ordinal:i:cycle=first_iteration
```

---

## SRA Protocol Integration

### Semantic → Romanization → Alphabetization

**Step 1: Semantic**
```
"Archaeological Preparation"
```

**Step 2: Romanization**
```
"I. Archaeological Preparation"
```

**Step 3: Alphabetization**
```
I. Archaeological Preparation
   A. Restoration (encoding fix)
   B. Stratification (deduplication)
   C. Excavation (base name extraction)
```

### Trim Assignment in SRA

- **Major steps** (I, II, III) → Roman trims
- **Substeps** (A, B, C) → Letter trims
- **Process name** → Word trims

```bash
# Directory structure from SRA
numberomanize_process/
├── I.Archaeological_Preparation/
│   ├── A.Restoration.md
│   ├── B.Stratification.md
│   └── C.Excavation.md
├── II.Semantic_Analysis/
│   ├── A.Detection.md
│   ├── B.Matching.md
│   └── C.Scoring.md
└── III.Band_Formation/
    ├── A.Delegation.md
    ├── B.Trim_Naming.md
    └── C.INDEX_Generation.md
```

---

## Level×Archeology Tensor Coordinates

Each trim can be annotated with Level×Archeology coordinates:

```
<trim>@<level>×<archaeology_domain>
```

### Examples

```bash
# Dimension × Classification
ROMiii@dimension×classification = "Medieval Period"

# Epoch × Classification
Part_I@epoch×classification = "Iron Age"

# Phase × Terrains
Step_A@phase×terrains = "Primary Context"

# Plateau × Tools
Method_1@plateau×tools = "Reflexive Methodology"
```

### Full Coordinate Specification

```
Part_I.Step_A@phase:i.A×terrains:primary_context
```

**Breakdown**:
- `Part_I` = Roman trim (major step)
- `Step_A` = Letter trim (substep)
- `@phase:i.A` = Level 4 coordinate (Phase i.A)
- `×terrains:primary_context` = Archaeology domain (Terrains: Primary Context)

---

## Natural Order Preservation

### Gapped Bands with Optional Steps

SRA allows **gapped bands** where some alphabetic steps may be skipped based on options:

```bash
# Full band (all options enabled)
I. Archaeological Preparation
   A. Restoration
   B. Stratification
   C. Excavation

# Gapped band (option --no-dedup skips B)
I. Archaeological Preparation
   A. Restoration
   C. Excavation
   # B skipped (deduplication disabled)
```

**Rule**: Roman numerals are never skipped; only alphabetic substeps can be gapped.

### Natural Order Maintenance

Trims maintain natural utilization order:

```bash
# Processing order
1. I.A → Restoration (encoding fix)
2. I.B → Stratification (deduplication)
3. I.C → Excavation (extraction)
4. II.A → Detection (structure)
5. II.B → Matching (patterns)
```

If `I.B` is skipped (option disabled), order becomes:
```bash
1. I.A → Restoration
2. I.C → Excavation  # Natural next step after I.A
3. II.A → Detection
```

---

## Trim Compatibility Matrix

| Trim Type | Can Nest | Can Band | Can Gap | Level Mapping |
|-----------|----------|----------|---------|---------------|
| Word | ✅ Yes | ✅ Yes | ❌ No | Any |
| Roman | ✅ Yes | ✅ Yes | ❌ No | Major steps (I-V) |
| Letter | ✅ Yes | ⚠️ Limited | ✅ Yes | Substeps (A-Z) |
| Number | ⚠️ Pre-romanization | ⚠️ Pre-romanization | ❌ No | Pre-conversion |
| Ordinal | ✅ Yes | ✅ Yes | ❌ No | Cycles (i-viii) |

---

## Implementation Examples

### Example 1: Simple Numberomanization

**Input**:
```bash
./numberomanize.3src \
  --document technical_guide.md \
  --output .
```

**Output Structure**:
```
build_nav/docs/technical_guide/
├── Part_I.Introduction.md          # Roman trim
├── Part_II.Architecture.md         # Roman trim
├── Part_III.Deployment.md          # Roman trim
└── INDEX.md
```

**Trims Created**:
- `technical_guide` = word trim (band)
- `Part_I`, `Part_II`, `Part_III` = Roman trims

### Example 2: Multi-Band Numberomanization

**Input**:
```bash
./numberomanize.3src \
  --document ROMiii_ALIOD_Technical_Documentation_Complete.md \
  --output .
```

**Output Structure**:
```
build_nav/docs/ROMiii_ALIOD_Technical_Documentation_Complete/
├── Part_I.Introduction_et_Vue_d_Ensemble.md
├── Part_II.ADN_Computationnel.md
├── Part_X.Structures_ALIOD_QTSCDI_Eon-LZC.md
└── INDEX.md
```

**Bands Created**:
- Directory band: `["ROMiii", "ALIOD", "Technical", "Documentation", "Complete"]`
- File bands: `["Introduction", "et", "Vue", "d", "Ensemble"]` (multi-word title)

### Example 3: SRA Hierarchical Structure

**Input** (with SRA protocol):
```bash
# Process with Roman major steps + Alphabetic substeps
./numberomanize.3src \
  --sra-mode \
  --document guide.md \
  --output .
```

**Output Structure**:
```
build_nav/docs/guide/
├── I.Archaeological_Preparation/
│   ├── A.Restoration.md              # Letter trim (nested)
│   ├── B.Stratification.md           # Letter trim (nested)
│   └── C.Excavation.md               # Letter trim (nested)
├── II.Semantic_Analysis/
│   ├── A.Detection.md
│   ├── B.Matching.md
│   └── C.Scoring.md
└── INDEX.md
```

**Trim Hierarchy**:
```
guide (word) → I (roman) → A (letter)
                         → B (letter)
                         → C (letter)
            → II (roman) → A (letter)
                         → B (letter)
                         → C (letter)
```

---

## Validation Rules

### Rule 1: Unique Trim Values
Within a band, trim values must be unique:

```bash
# ✅ Valid
Part_I_Section_A/
Part_II_Section_A/  # Different major step (I vs II)

# ❌ Invalid
Part_I_Section_A/
Part_I_Section_A/  # Duplicate
```

### Rule 2: Consistent Trim Types
Bands should maintain consistent trim type usage:

```bash
# ✅ Valid
Part_I/
Part_II/
Part_III/
# All Roman trims

# ⚠️ Warning (mixed types)
Part_I/
Section_2/
Chapter_A/
# Mixed: Roman, Number, Letter
```

### Rule 3: Level×Archeology Coherence
Trim types should align with their Level×Archeology position:

```bash
# ✅ Valid
Dimension_Level → Period_Medieval (word trims, classification domain)
Epoch_Level → Era_Iron_Age (Roman/word trims, classification domain)
Phase_Level → Context_Primary (letter/word trims, terrains domain)

# ❌ Invalid
Dimension_Level → Context_Primary (wrong domain: terrains not classification)
```

---

## Summary

**Trim Types**: 5 literacy levels (word, roman, letter, number, ordinal)

**Band Formation**: Single trim or multi-trim collections

**Directory Promotion**: Triggered by file numberomanization

**SRA Integration**: Roman (major) + Alphabetic (substeps)

**Level×Archeology Mapping**: Trims annotated with tensor coordinates

**Natural Order**: Maintained even with gapped bands

**Validation**: Uniqueness, consistency, coherence

---

**Version**: 1.0.0
**Status**: ✅ Specification Complete
**Next**: Implementation in numberomanize.3src v2.0
