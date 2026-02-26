//
//  SensorConfig.swift
//  ShizukaBloom_GroupSample
//
//  Created by cmStudent on 2025/12/23.
//

import Foundation

struct SensorConfig: Codable, Equatable {
    var motion: Bool
    var sound: Bool
    var screen: Bool

    static let `default` = SensorConfig(motion: true, sound: false, screen: false)
}

