//
//  CreateSessionView.swift
//  Shizuka Bloom
//

import SwiftUI
import UIKit

struct CreateSessionView: View {

    // MARK: - Inputs
    @State private var title: String = ""
    @State private var purpose: String = ""
    @State private var durationMin: Int = 25
    @State private var showCreatedAlert = false
    @State private var hasCreatedGroup = false
    @State private var didCopy: Bool = false
    @State private var createdFirestoreGroupId: String = ""   // ✅ internal
    @State private var createdJoinCode: String = ""           // ✅ UI表示用

    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject private var prefs: AppPreferences

    // ✅ Start time (auto-start model)
    @State private var startMode: StartMode = .after10min
    @State private var scheduledStartAt: Date = Date().addingTimeInterval(10 * 60)

    enum StartMode: String, CaseIterable, Identifiable {
        case now = "group_start_mode_now"
        case after10min = "group_start_mode_after10"
        case pickTime = "group_start_mode_pick"
        var id: String { rawValue }
    }

    // Sensors
    @State private var useScreen: Bool = true
    @State private var useMotion: Bool = true
    @State private var useSound: Bool = false

    // Result
    @State private var createdGroupId: String = ""
    @State private var statusText: String = ""
    @State private var isCreating: Bool = false

    // ✅ Navigate to Join after create (creator also joins)
    @State private var goJoin: Bool = false
    @State private var createdStartAt: Date = Date()

    private var canCreate: Bool {
        !title.trimmed.isEmpty && !isCreating && !hasCreatedGroup
    }

    // MARK: - Localize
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
        String(format: L(key), locale: Locale(identifier: langId ?? Locale.current.identifier), arguments: args)
    }

    // MARK: - Body
    var body: some View {
        ZStack {
            GroupTheme.background(for: scheme).ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {

                    GroupTheme.card(scheme: scheme) {
                        VStack(alignment: .leading, spacing: 16) {

                            // Title
                            Text(L("group_create_title"))
                                .font(.headline)

                            // Group name
                            GroupTheme.field(
                                L("group_field_name"),
                                text: $title,
                                scheme: scheme
                            )

                            // Start mode
                            startSection

                            // Duration
                            Stepper(value: $durationMin, in: 5...180, step: 5) {
                                Text(LF("group_duration_format", durationMin))
                            }

                            // Invite code (after create)
                            codePill(
                                code: createdJoinCode.isEmpty ? "------" : createdJoinCode,
                                isPlaceholder: createdJoinCode.isEmpty
                            )

                            // ✅ Details section (ALWAYS visible)
                            detailsSection

                            // Status text
                            if !statusText.isEmpty {
                                Text(statusText)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            if !createdGroupId.isEmpty {
                                Text(LF("group_start_at_format",
                                        createdStartAt.formatted(date: .abbreviated, time: .shortened)))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            // Create button
                            Button {
                                createGroup()
                            } label: {
                                HStack(spacing: 10) {
                                    if isCreating { ProgressView() }
                                    Text(isCreating ? L("group_create_btn_creating") : L("group_create_btn_create"))
                                        .fontWeight(.semibold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(scheme == .dark ? .white : .black.opacity(0.85))
                            .background(primaryButtonBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .shadow(color: .black.opacity(scheme == .dark ? 0.25 : 0.08),
                                    radius: 10, x: 0, y: 6)
                            .opacity(canCreate ? 1 : 0.45)
                            .disabled(!canCreate)
                        }
                    }

                    Spacer(minLength: 18)
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)
                .padding(.bottom, 20)
            }
        }
        .alert(L("group_alert_created_title"), isPresented: $showCreatedAlert) {
            Button(L("common_ok"), role: .cancel) { }
        } message: {
            Text(L("group_alert_created_message"))
        }
        .background(
            NavigationLink("", isActive: $goJoin) {
                JoinSessionView(prefillCode: createdJoinCode) { joinedGroupId in
                    print("Joined:", joinedGroupId)
                }
            }
            .hidden()
        )
    }

    // MARK: - Sections

    private var startSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L("group_start_title"))
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Picker("", selection: $startMode) {
                ForEach(StartMode.allCases) { m in
                    Text(L(m.rawValue)).tag(m)
                }
            }
            .pickerStyle(.segmented)

            if startMode == .pickTime {
                DatePicker(
                    L("group_start_picker_label"),
                    selection: $scheduledStartAt,
                    in: Date()...Date().addingTimeInterval(24 * 60 * 60),
                    displayedComponents: [.date, .hourAndMinute]
                )
                .datePickerStyle(.compact)
            }
        }
    }

    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("group_details_title"))
                .font(.subheadline)
                .foregroundStyle(.secondary)

            GroupTheme.field(
                L("group_field_purpose_optional"),
                text: $purpose,
                scheme: scheme
            )

            VStack(spacing: 10) {
                Toggle(L("group_toggle_screen"), isOn: $useScreen)
                Toggle(L("group_toggle_motion"), isOn: $useMotion)
                Toggle(L("group_toggle_sound"), isOn: $useSound)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.primary.opacity(scheme == .dark ? 0.10 : 0.04))
            )
        }
    }

    // MARK: - Create
    private func createGroup() {
        let t = title.trimmed
        guard !t.isEmpty else {
            statusText = L("group_error_name_required")
            return
        }

        isCreating = true
        statusText = ""

        let config = SensorConfig(motion: useMotion, sound: useSound, screen: useScreen)

        let startAt: Date = {
            switch startMode {
            case .now:
                return Date().addingTimeInterval(30)
            case .after10min:
                return Date().addingTimeInterval(10 * 60)
            case .pickTime:
                return max(scheduledStartAt, Date().addingTimeInterval(10))
            }
        }()

        createdStartAt = startAt

        GroupRepository.shared.createGroupWithFirstSession(
            title: t,
            purpose: purpose.trimmed,
            durationSec: durationMin * 60,
            startAt: startAt,
            sensorConfig: config
        ) { groupId, joinCode in
            DispatchQueue.main.async {
                isCreating = false
                if let groupId, !groupId.isEmpty, let joinCode, !joinCode.isEmpty {
                    createdFirestoreGroupId = groupId   // internal
                    createdJoinCode = joinCode          // show on UI
                    hasCreatedGroup = true
                    showCreatedAlert = true
                } else {
                    statusText = L("group_error_create_failed")
                }
            }
        }
    }
}

// MARK: - UI helpers
private extension CreateSessionView {

    func codePill(code: String, isPlaceholder: Bool) -> some View {
        HStack(spacing: 10) {

            Text(code)
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundStyle(isPlaceholder ? .secondary : .primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.black.opacity(0.04))
                )

            Button {
                guard !isPlaceholder else { return }

                UIPasteboard.general.string = code
                statusText = L("group_status_copied_code")

                withAnimation(.easeInOut(duration: 0.2)) { didCopy = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    withAnimation(.easeInOut(duration: 0.2)) { didCopy = false }
                }

            } label: {
                HStack(spacing: 4) {
                    Image(systemName: didCopy ? "checkmark.circle.fill" : "doc.on.doc")
                    Text(didCopy ? L("group_copy_done") : L("group_copy"))
                }
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(didCopy ? Color.green : .primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color(.secondarySystemBackground))
                )
            }
            .buttonStyle(.plain)
            .opacity(isPlaceholder ? 0.55 : 1.0)
            .disabled(isPlaceholder)
        }
        .shadow(color: .black.opacity(0.06), radius: 10, x: 0, y: 6)
    }

    var primaryButtonBackground: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(scheme == .dark ? Color.green.opacity(0.55) : Color(red: 0.78, green: 0.90, blue: 0.84))
    }
}

private extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
