//
//  SensorStatus.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/01/15.
//

import Foundation

struct SensorStatus: Equatable {
    var screen: ScreenState = .active
    var isMoving: Bool = false
    var noiseDB: Float = -100  // quiet
    var interruptions: Int = 0
    var isScreenViolating: Bool = false 
}

enum ScreenState: String, Codable {
    case active        // アプリが前面
    case background    // 他アプリ/ホームへ
    case locked        // 端末ロック
}
