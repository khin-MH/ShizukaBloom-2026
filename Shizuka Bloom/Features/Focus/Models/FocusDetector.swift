//
//  FocusDetector.swift
//  ShizukaBloom_GroupSample
//
//  Created by cmStudent on 2025/12/23.
//

import Foundation
import CoreMotion

final class FocusDetector: ObservableObject {

    @Published private(set) var isFocusing: Bool = false
    var onChange: ((Bool) -> Void)?

    private let motion = CMMotionManager()
    private var stillSeconds: Double = 0
    private var lastTick: Date = .now

    // 調整パラメータ（あとで変えられる）
    private let updateInterval: TimeInterval = 0.2   // 5Hz
    private let stillThreshold: Double = 0.03        // 小さいほど厳しい
    private let neededStillTime: Double = 6.0        // 何秒静止で集中扱い

    func start() {
        guard motion.isAccelerometerAvailable else { return }
        stop()

        stillSeconds = 0
        lastTick = .now
        setFocusing(false)

        motion.accelerometerUpdateInterval = updateInterval
        motion.startAccelerometerUpdates(to: .main) { [weak self] data, _ in
            guard let self, let a = data?.acceleration else { return }

            let now = Date()
            let dt = now.timeIntervalSince(self.lastTick)
            self.lastTick = now

            // 加速度の大きさ（重力を含むので変化量で見る）
            let magnitude = sqrt(a.x*a.x + a.y*a.y + a.z*a.z)
            let delta = abs(magnitude - 1.0) // だいたい 1.0 付近（重力）

            if delta < self.stillThreshold {
                self.stillSeconds += dt
            } else {
                self.stillSeconds = 0
                if self.isFocusing {
                    self.setFocusing(false)
                }
            }

            if !self.isFocusing && self.stillSeconds >= self.neededStillTime {
                self.setFocusing(true)
            }
        }
    }

    func stop() {
        if motion.isAccelerometerActive {
            motion.stopAccelerometerUpdates()
        }
    }

    private func setFocusing(_ value: Bool) {
        guard isFocusing != value else { return }
        isFocusing = value
        onChange?(value)
    }
}
