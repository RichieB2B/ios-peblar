# Agent notes

## Build number (`CURRENT_PROJECT_VERSION`) — mandatory on every code change

Whenever you change **application code or iOS app configuration** (Swift under `PeblarControl/` or
`Sources/`, app `Info.plist`, app/widget entitlements, `project.pbxproj` app settings, or assets that
ship in the app), you **must** increment `CURRENT_PROJECT_VERSION` in
`PeblarControl.xcodeproj/project.pbxproj`.

- Increment all **four** occurrences together: **PeblarControl** target and **PeblarWidgets**
  extension target, each for **Debug** and **Release**.
- `rg -n "CURRENT_PROJECT_VERSION" PeblarControl.xcodeproj/project.pbxproj` — the four app/widget
  values must all match the new number. The remaining occurrences belong to the unit/UITest targets
  and stay untouched.
- Use an integer that **never decreases** (App Store / TestFlight requirement).
- Do **not** bump for documentation-only or repo-only changes outside the app targets, unless asked.
- Bump `MARKETING_VERSION` only for a new user-facing version (e.g. 1.0 → 1.1), on both the
  PeblarControl and PeblarWidgets targets together.

`PeblarControl/Widgets/PeblarWidgetsInfo.plist` uses `$(CURRENT_PROJECT_VERSION)` and
`$(MARKETING_VERSION)`, so the PeblarWidgets target must define the same values as the main app or
App Store validation fails.

Check the current value before editing — do not assume it is the one you saw earlier in a session.

## Test simulator (`xcodebuild test`)

Run automated tests on **iPhone 18 Pro Max, iOS 27.2**:

```bash
xcodebuild test -scheme PeblarControl \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro Max,OS=27.2' \
  CODE_SIGNING_ALLOWED=NO
```

If that device is missing, fall back to any **iPhone** simulator on the **27.2** runtime
(`xcrun simctl list devices available 'iOS 27.2'`). Do not silently drop to an older device or
runtime. This does not change `IPHONEOS_DEPLOYMENT_TARGET`, which stays independent.

## Screenshot redaction (`peblarcontrol.com/*.png`)

To change the **AuthToken** hex on `peblarcontrol.com/screenshot-1.png`, use ImageMagick
(`/opt/homebrew/bin/magick`): erase rectangle + Arial annotate. Documented parameters, sampling
steps, and example command live in `Docs/peblarcontrol-screenshot-auth-token.md`.

## Commit trailers

When an LLM (AI assistant) contributes to a commit, always record it with a `Co-authored-by:`
trailer naming the LLM used, in the style already present in history:

```
Co-authored-by: Cursor <cursoragent@cursor.com>
```
