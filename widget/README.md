# Trading212 Notification Center Widget (macOS)

A standalone macOS Notification Center widget that displays Trading212 account
info. This folder is independent of the Node.js tray app in the rest of the
repository; they do not share credentials or code.

## What's in here

- `T212Companion/` — a minimal SwiftUI host app used only to enter your
  Trading212 API credentials, which are stored in the macOS Keychain.
- `T212WidgetExtension/` — the WidgetKit extension that renders the small
  and medium widget sizes in Notification Center.
- `Shared/` — types, API client, and Keychain helper compiled into both
  targets.
- `project.yml` — [XcodeGen](https://github.com/yonaskolb/XcodeGen) spec
  used to generate the Xcode project. The `.xcodeproj` is **not** checked in.

## Requirements

- macOS 14 (Sonoma) or newer — both build host and runtime target.
- Xcode 15 or newer.
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`.

## Build & install

```sh
cd widget
xcodegen generate
open T212Widget.xcodeproj
```

In Xcode:

1. Select the `T212Companion` scheme.
2. Set your Apple Developer team under _Signing & Capabilities_ for both
   targets (the extension inherits automatic signing).
3. Run (⌘R). The companion app will open.
4. Paste your Trading212 API key and secret, press **Save**.
5. Open Notification Center → **Edit Widgets** → add **Trading212**.

The companion app only exists to host the extension and to collect
credentials; you can quit it after saving. The widget refreshes itself.

## Refresh behaviour

WidgetKit enforces a system-wide refresh budget. The provider requests a
refresh every 15 minutes; the OS may stretch that further. This is
unavoidable for widget extensions and differs from the tray app's
30-second polling cadence.

## Credentials

- Stored in the login Keychain under service
  `com.michqo.t212.companion`, account `t212-credentials`.
- Never written to disk outside the Keychain.
- Not shared with the Node.js tray app.
- Remove them from the companion app with the **Clear** button, or via
  _Keychain Access.app_.

## Troubleshooting

- **Widget shows "No credentials set"** — open the companion app and save
  your API key/secret.
- **"Invalid API key or secret"** — the companion app's _Test Connection_
  button hits the same endpoint and will give you a clearer error.
- **Widget doesn't update** — WidgetKit refresh budget; trigger a reload
  by pressing _Save_ or _Test Connection_ in the companion app.
