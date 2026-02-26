//
//  FocusResult.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/01/24.
//

import Foundation

/// Focus完了画面に渡す「1回分の結果」
struct FocusResult: Identifiable, Equatable {
    let id = UUID()

    let goalTitle: String
    let goalMinutes: Int

    /// 例: 25:32 を作るための総秒数
    let totalSeconds: Int

    /// 達成率計算に使う（例: 16分）
    let achievedMinutes: Int

    /// 中断回数（例: 3回）
    let interruptionCount: Int

    /// ✅ 既存の SensorStatus（Services/Sensors/SensorStatus.swift のstruct）をそのまま保持
    let sensor: SensorStatus

    // MARK: - Display helpers

    var achievementRate: Int {
        guard goalMinutes > 0 else { return 0 }
        let rate = Double(achievedMinutes) / Double(goalMinutes) * 100.0
        return max(0, min(100, Int(rate.rounded())))
    }

    var totalTimeText: String {
        let m = totalSeconds / 60
        let s = totalSeconds % 60
        return String(format: "%02d:%02d", m, s)
    }

    // --- 完了画面の「ピル表示」用テキスト（スクショの 良好/静かな環境/有効 に対応） ---

    var motionLabel: String {
        // 既存: sensor.isMoving (Bool)
        sensor.isMoving ? "要注意" : "良好"
    }

    var soundLabel: String {
        // 既存: sensor.noiseDB (Float)  ※値が大きいほど騒音（例: -20 はうるさい、-80 は静か）
        // ここは閾値ミーのアプリに合わせて調整してOK
        sensor.noiseDB > -40 ? "要注意" : "静かな環境"
    }

    var screenLabel: String {
        // 既存: sensor.screen (ScreenState)
        switch sensor.screen {
        case .active: return "有効"
        case .background: return "離席"
        case .locked: return "ロック"
        }
    }
}
