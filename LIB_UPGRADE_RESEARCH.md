# Library Upgrade Research Report
## std.sh Library Enhancement Analysis

**Date**: 2025-11-15
**Scope**: Analysis of `/lib` directory libraries for improvement opportunities
**Purpose**: Identify upgrades to make libraries easier to implement and use

---

## Executive Summary

This research analyzes 9 core libraries in the std.sh project, identifying key areas for enhancement that would improve usability, maintainability, and functionality. The analysis reveals that while the libraries provide a solid foundation for shell scripting with modern features (macros, module loading, metaprogramming), there are significant opportunities for improvement in error handling, documentation, feature completeness, and developer experience.

---

## Library Analysis

### 1. args.sh - Argument Parsing System
**Location**: `lib/args.sh:1`
**Current State**: Basic positional argument parsing with variadic support
**Lines of Code**: 36

#### Current Capabilities
- Positional argument parsing using `@args` macro
- Variadic arguments support (`...` suffix)
- Basic usage error messages
- Automatic variable assignment

#### Identified Upgrade Opportunities

**HIGH PRIORITY:**
- **Named/Optional Arguments**: Add support for `--flag` and `-f` style arguments
- **Type Validation**: Add type checking (string, integer, boolean, array)
- **Default Values**: Support optional parameters with defaults
- **Argument Documentation**: Auto-generate usage/help from function signatures

**MEDIUM PRIORITY:**
- **Argument Aliases**: Support short/long form (`-h`/`--help`)
- **Argument Groups**: Required vs optional argument grouping
- **Custom Validators**: Allow custom validation functions
- **Argument Completion**: Generate shell completion scripts

**Example Enhancement:**
```bash
# Current:
@args filename mode

# Proposed:
@args filename:string mode:int=644 --verbose:bool --output:string=stdout
```

**Implementation Difficulty**: Medium
**Impact**: High - Would significantly improve API design capabilities

---

### 2. log.sh - Logging System
**Location**: `lib/log.sh:1`
**Current State**: Minimal logging with only basic message output
**Lines of Code**: 8 (extremely minimal)

#### Current Capabilities
- Single `log` function with level and message
- Text formatting via `fmt`
- Stderr output

#### Identified Upgrade Opportunities

**HIGH PRIORITY:**
- **Log Levels**: Implement DEBUG, INFO, WARN, ERROR, FATAL levels
- **Structured Logging**: Add timestamps, caller information, context
- **Colored Output**: Terminal color support for different levels
- **Log Filtering**: Filter by level (e.g., only show WARN and above)
- **Multiple Outputs**: Support file logging alongside stderr

**MEDIUM PRIORITY:**
- **Log Rotation**: Built-in log file rotation
- **Structured Formats**: JSON logging option for parsing
- **Performance**: Async logging for high-volume scenarios
- **Log Context**: Thread-safe context/scope tracking

**Example Enhancement:**
```bash
# Current:
log err "Something failed"

# Proposed:
log:error "Something failed" --context "user_id=123"
log:debug "Processing item" --data "$json_object"
log:info "Request completed" --duration "$elapsed_ms"
```

**Implementation Difficulty**: Easy to Medium
**Impact**: Very High - Logging is critical for debugging and monitoring

---

### 3. error.sh - Error Handling
**Location**: `lib/error.sh:1`
**Current State**: Basic error throwing with macro support
**Lines of Code**: 53

#### Current Capabilities
- `throw`, `error`, `warn` functions
- `require` and `assert` macros
- Interactive shell handling (kill vs exit)
- Integration with logging

#### Identified Upgrade Opportunities

**HIGH PRIORITY:**
- **Error Codes**: Standardized error code system
- **Stack Traces**: Show call stack on errors
- **Try-Catch**: Error recovery mechanisms
- **Error Context**: Attach metadata to errors
- **Error Chaining**: Preserve original error when re-throwing

**MEDIUM PRIORITY:**
- **Error Templates**: Pre-defined error types
- **Hooks**: Error handlers/callbacks
- **Non-Fatal Errors**: Collect multiple errors before failing
- **Structured Errors**: Machine-readable error format

**Example Enhancement:**
```bash
# Current:
error "File not found"

# Proposed:
try {
    @require "File exists" test -f "$file"
    process_file "$file"
} catch {
    error:io "File not found: $file" --errno=2 --context="$PWD"
}
```

**Implementation Difficulty**: Medium to Hard
**Impact**: High - Better error handling improves debugging and reliability

---

### 4. module.sh - Module Loading System
**Location**: `lib/module.sh:1`
**Current State**: Simple library loader with deduplication
**Lines of Code**: 27

#### Current Capabilities
- Load libraries from `$STDSH_PATH/lib`
- Prevent duplicate loading via associative array
- Basic error reporting on load failure

#### Identified Upgrade Opportunities

**HIGH PRIORITY:**
- **Dependency Resolution**: Auto-load dependencies from library metadata
- **Module Versioning**: Support version constraints
- **Circular Dependencies**: Detection and error reporting
- **Module Reloading**: Reload changed libraries during development
- **Module Paths**: Support multiple search paths

**MEDIUM PRIORITY:**
- **Module Unloading**: Clean unload of libraries
- **Module Info**: Query loaded modules, versions, dependencies
- **Lazy Loading**: Load modules on first use
- **Module Hooks**: Pre/post load callbacks
- **Private Exports**: Control what functions are exported

**LOW PRIORITY:**
- **Remote Modules**: Load from URLs or repositories
- **Module Packaging**: Bundle and distribute modules

**Example Enhancement:**
```bash
# Current:
use args

# Proposed:
use args@1.2.0                    # Version constraint
use github:user/repo/lib          # Remote module
module:list                       # Show loaded modules
module:reload args                # Reload during development
module:info args                  # Show module metadata
```

**Implementation Difficulty**: Medium to Hard
**Impact**: High - Modern module system greatly improves project organization

---

### 5. meta.sh - Metaprogramming Utilities
**Location**: `lib/meta.sh:1`
**Current State**: Good foundation for function introspection and manipulation
**Lines of Code**: 78

#### Current Capabilities
- Function existence checking
- Function origin/source location
- Function listing and printing
- Function copying and renaming
- Variable listing
- Interactive mode detection

#### Identified Upgrade Opportunities

**HIGH PRIORITY:**
- **Function Wrapping**: Decorate functions with before/after hooks
- **Function Documentation**: Extract and query docstrings
- **Function Validation**: Validate function signatures
- **Performance Profiling**: Track function execution time

**MEDIUM PRIORITY:**
- **Function Versioning**: Track function changes
- **Function Testing**: Built-in test helpers
- **Deprecation**: Mark functions as deprecated
- **Function Export Control**: Public/private function marking

**LOW PRIORITY:**
- **Function Serialization**: Save/restore function state
- **Cross-shell Compatibility**: Detect shell-specific features

**Example Enhancement:**
```bash
# Current:
func-exists my_func

# Proposed:
func:wrap my_func --before=log_entry --after=log_exit --profile
func:doc my_func                  # Show documentation
func:deprecate old_func "Use new_func instead"
func:validate my_func 2 args      # Ensure 2 arguments
```

**Implementation Difficulty**: Medium
**Impact**: Medium - Enhances metaprogramming capabilities for advanced use

---

### 6. macro.sh - Macro System
**Location**: `lib/macro.sh:1`
**Current State**: Clever alias-based macro system
**Lines of Code**: 30

#### Current Capabilities
- Macro expansion via `@macro`
- Macro debugging via `@macro-print`
- Function macroification
- Macro command introspection

#### Identified Upgrade Opportunities

**HIGH PRIORITY:**
- **Macro Documentation**: Document macro behavior and limitations
- **Macro Debugging**: Step-through macro expansion
- **Error Messages**: Better errors when macros fail
- **Macro Validation**: Validate macro syntax before evaluation

**MEDIUM PRIORITY:**
- **Macro Library**: Pre-defined useful macros
- **Macro Composition**: Combine multiple macros
- **Macro Safety**: Sandbox dangerous operations
- **Macro Testing**: Test framework for macros

**LOW PRIORITY:**
- **Macro Performance**: Cache expanded macros
- **Macro DSLs**: Domain-specific macro languages

**Example Enhancement:**
```bash
# Current:
@macro some_expression

# Proposed:
@macro:debug some_expression      # Show expansion steps
@macro:validate some_expression   # Check syntax
@macro:trace some_expression      # Trace execution
macro:library                     # Show available macros
```

**Implementation Difficulty**: Medium
**Impact**: Medium - Improves macro system usability and debuggability

---

### 7. sys.sh - System Utilities
**Location**: `lib/sys.sh:1`
**Current State**: Minimal system utilities
**Lines of Code**: 19

#### Current Capabilities
- Command existence checking
- File locking/unlocking

#### Identified Upgrade Opportunities

**HIGH PRIORITY:**
- **System Information**: OS, architecture, shell version detection
- **File Operations**: Copy, move, delete with safety checks
- **Path Operations**: Normalize, join, absolute path resolution
- **Process Management**: Background jobs, process monitoring
- **Temporary Files**: Safe temp file/directory creation

**MEDIUM PRIORITY:**
- **Network Utilities**: URL parsing, basic HTTP operations
- **Archive Operations**: tar, zip operations
- **Permissions**: Safe permission checking and modification
- **Disk Operations**: Space checking, disk usage

**LOW PRIORITY:**
- **Service Management**: Systemd integration
- **Container Detection**: Docker/container awareness
- **Platform Abstraction**: Cross-platform compatibility layer

**Example Enhancement:**
```bash
# Current:
command-exists? git

# Proposed:
sys:os                           # linux, darwin, etc.
sys:arch                         # x86_64, arm64, etc.
sys:temp-file                    # Safe temp file creation
sys:realpath "$relative_path"    # Get absolute path
sys:process:background "$cmd"    # Managed background process
sys:disk:space "$path"           # Available disk space
```

**Implementation Difficulty**: Easy to Medium
**Impact**: High - Essential utilities for real-world scripting

---

### 8. edit.sh - Editor Integration
**Location**: `lib/edit.sh:1`
**Current State**: Basic editor wrapper
**Lines of Code**: 25

#### Current Capabilities
- Editor detection (EDITOR, VISUAL, default)
- Basic file editing

#### Identified Upgrade Opportunities

**HIGH PRIORITY:**
- **Missing Dependency**: Add `use args` at the top (line 2)
- **Temp File Editing**: Edit content in temp file, return on save
- **Safe Editing**: Backup before edit, validate after
- **Inline Editing**: Edit specific line ranges or patterns

**MEDIUM PRIORITY:**
- **Syntax Detection**: Pass file type to editor
- **Diff Mode**: Show changes before/after edit
- **Read-Only Mode**: Safe file viewing
- **Multi-File Edit**: Edit multiple files in one session

**LOW PRIORITY:**
- **Editor Preferences**: Per-file-type editor selection
- **Remote Editing**: Edit files on remote systems
- **Conflict Resolution**: Handle concurrent edits

**Example Enhancement:**
```bash
# Current:
edit my_file.txt

# Proposed:
edit:safe my_file.txt              # With backup
edit:temp                          # Edit temp, return content
edit:range my_file.txt 10-20       # Edit specific lines
edit:pattern my_file.txt "TODO"    # Edit matching lines
edit:diff my_file.txt              # Show changes after edit
```

**Implementation Difficulty**: Easy to Medium
**Impact**: Medium - Useful for interactive scripts

---

### 9. bootstrap.sh - Initialization System
**Location**: `lib/bootstrap.sh:1`
**Current State**: Functional but could be optimized
**Lines of Code**: 66

#### Current Capabilities
- Shell option configuration
- Fake function definitions for bootstrapping
- Sequential library loading
- Double-loading for dependency resolution

#### Identified Upgrade Opportunities

**HIGH PRIORITY:**
- **Optimize Double-Loading**: Avoid reloading libraries (lines 60-65)
- **Bootstrap Hooks**: Allow custom initialization
- **Error Recovery**: Better error handling during bootstrap
- **Load Ordering**: Dependency-based loading instead of manual order

**MEDIUM PRIORITY:**
- **Minimal Bootstrap**: Load only essential libs by default
- **Bootstrap Profiles**: Different configurations for different uses
- **Shell Detection**: Adapt to different bash versions
- **Performance Monitoring**: Track bootstrap time

**LOW PRIORITY:**
- **Plugin System**: Bootstrap-time plugin loading
- **Configuration**: External bootstrap configuration file

**Example Enhancement:**
```bash
# Current:
# Double loads libraries (inefficient)

# Proposed:
# Single-pass dependency resolution
bootstrap:profile minimal         # Load only essentials
bootstrap:hook pre_init "setup_env"
bootstrap:hook post_init "log_ready"
bootstrap:time                    # Show initialization time
```

**Implementation Difficulty**: Medium
**Impact**: Medium - Faster startup, better extensibility

---

## Cross-Cutting Improvements

### 1. Documentation System
**Priority**: HIGH
**Scope**: All libraries

- Standardized function documentation format
- Auto-generate reference docs from source
- Inline examples in docstrings
- `--help` flag support for all functions
- Tutorial/guide generation

### 2. Testing Framework
**Priority**: HIGH
**Scope**: New library + integration with existing

- Unit testing for library functions
- Mock/stub capabilities
- Test coverage reporting
- Integration test support
- Continuous testing during development

### 3. Type System (Optional)
**Priority**: MEDIUM
**Scope**: New library

- Optional type annotations
- Runtime type checking
- Type inference where possible
- IDE/editor support via type hints

### 4. Performance Monitoring
**Priority**: MEDIUM
**Scope**: New library

- Function execution profiling
- Memory usage tracking
- Performance regression testing
- Bottleneck identification

### 5. Security Enhancements
**Priority**: HIGH
**Scope**: All libraries

- Input sanitization utilities
- Safe eval alternatives
- Privilege checking
- Audit logging for sensitive operations
- Security best practices documentation

---

## Implementation Roadmap

### Phase 1: Foundation (Immediate)
**Timeline**: 2-4 weeks
**Focus**: Critical fixes and high-impact improvements

1. **log.sh**: Complete rewrite with levels, colors, timestamps
2. **sys.sh**: Add essential system utilities
3. **edit.sh**: Fix missing `use args` dependency
4. **args.sh**: Add basic named argument support
5. **Documentation**: Create function documentation standard

### Phase 2: Enhancement (Short-term)
**Timeline**: 1-2 months
**Focus**: Feature completeness

1. **module.sh**: Add dependency resolution and versioning
2. **error.sh**: Implement error codes and basic stack traces
3. **args.sh**: Complete type validation system
4. **meta.sh**: Add function wrapping and documentation extraction
5. **Testing**: Create basic testing framework

### Phase 3: Advanced (Medium-term)
**Timeline**: 2-3 months
**Focus**: Advanced features and optimization

1. **bootstrap.sh**: Optimize initialization process
2. **error.sh**: Implement try-catch mechanism
3. **module.sh**: Add module packaging and remote loading
4. **macro.sh**: Enhanced debugging and validation
5. **Performance**: Add profiling and monitoring

### Phase 4: Polish (Long-term)
**Timeline**: 3-6 months
**Focus**: Developer experience and ecosystem

1. **Complete documentation** with examples and guides
2. **IDE integration** (LSP server for bash)
3. **Plugin ecosystem** for community extensions
4. **Migration tools** for upgrading existing code
5. **Best practices guide** and patterns library

---

## Backward Compatibility Strategy

### Principles
1. **Semantic Versioning**: Major.Minor.Patch versioning
2. **Deprecation Warnings**: 2-version deprecation period
3. **Compatibility Modes**: Support legacy behavior via flags
4. **Migration Scripts**: Automated upgrade tools
5. **Documentation**: Clear migration guides

### Example Deprecation Process
```bash
# Version 1.x (current)
@args positional only

# Version 2.0 (introduce new, deprecate old)
@args positional only  # Warning: deprecated, use @args:positional
@args:named --flag     # New named argument syntax

# Version 3.0 (remove deprecated)
@args:positional       # Old @args removed
@args:named --flag
```

---

## Benefits Summary

### For Library Developers
- Better debugging tools
- Comprehensive testing framework
- Clear documentation standards
- Performance profiling
- Easier dependency management

### For Library Users
- Improved error messages
- Better IDE support
- Comprehensive documentation
- More powerful APIs
- Backward compatibility

### For Project Maintainability
- Reduced technical debt
- Better code organization
- Automated testing
- Performance monitoring
- Security improvements

---

## Estimated Effort

| Component | Lines of Code (Current) | Estimated New LOC | Effort (Person-Days) |
|-----------|------------------------|-------------------|---------------------|
| args.sh | 36 | 200 | 8-10 |
| log.sh | 8 | 150 | 5-7 |
| error.sh | 53 | 180 | 10-12 |
| module.sh | 27 | 250 | 12-15 |
| meta.sh | 78 | 150 | 8-10 |
| macro.sh | 30 | 100 | 5-7 |
| sys.sh | 19 | 300 | 10-12 |
| edit.sh | 25 | 100 | 5-7 |
| bootstrap.sh | 66 | 120 | 5-7 |
| **Documentation** | 0 | 500 | 15-20 |
| **Testing Framework** | 0 | 400 | 15-20 |
| **Total** | **342** | **~2,450** | **98-127 days** |

**Note**: Effort estimates assume one developer working full-time. Parallel development could reduce timeline significantly.

---

## Risk Assessment

### Technical Risks
- **Breaking Changes**: New features may break existing code
  - *Mitigation*: Strict backward compatibility, deprecation warnings

- **Complexity**: Advanced features may increase learning curve
  - *Mitigation*: Progressive disclosure, good documentation, examples

- **Performance**: New features may slow down execution
  - *Mitigation*: Profiling, optimization, optional features

### Organizational Risks
- **Resource Availability**: May lack time/people for full implementation
  - *Mitigation*: Phased approach, prioritize high-impact items

- **Adoption**: Users may resist upgrading
  - *Mitigation*: Clear value proposition, migration tools, support

---

## Recommendations

### Immediate Actions (This Week)
1. Fix `edit.sh` missing dependency (trivial)
2. Start logging system rewrite (high impact, easy)
3. Document current API (establish baseline)
4. Set up basic testing infrastructure

### Short-term Goals (Next Month)
1. Complete log.sh enhancement
2. Expand sys.sh utilities
3. Add named arguments to args.sh
4. Create documentation standard
5. Write migration guide

### Long-term Vision (Next Quarter)
1. Full feature implementation per roadmap
2. Comprehensive testing suite
3. Complete documentation
4. Community engagement for feedback
5. Release version 2.0 with all enhancements

---

## Conclusion

The std.sh library collection provides a solid foundation for advanced shell scripting with unique features like macro support and metaprogramming. However, there are significant opportunities to enhance usability, functionality, and developer experience.

**Key Takeaways:**
- **Highest Impact**: Logging system, argument parsing, module system
- **Easiest Wins**: sys.sh utilities, edit.sh fix, basic documentation
- **Most Complex**: Error handling (try-catch), module versioning, type system
- **Critical Path**: Foundation phase (log, args, sys) enables all other work

**Overall Assessment**:
The libraries are well-architected but under-featured. With focused effort following the proposed roadmap, std.sh could become a comprehensive, modern shell scripting framework that rivals libraries in higher-level languages while maintaining the simplicity and power of bash.

**Recommended Next Step**: Begin with Phase 1 (Foundation) focusing on log.sh and sys.sh enhancements, as these provide immediate value with minimal risk.
