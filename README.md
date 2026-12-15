# EV Charge-R

A native SwiftUI iOS companion app for **Peblar** EV chargers. It monitors and
controls the charger over your local network — no cloud service: discovery via
Bonjour, data via the charger's HTTP API and WebSocket, all LAN-only.

- Live dashboard: total and per-phase power, session energy, charging status
- Smart charging modes (including Custom Solar) with instant-save controls
- EV interface: charge toggle, current limit, cable lock control
- Session history, RFID tag management, network configuration, firmware update monitoring
- Home-screen widgets (small, medium, large) and App Intents / Siri Shortcuts
- Demo mode with synthetic data; English and Dutch localization

More info: [peblarcontrol.com](https://peblarcontrol.com) · Support:
help@peblarcontrol.com

## Requirements

- iOS 17.0 or later
- A Peblar charger reachable from the device's network

## Building and testing

Open `PeblarControl.xcodeproj` in Xcode and run the `PeblarControl` scheme.
Set your own development team in the project settings for device runs.

The test suite runs on a simulator:

```bash
xcodebuild test -scheme PeblarControl \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro Max,OS=27.2' \
  CODE_SIGNING_ALLOWED=NO
```

## License

Copyright 2026 Richard van den Berg. Licensed under the Apache License,
Version 2.0 — see [LICENSE](LICENSE).

### Third-party notices

- `Docs/ui/` contains a vendored copy of the Peblar charger's own bundled web
  UI, kept as reference material and as a regression fixture for localized
  strings. It is **not** part of this project's licensed code; all rights
  remain with Peblar / Prodrive Technologies.
- SF Symbols and the iOS SDK are Apple materials, used under their respective
  terms.
- This license grants no trademark rights. "Peblar" is a trademark of its
  respective owner and is used here descriptively; the app's product name is
  EV Charge-R.
