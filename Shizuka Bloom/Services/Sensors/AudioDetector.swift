//
//  AudioDetector.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/01/15.
//

import Foundation
import AVFoundation

@MainActor
final class AudioDetector: NSObject, ObservableObject {

    @Published var isLoud: Bool = false
    @Published var noiseDB: Float = -100

    private var recorder: AVAudioRecorder?
    private var timer: Timer?

    private let loudThreshold: Float = -25

    func start() async throws {
        let granted = await requestRecordPermission()
        if !granted {
            throw NSError(domain: "AudioPermission", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "マイクの許可が必要です"])
        }

        try AVAudioSession.sharedInstance().setCategory(.playAndRecord, mode: .default, options: [.mixWithOthers])
        try AVAudioSession.sharedInstance().setActive(true)

        let url = URL(fileURLWithPath: "/dev/null")
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatAppleLossless),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.min.rawValue
        ]

        recorder = try AVAudioRecorder(url: url, settings: settings)
        recorder?.isMeteringEnabled = true
        recorder?.prepareToRecord()
        recorder?.record()

        timer?.invalidate()

        // ✅ runloop common to avoid pauses during UI interactions
        let t = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            guard let self, let r = self.recorder else { return }
            r.updateMeters()
            let db = r.averagePower(forChannel: 0)
            self.noiseDB = db
            self.isLoud = (db > self.loudThreshold)
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func stop() {
        timer?.invalidate()
        timer = nil

        recorder?.stop()
        recorder = nil

        isLoud = false
        noiseDB = -100
    }

    private func requestRecordPermission() async -> Bool {
        await withCheckedContinuation { continuation in
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }
}
