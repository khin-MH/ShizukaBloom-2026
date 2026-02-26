//
//  AppPreferences.swift
//  Shizuka Bloom
//
//

import SwiftUI
import FirebaseAuth

@MainActor
final class AppPreferences: ObservableObject {

    @Published var themeMode: ThemeMode = .light
    @Published var language: AppLanguage = .ja

    // ✅ Test Mode (Global)
    @Published var isTestMode: Bool = false
    @Published var testSeconds: Int = 30   // default 30s

    private var uid: String { Auth.auth().currentUser?.uid ?? "guest" }

    private var themeKey: String { "\(uid)_app_theme_mode" }
    private var languageKey: String { "\(uid)_app_language" }

    // ✅ keys
    private var testModeKey: String { "\(uid)_app_test_mode" }
    private var testSecondsKey: String { "\(uid)_app_test_seconds" }

    func load() {
        // Theme
        let themeRaw = UserDefaults.standard.string(forKey: themeKey) ?? ThemeMode.light.rawValue
        themeMode = ThemeMode(rawValue: themeRaw) ?? .light

        // Language (default: ja)
        let langRaw = UserDefaults.standard.string(forKey: languageKey) ?? AppLanguage.ja.rawValue
        language = AppLanguage(rawValue: langRaw) ?? .ja

        // ✅ Test Mode
        isTestMode = UserDefaults.standard.bool(forKey: testModeKey)

        let sec = UserDefaults.standard.integer(forKey: testSecondsKey)
        testSeconds = (sec > 0) ? sec : 30
    }

    func setTheme(isDark: Bool) {
        let mode: ThemeMode = isDark ? .dark : .light
        themeMode = mode
        UserDefaults.standard.set(mode.rawValue, forKey: themeKey)
    }

    func setLanguage(_ lang: AppLanguage) {
        language = lang
        UserDefaults.standard.set(lang.rawValue, forKey: languageKey)
    }

    // ✅ Test Mode setters
    func setTestMode(_ on: Bool) {
        isTestMode = on
        UserDefaults.standard.set(on, forKey: testModeKey)
    }

    func setTestSeconds(_ seconds: Int) {
        let clamped = max(5, min(seconds, 10 * 60)) // 5s〜10min
        testSeconds = clamped
        UserDefaults.standard.set(clamped, forKey: testSecondsKey)
    }
}
