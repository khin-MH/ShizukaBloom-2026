//
//  GoalsListView.swift
//  Shizuka Bloom
//

import SwiftUI

struct GoalsListView: View {
    let onTapGoal: (Goal) -> Void

    @EnvironmentObject var goalsStore: GoalsStore
    @Environment(\.colorScheme) private var colorScheme

    @State private var query: String = ""
    @State private var filter: Filter = .upcoming

    @State private var now: Date = Date()
    private let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    @State private var tappedGoal: Goal? = nil
    @State private var showGoalMenu: Bool = false

    @State private var editGoal: Goal? = nil

    @State private var deleteTargetGoal: Goal? = nil
    @State private var showDeleteConfirm: Bool = false

    enum Filter: String, CaseIterable, Identifiable {
        case upcoming
        case all
        var id: String { rawValue }

        var titleKey: String {
            switch self {
            case .upcoming: return "goals_filter_upcoming"
            case .all: return "goals_filter_all"
            }
        }
    }

    // MARK: - Theme
    private var pageBG: Color { Color(.systemBackground) }
    private var primaryText: Color { Color(.label) }
    private var secondaryText: Color { Color(.secondaryLabel) }
    private var stroke: Color { Color.black.opacity(colorScheme == .dark ? 0.30 : 0.10) }
    private var shadow: Color { Color.black.opacity(colorScheme == .dark ? 0.28 : 0.14) }

    private var headerGradient: LinearGradient {
        colorScheme == .dark
        ? LinearGradient(
            colors: [
                Color(red: 0.18, green: 0.14, blue: 0.32),
                Color(red: 0.30, green: 0.18, blue: 0.46)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        : LinearGradient(
            colors: [
                Color(red: 0.76, green: 0.71, blue: 0.94),
                Color(red: 0.63, green: 0.56, blue: 0.89)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var activeOnlyBase: [Goal] { goalsStore.activeGoals }

    private var goalsForList: [Goal] {
        var list = filteredBase(activeOnlyBase, filter: filter, now: now)
        list = searched(list, query: query)
        list = sortedForUI(list, now: now)
        return list
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                pageBG.ignoresSafeArea()

                VStack(spacing: 0) {
                    header

                    controls
                        .padding(.horizontal, 18)
                        .padding(.top, 12)

                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 14) {
                            if goalsForList.isEmpty {
                                emptyState.padding(.top, 22)
                            } else {
                                ForEach(goalsForList) { goal in
                                    Button {
                                        tappedGoal = goal
                                        showGoalMenu = true
                                    } label: {
                                        GoalRowCard(goal: goal, now: now)
                                            .opacity(goal.startTime < now ? 0.85 : 1.0)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 22)
                                                    .stroke(
                                                        goal.startTime < now
                                                        ? Color.red.opacity(0.6)
                                                        : Color.clear,
                                                        lineWidth: 1.5
                                                    )
                                            )
                                    }
                                    .buttonStyle(.plain)
                                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                        Button {
                                            editGoal = goal
                                        } label: {
                                            Label("goals_action_edit", systemImage: "pencil")
                                        }
                                        .tint(.blue)

                                        Button(role: .destructive) {
                                            deleteTargetGoal = goal
                                            showDeleteConfirm = true
                                        } label: {
                                            Label("goals_action_remove", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                            Spacer(minLength: 24)
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 14)
                        .padding(.bottom, 24)
                    }
                }
            }
            .onReceive(timer) { _ in now = Date() }

            .confirmationDialog(
                Text("goals_menu_title"),
                isPresented: $showGoalMenu,
                presenting: tappedGoal
            ) { goal in

                if goal.startTime >= now {
                    Button("goals_action_start") { onTapGoal(goal) }
                }

                Button("goals_action_edit") { editGoal = goal }

                Button("goals_action_remove", role: .destructive) {
                    deleteTargetGoal = goal
                    showDeleteConfirm = true
                }

                Button("common_cancel", role: .cancel) {}

            } message: { goal in
                if goal.startTime < now {
                    Text("goals_menu_message_past")
                } else {
                    Text("goals_menu_message_normal")
                }
            }

            .alert(Text("goals_remove_confirm_title"), isPresented: $showDeleteConfirm) {
                Button("goals_action_remove", role: .destructive) {
                    if let g = deleteTargetGoal {
                        goalsStore.remove(id: g.id)
                    }
                    deleteTargetGoal = nil
                }
                Button("common_cancel", role: .cancel) {
                    deleteTargetGoal = nil
                }
            } message: {
                Text("goals_remove_confirm_message")
            }

            .sheet(item: $editGoal) { goal in
                GoalEditSheet(goal: goal)
            }
        }
    }

    // MARK: - Header
    private var header: some View {
        ZStack(alignment: .topTrailing) {

            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(headerGradient)
                .frame(height: 80)
                .shadow(color: .black.opacity(0.10), radius: 14, x: 0, y: 10)

            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text(L("goals_title"))
                        .font(.system(size: 26, weight: .heavy))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.18), radius: 6, x: 0, y: 4)

                    Text(subtitleText)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                }

                Spacer()
            }
            .padding(.horizontal, 18)
            .padding(.top, 18)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }


    private var subtitleText: String {
        let activeCount = goalsStore.activeGoals.count

        if filter == .upcoming {
            return LF("goals_subtitle_upcoming_format",
                      upcomingCount,
                      activeCount)
        } else {
            return LF("goals_subtitle_all_format",
                      activeCount)
        }
    }


    private var upcomingCount: Int {
        goalsStore.activeGoals.filter { $0.endTime >= now }.count
    }

    // MARK: - Controls
    private var controls: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)

                TextField(LocalizedStringKey("goals_search_placeholder"), text: $query)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)

                if !query.isEmpty {
                    Button { query = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(stroke, lineWidth: 1)
            )
            .shadow(color: shadow.opacity(0.30), radius: 8, x: 0, y: 6)

            Picker("", selection: $filter) {
                ForEach(Filter.allCases) { f in
                    Text(LocalizedStringKey(f.titleKey)).tag(f)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    // MARK: - Empty
    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "tray")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(.secondary)

            Text("goals_empty_title")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(primaryText)

            Text("goals_empty_subtitle")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(secondaryText)
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(stroke, lineWidth: 1)
        )
    }

    // MARK: - Helpers
    private func filteredBase(_ base: [Goal], filter: Filter, now: Date) -> [Goal] {
        filter == .upcoming ? base.filter { $0.endTime >= now } : base
    }

    private func searched(_ base: [Goal], query: String) -> [Goal] {
        let q = query.lowercased()
        guard !q.isEmpty else { return base }
        return base.filter {
            $0.title.lowercased().contains(q)
            || $0.sensorsText.lowercased().contains(q)
            || $0.flower.rawValue.lowercased().contains(q)
        }
    }

    private func sortedForUI(_ list: [Goal], now: Date) -> [Goal] {
        list.sorted { $0.startTime < $1.startTime }
    }
    
    @EnvironmentObject private var prefs: AppPreferences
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

}
