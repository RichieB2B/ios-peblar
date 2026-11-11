# Pull-to-refresh across data views — design

Date: 2026-11-11
Status: approved scope, pending doc approval

## Intent and why

Charger data in PeblarControl is fetched once when a view appears (`.task { await load() }`),
with timer polling only on Dashboard and Meter. Users who want current data on any other view
must leave and re-enter it. Pull-to-refresh gives every data-backed screen an explicit,
discoverable "fetch now" gesture, matching the toolbar refresh button the Dashboard already has.

## Scope

Add SwiftUI `.refreshable` to every view that loads charger data — 15 views:

Read-only / data views:
1. DashboardView → existing `refresh()`
2. MeterView → `load()`
3. SystemStatusView → `load()`
4. HealthView → `load()`
5. EVInterfaceView → `load()`
6. SessionHistoryView → `loadHistory()`
7. SystemInfoView → `load()`
8. VersionsView → `load()`
9. RFIDTokensView → `load()` (tokens list only, not the add-token form)

Settings/control screens with editable fields (owner explicitly put these in scope):
10. NetworkView → `load()`
11. ModbusView → `load()`
12. RESTAPIView → `load()`
13. UserConfigView → same logic as its existing `.task`
14. EVControlView → `load()`
15. SmartChargingView → `loadCurrentModeFromCharger()`

Out of scope (no charger fetch or live-stream driven): ConnectView, SupportView,
ContentView menu, UpdateView (WebSocket progress), PeblarWebView (WKWebView).

## Goals

- Pull gesture shows the native spinner while the existing loader runs, then ends.
- Reuse each view's current loader unchanged: demo-mode guards, error banners, and
  state merging all behave exactly as on first load.

## Non-goals

- No new abstraction (no shared ViewModifier or refresh registry).
- No changes to timer polling, WebSockets, or the Dashboard toolbar refresh.
- No new "last updated" chrome on views that lack it.

## Anti-goals

- Pull-to-refresh must not break mid-edit state on settings forms beyond an intentional
  re-sync: pulling is an explicit user request to refetch, so reloading fields from the
  charger is correct; silently refreshing without the gesture must not be introduced.

## Constraints

- iOS 17 deployment target → `.refreshable` works on List, Form, and ScrollView (Dashboard).
- Docs-only until implementation: this is app code, so the implementation must bump
  `CURRENT_PROJECT_VERSION` (all four app/widget occurrences in `project.pbxproj`).
- Existing tests must keep passing; run the suite on iPhone 18 Pro Max, iOS 27.2.

## Approaches considered

- **A. Plain `.refreshable` per view (chosen).** One line per view wired to the existing
  loader. Smallest diff, matches the codebase's plain per-view SwiftUI style; demo-mode
  and error handling come for free. Concurrent timer poll is harmless (idempotent fetch).
- B. Shared `ViewModifier` centralising refresh policy — rejected: abstraction layer for
  logic already handled per-view; thin bodies wouldn't pay for the indirection.
- C. Refresh registry on `AppEnvironment` — rejected: fights the view-local loader pattern.

## Decided

- Settings forms included (owner's call); refresh re-syncs their fields from the charger.
- No special handling on Dashboard/Meter where the timer also polls.

## Left to the builder

- Exact `.refreshable` placement per view (on the outermost scrollable container).
- Whether a guard against re-entrant loads is needed where a loader already guards itself.
