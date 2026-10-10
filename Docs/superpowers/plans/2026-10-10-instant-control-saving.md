# Instant Control Saving Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Remove confirmation buttons and save Smart Charging, EV Interface, and User Configuration changes directly from their controls.

**Architecture:** Keep each screen's existing request and feedback methods. Mode and toggle interactions invoke saves immediately; sliders invoke saves only when editing ends. Failed optimistic changes reload or reveal the charger-reported value.

**Tech Stack:** Swift, SwiftUI, XCTest/XCUITest

**Spec:** Approved conversation requirements from 2026-10-10.

## Global Constraints

- Sliders save once on finger release, with no additional delay.
- Relevant controls are disabled while their request is in flight.
- Existing success and error feedback remains visible.
- Increment all four app/widget `CURRENT_PROJECT_VERSION` values from 99 to 100; test target values remain 6.
- Verify on iPhone 18 Pro Max, iOS 27.0.

## Review Focus

- Slider drags must not issue intermediate requests.
- A failed save must restore the charger-reported value.
- Concurrent edits must not produce overlapping requests.
- Tapping the active Smart Charging mode must not send a request.
- The Custom Solar pencil must only open its editor.

---

### Task 1: Add interaction regression coverage

**Files:**
- Modify: `PeblarControlUITests/PeblarControlUITests.swift`

- [ ] Add UI coverage that enters Demo Mode and proves the three pages no longer expose Apply/Save confirmation buttons.
- [ ] Run the focused UI tests and confirm they fail against the current buttons.

### Task 2: Save directly from controls

**Files:**
- Modify: `PeblarControl/Views/Control/SmartChargingView.swift`
- Modify: `PeblarControl/Views/Control/EVControlView.swift`
- Modify: `PeblarControl/Views/Settings/UserConfigView.swift`

- [ ] Save a newly tapped Smart Charging mode immediately and remove Apply.
- [ ] Save EV slider values on editing end and EV toggle changes immediately; remove Apply.
- [ ] Save User Configuration sliders on editing end and remove both Save buttons.
- [ ] Restore server values after failed saves.
- [ ] Run focused UI coverage and confirm it passes.

### Task 3: Version and verify

**Files:**
- Modify: `PeblarControl.xcodeproj/project.pbxproj`

- [ ] Increment the four app/widget build values from 99 to 100.
- [ ] Confirm all app/widget values match and test values remain unchanged.
- [ ] Run the full mandated test command.
