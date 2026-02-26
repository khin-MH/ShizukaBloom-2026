//
//  SensorHub.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/01/15.
//

import Foundation

@MainActor
final class SensorHub: ObservableObject {
    @Published private(set) var status = SensorStatus()

    let motion = MotionDetector()
    let screen = ScreenDetector()
    let audio = AudioDetector()

    private var started: Set<SensorType> = []
    private var timer: Timer?
    
    func start(_ sensors: Set<SensorType>) {
        started = sensors

        if sensors.contains(.motion) { motion.start() }
        if sensors.contains(.screen) { screen.start() }
        if sensors.contains(.sound)  { Task { try? await audio.start() } }

        timer?.invalidate()
        // 状態合成（簡易：Timerでまとめる）
        Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] t in
            guard let self else { t.invalidate(); return }
            self.status.isMoving = self.motion.isMoving
            self.status.screen = self.screen.state
            self.status.noiseDB = self.audio.noiseDB
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil           
        motion.stop()
        screen.stop()
        audio.stop()
        started.removeAll()
    }
}
