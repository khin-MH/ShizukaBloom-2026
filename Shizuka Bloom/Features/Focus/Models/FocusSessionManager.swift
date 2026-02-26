//
//  FocusSessionManager.swift
//  Shizuka Bloom
//

import SwiftUI
import CoreData
import FirebaseAuth

@MainActor
final class FocusSessionManager: ObservableObject {

    @Published var goal: Goal? = nil
    @Published var remainingSeconds: Int = 0
    @Published private(set) var interruptions: Int = 0
    @Published private(set) var focusedSeconds: Int = 0
    @Published private(set) var isViolating: Bool = false
    @Published var completedResult: FocusResult? = nil

    @Published var latestSensorStatus: SensorStatus = .init()

    // ✅ totalSeconds = 실제로 진행하는 타이머 길이 (TestMode 반영됨)
    private(set) var totalSeconds: Int = 1

    // ✅ plannedSeconds = 원래 목표 길이 (기록/분석용)
    private(set) var plannedSeconds: Int = 1

    private var timer: Timer?

    private var wasViolating: Bool = false
    private var didRunFirstTick: Bool = false

    private var motionIsMoving: Bool = false
    private var soundNoiseDB: Double = -100
    private let loudThresholdDB: Double = -40.0

    private var moc: NSManagedObjectContext?

    private var uid: String { Auth.auth().currentUser?.uid ?? "guest" }

    // ✅ Firestore repo
    private let sessionsRepo = FirestoreSessionsRepository()

    // ✅ Test Mode keys (must match AppPreferences)
    private var testModeKey: String { "\(uid)_app_test_mode" }
    private var testSecondsKey: String { "\(uid)_app_test_seconds" }

    private var isTestModeEnabled: Bool {
        UserDefaults.standard.bool(forKey: testModeKey)
    }

    private var testSecondsSetting: Int {
        let v = UserDefaults.standard.integer(forKey: testSecondsKey)
        return (v > 0) ? v : 30
    }

    var rawProgress: Double {
        guard totalSeconds > 0 else { return 0 }
        return min(1, max(0, Double(focusedSeconds) / Double(totalSeconds)))
    }
    var cappedProgress: Double { rawProgress }
    var elapsedMinutes: Int { focusedSeconds / 60 }

    var isFinished: Bool {
        goal != nil && totalSeconds > 0 && remainingSeconds <= 0
    }

    func start(goal: Goal, context: NSManagedObjectContext) {
        self.moc = context
        self.goal = goal
        self.completedResult = nil

        self.interruptions = 0
        self.focusedSeconds = 0
        self.isViolating = false
        self.wasViolating = false
        self.didRunFirstTick = false

        self.latestSensorStatus = .init()

        // ✅ original planned
        let diff = Int(goal.endTime.timeIntervalSince(goal.startTime))
        self.plannedSeconds = max(1, diff)

        // ✅ apply test mode
        if isTestModeEnabled {
            let testSec = max(5, min(testSecondsSetting, 10 * 60))
            self.totalSeconds = max(1, min(plannedSeconds, testSec))
        } else {
            self.totalSeconds = plannedSeconds
        }

        self.remainingSeconds = self.totalSeconds

        stopTimer()

        let t = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.tick()
        }
        RunLoop.main.add(t, forMode: .common)
        self.timer = t

        self.isViolating = self.isCurrentlyViolatingFocusRule
    }

    private func tick() {
        if remainingSeconds > 0 {
            remainingSeconds -= 1
        }

        let nowViolating = isCurrentlyViolatingFocusRule
        isViolating = nowViolating

        if didRunFirstTick {
            if wasViolating == false && nowViolating == true {
                interruptions += 1
            }
        } else {
            didRunFirstTick = true
        }

        wasViolating = nowViolating

        if nowViolating == false && remainingSeconds > 0 {
            focusedSeconds += 1
        }

        if remainingSeconds <= 0 {
            stopTimer()
            finalizeIfNeeded(sensor: latestSensorStatus)
        }
    }

    func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    func stop() {
        stopTimer()
        goal = nil
        completedResult = nil
        focusedSeconds = 0
        interruptions = 0
        wasViolating = false
        isViolating = false
        didRunFirstTick = false
        latestSensorStatus = .init()
        motionIsMoving = false
        soundNoiseDB = -100
        moc = nil
        totalSeconds = 1
        plannedSeconds = 1
    }

    func updateSensorStatus(_ status: SensorStatus) {
        latestSensorStatus = status
        motionIsMoving = status.isMoving
        soundNoiseDB = Double(status.noiseDB)
        isViolating = isCurrentlyViolatingFocusRule
    }

    private var isCurrentlyViolatingFocusRule: Bool {
        guard let goal else { return false }
        if goal.sensors.isEmpty { return false }

        var violating = false

        if goal.sensors.contains(.screen) {
            violating = violating || latestSensorStatus.isScreenViolating
        }
        if goal.sensors.contains(.motion) {
            violating = violating || motionIsMoving
        }
        if goal.sensors.contains(.sound) {
            violating = violating || (soundNoiseDB > loudThresholdDB)
        }

        return violating
    }

    func finalizeIfNeeded(sensor: SensorStatus) {
        guard isFinished, completedResult == nil, let goal else { return }

        let finalFocused = max(0, min(focusedSeconds, totalSeconds))

        completedResult = FocusResult(
            goalTitle: goal.title,
            goalMinutes: totalSeconds / 60,     // ✅ UI uses effective duration (test duration)
            totalSeconds: finalFocused,
            achievedMinutes: finalFocused / 60,
            interruptionCount: interruptions,
            sensor: sensor
        )

        saveSessionToCoreData(goal: goal, finalFocusedSeconds: finalFocused)
    }

    func clearCompletion() {
        completedResult = nil
    }

    // MARK: - CoreData Save + Firestore upload
    private func saveSessionToCoreData(goal: Goal, finalFocusedSeconds: Int) {
        guard let moc else {
            print("❌ moc is nil. Use start(goal:context:)")
            return
        }

        let s = Session(context: moc)
        s.id = UUID()
        s.uid = uid

        s.endedAt = goal.endTime
        s.goalTitle = goal.title
        s.focusedSeconds = Int32(finalFocusedSeconds)

        // ✅ plannedSeconds is original (not test-shortened)
        s.plannedSeconds = Int32(plannedSeconds)

        s.interruptions = Int16(interruptions)

        s.usedScreen = goal.sensors.contains(.screen)
        s.usedMotion = goal.sensors.contains(.motion)
        s.usedSound  = goal.sensors.contains(.sound)

        do {
            try moc.save()
            print("✅ Session saved (uid=\(uid))")
        } catch {
            print("❌ CoreData save error:", error)
            return
        }

        // ✅ Upload to Firestore (only when logged in)
        guard uid != "guest" else { return }

        let dto = SessionDTO(
            id: s.id?.uuidString ?? UUID().uuidString,
            uid: uid,
            goalTitle: s.goalTitle ?? "",
            endedAt: s.endedAt ?? Date(),
            focusedSeconds: Int(s.focusedSeconds),
            plannedSeconds: Int(s.plannedSeconds), // ✅ original planned
            interruptions: Int(s.interruptions),
            usedScreen: s.usedScreen,
            usedMotion: s.usedMotion,
            usedSound: s.usedSound
        )

        Task {
            do {
                try await FirestoreSessionsRepository().upsert(uid: uid, dto: dto)
                print("✅ uploaded session to firestore")
            } catch {
                print("❌ upload session error:", error)
            }
        }
    }
}
