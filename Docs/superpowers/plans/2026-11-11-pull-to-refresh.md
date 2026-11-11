# Pull-to-Refresh Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add SwiftUI `.refreshable` pull-to-refresh to the 15 charger-data-backed views, each wired to its existing loader.

**Architecture:** Approach A from the spec — one plain `.refreshable` modifier per view, no shared abstraction. Each closure calls the view's existing `load()`/`refresh()`-style function unchanged, so demo-mode guards, error banners, and state merging behave exactly as on first load.

**Tech Stack:** SwiftUI (iOS 17 deployment target), XCUITest (demo-mode smoke tests), xcodebuild.

**Spec:** `Docs/superpowers/specs/2026-11-11-pull-to-refresh-design.md`

## Global Constraints

- Deployment target stays `IPHONEOS_DEPLOYMENT_TARGET = 17.0`; `.refreshable` is natively available on List, Form, and ScrollView.
- Tests run on **iPhone 18 Pro Max, iOS 27.2**: `xcodebuild test -scheme PeblarControl -destination 'platform=iOS Simulator,name=iPhone 18 Pro Max,OS=27.2' CODE_SIGNING_ALLOWED=NO`
- Build check between tasks: `xcodebuild build -project PeblarControl.xcodeproj -scheme PeblarControl -destination 'platform=iOS Simulator,name=iPhone 18 Pro Max,OS=27.2' CODE_SIGNING_ALLOWED=NO` (expect `** BUILD SUCCEEDED **`).
- `CURRENT_PROJECT_VERSION` goes 107 → **108** in exactly the four app/widget occurrences in `PeblarControl.xcodeproj/project.pbxproj` (final task); the four test-target occurrences (`= 6`) stay untouched. `MARKETING_VERSION` unchanged.
- Do not touch timer polling, WebSockets, or the Dashboard toolbar refresh button.
- Commit messages: short imperative, matching repo history (e.g. "Add pull-to-refresh to monitoring views").

### Testing approach (honest scope)

`.refreshable` attachment carries no new logic, so unit-level red-green isn't achievable without inventing test-only product behavior (a spec non-goal). Verification is: (1) full existing suite keeps passing, (2) Task 5 adds demo-mode UI smoke tests that swipe down on representative screens and assert the screens survive the new code path, (3) Task 6 runs the whole suite on the mandated simulator. Final per-screen gesture confirmation is a manual checklist (Task 6 Step 5) since XCUITest cannot distinguish a pull-triggered refresh from demo timer ticks.

## Review Focus

Behaviors no task's automated test fully proves — review each diff with these in mind:

1. **Pull while auto-poll is in flight** (Dashboard, Meter): both call the same idempotent loader; a reasonable person expects the spinner to end and the toolbar timestamp to update — never a stuck spinner or interleaved-state crash.
2. **Pull while disconnected or in demo mode**: every loader guards (`apiClient == nil` / `isDemoMode`) and returns early; the refresh control must still dismiss (the `.refreshable` closure must always return).
3. **Pull mid-edit on settings forms** (User Config, Modbus, REST API, Smart Charging, EV Control): fields re-sync from the charger — intended — but must not corrupt local `@State` beyond that resync, and nothing may refresh without the gesture.
4. **Session History with a non-default filter**: pull must reload honoring the currently selected range state, exactly like the initial `.task`.
5. **Dashboard ScrollView + `.navigationBarTitleDisplayMode(.large)`**: the gesture must work on a `ScrollView` (iOS 16+), not only on List/Form — verify placement is on the `ScrollView` itself.

---

### Task 1: Dashboard and Meter (the two auto-polling views)

**Files:**
- Modify: `PeblarControl/Views/Dashboard/DashboardView.swift` (modifier chain after the `ScrollView` closing brace, ~line 101)
- Modify: `PeblarControl/Views/Monitoring/MeterView.swift` (modifier chain before the existing `.task`, ~line 74)

**Interfaces:**
- Consumes: `DashboardView.refresh() async`, `MeterView.load() async` (both private, existing).
- Produces: nothing new for later tasks.

- [ ] **Step 1: Add `.refreshable` to `DashboardView`**

On the `ScrollView`'s modifier chain (add immediately before `.sheet(isPresented: $showWebInterface)`), since the root is a `ScrollView` (Review Focus 5):

```swift
.refreshable {
    await refresh()
}
```

- [ ] **Step 2: Add `.refreshable` to `MeterView`**

Immediately before the existing `.task {` in the outer `Group`'s chain:

```swift
.refreshable {
    await load()
}
```

- [ ] **Step 3: Build**

Run the Global Constraints build command. Expected: `** BUILD SUCCEEDED **`.

- [ ] **Step 4: Commit**

```bash
git add PeblarControl/Views/Dashboard/DashboardView.swift PeblarControl/Views/Monitoring/MeterView.swift
git commit -m "Add pull-to-refresh to dashboard and meter views"
```

---

### Task 2: Monitoring and Control views

**Files:**
- Modify: `PeblarControl/Views/Monitoring/SystemStatusView.swift` (before `.task { await load() }`, ~line 118)
- Modify: `PeblarControl/Views/Monitoring/HealthView.swift` (before `.task { await load() }`, ~line 42)
- Modify: `PeblarControl/Views/Monitoring/EVInterfaceView.swift` (before `.task { await load() }`, ~line 57)
- Modify: `PeblarControl/Views/Control/EVControlView.swift` (before `.task { await load() }`, ~line 125)
- Modify: `PeblarControl/Views/Control/SmartChargingView.swift` (before `.task(id: appEnv.isConnected)`, ~line 117)

**Interfaces:**
- Consumes: each view's existing private `load() async`; `SmartChargingView.loadCurrentModeFromCharger() async`.
- Produces: nothing new for later tasks.

- [ ] **Step 1: Add `.refreshable` to the four `load()`-based views**

One insertion per file, immediately before that view's existing `.task` modifier:

```swift
.refreshable {
    await load()
}
```

- [ ] **Step 2: Add `.refreshable` to `SmartChargingView`**

Same position; its loader is the mode loader used by the `.task(id:)`:

```swift
.refreshable {
    await loadCurrentModeFromCharger()
}
```

- [ ] **Step 3: Build** — expect `** BUILD SUCCEEDED **`.

- [ ] **Step 4: Commit**

```bash
git add PeblarControl/Views/Monitoring/SystemStatusView.swift PeblarControl/Views/Monitoring/HealthView.swift PeblarControl/Views/Monitoring/EVInterfaceView.swift PeblarControl/Views/Control/EVControlView.swift PeblarControl/Views/Control/SmartChargingView.swift
git commit -m "Add pull-to-refresh to monitoring and control views"
```

---

### Task 3: Session History and RFID Tokens (multi-statement loaders)

**Files:**
- Modify: `PeblarControl/Views/Dashboard/SessionHistoryView.swift` (before `.task {`, ~line 142)
- Modify: `PeblarControl/Views/Settings/RFIDTokensView.swift` (before `.task {`, ~line 89)

**Interfaces:**
- Consumes: `SessionHistoryView.loadHistory() async`; `AppEnvironment.refreshUserConfig() async`, `RFIDTokensView.load() async`.
- Produces: nothing new for later tasks.

- [ ] **Step 1: Add `.refreshable` to `SessionHistoryView`**

```swift
.refreshable {
    await loadHistory()
}
```

`loadHistory()` already reads the currently selected time-range `@State` (Review Focus 4) — pass nothing extra.

- [ ] **Step 2: Add `.refreshable` to `RFIDTokensView`**

Mirror the exact two-step body of its `.task`, same position:

```swift
.refreshable {
    await appEnv.refreshUserConfig()
    await load()
}
```

- [ ] **Step 3: Build** — expect `** BUILD SUCCEEDED **`.

- [ ] **Step 4: Commit**

```bash
git add PeblarControl/Views/Dashboard/SessionHistoryView.swift PeblarControl/Views/Settings/RFIDTokensView.swift
git commit -m "Add pull-to-refresh to session history and RFID token views"
```

---

### Task 4: Settings screens (including UserConfig extraction)

**Files:**
- Modify: `PeblarControl/Views/Settings/NetworkView.swift` (before `.task { await load() }`, ~line 183)
- Modify: `PeblarControl/Views/Settings/ModbusView.swift` (before `.task { await load() }`, ~line 76)
- Modify: `PeblarControl/Views/Settings/RESTAPIView.swift` (before `.task { await load() }`, ~line 123)
- Modify: `PeblarControl/Views/Settings/SystemInfoView.swift` (before `.task { await load() }`, ~line 153)
- Modify: `PeblarControl/Views/Settings/VersionsView.swift` (before `.task { await load() }`, ~line 74)
- Modify: `PeblarControl/Views/Settings/UserConfigView.swift` (`.task` body ~line 261)

**Interfaces:**
- Consumes: each view's existing private `load() async`.
- Produces: `UserConfigView.reload() async` (private; only used within this file).

- [ ] **Step 1: Add `.refreshable { await load() }` to the five `load()`-based views**

NetworkView, ModbusView, RESTAPIView, SystemInfoView, VersionsView — same pattern and position as Task 2. (NetworkView shows read-only status; pulling re-fetches it, no edit-state concern. Modbus/REST-API follow Review Focus 3.)

- [ ] **Step 2: Extract `reload()` in `UserConfigView` and use it in both places**

Move the existing `.task` body (~4 lines: `await appEnv.refreshUserConfig()`, charge-limit clamp into `chargeLimitAmps`, `syncHouseholdPowerLimitKwFromConfig()`) verbatim into `private func reload() async`; then:

```swift
.task {
    await reload()
}
.refreshable {
    await reload()
}
```

- [ ] **Step 3: Build** — expect `** BUILD SUCCEEDED **`.

- [ ] **Step 4: Commit**

```bash
git add PeblarControl/Views/Settings/
git commit -m "Add pull-to-refresh to settings screens"
```

---

### Task 5: Demo-mode pull smoke tests

**Files:**
- Modify: `PeblarControlUITests/PeblarControlUITests.swift` (append before the `launchInDemoMode` helper)

**Interfaces:**
- Consumes: existing `launchInDemoMode() -> XCUIApplication` pattern.
- Produces: no production-code interface.

- [ ] **Step 1: Add the smoke tests**

Each: reach the screen via the same navigation as existing tests, `app.swipeDown()`, then assert the screen's key element still exists (the pull exercises the new `.refreshable` path through the demo guards — Review Focus 2). Add four tests named:
`testDashboardPullToRefreshKeepsDashboard`, `testUserConfigurationPullToRefreshKeepsForm`, `testEVInterfaceControlPullToRefreshKeepsScreen`, `testVersionsPullToRefreshKeepsVersions` (last one: Settings → Versions, if no such menu entry exists, navigate to the closest existing settings screen reached in current tests and assert its navigation bar). Assertions follow existing style, e.g. `XCTAssertTrue(app.navigationBars["User Configuration"].waitForExistence(timeout: 5))` after the swipe, plus one screen-content assertion (e.g. `app.staticTexts` existence for a known label).

- [ ] **Step 2: Run the new tests**

Run: `xcodebuild test -scheme PeblarControl -only-testing:PeblarControlUITests -destination 'platform=iOS Simulator,name=iPhone 18 Pro Max,OS=27.2' CODE_SIGNING_ALLOWED=NO`
Expected: all UITests PASS (they can only fail if the new path crashes, hangs the spinner, or breaks the screen).

- [ ] **Step 3: Commit**

```bash
git add PeblarControlUITests/PeblarControlUITests.swift
git commit -m "Add demo-mode pull-to-refresh smoke tests"
```

---

### Task 6: Build number bump and full verification

**Files:**
- Modify: `PeblarControl.xcodeproj/project.pbxproj` (`CURRENT_PROJECT_VERSION` at ~lines 806, 892, 916, 939: all currently `107`)

**Interfaces:**
- Consumes: everything above.
- Produces: shippable build 108.

- [ ] **Step 1: Bump `CURRENT_PROJECT_VERSION` 107 → 108**

Change only the four app/widget occurrences (currently `107`); the test-target occurrences (`= 6`) stay. Verify:

Run: `rg -n "CURRENT_PROJECT_VERSION" PeblarControl.xcodeproj/project.pbxproj`
Expected: four `108`, four `6`, no `107`.

- [ ] **Step 2: Full test suite**

Run the Global Constraints test command. Expected: `** TEST SUCCEEDED **`, 0 failed (baseline was 53 passed + the 4 new smoke tests).

- [ ] **Step 3: Commit**

```bash
git add PeblarControl.xcodeproj/project.pbxproj
git commit -m "Bump build number to 108"
```

- [ ] **Step 4: Manual gesture checklist (owner)**

On a simulator or device, pull down on: Dashboard, Meter, System Status, Health, EV Interface, Session History, System Info, Versions, RFID Tokens, Network, Modbus, REST API, User Configuration, EV Control, Smart Charging — each shows the native spinner, reloads, and dismisses it (including in demo mode and while disconnected).
