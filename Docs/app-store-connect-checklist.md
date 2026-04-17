# Control my Peblar → App Store Connect checklist

Short mapping from **this app’s behavior** to what you must complete in [App Store Connect](https://appstoreconnect.apple.com). Full field reference: [Required, localizable, and editable properties](https://developer.apple.com/help/app-store-connect/reference/app-information/required-localizable-and-editable-properties).

Tick items in ASC when you ship; this file is not a substitute for ASC validation.

---

## Feature → disclosure / review

| What the app does | ASC / review angle |
|-------------------|-------------------|
| **Local network** — discovers chargers (Bonjour `_http._tcp`) and talks to a user-entered host on the LAN | **Privacy** (“Local Network” if listed); ensure **purpose strings** in the binary match reality (`NSLocalNetworkUsageDescription`, `NSBonjourServices` in `Info.plist`). Review may ask how the app uses LAN access. |
| **HTTP to the charger** — `http://{host}/api/v1/` (not HTTPS to the device) | **App Transport Security** / encryption: declare accurately in **export compliance** when uploading the build. Cleartext HTTP to a local appliance is common; answer ASC encryption questions truthfully. |
| **Keychain** — stores charger host + password (shared with widget via App Group) | **App Privacy** questionnaire: typically **not** “data collected” for Apple’s purposes if credentials stay on-device and are not sent to *your* servers. If you add analytics/cloud sync later, revisit. |
| **Widget extension** — reads same keychain, logs into charger API on a schedule | Same as above; widget is part of the same app experience. **Screenshots** can include widget if you promote it. |
| **Background refresh** — `BGAppRefreshTask` to reload widget timelines | No extra ASC checkbox beyond accurate **Privacy** / capability use; be consistent if asked in review notes. |
| **App Intents** — e.g. refresh widget, smart charging shortcuts | Mention **Siri & Shortcuts** / intents in **Review notes** if reviewers need test steps. |
| **In-app browser** — Peblar web UI sheet | If it loads arbitrary URLs, note **user-configured** destination in review notes; no extra ASC “website” field beyond normal **Support URL** for *your* product. |
| **WebSocket** — live network status from charger | Same LAN/API story as REST; no separate ASC field. |

---

## Must fill in ASC (typical iOS app, this product)

### App record (shared)

- [ ] **Name**, **Subtitle** (if used), **Primary language**
- [ ] **Bundle ID** — must match the main app target (`com.peblarcontrol`) and widget extension (`com.peblarcontrol.widgets`) in Xcode
- [ ] **SKU** (internal, unique)
- [ ] **Primary category** (e.g. Utilities or Lifestyle — pick what fits)
- [ ] **Content rights** / **Age rating** wizard (complete honestly)
- [ ] **App Privacy** — data types, linked to user, tracking, etc. (align with on-device keychain + LAN-only charger comms unless you add servers)
- [ ] **Privacy Policy URL** — required if the privacy form indicates collection or if Apple expects one for your answers; use a real URL you control

### iOS version (per release)

- [ ] **Screenshots** (required sizes for iPhone; iPad if universal)
- [ ] **Version number** — should align with marketing version (`MARKETING_VERSION` / `CFBundleShortVersionString`)
- [ ] **Copyright**
- [ ] **Support URL** (required for the platform table in Apple’s reference)
- [ ] **Build** — upload from Xcode / CI and select in ASC (`CFBundleVersion` must increase each upload)
- [ ] **What’s New** (required for **updates**, per Apple’s table)
- [ ] **App Review information** — contact, phone, demo account if login needed (charger is user’s hardware; explain in **notes** that testing requires a Peblar on the local network or describe your test setup)

### Upload / compliance

- [ ] **Export compliance** (encryption) for each build
- [ ] **Sign in with Apple** — N/A unless added later
- [ ] **IAP / subscriptions** — N/A unless added later (then extra ASC sections apply)

### Regional / optional (only if applicable)

- [ ] **Korea / China / Vietnam** fields if you distribute there (see Apple’s tables)
- [ ] **Digital Services Act** / trader status if applicable (EU)
- [ ] **Accessibility** nutrition labels / URLs if you complete that section

---

## Repo vs ASC

| In repo | In ASC |
|--------|--------|
| `PRODUCT_BUNDLE_IDENTIFIER`, version/build | Must match selected app + build |
| `Info.plist` usage descriptions | Wording should match what you tell users / privacy |
| No `PrivacyInfo.xcprivacy` in repo (as of this checklist) | Add file in Xcode if Apple’s required-reason API list applies; **App Privacy** in ASC is still separate |

---

## Suggested **Review notes** snippet (adapt)

> Control my Peblar manages a Peblar EV charger on the **local network**. The user enters the charger IP/hostname and password. The app uses **local network** and **Bonjour** only to discover/connect to the charger. Data goes to the user’s charger over **HTTP** on the LAN, not to our servers. **Widgets** use the same credentials from the keychain (App Group) to refresh status. Testing: [describe your Peblar test device / network or TestFlight tester setup].

---

*Last updated from codebase scan: Control my Peblar iOS app + widget extension.*
