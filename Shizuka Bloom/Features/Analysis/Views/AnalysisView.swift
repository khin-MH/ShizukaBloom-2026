//
//  AnalysisView.swift
//  Shizuka Bloom
//

import SwiftUI
import CoreData
import FirebaseAuth
import Charts

struct AnalysisView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.locale) private var locale
    @EnvironmentObject private var prefs: AppPreferences

    @State private var selectedTab: AnalysisTab = .focusTime
    @FetchRequest private var sessions: FetchedResults<Session>

    init() {
        let uid = Auth.auth().currentUser?.uid ?? "guest"
        _sessions = FetchRequest(
            sortDescriptors: [NSSortDescriptor(keyPath: \Session.endedAt, ascending: false)],
            predicate: NSPredicate(format: "uid == %@", uid),
            animation: .default
        )
    }

    // MARK: - Localize (AppPreferences)
    private var langId: String? {
        switch prefs.language {
        case .ja: return "ja"
        case .en: return "en"
        default: return nil
        }
    }

    private var LBundle: Bundle {
        guard let langId,
              let path = Bundle.main.path(forResource: langId, ofType: "lproj"),
              let b = Bundle(path: path)
        else { return .main }
        return b
    }

    private func L(_ key: String) -> String {
        NSLocalizedString(key, tableName: nil, bundle: LBundle, value: key, comment: "")
    }

    private func LF(_ key: String, _ args: CVarArg...) -> String {
        String(
            format: L(key),
            locale: Locale(identifier: langId ?? Locale.current.identifier),
            arguments: args
        )
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                Color(.systemGroupedBackground).ignoresSafeArea()

                // ✅ Fixed header
                headerFullTop
                    .zIndex(10)

                // ✅ Scrollable content under header
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {

                        // ✅ Reserve space for fixed header
                        Spacer().frame(height: headerReservedHeight)

                        statGrid
                        chartCard

                        NavigationLink {
                            AchievementCardListView()
                        } label: {
                            bigGradientButton(titleKey: "analysis_button_achievement_list")
                        }
                        .padding(.horizontal, 16)

                        Spacer(minLength: 20)
                    }
                    .padding(.bottom, 95) // tabBar spacing
                }
            }
            .navigationBarHidden(true)
            .toolbar(.visible, for: .tabBar)
        }
    }

    // ✅ This must match headerFullTop layout
    private var headerReservedHeight: CGFloat {
        // header height 70 + top padding 20 + bottom gap 14
        70 + 20 + 14
    }

    // MARK: - Weekly summary (existing logic)
    private var weeklySummary: WeeklySummary {
        WeeklySummary.fromCoreData(sessions: Array(sessions), date: Date(), calendar: .current)
    }

    // MARK: - Weekly aggregation (直近7日)
    private var last7Days: [Date] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        return (0..<7).compactMap { cal.date(byAdding: .day, value: -6 + $0, to: today) }
    }

    private func sessions(on day: Date) -> [Session] {
        let cal = Calendar.current
        let start = cal.startOfDay(for: day)
        let end = cal.date(byAdding: .day, value: 1, to: start)!
        return sessions.filter {
            guard let d = $0.endedAt else { return false }
            return (d >= start && d < end)
        }
    }

    // ✅ weekday label localized (Mon/Tue or 月/火)
    private func dayLabel(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.setLocalizedDateFormatFromTemplate("E") // short weekday
        return f.string(from: date)
    }

    // MARK: - Total Focus Time (Weekly) ✅ source-of-truth = CoreData seconds
    private var weeklyFocusedSeconds: Int {
        last7Days.reduce(0) { sum, day in
            sum + sessions(on: day).reduce(0) { $0 + Int($1.focusedSeconds) }
        }
    }

    private var weeklyFocusHM: (hours: Int, minutes: Int) {
        let totalMinutes = weeklyFocusedSeconds / 60
        let h = totalMinutes / 60
        let m = totalMinutes % 60
        return (h, m)
    }

    /// ✅ display for StatCard (localized)
    private var totalFocusDisplay: (value: String, unitKey: String) {
        // ✅ valueに「1h 6m / 1時間6分」まで含める（unitKeyは空）
        let text = durationText(hours: weeklyFocusHM.hours, minutes: weeklyFocusHM.minutes)
        return (text, "")
    }

    private func durationText(hours: Int, minutes: Int) -> String {
        let totalSec = max(0, hours) * 3600 + max(0, minutes) * 60

        let f = DateComponentsFormatter()
        f.allowedUnits = totalSec >= 3600 ? [.hour, .minute] : [.minute]
        f.unitsStyle = .abbreviated
        f.zeroFormattingBehavior = [.dropAll]

        var cal = Calendar.current
        cal.locale = Locale(identifier: langId ?? Locale.current.identifier)
        f.calendar = cal

        return f.string(from: TimeInterval(totalSec)) ?? "0m"
    }

    // MARK: - Chart data (raw minutes, Int)
    private var weeklyFocusMinutes: [DayValue] {
        last7Days.map { day in
            let sec = sessions(on: day).reduce(0) { $0 + Int($1.focusedSeconds) }
            return DayValue(day: dayLabel(day), value: sec / 60)
        }
    }

    // ✅ 分/時間 自動切替（2時間以上の日があれば hours）
    private var focusChartUsesHours: Bool {
        let maxMin = weeklyFocusMinutes.map(\.value).max() ?? 0
        return maxMin >= 120
    }

    private var focusChartUnitText: String {
        focusChartUsesHours
        ? NSLocalizedString("unit_hours", comment: "")
        : NSLocalizedString("unit_minutes", comment: "")
    }

    // ✅ Areaチャート用（valueは分 or 時間、minutesは必ず分）
    private var weeklyFocusForChart: [DayValueDouble] {
        last7Days.map { day in
            let sec = sessions(on: day).reduce(0) { $0 + Int($1.focusedSeconds) }
            let minutesInt = sec / 60
            let minutes = Double(minutesInt)
            let v = focusChartUsesHours ? (minutes / 60.0) : minutes
            return DayValueDouble(day: dayLabel(day), value: v, minutes: minutesInt)
        }
    }

    // ✅ y上限を “きり上げ” して見栄え安定
    private var focusYMax: Double {
        let maxV = weeklyFocusForChart.map(\.value).max() ?? 1
        return max(1, ceil(maxV + 0.2))
    }

    private var weeklyAchievementPercent: [DayValue] {
        last7Days.map { day in
            let items = sessions(on: day)
            let focused = items.reduce(0) { $0 + Int($1.focusedSeconds) }
            let planned = items.reduce(0) { $0 + Int($1.plannedSeconds) }
            let pct: Int = planned > 0 ? Int((Double(focused) / Double(planned) * 100).rounded()) : 0
            return DayValue(day: dayLabel(day), value: pct)
        }
    }

    private func isAchieved(_ s: Session) -> Bool {
        let planned = Int(s.plannedSeconds)
        if planned <= 0 { return false }
        return Double(Int(s.focusedSeconds)) / Double(planned) >= 0.8
    }

    private var weeklyAchievedFlag: [DayValue] {
        last7Days.map { day in
            let ok = sessions(on: day).contains(where: { isAchieved($0) })
            return DayValue(day: dayLabel(day), value: ok ? 1 : 0)
        }
    }

    // ✅ ラベル（分でも時間でも “h m” 表示）
    private func hmLabel(minutes: Int) -> String {
        let h = max(0, minutes) / 60
        let m = max(0, minutes) % 60
        if h > 0 {
            if m == 0 { return "\(h)h" }
            return "\(h)h\(m)m"
        }
        return "\(m)m"
    }

    // MARK: - Header (FIXED)
    private var headerFullTop: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.42, green: 0.46, blue: 0.92),
                            Color(red: 0.53, green: 0.38, blue: 0.80)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 70)
                .shadow(color: .black.opacity(0.10), radius: 14, x: 0, y: 10)

            Text(L("analysis_title"))
                .font(.system(size: 26, weight: .heavy))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.18), radius: 6, x: 0, y: 4)
        }
        .padding(.horizontal, 16)
        .padding(.top, 20)
        // small separator to emphasize fixed header
        .overlay(
            Rectangle()
                .fill(Color.black.opacity(colorScheme == .dark ? 0.25 : 0.06))
                .frame(height: 1),
            alignment: .bottom
        )
    }

    // MARK: - Stat Grid ✅ StatCard signature updated
    private var statGrid: some View {
        let spacing: CGFloat = 14

        return VStack(spacing: spacing) {
            HStack(spacing: spacing) {
                StatCard(
                    bg: LinearGradient(
                        colors: [Color.blue.opacity(0.95), Color.cyan.opacity(0.75)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ),
                    icon: "clock.fill",
                    titleKey: "analysis_stat_total_focus",
                    value: totalFocusDisplay.value,
                    unitKey: totalFocusDisplay.unitKey
                )

                StatCard(
                    bg: LinearGradient(
                        colors: [Color.green.opacity(0.95), Color.teal.opacity(0.75)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ),
                    icon: "target",
                    titleKey: "analysis_stat_achievement",
                    value: "\(weeklySummary.achievementPercent)",
                    unitKey: "unit_percent"
                )
            }

            HStack(spacing: spacing) {
                StatCard(
                    bg: LinearGradient(
                        colors: [Color.purple.opacity(0.95), Color.indigo.opacity(0.75)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ),
                    icon: "iphone",
                    titleKey: "analysis_stat_detox",
                    value: weeklySummary.detoxText,
                    unitKey: "unit_minutes"
                )

                StatCard(
                    bg: LinearGradient(
                        colors: [Color.orange.opacity(0.95), Color.red.opacity(0.80)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ),
                    icon: "flame.fill",
                    titleKey: "analysis_stat_streak",
                    value: "\(weeklySummary.streakDays)",
                    unitKey: "unit_days"
                )
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Dark theme chart styles
    private var chartSurface: Color {
        colorScheme == .dark ? Color(.secondarySystemBackground) : .white
    }

    private var chartStroke: Color {
        colorScheme == .dark ? Color.white.opacity(0.10) : Color.black.opacity(0.06)
    }

    private var axisLabel: Color {
        colorScheme == .dark ? .white.opacity(0.85) : .black.opacity(0.70)
    }

    private var gridLine: Color {
        colorScheme == .dark ? .white.opacity(0.12) : .black.opacity(0.08)
    }

    private var bubbleBG: some ShapeStyle {
        colorScheme == .dark
        ? AnyShapeStyle(.ultraThinMaterial)
        : AnyShapeStyle(Color.black.opacity(0.85))
    }

    private var bubbleFG: Color {
        colorScheme == .dark ? .white.opacity(0.92) : .white
    }

    // MARK: - Chart Card
    private var chartCard: some View {
        VStack(spacing: 12) {
            Picker("", selection: $selectedTab) {
                Text("analysis_tab_focus").tag(AnalysisTab.focusTime)
                Text("analysis_tab_achievement").tag(AnalysisTab.achievementRate)
                Text("analysis_tab_streak").tag(AnalysisTab.streak)
            }
            .pickerStyle(.segmented)
            .tint(colorScheme == .dark ? Color.white.opacity(0.85) : Color.purple.opacity(0.9))
            .padding(.horizontal, 12)
            .padding(.top, 12)

            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(chartSurface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(chartStroke, lineWidth: 1)
                    )

                VStack(spacing: 10) {
                    HStack {
                        Text(LocalizedStringKey(selectedTab.titleKey))
                            .font(.headline)
                            .foregroundStyle(axisLabel)
                        Spacer()
                        Image(systemName: "line.3.horizontal")
                            .foregroundStyle(axisLabel.opacity(0.7))
                    }
                    .padding(.horizontal, 14)

                    chartBodyStyled
                        .frame(height: 170)
                        .padding(.horizontal, 14)

                    HStack(spacing: 8) {
                        Image(systemName: "chart.xyaxis.line")
                            .foregroundStyle(axisLabel.opacity(0.75))

                        if selectedTab == .focusTime {
                            Text(String.localizedStringWithFormat(
                                NSLocalizedString("analysis_last7days_with_unit_format", comment: ""),
                                focusChartUnitText
                            ))
                            .font(.footnote)
                            .foregroundStyle(axisLabel.opacity(0.75))
                        } else {
                            Text("analysis_last7days")
                                .font(.footnote)
                                .foregroundStyle(axisLabel.opacity(0.75))
                        }

                        Spacer()
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 12)
                }
            }
            .shadow(color: .black.opacity(colorScheme == .dark ? 0.35 : 0.08),
                    radius: 10, x: 0, y: 6)
            .padding(.horizontal, 16)
        }
    }

    @ViewBuilder
    private var chartBodyStyled: some View {
        chartBody
            .chartXAxis {
                AxisMarks { _ in
                    AxisGridLine().foregroundStyle(gridLine)
                    AxisTick().foregroundStyle(gridLine)
                    AxisValueLabel().foregroundStyle(axisLabel)
                }
            }
            .chartYAxis {
                AxisMarks { _ in
                    AxisGridLine().foregroundStyle(gridLine)
                    AxisTick().foregroundStyle(gridLine)
                    AxisValueLabel().foregroundStyle(axisLabel)
                }
            }
    }

    @ViewBuilder
    private var chartBody: some View {
        switch selectedTab {
        case .focusTime:
            Chart(weeklyFocusForChart) { item in
                AreaMark(
                    x: .value("Day", item.day),
                    y: .value(focusChartUnitText, item.value)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.purple.opacity(0.55), Color.purple.opacity(0.10)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                LineMark(
                    x: .value("Day", item.day),
                    y: .value(focusChartUnitText, item.value)
                )
                .interpolationMethod(.catmullRom)
                .lineStyle(.init(lineWidth: 3, lineCap: .round, lineJoin: .round))
                .foregroundStyle(Color.purple.opacity(0.90))

                PointMark(
                    x: .value("Day", item.day),
                    y: .value(focusChartUnitText, item.value)
                )
                .symbolSize(35)
                .foregroundStyle(Color.purple.opacity(0.95))
                .annotation(position: .top, alignment: .center) {
                    Text(hmLabel(minutes: item.minutes))
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(bubbleFG)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(bubbleBG)
                        .clipShape(Capsule())
                        .shadow(color: .black.opacity(colorScheme == .dark ? 0.0 : 0.18),
                                radius: 4, x: 0, y: 2)
                }

            }
            .chartYAxisLabel(focusChartUnitText)
            .chartYScale(domain: 0...focusYMax)

        case .achievementRate:
            Chart(weeklyAchievementPercent) { item in
                BarMark(
                    x: .value("Day", item.day),
                    y: .value("Percent", item.value)
                )
                .foregroundStyle(Color.green.opacity(0.85))
            }
            .chartYScale(domain: 0...100)

        case .streak:
            Chart(weeklyAchievedFlag) { item in
                BarMark(
                    x: .value("Day", item.day),
                    y: .value("Achieved", item.value)
                )
                .foregroundStyle(Color.orange.opacity(0.85))
            }
            .chartYScale(domain: 0...1)
        }
    }

    // MARK: - Button
    private func bigGradientButton(titleKey: String) -> some View {
        ZStack {
            LinearGradient(
                colors: [Color.blue.opacity(0.85), Color.pink.opacity(0.85), Color.red.opacity(0.85)],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(height: 62)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

            HStack {
                Text(LocalizedStringKey(titleKey))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white.opacity(0.95))
            }
            .padding(.horizontal, 18)
        }
    }
}

// MARK: - Models / Helpers
private enum AnalysisTab: String {
    case focusTime, achievementRate, streak

    var titleKey: String {
        switch self {
        case .focusTime: return "analysis_tab_focus"
        case .achievementRate: return "analysis_tab_achievement"
        case .streak: return "analysis_tab_streak"
        }
    }
}

private struct DayValue: Identifiable {
    let id = UUID()
    let day: String
    let value: Int
}

private struct DayValueDouble: Identifiable {
    let id = UUID()
    let day: String
    let value: Double
    let minutes: Int
}
