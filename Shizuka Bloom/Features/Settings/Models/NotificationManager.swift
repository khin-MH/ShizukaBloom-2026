//
//  NotificationManager.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/02/05.
//

import Foundation
import UserNotifications

final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()
    private override init() { super.init() }

    /// App起動時に1回呼ぶ
    func configure() {
        UNUserNotificationCenter.current().delegate = self
    }

    func requestPermission(completion: ((Bool) -> Void)? = nil) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async { completion?(granted) }
        }
    }

    /// ✅ テストしやすいよう minutesBefore デフォルトは 0 推奨（本番で10に戻す）
    func scheduleGoalReminder(goal: Goal, minutesBefore: Int = 0) {
        let start = goal.startDateTime
        let fire = Calendar.current.date(byAdding: .minute, value: -minutesBefore, to: start) ?? start

        // 未来じゃないと予約しない
        guard fire > Date() else {
            print("⚠️ fire is in the past. fire=\(fire)")
            return
        }

        let content = UNMutableNotificationContent()
        content.title = "もうすぐ開始 🌸"
        content.body = "「\(goal.title)」を始める時間です"
        content.sound = .default

        let comps = Calendar.current.dateComponents([.year,.month,.day,.hour,.minute], from: fire)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)

        let id = "goal_reminder_\(goal.id)"
        let req = UNNotificationRequest(identifier: id, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(req) { error in
            if let error = error {
                print("❌ add notification error:", error)
            } else {
                print("✅ scheduled:", id, "fire:", fire)
            }
        }
    }

    func cancelGoalReminder(goalId: String) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: ["goal_reminder_\(goalId)"])
    }

    /// ✅ フォアグラウンドでもバナー/音を出す
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        return [.banner, .sound, .badge, .list]
    }

    /// デバッグ：予約済みを確認
    func debugPrintPending() {
        UNUserNotificationCenter.current().getPendingNotificationRequests { reqs in
            print("📌 pending count:", reqs.count)
            reqs.forEach { print(" -", $0.identifier) }
        }
    }
}
