//
//  HomeView.swift
//  Shizuka Bloom
//

import SwiftUI
import CoreData
import FirebaseAuth

struct HomeView: View {
    @EnvironmentObject private var goalsStore: GoalsStore
    @EnvironmentObject private var sensorStore: SensorStore
    @EnvironmentObject private var prefs: AppPreferences
    @Environment(\.managedObjectContext) private var moc
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.locale) private var locale

    @State private var showCreateGoal = false

    private var uid: String { Auth.auth().currentUser?.uid ?? "guest" }

    @FetchRequest private var sessions: FetchedResults<Session>

    init() {
        let uid = Auth.auth().currentUser?.uid ?? "guest"
        let request: NSFetchRequest<Session> = Session.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Session.endedAt, ascending: false)]
        request.predicate = NSPredicate(format: "uid == %@", uid)
        _sessions = FetchRequest(fetchRequest: request, animation: .default)
    }

    // MARK: - Header height (fixed)
    private var headerHeight: CGFloat { 80 }

    private var weeklySummary: WeeklySummary {
        WeeklySummary.fromCoreData(sessions: Array(sessions), date: Date(), calendar: .current)
    }

    private var dailyGoalKey: String { "\(uid)_daily_goal_minutes" }
    private var mottoKey: String { "\(uid)_focus_motto" }

    private var todayFocusedMinutes: Int {
        let cal = Calendar.current
        let start = cal.startOfDay(for: Date())
        let end = cal.date(byAdding: .day, value: 1, to: start)!
        let todaySessions = sessions.filter {
            guard let d = $0.endedAt else { return false }
            return d >= start && d < end
        }
        let sec = todaySessions.reduce(0) { $0 + Int($1.focusedSeconds) }
        return sec / 60
    }

    private var dailyGoalMinutes: Int {
        let saved = KeychainStore.loadString(key: dailyGoalKey)
        return Int(saved ?? "60") ?? 60
    }

    private var todayGoalProgress: Double {
        guard dailyGoalMinutes > 0 else { return 0 }
        return min(1.0, Double(todayFocusedMinutes) / Double(dailyGoalMinutes))
    }

    private var focusMotto: String {
        (KeychainStore.loadString(key: mottoKey) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Localize (same pattern as FocusRoomView)
    private var langId: String? {
        switch prefs.language {
        case .ja: return "ja"
        case .en: return "en"
        default: return nil // system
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
                // Background
                Color(.systemBackground).ignoresSafeArea()

                // ✅ Scroll area (everything except header)
                ScrollView {
                    VStack(spacing: 14) {
                        // ✅ Spacer so content doesn't hide behind fixed header
                        Color.clear.frame(height: headerHeight + 8)

                        dailyGoalCard
                        statsGrid.padding(.top, 2)
                        goalsSection.padding(.top, 2)
                    }
                    .padding(.bottom, 24)
                }

                // ✅ Fixed header (not scrolling)
                headerView
                    .padding(.top, 8)
                    .background(Color(.systemBackground).opacity(0.001))
                    .zIndex(10)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(isPresented: $showCreateGoal) {
            GoalCreateView()
                .environmentObject(goalsStore)
                .environmentObject(sensorStore)
                .environmentObject(prefs)
        }
    }

    // MARK: - Daily goal card
    private var dailyGoalCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L("home_today_goal_title"))
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.secondary)

                Spacer()

                Text(LF("home_today_goal_progress_format", todayFocusedMinutes, dailyGoalMinutes))
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.primary)
            }

            ProgressView(value: todayGoalProgress)
                .tint(Color.purple.opacity(0.9))
                .scaleEffect(x: 1, y: 1.35, anchor: .center)

            HStack {
                if todayGoalProgress >= 1 {
                    Text(L("home_today_goal_achieved"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    Text(LF("home_today_goal_remaining_format",
                            max(0, dailyGoalMinutes - todayFocusedMinutes)))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            if !focusMotto.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.green.opacity(0.8))
                    Text(focusMotto)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                .padding(.top, 2)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.black.opacity(colorScheme == .dark ? 0.20 : 0.06), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.20 : 0.08),
                radius: 10, x: 0, y: 8)
        .padding(.horizontal, 16)
    }

    // MARK: - Header (fixed)
    private var headerView: some View {
        ZStack(alignment: .topTrailing) {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.33, green: 0.55, blue: 0.98),
                            Color(red: 0.78, green: 0.25, blue: 0.92)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: headerHeight)
                .shadow(color: .black.opacity(0.10), radius: 14, x: 0, y: 10)

            HStack {
                Text(L("home_header_title"))
                    .font(.system(size: 26, weight: .heavy))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.18), radius: 6, x: 0, y: 4)

                Spacer()

                NavigationLink { SettingsView() } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.black.opacity(0.55))
                        .frame(width: 46, height: 46)
                        .background(.white.opacity(0.28))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 18)
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Stats grid
    private var statsGrid: some View {
        LazyVGrid(
            columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)],
            spacing: 14
        ) {
            StatCard(
                bg: LinearGradient(colors: [Color.blue.opacity(0.95), Color.cyan.opacity(0.70)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                icon: "clock.fill",
                titleKey: "home_stat_focus_title",
                value: weeklySummary.totalFocusText,
                unitKey: "unit_minutes"
            )

            StatCard(
                bg: LinearGradient(colors: [Color.green.opacity(0.95), Color.teal.opacity(0.70)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                icon: "target",
                titleKey: "home_stat_achievement_title",
                value: "\(weeklySummary.achievementPercent)",
                unitKey: "unit_percent"
            )

            StatCard(
                bg: LinearGradient(colors: [Color.purple.opacity(0.95), Color.indigo.opacity(0.70)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                icon: "iphone",
                titleKey: "home_stat_detox_title",
                value: weeklySummary.detoxText,
                unitKey: "unit_minutes"
            )

            StatCard(
                bg: LinearGradient(colors: [Color.orange.opacity(0.95), Color.red.opacity(0.78)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                icon: "flame.fill",
                titleKey: "home_stat_streak_title",
                value: "\(weeklySummary.streakDays)",
                unitKey: "unit_days"
            )
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Goals section
    private var goalsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(L("home_goals_title"))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.secondary)

                Spacer()

                Button {
                    showCreateGoal = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "plus.circle.fill")
                        Text(L("home_goals_add_button"))
                    }
                    .font(.system(size: 13, weight: .bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.purple.opacity(colorScheme == .dark ? 0.22 : 0.12))
                    .foregroundStyle(Color.purple.opacity(0.95))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)

            let upcoming = upcomingGoals(max: 2)

            if upcoming.isEmpty {
                EmptyGoalsView()
                    .padding(.horizontal, 16)
            } else {
                VStack(spacing: 12) {
                    ForEach(upcoming, id: \.goal.id) { item in
                        UpcomingMiniCard(
                            goal: item.goal,
                            start: item.start,
                            L: L,
                            LF: LF
                        )
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    private func upcomingGoals(max: Int) -> [(goal: Goal, start: Date)] {
        let now = Date()

        let future = goalsStore.activeGoals
            .map { ($0, $0.startDateTime) }
            .filter { $0.1 >= now }
            .sorted { $0.1 < $1.1 }

        return Array(future.prefix(max))
    }
}

// MARK: - Mini Card
private struct UpcomingMiniCard: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.locale) private var locale

    let goal: Goal
    let start: Date

    // ✅ injected localizers (so this struct stays simple)
    let L: (String) -> String
    let LF: (String, CVarArg...) -> String

    private var cardBG: Color { Color(.secondarySystemBackground) }
    private var secondaryText: Color { Color(.secondaryLabel) }
    private var stroke: Color { Color.black.opacity(colorScheme == .dark ? 0.30 : 0.10) }
    private var shadow: Color { Color.black.opacity(colorScheme == .dark ? 0.26 : 0.12) }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.purple.opacity(colorScheme == .dark ? 0.22 : 0.12))
                    .frame(width: 52, height: 52)
                Text(goal.flower.emoji).font(.system(size: 26))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(goal.title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color(.label))
                    .lineLimit(1)

                Text("\(formatDate(goal.date))  \(formatTime(goal.startTime))〜\(formatTime(goal.endTime))")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(secondaryText)

                // ✅ localized format
                Text(LF("home_upcoming_sensors_format",
                        goal.sensors.map { $0.rawValue }.sorted().joined(separator: " / ")))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(secondaryText)
                    .lineLimit(1)
            }

            Spacer()

            if let m = goal.minutesUntilStart() {
                Text(m == 0
                     ? L("home_upcoming_now")
                     : LF("home_upcoming_in_minutes_format", m)
                )
                .font(.system(size: 11, weight: .bold))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.blue.opacity(colorScheme == .dark ? 0.25 : 0.12))
                .foregroundStyle(Color.blue.opacity(0.95))
                .clipShape(Capsule())
            }
        }
        .padding(14)
        .background(cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(stroke, lineWidth: 1))
        .shadow(color: shadow, radius: 12, x: 0, y: 10)
    }

    private func formatDate(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.setLocalizedDateFormatFromTemplate("M/d(EEE)")
        return f.string(from: d)
    }

    private func formatTime(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.setLocalizedDateFormatFromTemplate("HH:mm")
        return f.string(from: d)
    }
}
