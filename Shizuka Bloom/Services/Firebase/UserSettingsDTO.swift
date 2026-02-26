//
//  UserSettingsDTO.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/02/12.
//

import Foundation
import FirebaseFirestore

struct UserSettingsDTO {
    var displayName: String
    var dailyGoalMinutes: Int
    var focusMotto: String
    var reminderEnabled: Bool
    var reminderMinutesBefore: Int

    var toFirestore: [String: Any] {
        [
            "displayName": displayName,
            "dailyGoalMinutes": dailyGoalMinutes,
            "focusMotto": focusMotto,
            "reminderEnabled": reminderEnabled,
            "reminderMinutesBefore": reminderMinutesBefore,
            "updatedAt": FieldValue.serverTimestamp()
        ]
    }

    static func from(_ doc: DocumentSnapshot) -> UserSettingsDTO? {
        let d = doc.data() ?? [:]
        guard
            let displayName = d["displayName"] as? String,
            let dailyGoalMinutes = d["dailyGoalMinutes"] as? Int,
            let focusMotto = d["focusMotto"] as? String,
            let reminderEnabled = d["reminderEnabled"] as? Bool,
            let reminderMinutesBefore = d["reminderMinutesBefore"] as? Int
        else { return nil }

        return .init(
            displayName: displayName,
            dailyGoalMinutes: dailyGoalMinutes,
            focusMotto: focusMotto,
            reminderEnabled: reminderEnabled,
            reminderMinutesBefore: reminderMinutesBefore
        )
    }
}

