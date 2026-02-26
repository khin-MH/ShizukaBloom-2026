//
//  GoalCreateView.swift
//  Shizuka Bloom
//

import SwiftUI

struct GoalCreateView: View {
    @EnvironmentObject var goalsStore: GoalsStore
    @EnvironmentObject var sensorStore: SensorStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    @State private var title: String = ""
    @State private var date: Date = Date()

    private let minuteStep: Int = 5
    @State private var startHM: HM = HM(hour: 0, minute: 0)
    @State private var endHM: HM = HM(hour: 0, minute: 0)

    @State private var selectedSensors: Set<SensorType> = [.screen]
    @State private var selectedFlower: FlowerType = .sakura

    // MARK: - Colors
    private var pageBG: Color { Color(.systemBackground) }
    private var cardBG: Color { Color(.secondarySystemBackground) }
    private var primaryText: Color { Color(.label) }
    private var secondaryText: Color { Color(.secondaryLabel) }

    private var softPurpleCardBG: Color {
        colorScheme == .dark ? Color(.secondarySystemBackground)
        : Color(red: 0.95, green: 0.90, blue: 0.98)
    }

    private var softBlueCardBG: Color {
        colorScheme == .dark ? Color(.secondarySystemBackground)
        : Color(red: 0.90, green: 0.95, blue: 1.00)
    }

    // MARK: - HM
    struct HM: Hashable {
        var hour: Int
        var minute: Int
    }

    private var timeSlots: [HM] {
        var result: [HM] = []
        for h in 0..<24 {
            for m in stride(from: 0, to: 60, by: minuteStep) {
                result.append(HM(hour: h, minute: m))
            }
        }
        return result
    }

    private func hmText(_ hm: HM) -> String {
        String(format: "%02d:%02d", hm.hour, hm.minute)
    }

    var body: some View {
        ZStack {
            pageBG.ignoresSafeArea()

            VStack(spacing: 12) {
                topBar
                    .padding(.horizontal, 18)
                    .padding(.top, 10)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        goalCard
                        sensorCard
                        flowerCard

                        createButton
                            .padding(.top, 8)
                            .padding(.bottom, 22)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 2)
                }
            }
        }
        .onAppear {
            bootstrapInitialTimes()
            normalizeTimes()
        }
        .onChange(of: date) { _ in normalizeTimes() }
        .onChange(of: startHM) { _ in normalizeTimes() }
        .onChange(of: endHM) { _ in normalizeTimes() }
    }

    // MARK: - TopBar
    private var topBar: some View {
        ZStack {
            LinearGradient(
                colors: topBarGradientColors,
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(height: 66)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.35 : 0.14),
                    radius: 10, x: 0, y: 8)

            Text("app_title") // Focus Bloom 🌸
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)

            HStack {
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white.opacity(0.95))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
            }
            .padding(.horizontal, 10)
        }
    }

    private var topBarGradientColors: [Color] {
        if colorScheme == .dark {
            return [
                Color(red: 0.22, green: 0.28, blue: 0.70),
                Color(red: 0.45, green: 0.20, blue: 0.55)
            ]
        } else {
            return [
                Color(red: 0.36, green: 0.45, blue: 0.92),
                Color(red: 0.55, green: 0.38, blue: 0.78)
            ]
        }
    }

    // MARK: - Goal card
    private var goalCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("goal_create_title")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(primaryText.opacity(0.92))

            TextField(LocalizedStringKey("goal_create_placeholder_title"), text: $title)
                .font(.system(size: 16, weight: .semibold))
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
                .background(cardBG)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.black.opacity(colorScheme == .dark ? 0.28 : 0.08), lineWidth: 1)
                )

            dateChip

            HStack(spacing: 14) {
                timeWheel(titleKey: "goal_create_start", selection: $startHM)
                Text("goal_create_range_separator") // 〜
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(secondaryText.opacity(0.7))
                    .padding(.top, 18)
                timeWheel(titleKey: "goal_create_end", selection: $endHM)
            }
        }
        .padding(18)
        .background(softPurpleCardBG)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.20 : 0.10),
                radius: 14, x: 0, y: 10)
    }

    private var dateChip: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(cardBG.opacity(colorScheme == .dark ? 0.95 : 0.90))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Color.black.opacity(colorScheme == .dark ? 0.25 : 0.06), lineWidth: 1)
                )

            HStack(spacing: 10) {
                Image(systemName: "calendar")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(secondaryText)

                DatePicker("", selection: $date, in: Date()..., displayedComponents: .date)
                    .labelsHidden()
                    .datePickerStyle(.compact)

                Spacer()
            }
            .padding(.horizontal, 14)
        }
        .frame(height: 56)
    }

    private func timeWheel(titleKey: String, selection: Binding<HM>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(LocalizedStringKey(titleKey))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(secondaryText)

            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(cardBG.opacity(colorScheme == .dark ? 0.95 : 0.90))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(Color.black.opacity(colorScheme == .dark ? 0.25 : 0.06), lineWidth: 1)
                    )

                Picker("", selection: selection) {
                    ForEach(timeSlots, id: \.self) { hm in
                        Text(hmText(hm)).tag(hm)
                    }
                }
                .pickerStyle(.wheel)
                .padding(.horizontal, 6)
                .clipped()
            }
            .frame(height: 120)
        }
        .frame(maxWidth: .infinity)
    }

    
    // MARK: - Sensor card
    private var sensorCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(Color.orange.opacity(colorScheme == .dark ? 0.22 : 0.18))
                        .frame(width: 28, height: 28)
                    Image(systemName: "dot.radiowaves.left.and.right")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.orange)
                }

                Text("goal_create_sensor_title")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(primaryText.opacity(0.92))
            }

            // ✅ 1st screenshot風：HStackで3つ並べる（サイズ固定でズレない）
            HStack(spacing: 12) {
                ForEach(SensorType.allCases, id: \.self) { s in
                    SensorMiniCard(
                        titleKey: s.titleKey,          // ← 下で追加するextension
                        systemImage: s.icon,
                        tint: s.tintColor,             // ← 下で追加するextension
                        isSelected: selectedSensors.contains(s),
                        disabled: selectedSensors.contains(s) && selectedSensors.count == 1
                    ) {
                        toggleSensor(s)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .center)

            Text("goal_create_sensor_hint")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(secondaryText.opacity(0.8))
                .padding(.top, 2)
        }
        .padding(18)
        .background(cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.18 : 0.08),
                radius: 14, x: 0, y: 10)
    }


    private func toggleSensor(_ s: SensorType) {
        if selectedSensors.contains(s) {
            if selectedSensors.count > 1 { selectedSensors.remove(s) }
        } else {
            selectedSensors.insert(s)
        }
    }

    private struct SensorMiniCard: View {
        @Environment(\.colorScheme) private var scheme

        let titleKey: String
        let systemImage: String
        let tint: Color
        let isSelected: Bool
        let disabled: Bool
        let action: () -> Void

        private var baseBG: Color {
            scheme == .dark ? Color(.secondarySystemBackground) : Color(.systemBackground)
        }

        private var fill: Color {
            // ✅ 1st screenshotの「薄い色背景」っぽく
            if scheme == .dark {
                return isSelected ? tint.opacity(0.22) : Color.white.opacity(0.06)
            } else {
                return isSelected ? tint.opacity(0.14) : Color.black.opacity(0.03)
            }
        }

        private var border: Color {
            // ✅ 選択時だけうっすら枠
            isSelected
            ? tint.opacity(scheme == .dark ? 0.55 : 0.45)
            : Color.black.opacity(scheme == .dark ? 0.0 : 0.0)
        }

        private var titleColor: Color {
            scheme == .dark ? .white.opacity(0.85) : .black.opacity(0.75)
        }

        private var iconColor: Color {
            // ✅ 未選択でもアイコンは tint を薄く残す
            isSelected ? tint : tint.opacity(scheme == .dark ? 0.55 : 0.70)
        }

        var body: some View {
            Button {
                if !disabled { action() }
            } label: {
                VStack(spacing: 8) {
                    Image(systemName: systemImage)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(iconColor)

                    Text(LocalizedStringKey(titleKey))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(titleColor)
                        .lineLimit(1)
                }
                // ✅ サイズ固定：ズレ・はみ出し防止
                .frame(maxWidth: .infinity)
                .frame(height: 72)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(baseBG)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(fill)
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(border, lineWidth: 1.5)
                )
                .shadow(
                    color: Color.black.opacity(scheme == .dark ? 0.30 : 0.10),
                    radius: 10, x: 0, y: 6
                )
                .opacity(disabled ? 0.55 : 1.0)
            }
            .buttonStyle(.plain)
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }


    // MARK: - Flower card
    private var flowerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "sparkle")
                    .foregroundStyle(primaryText.opacity(0.75))
                Text("goal_create_flower_title")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(primaryText.opacity(0.92))
            }

            HStack(spacing: 14) {
                ForEach(FlowerType.allCases, id: \.self) { f in
                    FlowerTile(
                        title: f.rawValue,
                        fallbackEmoji: f.emoji,
                        isSelected: selectedFlower == f
                    ) { selectedFlower = f }
                }
            }
        }
        .padding(18)
        .background(softBlueCardBG)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.18 : 0.08),
                radius: 14, x: 0, y: 10)
    }

    private struct FlowerTile: View {
        @Environment(\.colorScheme) private var scheme
        let title: String
        let fallbackEmoji: String
        let isSelected: Bool
        let action: () -> Void

        var body: some View {
            Button(action: action) {
                VStack(spacing: 10) {
                    Text(fallbackEmoji).font(.system(size: 28))
                    Text(title)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color(.secondaryLabel))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 96)
                .background(Color(.tertiarySystemBackground).opacity(scheme == .dark ? 0.95 : 0.90))
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(isSelected ? Color.blue.opacity(0.45)
                              : Color.black.opacity(scheme == .dark ? 0.25 : 0.06),
                                lineWidth: 1.2)
                )
                .shadow(color: Color.black.opacity(scheme == .dark ? 0.18 : 0.10),
                        radius: 10, x: 0, y: 8)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Create button
    private var createButton: some View {
        Button { createGoal() } label: {
            Text("goal_create_button")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(primaryText.opacity(0.92))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    LinearGradient(colors: createButtonGradientColors, startPoint: .top, endPoint: .bottom)
                )
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Color.purple.opacity(colorScheme == .dark ? 0.40 : 0.25), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.25 : 0.14),
                        radius: 12, x: 0, y: 8)
        }
        .buttonStyle(.plain)
        .disabled(!canCreate)
        .opacity(canCreate ? 1.0 : 0.35)
    }

    private var createButtonGradientColors: [Color] {
        if colorScheme == .dark {
            return [
                Color(red: 0.20, green: 0.18, blue: 0.28),
                Color(red: 0.28, green: 0.26, blue: 0.38)
            ]
        } else {
            return [
                Color(red: 0.93, green: 0.88, blue: 0.98),
                Color(red: 0.88, green: 0.90, blue: 1.00)
            ]
        }
    }

    // MARK: - Validation
    private var canCreate: Bool {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        guard combine(date: date, hm: endHM) > combine(date: date, hm: startHM) else { return false }
        return !selectedSensors.isEmpty
    }

    // MARK: - Create
    private func createGoal() {
        normalizeTimes()

        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let startDT = combine(date: date, hm: startHM)
        let endDT   = combine(date: date, hm: endHM)

        let goal = Goal(
            title: trimmed,
            date: Calendar.current.startOfDay(for: date),
            startTime: startDT,
            endTime: endDT,
            sensors: selectedSensors,
            flower: selectedFlower
        )

        goalsStore.add(goal)

        NotificationManager.shared.requestPermission()
        NotificationManager.shared.scheduleGoalReminder(goal: goal, minutesBefore: 10)

        dismiss()

        SensorType.allCases.forEach { sensorStore.setEnabled(false, for: $0) }
        selectedSensors.forEach { sensorStore.setEnabled(true, for: $0) }
    }

    // MARK: - Time rules
    private func bootstrapInitialTimes() {
        let now = ceilToStep(Date())
        let cal = Calendar.current
        startHM = HM(hour: cal.component(.hour, from: now), minute: cal.component(.minute, from: now))

        let end = cal.date(byAdding: .hour, value: 1, to: now) ?? now
        let endRounded = ceilToStep(end)
        endHM = HM(hour: cal.component(.hour, from: endRounded), minute: cal.component(.minute, from: endRounded))
    }

    private func normalizeTimes() {
        let now = Date()
        let cal = Calendar.current

        let startOfToday = cal.startOfDay(for: now)
        if cal.startOfDay(for: date) < startOfToday { date = startOfToday }

        var startDT = combine(date: date, hm: startHM)

        if cal.isDate(date, inSameDayAs: now), startDT < now {
            let rounded = ceilToStep(now)
            startHM = HM(hour: cal.component(.hour, from: rounded),
                         minute: cal.component(.minute, from: rounded))
            startDT = rounded
        }

        let endDT = combine(date: date, hm: endHM)
        if endDT <= startDT {
            let newEnd = cal.date(byAdding: .minute, value: minuteStep, to: startDT) ?? startDT
            let fixed = ceilToStep(newEnd)
            endHM = HM(hour: cal.component(.hour, from: fixed),
                       minute: cal.component(.minute, from: fixed))
        }
    }

    private func combine(date: Date, hm: HM) -> Date {
        let cal = Calendar.current
        return cal.date(bySettingHour: hm.hour, minute: hm.minute, second: 0, of: date) ?? date
    }

    private func ceilToStep(_ d: Date) -> Date {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year,.month,.day,.hour,.minute], from: d)
        let minute = comps.minute ?? 0
        let add = (minuteStep - (minute % minuteStep)) % minuteStep
        let base = cal.date(from: comps) ?? d
        return cal.date(byAdding: .minute, value: add, to: base) ?? d
    }
    
    
}

private extension SensorType {
    var titleKey: String {
        switch self {
        case .screen: return "sensor_title_screen"
        case .motion: return "sensor_title_motion"
        case .sound:  return "sensor_title_sound"
        }
    }

    var tintColor: Color {
        switch self {
        case .screen: return .blue
        case .motion: return .green
        case .sound:  return .orange
        }
    }
}
