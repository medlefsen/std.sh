# CONTEXT.md - {{DIRECTORY_NAME}}
## Classification: {{CONTEXT_TYPE}} | Phase: {{PHASE}} | Strand: {{STRAND}}

**Generated**: {{GENERATION_DATE}}
**Source**: {{SOURCE_TYPE}}
**Files documented**: {{FILE_COUNT}}
**Lines**: {{LINE_COUNT}}

---

## 📍 Navigation

**Level**: {{CONTEXT_TYPE}} - {{CONTEXT_DESCRIPTION}}

### Hierarchical Position

{{#if_ROOT}}
- **Type**: ROOT - Strategic overview
- **Children**: See BRANCH contexts in subdirectories
- **Related ROOT contexts**: {{RELATED_ROOT}}
{{/if_ROOT}}

{{#if_BRANCH}}
- **Type**: BRANCH - Subsystem documentation
- **Parent**: [{{PARENT_PATH}}]({{PARENT_CONTEXT}})
- **Children**: See LEAF contexts in subdirectories
- **Related BRANCH contexts**: {{RELATED_BRANCH}}
{{/if_BRANCH}}

{{#if_LEAF}}
- **Type**: LEAF - Specific implementation
- **Parent**: [{{PARENT_PATH}}]({{PARENT_CONTEXT}})
- **Siblings**: {{SIBLING_CONTEXTS}}
{{/if_LEAF}}

### Cross-References

- **Framework**: [~/4liod/1R/3SRC/CLAUDE.md](../1R/3SRC/CLAUDE.md)
- **Root Navigator**: [~/4liod/CLAUDE.md](../CLAUDE.md)
- **PIC System**: [~/4liod/PIC/INDEX.md](../PIC/INDEX.md)

---

## 🧬 Architecture Integration

### NxMOT Compliance

This context documents files following the **NxMOT rule** where `N = letter count`:

| Extension | N | Type | Purpose |
|-----------|---|------|---------|
| `.3src` | 3 | Bash generators | Imperative, context-aware execution |
| `.4liod` | 4 | Haskell logic | Pure functional, mathematical operations |
| `.sh` | 2 | Shell scripts | Utilities and initialization |
| `.inc` | 3 | Includes | Configuration files |

### DNA Strand Alignment

**Primary Strand**: {{PRIMARY_STRAND}}

| Strand | Frequency | Torsion | Role in This Context |
|--------|-----------|---------|---------------------|
{{STRAND_TABLE}}

### owns.3src Evolution Tracking

**PASS Counter Range**: {{MIN_PASS}} - {{MAX_PASS}}
**Tracked Files**: {{OWNED_FILES}}/{{TOTAL_FILES}}

```bash
# Track files in this context
{{#foreach FILE in FILES}}
./CORE/owns.3src --track {{FILE}}
{{/foreach}}

# View evolution history
./CORE/owns.3src --history {{DIRECTORY_NAME}}
```

---

## 📂 Files in This Context

### Summary by Type

| Type | Count | Total Size | Purpose |
|------|-------|------------|---------|
{{FILE_TYPE_SUMMARY}}

### Detailed Inventory

#### Core Scripts (.3src)

{{#foreach FILE in FILES_3SRC}}
**{{FILE.NAME}}** - {{FILE.DESCRIPTION}}
- **Path**: `{{FILE.PATH}}`
- **Size**: {{FILE.SIZE}}
- **Lines**: {{FILE.LINES}}
- **Modified**: {{FILE.MTIME}}
- **owns.3src PASS**: {{FILE.PASS}}
- **Functions**: {{FILE.FUNCTION_COUNT}}
- **Dependencies**: {{FILE.DEPENDENCIES}}

**Purpose**: {{FILE.PURPOSE}}

**Key Functions**:
{{#foreach FUNC in FILE.FUNCTIONS}}
- `{{FUNC.NAME}}()` - {{FUNC.DESCRIPTION}}
{{/foreach}}

**Usage Example**:
```bash
{{FILE.USAGE_EXAMPLE}}
```

---

{{/foreach}}

#### Haskell Modules (.4liod)

{{#foreach FILE in FILES_4LIOD}}
**{{FILE.NAME}}** - {{FILE.DESCRIPTION}}
- **Path**: `{{FILE.PATH}}`
- **Module**: {{FILE.MODULE_NAME}}
- **Exports**: {{FILE.EXPORTS}}
- **Enantiomer**: {{FILE.ENANTIOMER}} (Bash ↔ Haskell pair)

**Type Signatures**:
```haskell
{{FILE.TYPE_SIGNATURES}}
```

**Compilation**:
```bash
cd ~/4liod/1R/3SRC
make {{FILE.TARGET}}
```

---

{{/foreach}}

#### Shell Scripts (.sh)

{{#foreach FILE in FILES_SH}}
**{{FILE.NAME}}** - {{FILE.DESCRIPTION}}
- **Path**: `{{FILE.PATH}}`
- **Type**: {{FILE.SCRIPT_TYPE}}
- **Dependencies**: {{FILE.DEPENDENCIES}}

---

{{/foreach}}

---

## 🔧 Common Operations

### Initialization

```bash
# Source environment
source ~/4liod/1R/activate_env.sh

# Verify setup
echo $STDSH_PATH  # Should show: /home/cam/4liod/1R/LIBS

{{CONTEXT_SPECIFIC_INIT}}
```

### Development Workflow

```bash
{{WORKFLOW_EXAMPLES}}
```

### Testing & Validation

```bash
# Syntax validation
{{#foreach FILE in FILES_3SRC}}
bash -n {{FILE.PATH}}
{{/foreach}}

# System validation
./CORE/system_validator_3src.base9

{{CONTEXT_SPECIFIC_TESTS}}
```

---

## 🔄 Integration Patterns

### With Library System

```bash
#!/bin/bash
source "$STDSH_PATH/std.sh"

use module {{REQUIRED_MODULES}}

# Your code here
```

### With Pipeline

```bash
{{PIPELINE_EXAMPLES}}
```

### With Strand System

```bash
{{STRAND_INTEGRATION_EXAMPLES}}
```

---

## 📊 Dependencies

### Internal Dependencies

**Requires** (from this project):
{{#foreach DEP in INTERNAL_DEPS}}
- [{{DEP.NAME}}]({{DEP.PATH}}) - {{DEP.PURPOSE}}
{{/foreach}}

### External Dependencies

**System packages**:
{{#foreach PKG in EXTERNAL_DEPS}}
- `{{PKG.NAME}}` - {{PKG.PURPOSE}}
  ```bash
  {{PKG.INSTALL_CMD}}
  ```
{{/foreach}}

### Dependency Graph

```
{{DEPENDENCY_GRAPH}}
```

---

## 🎯 Use Cases

### Common Tasks

{{#foreach USECASE in USECASES}}
#### {{USECASE.TITLE}}

**Scenario**: {{USECASE.DESCRIPTION}}

**Solution**:
```bash
{{USECASE.COMMANDS}}
```

**Expected Output**:
```
{{USECASE.EXPECTED_OUTPUT}}
```

---

{{/foreach}}

### Troubleshooting

{{#foreach ISSUE in COMMON_ISSUES}}
#### {{ISSUE.TITLE}}

**Symptoms**: {{ISSUE.SYMPTOMS}}

**Cause**: {{ISSUE.CAUSE}}

**Solution**:
```bash
{{ISSUE.SOLUTION}}
```

---

{{/foreach}}

---

## 📈 Evolution History

### Version Timeline

{{#foreach VERSION in VERSIONS}}
**{{VERSION.DATE}}** - v{{VERSION.NUMBER}}
- {{VERSION.DESCRIPTION}}
- Files modified: {{VERSION.FILES_CHANGED}}
- owns.3src PASS: {{VERSION.PASS}}

{{/foreach}}

### PIC Versions

{{#if PIC_VERSIONS_EXIST}}
Evolutionary versions available in PIC system:

{{#foreach PIC in PIC_VERSIONS}}
- **{{PIC.LEVEL}}** ({{PIC.TYPE}}): `{{PIC.PATH}}`
  - Lines: {{PIC.LINES}}
  - Date: {{PIC.DATE}}
{{/foreach}}

View evolution:
```bash
./pic_visualizer.sh --compare {{PRIMARY_FILE}}
```
{{/if}}

---

## 🔍 Search & Discovery

### Finding Files

```bash
# In this context
find {{DIRECTORY_PATH}} -name "*.3src"

# With pattern
grep -r "pattern" {{DIRECTORY_PATH}}

# Using owns.3src
./CORE/owns.3src --search "{{DIRECTORY_NAME}}"
```

### Cross-Context Search

```bash
# Search all contexts for keyword
find ~/4liod -name "CONTEXT.md" -exec grep -l "keyword" {} \;

# Search specific context type
grep -l "Classification: {{CONTEXT_TYPE}}" */CONTEXT.md
```

---

## 📝 Contribution Guidelines

### Adding New Files

1. Follow NxMOT naming convention
2. Track with owns.3src:
   ```bash
   ./CORE/owns.3src --track {{DIRECTORY_PATH}}/newfile.3src
   ```
3. Update this CONTEXT.md
4. Run validation:
   ```bash
   bash -n {{DIRECTORY_PATH}}/newfile.3src
   ```

### Modifying Existing Files

1. Check current PASS counter:
   ```bash
   ./CORE/owns.3src --status {{FILE}}
   ```
2. Make changes
3. Validate syntax
4. Track evolution:
   ```bash
   ./CORE/owns.3src --diff {{FILE}}
   ```

---

## 🔗 Related Contexts

### Same Level
{{#foreach RELATED in SAME_LEVEL_CONTEXTS}}
- [{{RELATED.NAME}}]({{RELATED.PATH}}) - {{RELATED.DESCRIPTION}}
{{/foreach}}

### Parent/Child
{{#foreach RELATED in HIERARCHY_CONTEXTS}}
- [{{RELATED.NAME}}]({{RELATED.PATH}}) ({{RELATED.RELATION}})
{{/foreach}}

---

## 📚 Additional Resources

### Documentation
{{#foreach DOC in RELATED_DOCS}}
- [{{DOC.TITLE}}]({{DOC.PATH}})
{{/foreach}}

### External Links
{{#foreach LINK in EXTERNAL_LINKS}}
- {{LINK.DESCRIPTION}}: {{LINK.URL}}
{{/foreach}}

---

## ⚙️ Metadata

```yaml
context:
  version: {{CONTEXT_VERSION}}
  generated: {{GENERATION_DATE}}
  generator: split_context_intelligent.sh
  source: {{SOURCE_FILE}}

classification:
  type: {{CONTEXT_TYPE}}
  phase: {{PHASE}}
  strand: {{PRIMARY_STRAND}}

statistics:
  total_files: {{TOTAL_FILES}}
  total_lines: {{TOTAL_LINES}}
  total_size: {{TOTAL_SIZE}}

tracking:
  owns_tracked: {{OWNED_FILES}}
  pic_versions: {{PIC_COUNT}}
  last_modified: {{LAST_MODIFIED}}
```

---

**Context Version**: {{CONTEXT_VERSION}}
**Last Updated**: {{LAST_UPDATED}}
**Maintained By**: ROMiii-ALIOD Project
**Status**: {{STATUS}}
