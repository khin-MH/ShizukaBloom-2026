//
//  WeeklySummary.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/02/05.
//

import Foundation

struct WeeklySummary {
    var totalFocusedSeconds: Int = 0
    var totalPlannedSeconds: Int = 0
    var detoxSeconds: Int = 0
    var streakDays: Int = 0

    // MARK: - Computed
    var achievementPercent: Int {
        guard totalPlannedSeconds > 0 else { return 0 }
        let rate = Double(totalFocusedSeconds) / Double(totalPlannedSeconds)
        return Int((rate * 100).rounded())
    }

    var totalFocusText: String { max(0, totalFocusedSeconds / 60).description }
    var detoxText: String { max(0, detoxSeconds / 60).description }

    // MARK: - Core
    static func fromCoreData(sessions: [Session], date: Date, calendar: Calendar) -> WeeklySummary {
        let startOfToday = calendar.startOfDay(for: date)
        let startOfWeek = calendar.date(byAdding: .day, value: -6, to: startOfToday) ?? startOfToday
        let end = date

        // ✅ last 7 days sessions
        let inWeek = sessions.filter { s in
            guard let endedAt = s.endedAt else { return false }
            return endedAt >= startOfWeek && endedAt <= end
        }

        // ✅ sums
        var sumFocused = 0
        var sumPlanned = 0
        var sumDetox = 0

        for s in inWeek {
            sumFocused += Int(s.focusedSeconds)
            sumPlanned += Int(s.plannedSeconds)

            // detox = screen sensor used + no interruptions
            if s.usedScreen && s.interruptions == 0 {
                sumDetox += Int(s.focusedSeconds)
            }
        }

        // ✅ streak: consecutive ACHIEVED days (not just "any session")
        let streak = computeStreakDays(allSessions: sessions, date: date, calendar: calendar)

        var result = WeeklySummary()
        result.totalFocusedSeconds = sumFocused
        result.totalPlannedSeconds = sumPlanned
        result.detoxSeconds = sumDetox
        result.streakDays = streak
        return result
    }

    // MARK: - Streak Logic

    /// ✅ Day is "achieved" if there exists a session that meets achievement condition.
    /// Adjust rule here if needed.
    private static func isAchieved(_ s: Session) -> Bool {
        let planned = Int(s.plannedSeconds)
        if planned <= 0 { return false }
        // 80%以上なら達成（あなたの仕様に合わせて変更OK）
        return Double(Int(s.focusedSeconds)) / Double(planned) >= 0.8
    }

    /// ✅ If today is not achieved yet, show streak up to yesterday (so it won’t be 0).
    private static func computeStreakDays(allSessions: [Session], date: Date, calendar: Calendar) -> Int {

        // collect achieved days
        let achievedDays: Set<Date> = Set(
            allSessions.compactMap { s -> Date? in
                guard let ended = s.endedAt else { return nil }
                guard isAchieved(s) else { return nil }
                return calendar.startOfDay(for: ended)
            }
        )

        let today = calendar.startOfDay(for: date)

        // ✅ start day = today if achieved; otherwise yesterday
        let startDay: Date = achievedDays.contains(today)
            ? today
            : (calendar.date(byAdding: .day, value: -1, to: today) ?? today)

        var streak = 0
        var cursor = startDay

        while achievedDays.contains(cursor) {
            streak += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = prev
        }

        return streak
    }
}
