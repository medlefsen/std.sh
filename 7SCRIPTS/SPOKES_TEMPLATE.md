# SPOKES Template - Universal Spoke Structure
**Version**: 1.0.0
**Date**: 2025-11-09
**Purpose**: Template for creating new SPOKES with parity + ADR + instructions

> *"Each spoke is a dimension of the system, radiating from the central hub (0CORE) with its own identity and purpose"*

---

## 1. Template Structure

### 1.1 Complete Directory Layout

```
SPOKES/XX_DOMAIN_NAME/
├── README.md                          # Spoke overview and purpose
├── CONTEXT.md                         # System context (classification)
├── INSTRUCTIONS.md                    # Usage and integration guide
├── INDEX.md                           # Quick reference to all components
│
├── ADR/                               # Architecture Decision Records
│   ├── README.md                      # ADR process and index
│   ├── ADR-001-spoke-creation.md      # Why this spoke was created
│   ├── ADR-002-parity-structure.md    # Parity system decisions
│   └── template-adr.md                # Template for new ADRs
│
├── pre/                               # Precursor versions (PARITY)
│   ├── README.md                      # Precursor version history
│   ├── CONTEXT.md                     # Historical context
│   └── (historical artifacts)
│
├── int/                               # Intermediate versions (PARITY)
│   ├── README.md                      # Intermediate transitions
│   ├── CONTEXT.md                     # Transition context
│   └── (transitional states)
│
├── con/                               # Contemporary versions (PARITY)
│   ├── README.md                      # Current state documentation
│   ├── CONTEXT.md                     # Contemporary context
│   └── (current implementations)
│
├── PHASE_COMPLETION/                  # Phase tracking (if applicable)
│   └── (phase documentation)
│
├── SYNTHESIS/                         # Synthesis documents (if applicable)
│   └── (synthesis artifacts)
│
└── tests/                             # Test suite (if applicable)
    └── (test files)
```

---

## 2. File Templates

### 2.1 README.md Template

```markdown
# SPOKE XX: DOMAIN_NAME
**Spoke Number**: XX
**Domain**: DOMAIN_NAME
**Classification**: ROOT/BRANCH/LEAF
**Status**: Active/Developing/Archived
**Created**: YYYY-MM-DD
**Last Updated**: YYYY-MM-DD

## Overview

Brief description of this spoke's purpose and role in the system.

## Scope

What this spoke covers:
- Area 1
- Area 2
- Area 3

What this spoke does NOT cover:
- Area A (see SPOKE YY)
- Area B (see SPOKE ZZ)

## Architecture

Brief overview of the spoke's internal structure.

## Integration

How this spoke integrates with:
- **0CORE**: Core system integration
- **CORE**: Operational scripts
- **Other SPOKES**: Cross-spoke relationships

## Quick Start

```bash
# Basic usage example
./example_command.sh
```

## Navigation

- [Full Documentation](CONTEXT.md)
- [Usage Instructions](INSTRUCTIONS.md)
- [Architecture Decisions](ADR/)
- [Current Version](con/)
- [Version History](pre/ and int/)

## Related SPOKES

- **SPOKE XX**: Brief relationship description
- **SPOKE YY**: Brief relationship description

---

**Version**: 1.0.0
**Maintainer**: ROMiii-ALIOD System
**Status**: See CONTEXT.md for detailed status
```

### 2.2 CONTEXT.md Template

```markdown
# CONTEXT - SPOKE XX: DOMAIN_NAME
**Last Updated**: YYYY-MM-DD
**Classification**: ROOT/BRANCH/LEAF
**Version**: 1.0.0

## System Context

### Classification

**Type**: ROOT/BRANCH/LEAF

**Rationale**:
- ROOT: Strategic overview affecting multiple subsystems
- BRANCH: Subsystem-specific implementation
- LEAF: Specific tool or component

### Dependencies

**Depends on**:
- 0CORE: [specific dependencies]
- CORE: [specific dependencies]
- SPOKE XX: [specific dependencies]

**Depended on by**:
- SPOKE YY: [specific usage]
- SPOKE ZZ: [specific usage]

### Position in Hierarchy

```
ROMiii-ALIOD
└── SPOKES/
    └── XX_DOMAIN_NAME/        ← YOU ARE HERE
        ├── pre/               (Historical)
        ├── int/               (Transitional)
        └── con/               (Current)
```

## Parity Structure

### Precursor (pre/)

**Purpose**: Historical versions and evolution tracking

**Contents**:
- Original designs
- Deprecated implementations
- Historical artifacts

**When to use**: Research system evolution, understand design decisions

### Intermediate (int/)

**Purpose**: Transitional states and migration artifacts

**Contents**:
- Migration scripts
- Compatibility layers
- Transitional implementations

**When to use**: Upgrading from old versions, understanding transitions

### Contemporary (con/)

**Purpose**: Current active implementations

**Contents**:
- Production code
- Active documentation
- Current configurations

**When to use**: All current development and operations

## Usage Patterns

### Common Operations

```bash
# Operation 1
./command1.sh

# Operation 2
./command2.sh

# Operation 3
./command3.sh
```

### Integration Patterns

How to integrate with other system components.

## File Organization

| Directory | Purpose | Classification |
|-----------|---------|----------------|
| ADR/ | Architecture decisions | Documentation |
| pre/ | Historical versions | Archive |
| int/ | Transitional versions | Migration |
| con/ | Current versions | Active |

## Maintenance

### Update Frequency

- **Documentation**: Weekly or on significant changes
- **Code**: As needed
- **ADRs**: On architectural decisions

### Health Indicators

- ✅ All dependencies resolved
- ✅ Tests passing
- ✅ Documentation current

---

**Navigation Hub**: See [README.md](README.md) for quick reference
**Instructions**: See [INSTRUCTIONS.md](INSTRUCTIONS.md) for detailed usage
**Decisions**: See [ADR/](ADR/) for architectural rationale
```

### 2.3 INSTRUCTIONS.md Template

```markdown
# Instructions - SPOKE XX: DOMAIN_NAME
**Version**: 1.0.0
**Last Updated**: YYYY-MM-DD

## Purpose

Detailed instructions for using this spoke's components.

## Prerequisites

### System Requirements

- Bash 4.0+
- Required tools: [list]
- Required libraries: [list]

### Environment Setup

```bash
# Source required environment
source ~/4liod/1R/activate_env.sh

# Verify environment
echo $STDSH_PATH  # Should show library path
```

## Basic Usage

### Step 1: [Operation Name]

Description of operation.

```bash
# Command example
./command.sh --option value
```

**Expected output**:
```
[example output]
```

### Step 2: [Next Operation]

[Continue with steps]

## Advanced Usage

### [Advanced Feature 1]

[Detailed instructions]

### [Advanced Feature 2]

[Detailed instructions]

## Integration Examples

### With Crown System

```bash
# Register function with Crown
source CORE/crowns.3src
register_function "spoke_xx_function" "spoke_xx_tools"
```

### With Other SPOKES

```bash
# Cross-spoke integration example
```

## Troubleshooting

### Common Issues

**Issue 1: [Problem description]**

Solution:
```bash
# Fix command
```

**Issue 2: [Problem description]**

Solution:
```bash
# Fix command
```

## Testing

### Running Tests

```bash
# Test suite
cd tests/
./run_tests.sh
```

### Validation

```bash
# Validate installation
./validate.sh
```

## Maintenance

### Updating

```bash
# Update procedure
```

### Cleanup

```bash
# Cleanup procedure
```

---

**Next**: See [ADR/](ADR/) for architectural decisions
**Context**: See [CONTEXT.md](CONTEXT.md) for system integration
**Overview**: See [README.md](README.md) for quick reference
```

### 2.4 ADR Template (ADR/template-adr.md)

```markdown
# ADR-XXX: [Decision Title]
**Date**: YYYY-MM-DD
**Status**: Proposed/Accepted/Deprecated/Superseded
**Deciders**: [Names/Roles]
**Related**: ADR-YYY, ADR-ZZZ

## Context

What is the issue that we're addressing?

## Decision

What is the change that we're proposing and/or doing?

## Consequences

### Positive

- Benefit 1
- Benefit 2

### Negative

- Drawback 1
- Drawback 2

### Neutral

- Consideration 1
- Consideration 2

## Implementation

### Required Changes

1. Change 1
2. Change 2

### Migration Path

If this supersedes previous decisions, how to migrate?

## Related Decisions

- ADR-YYY: [relationship]
- ADR-ZZZ: [relationship]

---

**Status Update** (if applicable):
- [Date]: [Update description]
```

---

## 3. Parity System (PIC Integration)

### 3.1 Parity Levels

**Precursor (pre/)**: Past versions
- Historical implementations
- Deprecated code
- Evolution artifacts

**Intermediate (int/)**: Transitional states
- Migration scripts
- Compatibility layers
- Bridge implementations

**Contemporary (con/)**: Current active
- Production code
- Active documentation
- Current features

### 3.2 Parity Workflow

```
Development Flow:

1. Start in con/ (contemporary)
   ↓
2. Make changes
   ↓
3. Major refactor needed?
   ↓
   YES → Move current to int/ (intermediate)
         Create new con/ (contemporary)
   ↓
   NO → Update con/ directly
   ↓
4. Old versions deprecated?
   ↓
   YES → Move int/ to pre/ (precursor)
         Archive and document
```

### 3.3 Version Tracking

Each parity level should maintain:
- Version number (semantic versioning)
- Change log
- Migration guide (if applicable)

---

## 4. ADR System

### 4.1 When to Create an ADR

Create an ADR for:
- Architectural decisions
- Technology choices
- Design pattern selections
- Major refactorings
- Integration strategies
- Breaking changes

### 4.2 ADR Numbering

Format: `ADR-XXX-brief-title.md`

Example:
- `ADR-001-spoke-creation.md`
- `ADR-002-parity-structure.md`
- `ADR-003-integration-strategy.md`

### 4.3 ADR Lifecycle

```
Proposed → Discussion → Accepted → Implemented
                ↓
           Deprecated (when superseded)
                ↓
           Superseded by ADR-YYY
```

---

## 5. Creating a New SPOKE

### 5.1 Step-by-Step Process

**Step 1: Determine Spoke Number**
```bash
# Find next available spoke number
ls -d SPOKES/*/ | tail -1
# Increment and use next number
```

**Step 2: Create Directory Structure**
```bash
# Create spoke directory
mkdir -p SPOKES/XX_DOMAIN_NAME/{ADR,pre,int,con,tests}

# Create parity subdirectories
for dir in pre int con; do
  mkdir -p "SPOKES/XX_DOMAIN_NAME/$dir"
done
```

**Step 3: Create Core Files**
```bash
# Copy templates
cp SPOKES_TEMPLATE.md SPOKES/XX_DOMAIN_NAME/README.md
# Edit and customize

# Create CONTEXT.md
# Create INSTRUCTIONS.md
# Create INDEX.md
```

**Step 4: Create Initial ADR**
```bash
# Create ADR-001
cat > SPOKES/XX_DOMAIN_NAME/ADR/ADR-001-spoke-creation.md << 'EOF'
# ADR-001: Spoke XX Creation
**Date**: $(date +%Y-%m-%d)
**Status**: Accepted

## Context
Why this spoke is needed...

## Decision
Create SPOKE XX for DOMAIN_NAME...
EOF
```

**Step 5: Set Up Parity**
```bash
# Initialize contemporary version
cd SPOKES/XX_DOMAIN_NAME/con
# Add initial implementation
```

**Step 6: Register with System**
```bash
# Update SPOKES index
# Update related documentation
# Create cross-references
```

### 5.2 Validation Checklist

- [ ] README.md created and customized
- [ ] CONTEXT.md created with proper classification
- [ ] INSTRUCTIONS.md created with usage guide
- [ ] ADR/ directory with ADR-001
- [ ] Parity structure (pre/, int/, con/) created
- [ ] Initial implementation in con/
- [ ] Tests created (if applicable)
- [ ] Integration with CORE verified
- [ ] Cross-references to related SPOKES added
- [ ] Documentation up to date

---

## 6. Integration with Crownstrand Architecture

### 6.1 Crown Integration

If spoke contains executable functions:

```bash
# In main spoke script
source "${CROWN_PATH:-CORE/crowns.3src}"

# Register spoke functions
register_function "spoke_xx_main" "spoke_xx_tools"
register_function "spoke_xx_helper" "spoke_xx_tools"
```

### 6.2 Three Orthogonal Spaces

Each spoke should consider:

**SHAPE**: What structures does this spoke define?
- Data structures
- File hierarchies
- Geometric patterns

**FLOW**: How do processes move through this spoke?
- Workflows
- State transitions
- Data pipelines

**CODE**: What rules govern this spoke?
- Validation logic
- Constraints
- Transformation rules

### 6.3 Seven Strands

Map spoke functions to strands:

| Strand | Function Type | Frequency | Role |
|--------|--------------|-----------|------|
| 1 (α) | Core initialization | 432.0 Hz | Promoter |
| 2 (β) | Bridge functions | 432.2 Hz | Bridge |
| 3 (γ) | Weaver logic | 432.4 Hz | Weaver |
| 4 (δ) | Node operations | 432.6 Hz | Node |
| 5 (ε) | Tension management | 432.8 Hz | Tension |
| 6 (ζ) | Resonance functions | 433.0 Hz | Resonance |
| 7 (ω) | Recursive/quantum | 433.2 Hz | Quantum |

---

## 7. Example: Creating SPOKE 36 - Periodic Table Mapping

### 7.1 Setup

```bash
# Create spoke directory
mkdir -p SPOKES/36_PERIODIC_TABLE_MAPPING/{ADR,pre,int,con,tests}

# Subdirectories
mkdir -p SPOKES/36_PERIODIC_TABLE_MAPPING/con/{lewis_analyzer,molecular_mapper,prometheus_engine}
```

### 7.2 README.md Content

```markdown
# SPOKE 36: Periodic Table Mapping
**Spoke Number**: 36
**Domain**: Periodic Table Code Mapping
**Classification**: BRANCH
**Status**: Developing

## Overview

Maps bash code structures to periodic table elements using Lewis structure analysis.

## Components

- **lewis_analyzer**: Analyzes code for Lewis structure patterns
- **molecular_mapper**: Maps code lines to molecular structures
- **prometheus_engine**: Reveals periodic table computability

## Integration

- **molecular_forloop.3src**: Provides 7-strand element mapping
- **CORE/crowns.3src**: Registers analysis functions
```

### 7.3 Initial ADR

```markdown
# ADR-001: Periodic Table Mapping Spoke Creation
**Date**: 2025-11-09
**Status**: Accepted

## Context

Need systematic approach to map bash code to molecular/atomic structures.
System already has molecular_forloop.3src mapping 7 strands to elements H-N.
Requires expansion to full periodic table and Lewis structure analysis.

## Decision

Create SPOKE 36 dedicated to periodic table mapping with:
1. Lewis structure analyzer for bash code
2. Molecular mapper for code→molecule translation
3. Prometheus engine for emergence system

## Implementation

1. Create spoke structure with parity system
2. Develop lewis_analyzer in con/
3. Integrate with molecular_forloop.3src
4. Document mapping rules in INSTRUCTIONS.md
```

---

## 8. Maintenance and Evolution

### 8.1 Regular Updates

**Weekly**:
- Update documentation for changes
- Review and update CONTEXT.md status

**Monthly**:
- Review ADRs for deprecation
- Archive old versions (int/ → pre/)
- Update integration guides

**Quarterly**:
- Major refactoring if needed
- Parity structure cleanup
- Cross-spoke integration review

### 8.2 Parity Migration

When major changes occur:

```bash
# Current version becomes intermediate
mv con/ int/con_v1.0

# Create new contemporary
mkdir con/
# Implement new version

# Update ADR
cat > ADR/ADR-XXX-major-refactor.md
```

---

## 9. Quick Reference

### 9.1 Directory Purpose

| Directory | Purpose | When to Use |
|-----------|---------|-------------|
| ADR/ | Architecture decisions | Document major decisions |
| pre/ | Historical versions | Research evolution |
| int/ | Transitional versions | Migration, compatibility |
| con/ | Current active | All development |
| tests/ | Test suite | Validation |

### 9.2 File Purpose

| File | Purpose | Update Frequency |
|------|---------|------------------|
| README.md | Overview | On structure changes |
| CONTEXT.md | System integration | Weekly or on changes |
| INSTRUCTIONS.md | Usage guide | On feature changes |
| INDEX.md | Quick reference | On content changes |

---

## 10. Conclusion

This template provides a complete structure for creating new SPOKES with:
- ✅ Parity system (pre/int/con)
- ✅ ADR tracking
- ✅ Clear instructions
- ✅ System integration
- ✅ Maintenance guidelines

**Use this template** for all new SPOKES to maintain consistency across the system.

---

**End of SPOKES Template**

*"Each spoke radiates with its own purpose, yet all connect to the central hub"*
