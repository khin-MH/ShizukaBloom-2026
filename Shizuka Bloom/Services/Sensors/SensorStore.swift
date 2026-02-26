//
//  SensorStore.swift
//  Shizuka Bloom
//

import SwiftUI   // ✅ これが必須（ObservableObject, @Published）

@MainActor
final class SensorStore: ObservableObject {
    @Published var isScreenEnabled: Bool = false
    @Published var isMotionEnabled: Bool = false
    @Published var isSoundEnabled: Bool = false

    @Published var sensorStatus: SensorStatus = .init()
    var status: SensorStatus { sensorStatus }

    func isEnabled(for sensor: SensorType) -> Bool {
        switch sensor {
        case .screen: return isScreenEnabled
        case .motion: return isMotionEnabled
        case .sound:  return isSoundEnabled
        }
    }

    func setEnabled(_ enabled: Bool, for sensor: SensorType) {
        switch sensor {
        case .screen: isScreenEnabled = enabled
        case .motion: isMotionEnabled = enabled
        case .sound:  isSoundEnabled = enabled
        }
    }

    func setEnabledSensors(_ sensors: Set<SensorType>) {
        SensorType.allCases.forEach { setEnabled(false, for: $0) }
        sensors.forEach { setEnabled(true, for: $0) }
    }
    
    
}
