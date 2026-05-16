# Appdata (Swift / iOS)

Drop-in **Live Users** SDK for native iOS. Your real users light up the
appdata globe, live and worldwide — with **no location permission**, no
cookies, and no PII unless you explicitly pass an avatar.

## Install

**Swift Package Manager** (Xcode → File → Add Package Dependencies):

```
https://github.com/rossark0/appdata-swift
```

or in `Package.swift`:

```swift
.package(url: "https://github.com/rossark0/appdata-swift", from: "0.1.0")
```

## Use

```swift
import Appdata

// SwiftUI
@main
struct MyApp: App {
    init() { Appdata.start(key: "pk_…") }
    var body: some Scene { WindowGroup { ContentView() } }
}

// or UIKit
func application(_ app: UIApplication,
                 didFinishLaunchingWithOptions _: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
    Appdata.start(key: "pk_…")
    return true
}
```

That's the whole required integration. The SDK creates an anonymous id,
auto-reads your app version, then heartbeats every 60s **only while the
app is foregrounded** (it pauses on resign-active and resumes on
become-active).

Optional:

```swift
Appdata.screen("Paywall")                        // when the screen changes
Appdata.identify(avatarUrl: user.photoURL)       // logged-in user, with consent
Appdata.reset()                                  // back to anonymous (logout)
```

## What's sent

`{ key, anonId, platform:"ios", appVersion?, screen?, avatarUrl? }` to
`POST <host>/api/ingest/presence`. Country/city are derived **server-side
from the request IP and the IP is discarded** — the SDK never sends or
sees a location, and never triggers a location-permission prompt.

`appVersion` is read automatically from `CFBundleShortVersionString`
(override via `Appdata.start(key:appVersion:host:)`). Pings are
fire-and-forget and never throw into your app.

## Privacy & consent

**You are the data controller for your end-users.** The SDK is anonymous
by default — no IP, location, cookies, or device id ever leave the
device, and it triggers **no location-permission prompt** (country is
derived server-side from the request IP, which is then discarded). The
`anonId` lives in `UserDefaults`, so it resets on uninstall — no
cross-reinstall tracking.

If you call `identify`:

- pass `avatarUrl` **only with the user's consent**;
- **never** pass emails, names, or other PII in any field;
- gate `Appdata.start` behind your own consent flow where your
  jurisdiction requires it.

The `pk_…` key is **public by design** (like a Segment/PostHog write
key): write-only presence for one app, no read access, no secrets.

Full wire spec: [`../LIVE-USERS-CONTRACT.md`](../LIVE-USERS-CONTRACT.md).
