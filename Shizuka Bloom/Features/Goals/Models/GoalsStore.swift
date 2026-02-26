//
//  GoalsStore.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/01/13.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

@MainActor
final class GoalsStore: ObservableObject {

    @Published private(set) var goals: [Goal] = []

    private let repo = FirestoreGoalsRepository()
    private var listener: ListenerRegistration?
    private var authHandle: AuthStateDidChangeListenerHandle?

    init() {
        bindAuth()
    }

    deinit {
        if let authHandle { Auth.auth().removeStateDidChangeListener(authHandle) }
        listener?.remove()
    }

    // ✅ アクティブだけ
    var activeGoals: [Goal] {
        goals.filter { $0.isActive }
    }

    private func bindAuth() {
        authHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            guard let self else { return }

            // stop old
            self.listener?.remove()
            self.goals = []

            guard let uid = user?.uid else { return }

            // listen new user
            self.listener = self.repo.listen(uid: uid) { [weak self] newGoals in
                Task { @MainActor in
                    self?.goals = newGoals
                }
            }
        }
    }

    private func currentUID() throws -> String {
        guard let uid = Auth.auth().currentUser?.uid else {
            throw NSError(domain: "GoalsStore", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "Not signed in"])
        }
        return uid
    }

    // MARK: - CRUD

    func add(_ goal: Goal, scheduleReminder: Bool = true) {
        if scheduleReminder {
            NotificationManager.shared.requestPermission()
            NotificationManager.shared.scheduleGoalReminder(goal: goal, minutesBefore: 10)
        }

        Task {
            do {
                let uid = try currentUID()
                try await repo.upsert(uid: uid, goal: goal)
            } catch {
                print("❌ add goal:", error)
            }
        }
    }

    func deactivate(id: String) {
        NotificationManager.shared.cancelGoalReminder(goalId: id)

        Task {
            do {
                let uid = try currentUID()
                try await repo.setActive(uid: uid, goalId: id, isActive: false)
            } catch {
                print("❌ deactivate goal:", error)
            }
        }
    }

    func remove(id: String) {
        NotificationManager.shared.cancelGoalReminder(goalId: id)

        Task {
            do {
                let uid = try currentUID()
                try await repo.delete(uid: uid, goalId: id)
            } catch {
                print("❌ delete goal:", error)
            }
        }
    }

    func replace(_ updated: Goal, rescheduleReminder: Bool = true) {
        NotificationManager.shared.cancelGoalReminder(goalId: updated.id)

        if rescheduleReminder, updated.isActive {
            NotificationManager.shared.requestPermission()
            NotificationManager.shared.scheduleGoalReminder(goal: updated, minutesBefore: 10)
        }

        Task {
            do {
                let uid = try currentUID()
                try await repo.upsert(uid: uid, goal: updated)
            } catch {
                print("❌ replace goal:", error)
            }
        }
    }
}
