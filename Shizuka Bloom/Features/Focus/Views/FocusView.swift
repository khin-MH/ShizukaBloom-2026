//
//  FocusView.swift
//  Shizuka Bloom
//

import SwiftUI
import CoreData

struct FocusView: View {
    let goal: Goal
    @Binding var isPresented: Bool

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.managedObjectContext) private var moc

    @EnvironmentObject private var session: FocusSessionManager
    @EnvironmentObject private var sensorStore: SensorStore
    @EnvironmentObject private var goalsStore: GoalsStore

    @StateObject private var motionDetector = MotionDetector()
    @StateObject private var audioDetector = AudioDetector()

    @State private var showExitPopup = false

    @State private var breathe = false
    @State private var sparkleShift = false
    @State private var pulse = false

    private let ringSize: CGFloat = 200
    private let flowerSize: CGFloat = 190

    var body: some View {
        let completionPresented = Binding<Bool>(
            get: { session.completedResult != nil },
            set: { newValue in
                if newValue == false { session.clearCompletion() }
            }
        )

        return GeometryReader { geo in
            ZStack {
                background

                // ✅ FIXED TOP + HERO, ONLY CARDS SCROLL
                VStack(spacing: 0) {

                    // FIXED: TopBar
                    topBar
                        .padding(.horizontal, 18)
                        .padding(.top, 12)

                    // ✅ gap (TopBar ⇄ Hero)
                    Spacer()
                        .frame(height: max(15, geo.size.height * 0.025))

                    // FIXED: Hero (includes timer)
                    heroArea
                        .frame(height: geo.size.height * 0.40)
                        .frame(maxWidth: .infinity)

                    // ✅ Small spacing between timer and cards (so they don't stick)
                    Spacer().frame(height: 26)

                    // SCROLL: Only cards
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 16) {
                            todayGoalCard
                            sensorStatusCard
                            Spacer(minLength: 20)
                        }
                        .padding(.horizontal, 18)
                        .padding(.bottom, 20)
                        .padding(.top, 6)
                    }
                }

                if showExitPopup {
                    exitPopup
                        .zIndex(999)
                }
            }
        }
        .onAppear {
            // ✅ CoreData context を渡して start
            if session.goal?.id != goal.id {
                session.start(goal: goal, context: moc)
            }

            // ✅ センサー有効化
            SensorType.allCases.forEach { sensorStore.setEnabled(false, for: $0) }
            goal.sensors.forEach { sensorStore.setEnabled(true, for: $0) }

            startSelectedSensors()

            // ✅ 初期スナップショット（音だけ少し待つ）
            if goal.sensors.contains(.sound) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { pushInitialSensorSnapshot() }
            } else {
                pushInitialSensorSnapshot()
            }

            breathe = true
            sparkleShift = true
        }
        .onDisappear {
            stopAllSensors()
        }

        // ✅ 画面センサー
        .onChange(of: scenePhase) { newPhase in
            guard goal.sensors.contains(.screen) else { return }
            var s = session.latestSensorStatus
            s.isScreenViolating = (newPhase != .active)
            session.updateSensorStatus(s)
        }

        // ✅ 動きセンサー
        .onChange(of: motionDetector.isMoving) { isMoving in
            guard goal.sensors.contains(.motion) else { return }
            var s = session.latestSensorStatus
            s.isMoving = isMoving
            session.updateSensorStatus(s)
        }

        // ✅ 音センサー
        .onChange(of: audioDetector.noiseDB) { db in
            guard goal.sensors.contains(.sound) else { return }
            var s = session.latestSensorStatus
            s.noiseDB = db
            session.updateSensorStatus(s)
        }

        .onChange(of: session.isViolating) { v in
            if v { pulse.toggle() }
        }

        .fullScreenCover(isPresented: completionPresented) {
            if let result = session.completedResult {
                CompletionView(
                    result: result,
                    flowerImageName: flowerImageName(for: goal, progress: session.cappedProgress),
                    progressPercent: Int(session.cappedProgress * 100),
                    goalMinutes: goalDurationMinutes
                ) {
                    goalsStore.deactivate(id: goal.id)
                    session.clearCompletion()
                    isPresented = false
                }
                .presentationBackground(Color(.systemBackground))
            } else {
                Color(.systemBackground).ignoresSafeArea()
            }
        }
        .navigationBarBackButtonHidden(true)
    }

    // MARK: - Background
    private var background: some View {
        ZStack {
            LinearGradient(
                colors: focusGradientColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [Color.white.opacity(colorScheme == .dark ? 0.12 : 0.35), Color.clear],
                center: .top,
                startRadius: 40,
                endRadius: 300
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [Color.white.opacity(colorScheme == .dark ? 0.08 : 0.18), Color.clear],
                center: sparkleShift ? .topLeading : .bottomTrailing,
                startRadius: 60,
                endRadius: 420
            )
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 7).repeatForever(autoreverses: true), value: sparkleShift)
        }
    }

    private var focusGradientColors: [Color] {
        if colorScheme == .dark {
            return [
                Color(red: 0.10, green: 0.10, blue: 0.18),
                Color(red: 0.18, green: 0.14, blue: 0.28),
                Color(red: 0.22, green: 0.20, blue: 0.40)
            ]
        } else {
            return [
                Color(red: 0.98, green: 0.78, blue: 0.88),
                Color(red: 0.78, green: 0.70, blue: 0.95),
                Color(red: 0.55, green: 0.55, blue: 0.85)
            ]
        }
    }

    // MARK: - TopBar
    private var topBar: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: topBarGradientColors,
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 48)

            Text(goal.title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white.opacity(0.95))
                .lineLimit(1)
                .truncationMode(.tail)
                .padding(.horizontal, 56)

            HStack {
                Spacer()
                Button { showExitPopup = true } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white.opacity(0.95))
                        .padding(12)
                }
            }
            .padding(.horizontal, 14)
        }
    }

    private var topBarGradientColors: [Color] {
        if colorScheme == .dark {
            return [
                Color(red: 0.20, green: 0.28, blue: 0.75),
                Color(red: 0.55, green: 0.10, blue: 0.25)
            ]
        } else {
            return [
                Color(red: 0.35, green: 0.45, blue: 0.95),
                Color(red: 1.00, green: 0.10, blue: 0.30)
            ]
        }
    }

    // MARK: - Hero
    private var heroArea: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 0)

            ZStack {
                Circle()
                    .stroke(Color.white.opacity(colorScheme == .dark ? 0.20 : 0.60), lineWidth: 12)
                    .frame(width: ringSize, height: ringSize)

                Circle()
                    .trim(from: 0, to: session.cappedProgress)
                    .stroke(
                        Color.purple.opacity(colorScheme == .dark ? 0.95 : 0.85),
                        style: StrokeStyle(lineWidth: 12, lineCap: .round, lineJoin: .round)
                    )
                    .shadow(color: Color.white.opacity(colorScheme == .dark ? 0.10 : 0.25), radius: 10)
                    .rotationEffect(.degrees(-90))
                    .frame(width: ringSize, height: ringSize)
                    .animation(.linear(duration: 0.2), value: session.cappedProgress)

                sparkleLayer
                    .frame(width: ringSize + 70, height: ringSize + 70)

                Image(flowerImageName(for: goal, progress: session.cappedProgress))
                    .resizable()
                    .scaledToFit()
                    .frame(width: flowerSize, height: flowerSize)
                    .scaleEffect((breathe ? 1.03 : 0.98) * (pulse ? 1.08 : 1.00))
                    .offset(y: breathe ? -7 : 7)
                    .rotationEffect(.degrees(breathe ? 2.0 : -2.0))
                    .animation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true), value: breathe)
                    .animation(.spring(response: 0.28, dampingFraction: 0.35), value: pulse)
            }

            Text(formatTime(session.remainingSeconds))
                .font(.system(size: 52, weight: .black))
                .foregroundStyle(Color(.label).opacity(0.92))
                .padding(.top, -10)
                .padding(.bottom, 6)

            Spacer(minLength: 0)
        }
    }

    private var sparkleLayer: some View {
        ZStack {
            Image(systemName: "sparkle")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Color.white.opacity(colorScheme == .dark ? 0.55 : 0.8))
                .offset(x: sparkleShift ? 70 : 40, y: sparkleShift ? -45 : -70)
                .rotationEffect(.degrees(sparkleShift ? 30 : -20))
                .animation(.easeInOut(duration: 3.8).repeatForever(autoreverses: true), value: sparkleShift)

            Image(systemName: "sparkle")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color.white.opacity(colorScheme == .dark ? 0.45 : 0.65))
                .offset(x: sparkleShift ? -60 : -35, y: sparkleShift ? -10 : -35)
                .rotationEffect(.degrees(sparkleShift ? -25 : 15))
                .animation(.easeInOut(duration: 4.6).repeatForever(autoreverses: true), value: sparkleShift)

            Image(systemName: "sparkle")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(Color.white.opacity(colorScheme == .dark ? 0.35 : 0.55))
                .offset(x: sparkleShift ? -10 : 10, y: sparkleShift ? 70 : 50)
                .rotationEffect(.degrees(sparkleShift ? 15 : -15))
                .animation(.easeInOut(duration: 5.2).repeatForever(autoreverses: true), value: sparkleShift)
        }
        .allowsHitTesting(false)
    }

    // MARK: - Cards
    private var todayGoalCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("focus_today_goal")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)

                Spacer()

                Text("\(Int(session.rawProgress * 100))%")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.blue)

                Text("focus_completed")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
            }

            ThickProgressBar(progress: session.rawProgress)
                .frame(height: 8)

            HStack(spacing: 12) {
                StatPill(value: hmTextLocalized(fromMinutes: session.elapsedMinutes), title: "focus_stat_continue")
                StatPill(value: "\(session.interruptions)", title: "focus_stat_interrupt", highlight: true)
                StatPill(value: hmTextLocalized(fromMinutes: goalDurationMinutes), title: "focus_stat_goal")
            }
        }
        .padding(16)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.18 : 0.08),
                radius: 12, x: 0, y: 10)
    }

    private var sensorStatusCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("focus_sensor_status")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.primary)

            VStack(spacing: 10) {
                SensorRowCompact(icon: "iphone", titleKey: "sensor_title_screen", tint: .blue, isEnabled: goal.sensors.contains(.screen))
                SensorRowCompact(icon: "hand.raised.fill", titleKey: "sensor_title_motion", tint: .green, isEnabled: goal.sensors.contains(.motion))
                SensorRowCompact(icon: "speaker.wave.2.fill", titleKey: "sensor_title_sound", tint: .orange, isEnabled: goal.sensors.contains(.sound))
            }
        }
        .padding(14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.18 : 0.08),
                radius: 12, x: 0, y: 10)
    }

    private var exitPopup: some View {
        ZStack {
            Color.black.opacity(0.25)
                .ignoresSafeArea()
                .onTapGesture { showExitPopup = false }

            VStack(spacing: 14) {
                Text("focus_exit_title")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.primary)

                HStack(spacing: 14) {
                    Button { showExitPopup = false } label: {
                        Text("focus_exit_continue")
                            .font(.system(size: 16, weight: .bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.green.opacity(0.85))
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    Button {
                        stopAllSensors()
                        session.stop()
                        isPresented = false
                    } label: {
                        Text("focus_exit_stop")
                            .font(.system(size: 16, weight: .bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.red.opacity(0.85))
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
            }
            .padding(18)
            .frame(maxWidth: 340)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.35 : 0.18),
                    radius: 18, x: 0, y: 12)
            .padding(.horizontal, 24)
        }
    }

    // MARK: - Sensors
    private func startSelectedSensors() {
        if goal.sensors.contains(.motion) {
            motionDetector.reset()
            motionDetector.start()
        }
        if goal.sensors.contains(.sound) {
            Task { try? await audioDetector.start() }
        }
    }

    private func stopAllSensors() {
        motionDetector.stop()
        audioDetector.stop()
    }

    private func pushInitialSensorSnapshot() {
        var s = session.latestSensorStatus
        if goal.sensors.contains(.screen) { s.isScreenViolating = (scenePhase != .active) }
        if goal.sensors.contains(.motion) { s.isMoving = motionDetector.isMoving }
        if goal.sensors.contains(.sound) { s.noiseDB = audioDetector.noiseDB }
        session.updateSensorStatus(s)
    }

    // MARK: - Helpers
    private var goalDurationMinutes: Int {
        max(1, Int(goal.endTime.timeIntervalSince(goal.startTime) / 60))
    }

    private func formatTime(_ sec: Int) -> String {
        let m = max(0, sec) / 60
        let s = max(0, sec) % 60
        return String(format: "%02d:%02d", m, s)
    }

    private func hmTextLocalized(fromMinutes totalMin: Int) -> String {
        let h = max(0, totalMin) / 60
        let m = max(0, totalMin) % 60

        if h > 0 {
            return String.localizedStringWithFormat(
                NSLocalizedString("time_hour_minute_format", comment: ""),
                h, m
            )
        }

        return String.localizedStringWithFormat(
            NSLocalizedString("time_minute_format", comment: ""),
            m
        )
    }

    private func flowerImageName(for goal: Goal, progress: Double) -> String {
        let prefix: String
        switch goal.flower {
        case .sakura: prefix = "sakura"
        case .rose: prefix = "rose"
        case .sunflower: prefix = "sunflower"
        case .tulip: prefix = "tulip"
        }
        if progress >= 0.9 { return "\(prefix)_full" }
        if progress >= 0.5 { return "\(prefix)_half" }
        return "\(prefix)_seed"
    }
}

// MARK: - Small components
struct ThickProgressBar: View {
    let progress: Double
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color(.separator).opacity(0.35))
                Capsule()
                    .fill(Color.purple.opacity(0.70))
                    .frame(width: geo.size.width * max(0, min(progress, 1)))
            }
        }
    }
}

struct StatPill: View {
    let value: String
    let title: String
    var highlight: Bool = false

    var body: some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.system(size: 17, weight: .bold))
                .minimumScaleFactor(0.8)
                .lineLimit(1)

            Text(LocalizedStringKey(title))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemBackground).opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct SensorRowCompact: View {
    let icon: String
    let titleKey: String
    let tint: Color
    let isEnabled: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .frame(width: 28, height: 28)
                .foregroundStyle(isEnabled ? tint : .secondary.opacity(0.6))

            Text(LocalizedStringKey(titleKey))
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(isEnabled ? .primary : .secondary)

            Spacer()

            Text(LocalizedStringKey(isEnabled ? "sensor_enabled" : "sensor_disabled"))
                .font(.system(size: 12, weight: .bold))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isEnabled ? tint.opacity(0.90) : Color(.separator).opacity(0.25))
                .foregroundStyle(isEnabled ? .white : .secondary)
                .clipShape(Capsule())
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .background(isEnabled ? tint.opacity(0.12) : Color(.separator).opacity(0.18))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
