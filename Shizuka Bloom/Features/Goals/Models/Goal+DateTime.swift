//
//  Goal+DateTime.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/02/05.
//

import Foundation

extension Goal {
    /// goal.date の日付 + startTime の時刻 を合成した「開始日時」
    var startDateTime: Date {
        let cal = Calendar.current
        return cal.date(
            bySettingHour: cal.component(.hour, from: startTime),
            minute: cal.component(.minute, from: startTime),
            second: 0,
            of: date
        ) ?? startTime
    }

    /// goal.date の日付 + endTime の時刻 を合成した「終了日時」
    var endDateTime: Date {
        let cal = Calendar.current
        return cal.date(
            bySettingHour: cal.component(.hour, from: endTime),
            minute: cal.component(.minute, from: endTime),
            second: 0,
            of: date
        ) ?? endTime
    }

    /// あと何分（未来のみ）。過去なら nil
    func minutesUntilStart(from now: Date = Date()) -> Int? {
        let diff = Int(startDateTime.timeIntervalSince(now) / 60)
        return diff >= 0 ? diff : nil
    }
}
