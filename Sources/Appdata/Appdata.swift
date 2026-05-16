//
//  Appdata.swift
//  appdata Live Users SDK — Swift / iOS.
//
//  One start call. The SDK then heartbeats the appdata ingest endpoint
//  every 60s while the app is foregrounded, so your real users light up
//  the appdata globe live. No location permission (geo is derived
//  server-side from IP and discarded), no PII unless you pass an avatar.
//
//      import Appdata
//      Appdata.start(key: "pk_…")              // in App.init() / didFinishLaunching
//      Appdata.screen("Paywall")               // optional, when it changes
//      Appdata.identify(avatarUrl: url)        // optional, logged-in users
//      Appdata.reset()                         // optional, on logout
//

import Foundation
#if canImport(UIKit)
import UIKit
#endif

public final class Appdata {

    // The appdata production origin. Override via Appdata.start(host:).
    private static let defaultHost = "https://tryappdata.com"
    private static let heartbeat: TimeInterval = 60
    private static let storageKey = "appdata_anon"

    public static let shared = Appdata()

    private var key: String?
    private var host = Appdata.defaultHost
    private var appVersion: String?
    private var anonId: String = ""
    private var screenName: String?
    private var avatarUrl: String?
    private var timer: Timer?
    private var started = false

    private init() {}

    // MARK: - Public API

    public static func start(key: String,
                             appVersion: String? = nil,
                             host: String? = nil) {
        shared.start(key: key, appVersion: appVersion, host: host)
    }

    /// Call when the visible screen changes — founders see this verbatim.
    public static func screen(_ name: String) { shared.screen(name) }

    /// Attach a logged-in user's avatar. Pass only with user consent.
    public static func identify(id: String? = nil, avatarUrl: String? = nil) {
        shared.identify(avatarUrl: avatarUrl)
    }

    /// Back to anonymous (e.g. on logout).
    public static func reset() { shared.reset() }

    // MARK: - Implementation

    private func start(key: String, appVersion: String?, host: String?) {
        guard !started, !key.isEmpty else { return }
        self.key = key
        self.host = (host ?? Appdata.defaultHost)
            .replacingOccurrences(of: "/+$", with: "", options: .regularExpression)
        self.appVersion = appVersion
            ?? Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
        self.started = true

        resolveAnonId()

        // App-lifecycle pause/resume is iOS-only (UIKit). On other Swift
        // platforms the heartbeat simply runs unpaused — the SDK still works.
        #if canImport(UIKit)
        let nc = NotificationCenter.default
        nc.addObserver(self,
                       selector: #selector(didBecomeActive),
                       name: UIApplication.didBecomeActiveNotification,
                       object: nil)
        nc.addObserver(self,
                       selector: #selector(willResignActive),
                       name: UIApplication.willResignActiveNotification,
                       object: nil)
        #endif

        beat()
        startTimer()
    }

    private func screen(_ name: String) {
        screenName = name
        beat()
    }

    private func identify(avatarUrl: String?) {
        if let a = avatarUrl, a.hasPrefix("https://") {
            self.avatarUrl = a
        }
        beat()
    }

    private func reset() {
        avatarUrl = nil
        beat()
    }

    @objc private func didBecomeActive() {
        beat()
        startTimer()
    }

    @objc private func willResignActive() {
        stopTimer()
    }

    private func startTimer() {
        guard timer == nil else { return }
        let t = Timer.scheduledTimer(withTimeInterval: Appdata.heartbeat,
                                     repeats: true) { [weak self] _ in
            self?.beat()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func resolveAnonId() {
        let defaults = UserDefaults.standard
        if let existing = defaults.string(forKey: Appdata.storageKey),
           !existing.isEmpty {
            anonId = existing
            return
        }
        // UUID in UserDefaults (not Keychain) so it resets on uninstall —
        // stays anonymous, no cross-reinstall tracking.
        anonId = UUID().uuidString.lowercased()
        defaults.set(anonId, forKey: Appdata.storageKey)
    }

    private func beat() {
        guard let key = key, !anonId.isEmpty,
              let url = URL(string: "\(host)/api/ingest/presence") else { return }

        var body: [String: String] = [
            "key": key,
            "anonId": anonId,
            "platform": "ios"
        ]
        if let v = appVersion { body["appVersion"] = v }
        if let s = screenName { body["screen"] = s }
        if let a = avatarUrl { body["avatarUrl"] = a }

        guard let payload = try? JSONSerialization.data(withJSONObject: body) else {
            return
        }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = payload
        // Fire-and-forget; a presence ping must never affect the host app.
        URLSession.shared.dataTask(with: req).resume()
    }
}
