//
//  MotionDetector.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/01/13.
//

import Foundation
import CoreMotion

@MainActor
final class MotionDetector: ObservableObject {
    @Published private(set) var isMoving: Bool = false
    @Published private(set) var movementLevel: Double = 0   // 0.0〜
    @Published private(set) var interruptions: Int = 0

    private let motion = CMMotionManager()

    // チューニング用（小さくすると敏感）
    private let threshold: Double = 0.08       // 動いた判定の強さ
    private let settleSeconds: Double = 1.0    // 何秒静止したら “戻った” とする
    private var lastMovingAt: Date?
    private var wasMoving = false

    func start() {
        guard motion.isAccelerometerAvailable else { return }
        motion.accelerometerUpdateInterval = 0.1 // 10Hz

        // メインキューでUI更新しやすく
        motion.startAccelerometerUpdates(to: .main) { [weak self] data, _ in
            guard let self, let a = data?.acceleration else { return }

            // 重力を含む簡易版。後でdeviceMotionにするともっと良い
            let mag = sqrt(a.x*a.x + a.y*a.y + a.z*a.z)
            let level = abs(mag - 1.0) // 静止だと大体1.0付近

            self.movementLevel = level

            let now = Date()
            let movingNow = level > self.threshold

            if movingNow {
                self.lastMovingAt = now
                if !self.wasMoving {
                    // 静止→動いた に変わった瞬間だけ中断+1
                    self.interruptions += 1
                    self.isMoving = true
                    self.wasMoving = true
                }
            } else {
                // 一瞬止まっても判定が揺れるので settleSeconds 待ってから “静止” に戻す
                if self.wasMoving {
                    let last = self.lastMovingAt ?? now
                    if now.timeIntervalSince(last) >= self.settleSeconds {
                        self.isMoving = false
                        self.wasMoving = false
                    }
                } else {
                    self.isMoving = false
                }
            }
        }
    }

    func stop() {
        motion.stopAccelerometerUpdates()
        isMoving = false
        movementLevel = 0
        wasMoving = false
        lastMovingAt = nil
    }

    func reset() {
        interruptions = 0
    }
}
