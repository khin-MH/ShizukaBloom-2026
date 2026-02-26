//
//  SettingsSyncService.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/02/12.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

@MainActor
final class SettingsSyncService {

    static let shared = SettingsSyncService()
    private init() {}

    private let repo = FirestoreUserSettingsRepository()
    private var listener: ListenerRegistration?

    private func uid() -> String? { Auth.auth().currentUser?.uid }

    // ✅ Keychain keys (same as EditProfileView)
    private func nameKey(_ uid: String) -> String { "\(uid)_profile_name" }
    private func dailyGoalKey(_ uid: String) -> String { "\(uid)_daily_goal_minutes" }
    private func mottoKey(_ uid: String) -> String { "\(uid)_focus_motto" }
    private func reminderKey(_ uid: String) -> String { "\(uid)_reminder_minutes_before" }

    // ✅ Apply remote → local (Keychain)
    private func applyToLocal(uid: String, dto: UserSettingsDTO) {
        KeychainStore.saveString(dto.displayName, key: nameKey(uid))
        KeychainStore.saveString("\(dto.dailyGoalMinutes)", key: dailyGoalKey(uid))
        KeychainStore.saveString(dto.focusMotto, key: mottoKey(uid))
        let v = dto.reminderEnabled ? dto.reminderMinutesBefore : 0
        KeychainStore.saveString("\(v)", key: reminderKey(uid))
        print("✅ settings applied to Keychain")
    }

    // ✅ Start realtime sync after login
    func start() {
        stop()
        guard let uid = uid() else { return }

        // 1) pull once
        Task {
            if let dto = await repo.fetchOnce(uid: uid) {
                applyToLocal(uid: uid, dto: dto)
            }
        }

        // 2) realtime updates
        listener = repo.listen(uid: uid) { [weak self] dto in
            guard let self else { return }
            self.applyToLocal(uid: uid, dto: dto)
        }

        print("✅ SettingsSyncService started (uid=\(uid))")
    }

    func stop() {
        listener?.remove()
        listener = nil
    }

    // ✅ Push local → Firestore (call when user taps Save)
    func pushCurrentLocalToFirestore() async {
        guard let uid = uid() else { return }

        let displayName = (KeychainStore.loadString(key: nameKey(uid)) ?? "User")
        let daily = Int(KeychainStore.loadString(key: dailyGoalKey(uid)) ?? "60") ?? 60
        let motto = KeychainStore.loadString(key: mottoKey(uid)) ?? ""
        let reminder = Int(KeychainStore.loadString(key: reminderKey(uid)) ?? "10") ?? 10

        let dto = UserSettingsDTO(
            displayName: displayName,
            dailyGoalMinutes: daily,
            focusMotto: motto,
            reminderEnabled: reminder > 0,
            reminderMinutesBefore: max(0, reminder)
        )

        do {
            try await repo.upsert(uid: uid, dto: dto)
            print("✅ settings pushed to firestore")
        } catch {
            print("❌ settings push error:", error)
        }
    }
}
