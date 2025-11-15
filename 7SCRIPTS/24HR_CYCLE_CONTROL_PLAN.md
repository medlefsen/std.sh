# 24-Hour Cycle Control Plan
## Comprehensive Testing & Monitoring Strategy
## Date: 2025-10-31

---

## Executive Summary

Prepare for **24-hour autonomous cycle control** by completing testing coverage, establishing monitoring, and creating automated validation routines for:

1. **Receptor Tickling System** (32 receptors - currently 0/32 tested)
2. **REST API** (5 endpoints - PHP server running on PID 46347)
3. **Symlat Triangle** (5 files - 100/100 health)
4. **Workflow Tracking** (process monitoring - operational)
5. **System Integration** (all components working together)

**Goal**: Achieve 100% test coverage and automated health monitoring before 24-hour cycle begins.

---

## Testing Coverage Gaps (Current State)

### 1. Receptor Tickling System ❌

**Status**: 0/32 receptors fully tested

**Current Coverage**:
- ✅ Basic functions tested (info, list, registry update)
- ✅ Spike detection working (2 patterns: ERROR, TIMEOUT)
- ❌ Only 2 receptors actually tickled (test30, selection_menu)
- ❌ 30 receptors untested
- ❌ No comprehensive receptor validation
- ❌ No automated test suite

**Gaps**:
```
Category Coverage:
  debian:    0/4 tested   (0%)
  drupal:    0/2 tested   (0%)
  zfs:       0/3 tested   (0%)
  remaster:  0/2 tested   (0%)
  test:      1/3 tested   (33%) ← only test30 tried
  utility:   0/3 tested   (0%)
  other:     1/15 tested  (7%)  ← only selection_menu tried
```

**Missing Tests**:
- Success pattern validation (exit 0 with output)
- Success-silent pattern validation (exit 0 without output)
- All strand distributions (only tested strand 7)
- Category-specific receptor behavior
- Real program execution (most point to /var/www/3src/src/vendor/4liod/)

### 2. REST API ⚠️

**Status**: PHP server running but endpoints not tested

**Current Coverage**:
- ✅ PHP server running (PID 46347, port 8080)
- ✅ API file created (receptor_api.php)
- ❌ No endpoint testing performed
- ❌ No spike detection validation via API
- ❌ No error handling verification
- ❌ No security testing
- ❌ No performance benchmarking

**Gaps**:
```
Endpoint Coverage:
  GET /                    → Not tested
  GET /api/receptors       → Not tested
  GET /api/receptor/{name} → Not tested
  POST /api/tickle/{name}  → Not tested
  GET /api/registry/update → Not tested
```

**Missing Tests**:
- CORS header validation
- JSON response format verification
- Error responses (404, 500, etc.)
- Timeout handling
- Security (command injection prevention)
- Concurrent request handling

### 3. Symlat Triangle ✅

**Status**: 100/100 health, basic testing complete

**Current Coverage**:
- ✅ Triangle health check (100/100)
- ✅ MN initialization (71→73)
- ✅ Magic Indentation (CC/MN comparison)
- ✅ Trust validation (insufficient iterations tested)
- ✅ Triangle status display
- ⚠️ Dispatch not tested (telesis, isosceles vertices)
- ⚠️ Orchestration not tested (coordinated operations)
- ❌ Loop prevention not tested (MN history)
- ❌ Collision detection not tested (_primed, ^powered)
- ❌ Prime pathway transformation not tested

**Gaps**:
```
Component Coverage:
  symlat.inc (MN library)   → 60% tested
  symlat.3src (root core)   → 70% tested
  symlating.3src (telesis)  → 10% tested (only help)
  symlate.3src (isosceles)  → 10% tested (only help)
  symlation.3src (orchestr) → 40% tested
```

**Missing Tests**:
- Dispatch to symlating (telesis operations)
- Dispatch to symlate (isosceles operations)
- Orchestrated version-management
- Full-sync orchestration
- Loop detection with repeated MN values
- Collision system validation

### 4. Workflow Tracking ⚠️

**Status**: Integration complete but monitoring not established

**Current Coverage**:
- ✅ workflow_tracker.3src created (450 lines)
- ✅ workflow_integration.inc created (250 lines)
- ✅ do_strand_wrapper.3src enhanced with workflow
- ⚠️ No processes tracked yet
- ❌ No timeline visualization
- ❌ No automated monitoring
- ❌ No 24-hour cycle tracking

**Gaps**:
- No active process registration
- No timeline analysis
- No workflow reports generated
- No 24-hour cycle database

---

## 24-Hour Cycle Requirements

### Monitoring Needs

**1. Process Health Monitoring**
- Check all critical processes every 5 minutes
- Detect crashes/hangs
- Auto-restart failed processes
- Log all state transitions

**2. Receptor Activity Tracking**
- Count receptor tickles per hour
- Track spike patterns over time
- Identify anomalies
- Generate hourly summaries

**3. System Resource Monitoring**
- CPU/memory usage trends
- Disk space consumption
- Network activity (API calls)
- Process count evolution

**4. Triangle Coherence Validation**
- MN stability tracking
- Trust score evolution
- Loop detection alerts
- Collision warnings

### Automation Requirements

**1. Automated Testing Suite**
- Run all 32 receptor tests every 6 hours
- Validate all 5 REST API endpoints every hour
- Check triangle health every 30 minutes
- Generate test reports automatically

**2. Self-Healing Mechanisms**
- Auto-restart crashed processes
- Clear stuck states
- Reset overflowing logs
- Revalidate registries

**3. Alerting System**
- Critical: Process crash, API down, triangle health <80
- Warning: Slow response, timeout spike, MN instability
- Info: Receptor activity, API usage, test completion

**4. Reporting Dashboard**
- Current system state (all green/yellow/red)
- Last 24h activity summary
- Trend analysis (improving/degrading)
- Next action recommendations

---

## Implementation Plan

### Phase 1: Complete Testing Coverage (4 hours)

#### Task 1.1: Receptor Comprehensive Testing
**Time**: 2 hours
**Goal**: Test all 32 receptors, generate coverage report

```bash
# Create automated receptor test suite
./CORE/test_all_receptors.3src --full-test --report

# Expected output:
# - Test all 32 receptors
# - Classify spike patterns
# - Generate category summaries
# - Create test_results.json
```

**Deliverables**:
- `test_all_receptors.3src` script
- `receptor_test_results.json` with all 32 results
- `RECEPTOR_TEST_COVERAGE_REPORT.md`

#### Task 1.2: REST API Testing
**Time**: 1 hour
**Goal**: Test all 5 endpoints, validate responses

```bash
# Create automated API test suite
./arc/test_receptor_api.sh --all-endpoints --validate

# Expected tests:
# - GET / (documentation)
# - GET /api/receptors (list all)
# - GET /api/receptor/test30 (specific info)
# - POST /api/tickle/dbug (tickle test)
# - GET /api/registry/update (refresh)
```

**Deliverables**:
- `test_receptor_api.sh` script
- `api_test_results.json` with all endpoint results
- `API_TEST_COVERAGE_REPORT.md`

#### Task 1.3: Symlat Triangle Testing
**Time**: 1 hour
**Goal**: Test dispatch, orchestration, loop prevention

```bash
# Create triangle test suite
./CORE/test_symlat_triangle.3src --comprehensive

# Expected tests:
# - Dispatch to symlating (telesis)
# - Dispatch to symlate (isosceles)
# - Orchestration (version-management)
# - Loop prevention (repeated MN values)
# - Collision detection (shared primes)
```

**Deliverables**:
- `test_symlat_triangle.3src` script
- `triangle_test_results.json`
- `SYMLAT_TRIANGLE_TEST_REPORT.md`

### Phase 2: Establish Monitoring (2 hours)

#### Task 2.1: Process Health Monitor
**Time**: 1 hour

```bash
# Create process health monitor
./CORE/monitor_24hr_cycle.3src --start-monitoring

# Monitors:
# - PHP API server (PID 46347)
# - do.3src receptor processes
# - Triangle vertex processes
# - Workflow tracking processes
```

**Features**:
- Check every 5 minutes
- Auto-restart on failure
- Log all transitions
- Alert on critical issues

**Deliverables**:
- `monitor_24hr_cycle.3src` daemon
- `~/.24hr_cycle/health_log.json`
- `~/.24hr_cycle/alerts.log`

#### Task 2.2: Activity Tracking Dashboard
**Time**: 1 hour

```bash
# Create activity dashboard
./CORE/cycle_dashboard.3src --live

# Displays:
# - Current system health (visual indicators)
# - Last hour activity summary
# - Active processes count
# - Recent alerts
# - Trending metrics
```

**Features**:
- Real-time updates (every 30s)
- Color-coded status (green/yellow/red)
- Historical trends
- Export to JSON/HTML

**Deliverables**:
- `cycle_dashboard.3src` script
- `~/.24hr_cycle/dashboard.json`
- `~/.24hr_cycle/dashboard.html`

### Phase 3: Automation & Self-Healing (2 hours)

#### Task 3.1: Automated Test Scheduler
**Time**: 1 hour

```bash
# Create test scheduler (cron-like)
./CORE/test_scheduler.3src --init

# Schedule:
# - Every 30 min: Triangle health check
# - Every 1 hour: REST API validation
# - Every 6 hours: Full receptor test suite
# - Every 24 hours: Comprehensive system audit
```

**Deliverables**:
- `test_scheduler.3src` daemon
- `~/.24hr_cycle/test_schedule.json`
- `~/.24hr_cycle/test_history.log`

#### Task 3.2: Self-Healing System
**Time**: 1 hour

```bash
# Create self-healing orchestrator
./CORE/self_healing.3src --enable

# Auto-fixes:
# - Restart crashed PHP server
# - Clear stuck receptor processes
# - Reset overflowing logs (>100MB)
# - Revalidate corrupted registries
# - Rebuild broken symlinks
```

**Deliverables**:
- `self_healing.3src` daemon
- `~/.24hr_cycle/healing_actions.log`
- `~/.24hr_cycle/recovery_stats.json`

### Phase 4: Documentation & Validation (1 hour)

#### Task 4.1: Create 24hr Cycle Runbook
**Time**: 30 minutes

**Contents**:
- System startup procedure
- Monitoring dashboard access
- Manual intervention procedures
- Emergency shutdown steps
- Common issues & fixes
- Log locations
- Contact escalation

**Deliverable**: `24HR_CYCLE_RUNBOOK.md`

#### Task 4.2: End-to-End Validation
**Time**: 30 minutes

```bash
# Run complete system validation
./CORE/validate_24hr_readiness.3src --full-check

# Validates:
# ✅ All tests passing
# ✅ All monitors running
# ✅ All dashboards accessible
# ✅ Self-healing operational
# ✅ Logs configured
# ✅ Alerts working
```

**Deliverable**: `24HR_READINESS_REPORT.md`

---

## Testing Strategy

### Receptor Testing Strategy

**Approach**: Progressive testing by category

**Phase A: Safe Receptors** (low risk)
```bash
# Test receptors that display info only (no mutations)
dbug, selection_menu, show_menu, tse
```

**Phase B: Utility Receptors** (medium risk)
```bash
# Test general utilities
testpath, tmuxloop
```

**Phase C: Category-Specific** (category validation)
```bash
# Test one receptor per category
debian:   iso_debian (Strand 4)
drupal:   drupal_deploy_symfony (Strand 1)
zfs:      zfs_encrypt (Strand 3)
remaster: remaster_step1_debian_puresystem (Strand 5)
test:     test30 (already tested, Strand 7)
```

**Phase D: Full Sweep** (all 32)
```bash
# Test remaining receptors
# Generate comprehensive report
# Classify all spike patterns
```

### API Testing Strategy

**Test Sequence**:

1. **Endpoint Availability**
   - Verify server responds (GET /)
   - Check response time (<100ms)
   - Validate JSON structure

2. **Read Operations**
   - GET /api/receptors (all receptors)
   - GET /api/receptor/dbug (specific info)
   - Validate JSON schema
   - Check data accuracy

3. **Write Operations**
   - POST /api/tickle/dbug (safe receptor)
   - Validate spike detection in response
   - Check timeout handling
   - Verify error responses

4. **Registry Management**
   - GET /api/registry/update
   - Verify registry refresh
   - Check backup creation
   - Validate receptor count changes

5. **Error Handling**
   - Invalid receptor name (404)
   - Malformed requests (400)
   - Server errors (500)
   - Timeout scenarios

### Triangle Testing Strategy

**Test Categories**:

1. **MN System**
   - MN change detection (71→73→79→83→89)
   - Loop prevention (repeat same MN)
   - Factorization accuracy (composite numbers)
   - Trust validation (various scores)

2. **Dispatch System**
   - Telesis dispatch (symlating vertex)
   - Isosceles dispatch (symlate vertex)
   - Invalid vertex handling
   - Argument passing

3. **Orchestration**
   - Version-management coordination
   - Full-sync operation
   - Health monitoring
   - Triangle status display

4. **Collision Detection**
   - _primed system (shared prime factors)
   - ^powered system (exponential relationships)
   - House of cards threshold
   - Warning generation

---

## Success Criteria

### Testing Coverage Goals

**Receptor System**: ✅ 100/100
- ✅ All 32 receptors tested
- ✅ All spike patterns validated (SUCCESS, SUCCESS_SILENT, ERROR, TIMEOUT)
- ✅ All categories tested (debian, drupal, zfs, remaster, test, utility)
- ✅ All strands validated (1-7)
- ✅ Comprehensive test report generated

**REST API**: ✅ 100/100
- ✅ All 5 endpoints tested
- ✅ Response schemas validated
- ✅ Error handling verified
- ✅ Security validated (command injection prevention)
- ✅ Performance benchmarked (<100ms average)

**Symlat Triangle**: ✅ 100/100
- ✅ All dispatch operations tested
- ✅ Orchestration validated
- ✅ Loop prevention verified
- ✅ Collision detection working
- ✅ Health monitoring operational

**Workflow Tracking**: ✅ 100/100
- ✅ Process registration tested
- ✅ Timeline generation validated
- ✅ Reports generated successfully
- ✅ Integration with receptor system verified

### Monitoring Goals

**Health Monitoring**: ✅ Operational
- ✅ All critical processes tracked
- ✅ Auto-restart on failure working
- ✅ Alert system functional
- ✅ 5-minute check interval maintained

**Activity Tracking**: ✅ Operational
- ✅ Dashboard accessible (live updates)
- ✅ Metrics collection working
- ✅ Trend analysis functional
- ✅ Export capabilities validated

**Automated Testing**: ✅ Scheduled
- ✅ 30-min triangle checks running
- ✅ 1-hour API validation running
- ✅ 6-hour receptor suite running
- ✅ 24-hour audit scheduled

**Self-Healing**: ✅ Enabled
- ✅ Crash recovery tested
- ✅ Log rotation working
- ✅ Registry validation automatic
- ✅ Healing actions logged

---

## Risk Mitigation

### Potential Issues

**1. Receptor Program Not Found**
- **Risk**: 127 exit code (program not found)
- **Mitigation**: Validate all receptor paths before 24hr cycle
- **Fallback**: Mark as "unavailable" in registry, skip during automated tests

**2. Infinite Loop Receptors**
- **Risk**: Receptor never exits (selection_menu behavior)
- **Mitigation**: 10-second timeout enforced
- **Fallback**: Classify as TIMEOUT, log for review

**3. API Server Crash**
- **Risk**: PHP server dies mid-cycle
- **Mitigation**: Monitor PID, auto-restart on failure
- **Fallback**: Alert immediately, manual restart procedure documented

**4. Disk Space Exhaustion**
- **Risk**: Logs fill disk during 24hr cycle
- **Mitigation**: Log rotation every 100MB, compress old logs
- **Fallback**: Alert at 90% disk usage, emergency cleanup script

**5. MN System Loop**
- **Risk**: Infinite loop in MN history tracking
- **Mitigation**: Loop detection via MN_HISTORY, prescience of non-existence
- **Fallback**: Loop breakout after 10 iterations, alert generation

**6. Triangle Vertex Missing**
- **Risk**: symlating/symlate file deleted/moved
- **Mitigation**: Health check validates all files exist
- **Fallback**: Alert immediately, refuse dispatch operations

---

## File Structure (New Files)

```
/home/cam/4liod/
├── 24HR_CYCLE_CONTROL_PLAN.md           # This document
├── 24HR_CYCLE_RUNBOOK.md                # ⏳ To create (operational procedures)
├── 24HR_READINESS_REPORT.md             # ⏳ To create (validation results)
│
├── CORE/
│   ├── test_all_receptors.3src          # ⏳ To create (comprehensive receptor tests)
│   ├── test_symlat_triangle.3src        # ⏳ To create (triangle test suite)
│   ├── monitor_24hr_cycle.3src          # ⏳ To create (health monitoring daemon)
│   ├── cycle_dashboard.3src             # ⏳ To create (live dashboard)
│   ├── test_scheduler.3src              # ⏳ To create (automated test scheduler)
│   ├── self_healing.3src                # ⏳ To create (self-healing orchestrator)
│   └── validate_24hr_readiness.3src     # ⏳ To create (readiness validator)
│
├── arc/
│   └── test_receptor_api.sh             # ⏳ To create (API test suite)
│
├── ~/.24hr_cycle/                       # ⏳ To create (cycle state directory)
│   ├── health_log.json                  # Process health history
│   ├── alerts.log                       # Alert history
│   ├── dashboard.json                   # Dashboard data
│   ├── dashboard.html                   # Web dashboard
│   ├── test_schedule.json               # Test schedule config
│   ├── test_history.log                 # Test execution history
│   ├── healing_actions.log              # Self-healing action log
│   ├── recovery_stats.json              # Recovery statistics
│   └── cycle_metrics.json               # 24hr cycle metrics
│
├── RECEPTOR_TEST_COVERAGE_REPORT.md     # ⏳ To create (receptor test results)
├── API_TEST_COVERAGE_REPORT.md          # ⏳ To create (API test results)
└── SYMLAT_TRIANGLE_TEST_REPORT.md       # ⏳ To create (triangle test results)
```

---

## Estimated Time to Readiness

| Phase | Tasks | Time | Priority |
|-------|-------|------|----------|
| Phase 1: Testing Coverage | 3 tasks | 4 hours | **HIGH** |
| Phase 2: Monitoring | 2 tasks | 2 hours | **HIGH** |
| Phase 3: Automation | 2 tasks | 2 hours | **MEDIUM** |
| Phase 4: Documentation | 2 tasks | 1 hour | **MEDIUM** |
| **TOTAL** | **9 tasks** | **9 hours** | |

**Recommended Approach**:
1. **Start immediately** with Phase 1 (testing coverage) - 4 hours
2. **Quick break**, then Phase 2 (monitoring) - 2 hours
3. **Optional**: Phase 3 & 4 if time permits (3 hours)
4. **Minimum viable**: Phases 1 & 2 (6 hours) gets system operational

---

## Next Immediate Actions

### Action 1: Test REST API (30 minutes)
**Why**: PHP server is already running (PID 46347), quick wins available

```bash
# Test all 5 endpoints manually
curl http://localhost:8080/                               # Documentation
curl http://localhost:8080/api/receptors                  # List all
curl http://localhost:8080/api/receptor/dbug              # Specific info
curl -X POST http://localhost:8080/api/tickle/dbug        # Tickle safe receptor
curl http://localhost:8080/api/registry/update            # Update registry
```

### Action 2: Create Receptor Test Suite (1 hour)
**Why**: Biggest gap (0/32 receptors tested), foundational for 24hr cycle

```bash
# Create automated test script
./CORE/test_all_receptors.3src --create-skeleton
# Then implement progressive testing (safe → utility → full)
```

### Action 3: Establish Basic Monitoring (30 minutes)
**Why**: Critical for autonomous operation, detects failures early

```bash
# Create minimal health monitor
./CORE/monitor_24hr_cycle.3src --minimal-setup
# Check: PHP server, receptor processes, triangle health
```

---

## Success Indicators (24hr Cycle Ready)

✅ **Testing**: All tests passing (receptors, API, triangle)
✅ **Monitoring**: Health checks running every 5 minutes
✅ **Dashboard**: Live status accessible and updating
✅ **Automation**: Scheduled tests executing automatically
✅ **Self-Healing**: Auto-restart working on simulated failure
✅ **Documentation**: Runbook complete, procedures documented
✅ **Validation**: End-to-end validation passing

**When all ✅**: System is ready for 24-hour autonomous cycle control

---

*"A system without tests is a system without trust.*
*A system without monitoring is a system without awareness.*
*A 24-hour cycle requires both: test everything, monitor continuously."*

— 24hr Cycle Control Philosophy, 2025-10-31

╔═══════════════════════════════════════════════════════════════════════════════╗
║           24-HOUR CYCLE CONTROL PLAN COMPLETE                                 ║
║           9 Tasks | 9 Hours Estimated | Ready for Implementation              ║
║           Priority: Complete Phases 1 & 2 (6 hours) for Minimal Viability     ║
╚═══════════════════════════════════════════════════════════════════════════════╝
