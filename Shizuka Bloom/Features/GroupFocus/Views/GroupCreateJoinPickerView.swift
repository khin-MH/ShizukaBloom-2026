//
//  GroupCreateJoinPickerView.swift
//  Shizuka Bloom
//

import SwiftUI

struct GroupCreateJoinPickerView: View {

    enum Mode: String, CaseIterable, Identifiable {
        case create = "group_mode_create"
        case join   = "group_mode_join"
        var id: String { rawValue }
    }

    enum Route: Hashable {
        case focus(groupId: String)
    }

    @State private var mode: Mode = .create
    @State private var path = NavigationPath()

    // ✅ reset keys (force rebuild to clear inputs)
    @State private var resetCreateKey = UUID()
    @State private var resetJoinKey = UUID()

    @Environment(\.colorScheme) private var scheme
    @Environment(\.locale) private var locale   // ✅ ここに置く

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                GroupTheme.background(for: scheme).ignoresSafeArea()

                VStack(spacing: 14) {
                    GroupTheme.header(
                        titleKey: "group_title_create_join",
                        scheme: scheme
                    )

                    Picker("", selection: $mode) {
                        ForEach(Mode.allCases) { m in
                            Text(LocalizedStringKey(m.rawValue)).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 18)

                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 18) {
                            if mode == .create {
                                CreateSessionView()
                                    .id(resetCreateKey)
                            } else {
                                JoinSessionView(
                                    prefillCode: nil,
                                    onJoined: { groupId in
                                        path.append(Route.focus(groupId: groupId))
                                    }
                                )
                                .id(resetJoinKey)
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.bottom, 24)
                    }
                }
                .padding(.top, 10)
            }
            .navigationBarHidden(true)
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .focus(let groupId):
                    FocusRoomView(
                        groupId: groupId,
                        onExitToRoot: {
                            // ✅ Focus → Root に戻して、初期状態へ
                            path.removeLast(path.count)
                            mode = .create
                            resetCreateKey = UUID()
                            resetJoinKey = UUID()
                        }
                    )
                }
            }
            .onAppear {
                print("✅ env locale:", locale.identifier)
                print("✅ group_title_create_join =", String(localized: "group_title_create_join", bundle: .main))
            }
        }
    }
}

#Preview {
    GroupCreateJoinPickerView()
}
