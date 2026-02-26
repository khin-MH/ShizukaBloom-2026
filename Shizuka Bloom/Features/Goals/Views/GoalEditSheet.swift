//
//  GoalEditSheet.swift
//  Shizuka Bloom
//

import SwiftUI

struct GoalEditSheet: View {
    @EnvironmentObject private var goalsStore: GoalsStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    private let original: Goal
    private let minuteStep: Int = 5

    @State private var title: String
    @State private var date: Date
    @State private var startHM: HM
    @State private var endHM: HM

    @State private var selectedSensors: Set<SensorType>
    @State private var selectedFlower: FlowerType

    @State private var showError = false
    @State private var errorMessage = ""

    struct HM: Hashable {
        var hour: Int
        var minute: Int
    }

    init(goal: Goal) {
        self.original = goal

        let cal = Calendar.current
        _title = State(initialValue: goal.title)
        _date = State(initialValue: goal.date)

        _startHM = State(initialValue: HM(
            hour: cal.component(.hour, from: goal.startTime),
            minute: cal.component(.minute, from: goal.startTime)
        ))
        _endHM = State(initialValue: HM(
            hour: cal.component(.hour, from: goal.endTime),
            minute: cal.component(.minute, from: goal.endTime)
        ))

        _selectedSensors = State(initialValue: goal.sensors)
        _selectedFlower = State(initialValue: goal.flower)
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

    private var pageBG: Color { Color(.systemGroupedBackground) }
    private var cardBG: Color { Color(.secondarySystemBackground) }
    private var stroke: Color { Color.black.opacity(colorScheme == .dark ? 0.30 : 0.10) }

    var body: some View {
        NavigationStack {
            ZStack {
                pageBG.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        titleCard
                        dateCard
                        timeCard
                        sensorCard
                        flowerCard
                        hintCard
                        saveButton
                        Spacer(minLength: 24)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 14)
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle(Text("goal_edit_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("common_cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("common_save") { save() }
                        .fontWeight(.bold)
                }
            }
            .onAppear { normalizeTimes() }
            .onChange(of: date) { _ in normalizeTimes() }
            .onChange(of: startHM) { _ in normalizeTimes() }
            .onChange(of: endHM) { _ in normalizeTimes() }
            .alert(Text("goal_edit_error_title"), isPresented: $showError) {
                Button("common_ok", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    private var titleCard: some View {
        card {
            VStack(alignment: .leading, spacing: 10) {
                headerRow(icon: "pencil", titleKey: "goal_edit_section_title")
                TextField(LocalizedStringKey("goal_edit_title_placeholder"), text: $title)
                    .textInputAutocapitalization(.words)
                    .disableAutocorrection(true)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 12)
                    .background(Color(.systemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }

    private var dateCard: some View {
        card {
            VStack(alignment: .leading, spacing: 10) {
                headerRow(icon: "calendar", titleKey: "goal_edit_section_date")
                DatePicker("",
                           selection: $date,
                           in: Date()...,
                           displayedComponents: .date)
                .datePickerStyle(.compact)
            }
        }
    }

    private var timeCard: some View {
        card {
            VStack(alignment: .leading, spacing: 12) {
                headerRow(icon: "clock", titleKey: "goal_edit_section_time")

                VStack(spacing: 12) {
                    timeWheel(titleKey: "goal_create_start", selection: $startHM)
                    timeWheel(titleKey: "goal_create_end", selection: $endHM)
                }

                Text("goal_edit_time_hint")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var sensorCard: some View {
        card {
            VStack(alignment: .leading, spacing: 12) {
                headerRow(icon: "sensor.tag.radiowaves.forward.fill", titleKey: "goal_edit_section_sensors")

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(SensorType.allCases, id: \.self) { s in
                        sensorChip(s)
                    }
                }
            }
        }
    }

    private func sensorChip(_ s: SensorType) -> some View {
        let isOn = selectedSensors.contains(s)
        return Button {
            toggleSensor(s, !isOn)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: s.icon)
                    .font(.system(size: 14, weight: .bold))
                Text(s.rawValue)
                    .font(.system(size: 13, weight: .bold))
                Spacer()
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 15, weight: .bold))
                    .opacity(isOn ? 1 : 0.35)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .background(isOn ? Color.purple.opacity(colorScheme == .dark ? 0.28 : 0.14) : Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(isOn ? Color.purple.opacity(0.55) : stroke, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(isOn && selectedSensors.count == 1)
    }

    private var flowerCard: some View {
        card {
            VStack(alignment: .leading, spacing: 10) {
                headerRow(icon: "leaf.fill", titleKey: "goal_edit_section_flower")
                Picker("", selection: $selectedFlower) {
                    ForEach(FlowerType.allCases, id: \.self) { f in
                        Text("\(f.emoji)  \(f.rawValue)").tag(f)
                    }
                }
                .pickerStyle(.menu)
            }
        }
    }

    private var hintCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("goal_edit_hint_title")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.secondary)
            Text("goal_edit_hint_body")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 6)
        .padding(.top, 4)
    }

    private var saveButton: some View {
        Button {
            save()
        } label: {
            ZStack {
                LinearGradient(
                    colors: [Color.blue.opacity(0.85), Color.purple.opacity(0.85), Color.pink.opacity(0.85)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                HStack {
                    Text("common_save")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white.opacity(0.95))
                }
                .padding(.horizontal, 18)
            }
        }
        .buttonStyle(.plain)
        .padding(.top, 6)
    }

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack { content() }
            .padding(14)
            .background(cardBG)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(stroke, lineWidth: 1)
            )
    }

    private func headerRow(icon: String, titleKey: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(Color.purple.opacity(0.95))
            Text(LocalizedStringKey(titleKey))
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Color(.label))
            Spacer()
        }
    }

    private func timeWheel(titleKey: String, selection: Binding<HM>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(LocalizedStringKey(titleKey))
                .font(.footnote)
                .foregroundStyle(.secondary)

            Picker("", selection: selection) {
                ForEach(timeSlots, id: \.self) { hm in
                    Text(hmText(hm)).tag(hm)
                }
            }
            .pickerStyle(.wheel)
            .frame(height: 120)
            .clipped()
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    // MARK: - Actions
    private func toggleSensor(_ s: SensorType, _ newValue: Bool) {
        if newValue {
            selectedSensors.insert(s)
        } else {
            if selectedSensors.count > 1 { selectedSensors.remove(s) }
        }
    }

    private func save() {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmed.isEmpty else {
            errorMessage = NSLocalizedString("goal_edit_error_empty_title", comment: "")
            showError = true
            return
        }

        guard !selectedSensors.isEmpty else {
            errorMessage = NSLocalizedString("goal_edit_error_no_sensor", comment: "")
            showError = true
            return
        }

        let startDT = combine(date: date, hm: startHM)
        let endDT   = combine(date: date, hm: endHM)

        if startDT < Date() {
            errorMessage = NSLocalizedString("goal_edit_error_past_start", comment: "")
            showError = true
            return
        }

        if endDT <= startDT {
            errorMessage = NSLocalizedString("goal_edit_error_end_before_start", comment: "")
            showError = true
            return
        }

        var updated = original
        updated.title = trimmed
        updated.date = Calendar.current.startOfDay(for: date)
        updated.startTime = startDT
        updated.endTime = endDT
        updated.sensors = selectedSensors
        updated.flower = selectedFlower

        goalsStore.replace(updated, rescheduleReminder: true)
        dismiss()
    }

    // MARK: - Time helpers
    private func normalizeTimes() {
        let now = Date()
        let cal = Calendar.current

        let startDT = combine(date: date, hm: startHM)

        if cal.isDateInToday(date), startDT < now {
            let rounded = ceilToStep(now)
            startHM = HM(
                hour: cal.component(.hour, from: rounded),
                minute: cal.component(.minute, from: rounded)
            )
        }

        let fixedStartDT = combine(date: date, hm: startHM)
        let endDT = combine(date: date, hm: endHM)

        if endDT <= fixedStartDT {
            let fixed = ceilToStep(cal.date(byAdding: .minute, value: minuteStep, to: fixedStartDT) ?? fixedStartDT)
            endHM = HM(
                hour: cal.component(.hour, from: fixed),
                minute: cal.component(.minute, from: fixed)
            )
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
