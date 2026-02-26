//
//  MainTabView.swift
//  Shizuka Bloom
//

import SwiftUI
import Combine

// ✅ TabBar hide/show event
extension Notification.Name {
    static let sbSetTabBarHidden = Notification.Name("sbSetTabBarHidden")
}

// ✅ Keyboard observer
final class KeyboardObserver: ObservableObject {
    @Published var isVisible: Bool = false
    private var cancellables = Set<AnyCancellable>()

    init() {
        let willShow = NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)
            .map { _ in true }

        let willHide = NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)
            .map { _ in false }

        Publishers.Merge(willShow, willHide)
            .receive(on: RunLoop.main)
            .assign(to: &$isVisible)
    }
}

struct MainTabView: View {
    @State private var selectedTab: Tab = .home
    @State private var showCreateGoal = false

    @State private var selectedGoalForFocus: Goal? = nil
    @State private var isFocusPresented: Bool = false

    @StateObject private var goalsStore = GoalsStore()
    @StateObject private var sensorStore = SensorStore()
    @StateObject private var focusSession = FocusSessionManager()

    // ✅ keyboard + tabbar control
    @StateObject private var keyboard = KeyboardObserver()
    @State private var tabBarHidden: Bool = false

    @Environment(\.colorScheme) private var colorScheme

    // ✅ Global preferences (Test Mode, Theme, Language...)
    @EnvironmentObject private var prefs: AppPreferences

    enum Tab { case home, goals, group, analysis }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            if isFocusPresented, let goal = selectedGoalForFocus {
                ZStack {
                    Color.white.ignoresSafeArea()

                    FocusView(goal: goal, isPresented: $isFocusPresented)
                        .environmentObject(goalsStore)
                        .environmentObject(sensorStore)
                        .environmentObject(focusSession)
                        .interactiveDismissDisabled(true)
                }
                .zIndex(10)

            } else {
                mainTabs
                    .zIndex(0)
            }

            // ✅ Global TEST badge (shows on every screen)
            if prefs.isTestMode {
                testBadge
                    .padding(.top, 14)
                    .padding(.trailing, 14)
                    .zIndex(999)
                    .transition(.opacity.combined(with: .scale))
            }
        }
        .animation(.easeInOut(duration: 0.18), value: prefs.isTestMode)
        .onChange(of: selectedTab) { _ in
            tabBarHidden = false
        }
        .onChange(of: isFocusPresented) { newValue in
            if !newValue {
                selectedGoalForFocus = nil
                selectedTab = .goals
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .sbSetTabBarHidden)) { noti in
            if let hidden = noti.object as? Bool {
                tabBarHidden = hidden
            }
        }
        .fullScreenCover(isPresented: $showCreateGoal) {
            GoalCreateView()
                .environmentObject(goalsStore)
                .environmentObject(sensorStore)
        }
    }

    private var mainTabs: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                HomeView()
                    .tag(Tab.home)

                GoalsListView(onTapGoal: { goal in
                    selectedTab = .goals
                    selectedGoalForFocus = goal
                    isFocusPresented = true
                })
                .tag(Tab.goals)

                GroupCreateJoinPickerView()
                    .tag(Tab.group)

                AnalysisView()
                    .tag(Tab.analysis)
            }
            .environmentObject(goalsStore)
            .environmentObject(sensorStore)
            .environmentObject(focusSession)
            .toolbar(tabBarHidden ? .hidden : .visible, for: .tabBar)

            if !keyboard.isVisible && !tabBarHidden {
                bottomBar
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.18), value: keyboard.isVisible)
        .animation(.easeInOut(duration: 0.18), value: tabBarHidden)
    }

    // MARK: - Global Test Badge
    private var testBadge: some View {
        HStack(spacing: 8) {
            Image(systemName: "testtube.2")
                .font(.system(size: 12, weight: .bold))

            Text("TEST MODE")
                .font(.system(size: 12, weight: .black))

            Text("\(prefs.testSeconds)s")
                .font(.system(size: 11, weight: .bold))
                .opacity(0.9)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .foregroundStyle(.white)
        .background(
            Capsule()
                .fill(Color.orange.opacity(0.92))
                .shadow(color: .black.opacity(0.18), radius: 10, x: 0, y: 6)
        )
        .accessibilityLabel("Test Mode \(prefs.testSeconds) seconds")
    }

    // MARK: - Custom Bottom Bar
    private var bottomBar: some View {
        let barBG: Color = (colorScheme == .dark)
            ? Color(.secondarySystemBackground).opacity(0.92)
            : Color(.systemBackground).opacity(0.88)

        let barStroke: Color = (colorScheme == .dark)
            ? .white.opacity(0.10)
            : .black.opacity(0.06)

        return ZStack {
            HStack {
                tabButton(.home, icon: "house.fill", titleKey: "tab_home")
                tabButton(.goals, icon: "list.bullet.clipboard", titleKey: "tab_goals")

                Spacer().frame(width: 72)

                tabButton(.group, icon: "person.2.fill", titleKey: "tab_group")
                tabButton(.analysis, icon: "chart.bar.fill", titleKey: "tab_analysis")
            }
            .padding(.horizontal, 18)
            .padding(.top, 10)
            .padding(.bottom, 22)
            .background(
                barBG
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(barStroke, lineWidth: 1)
                    )
            )
            .padding(.horizontal, 14)
            .shadow(color: .black.opacity(colorScheme == .dark ? 0.35 : 0.08),
                    radius: 12, x: 0, y: 6)

            Button {
                showCreateGoal = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(colorScheme == .dark ? .white : .black.opacity(0.75))
                    .frame(width: 58, height: 58)
                    .background(
                        (colorScheme == .dark ? Color(.tertiarySystemBackground) : Color.white)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(barStroke, lineWidth: 1))
                    )
                    .shadow(color: .black.opacity(colorScheme == .dark ? 0.40 : 0.14),
                            radius: 10, x: 0, y: 6)
            }
            .offset(y: -28)
        }
        .padding(.bottom, 6)
    }

    private func tabButton(_ tab: Tab, icon: String, titleKey: String) -> some View {
        let selected = (selectedTab == tab)

        let fg: Color = {
            if selected {
                return colorScheme == .dark ? .white.opacity(0.92) : .black.opacity(0.85)
            } else {
                return colorScheme == .dark ? .white.opacity(0.45) : .black.opacity(0.35)
            }
        }()

        return Button { selectedTab = tab } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                Text(LocalizedStringKey(titleKey))
                    .font(.system(size: 11, weight: .semibold))
            }
            .foregroundStyle(fg)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}
