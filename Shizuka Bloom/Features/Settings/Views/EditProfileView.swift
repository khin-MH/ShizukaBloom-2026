//
//  EditProfileView.swift
//  Shizuka Bloom
//

import SwiftUI
import PhotosUI
import FirebaseAuth

struct EditProfileView: View {

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    // MARK: - Auth
    private var uid: String { Auth.auth().currentUser?.uid ?? "guest" }

    // MARK: - Keys
    private var nameKey: String { "\(uid)_profile_name" }
    private var imageKey: String { "\(uid)_profile_image_jpeg" }

    private var dailyGoalKey: String { "\(uid)_daily_goal_minutes" }
    private var mottoKey: String { "\(uid)_focus_motto" }
    private var reminderKey: String { "\(uid)_reminder_minutes_before" }
    private var flowerStyleKey: String { "\(uid)_flower_style" }

    // MARK: - State
    @State private var tempName: String = ""
    @State private var profileUIImage: UIImage?
    @State private var selectedItem: PhotosPickerItem?

    @State private var dailyGoalMinutes: Int = 60
    @State private var focusMotto: String = ""
    @State private var reminderMinutesBefore: Int = 10
    @State private var reminderEnabled: Bool = true

    // ✅ 保存状態（変更がある時だけ有効）
    private var canSave: Bool { true }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                background

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        headerArea

                        sectionCard(titleKey: "edit_profile_section_basic", icon: "person.fill") {
                            nameBlock
                        }

                        sectionCard(titleKey: "edit_profile_section_daily_goal", icon: "target") {
                            dailyGoalBlock
                        }

                        sectionCard(titleKey: "edit_profile_section_motto", icon: "leaf.fill") {
                            mottoBlock
                        }

                        sectionCard(titleKey: "edit_profile_section_reminder", icon: "bell.fill") {
                            reminderBlock
                        }


                        saveButton
                            .padding(.top, 4)

                        Spacer(minLength: 18)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 28)
                }
            }
            .navigationBarHidden(true)
            .onAppear { loadLocalProfile() }
        }
    }

    // MARK: - BG
    private var background: some View {
        LinearGradient(
            colors: [
                Color.black.opacity(colorScheme == .dark ? 1.0 : 0.06),
                Color.black.opacity(colorScheme == .dark ? 1.0 : 0.02)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
        .overlay(
            Color(.systemGroupedBackground)
                .opacity(colorScheme == .dark ? 0.0 : 1.0)
                .ignoresSafeArea()
        )
    }

    // MARK: - Header
    // MARK: - Header
    private var headerArea: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {

                LinearGradient(
                    colors: [
                        Color(red: 0.33, green: 0.55, blue: 0.98),
                        Color(red: 0.78, green: 0.25, blue: 0.92)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .frame(height: max(210, geo.size.width * 0.55))
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .shadow(color: .black.opacity(colorScheme == .dark ? 0.35 : 0.10),
                        radius: 18, x: 0, y: 12)

                HStack {
                    backButton

                    Spacer()

                    Text("edit_profile_title")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)

                    Spacer()

                    Circle().fill(Color.clear).frame(width: 42, height: 42)
                }
                .padding(.horizontal, 14)
                .padding(.top, 14)

                VStack(spacing: 12) {

                    // ✅ Avatar tap → PhotosPicker
//                    if #available(iOS 17.0, *) {
                        PhotosPicker(selection: $selectedItem, matching: .images) {
                            avatarView
                                .overlay(alignment: .bottomTrailing) {
                                    // little camera badge
                                    Circle()
                                        .fill(.white.opacity(0.22))
                                        .frame(width: 34, height: 34)
                                        .overlay(
                                            Image(systemName: "camera.fill")
                                                .font(.system(size: 14, weight: .bold))
                                                .foregroundStyle(.white.opacity(0.95))
                                        )
                                        .shadow(color: .black.opacity(0.18), radius: 6, x: 0, y: 4)
                                        .offset(x: 6, y: 6)
                                }
                                .contentShape(Circle()) // ✅ tap area
                        }
                        .buttonStyle(.plain)
                        .onChange(of: selectedItem) { newItem in
                            guard let newItem else { return }
                            Task { await handlePickedItem(newItem) }
                        }

                        Text("edit_profile_tap_photo_hint") // ←追加するローカライズキー推奨
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.85))
                            .padding(.top, 2)
//                    } else {
//                        avatarView
//                    }
                }
                .padding(.top, 56)
                .padding(.bottom, 12)
            }
            .frame(height: max(210, geo.size.width * 0.55))
        }
        .frame(height: 220)
    }


    private var backButton: some View {
        Button { dismiss() } label: {
            Image(systemName: "chevron.left")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(.white.opacity(0.18))
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
        .shadow(color: .black.opacity(0.18), radius: 8, x: 0, y: 6)
    }

    private var avatarView: some View {
        ZStack {
            Circle()
                .fill(.white.opacity(0.16))
                .frame(width: 118, height: 118)

            Group {
                if let img = profileUIImage {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: "person.crop.circle.fill")
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(.white.opacity(0.80))
                        .padding(18)
                }
            }
            .frame(width: 108, height: 108)
            .clipShape(Circle())
        }
    }

    // MARK: - Section Card Builder
    private func sectionCard<Content: View>(titleKey: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.purple.opacity(0.95))
                Text(LocalizedStringKey(titleKey))
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.secondary)
                Spacer()
            }

            content()
        }
        .padding(14)
        .background(Color(.secondarySystemBackground).opacity(colorScheme == .dark ? 0.75 : 1.0))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.black.opacity(colorScheme == .dark ? 0.22 : 0.06), lineWidth: 1)
        )
        .shadow(color: .black.opacity(colorScheme == .dark ? 0.25 : 0.08),
                radius: 12, x: 0, y: 10)
    }

    // MARK: - Blocks
    private var nameBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("edit_profile_name_label")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)

            TextField("edit_profile_name_placeholder", text: $tempName)
                .textInputAutocapitalization(.words)
                .disableAutocorrection(true)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Color(.systemBackground).opacity(colorScheme == .dark ? 0.35 : 1.0))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private var dailyGoalBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(String.localizedStringWithFormat(
                    NSLocalizedString("edit_profile_minutes_format", comment: ""),
                    dailyGoalMinutes
                ))
                .font(.system(size: 18, weight: .bold))

                Spacer()

                Stepper("", value: $dailyGoalMinutes, in: 10...600, step: 10)
                    .labelsHidden()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color(.systemBackground).opacity(colorScheme == .dark ? 0.35 : 1.0))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            Text("edit_profile_minutes_hint")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var mottoBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("edit_profile_motto_placeholder", text: $focusMotto)
                .textInputAutocapitalization(.sentences)
                .disableAutocorrection(true)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Color(.systemBackground).opacity(colorScheme == .dark ? 0.35 : 1.0))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            Text("edit_profile_motto_hint")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var reminderBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("edit_profile_reminder_toggle")
                    .font(.system(size: 14, weight: .semibold))
                Spacer()
                Toggle("", isOn: $reminderEnabled)
                    .labelsHidden()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color(.systemBackground).opacity(colorScheme == .dark ? 0.35 : 1.0))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            if reminderEnabled {
                HStack {
                    Text("edit_profile_reminder_before")
                        .font(.system(size: 14, weight: .semibold))
                    Spacer()
                    Picker("", selection: $reminderMinutesBefore) {
                        Text("edit_profile_reminder_5").tag(5)
                        Text("edit_profile_reminder_10").tag(10)
                        Text("edit_profile_reminder_15").tag(15)
                        Text("edit_profile_reminder_30").tag(30)
                    }
                    .pickerStyle(.menu)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color(.systemBackground).opacity(colorScheme == .dark ? 0.35 : 1.0))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                Text("edit_profile_reminder_off")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }


    // MARK: - Save Button
    private var saveButton: some View {
        Button {
            saveProfile()
            Task { await SettingsSyncService.shared.pushCurrentLocalToFirestore() }
                dismiss()
        } label: {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 18, weight: .bold))
                Text("edit_profile_save")
                    .font(.system(size: 16, weight: .bold))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .bold))
                    .opacity(0.9)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .frame(height: 56)
            .background(
                LinearGradient(
                    colors: [
                        Color.blue.opacity(0.88),
                        Color.purple.opacity(0.88),
                        Color.pink.opacity(0.88)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: .black.opacity(colorScheme == .dark ? 0.35 : 0.12),
                    radius: 14, x: 0, y: 10)
        }
        .buttonStyle(.plain)
        .opacity(canSave ? 1.0 : 0.6)
        .disabled(!canSave)
    }

    // MARK: - Load / Save
    private func loadLocalProfile() {
        tempName =
            KeychainStore.loadString(key: nameKey)
            ?? Auth.auth().currentUser?.displayName
            ?? "User"

        if let data = KeychainStore.loadData(key: imageKey),
           let ui = UIImage(data: data) {
            profileUIImage = ui
        } else {
            profileUIImage = nil
        }

        if let s = KeychainStore.loadString(key: dailyGoalKey),
           let v = Int(s) {
            dailyGoalMinutes = v
        } else {
            dailyGoalMinutes = 60
        }

        focusMotto = KeychainStore.loadString(key: mottoKey) ?? ""

        if let s = KeychainStore.loadString(key: reminderKey),
           let v = Int(s) {
            if v <= 0 {
                reminderEnabled = false
                reminderMinutesBefore = 10
            } else {
                reminderEnabled = true
                reminderMinutesBefore = v
            }
        } else {
            reminderEnabled = true
            reminderMinutesBefore = 10
        }

    }

    private func saveProfile() {
        let trimmed = tempName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            KeychainStore.saveString(trimmed, key: nameKey)
        }

        KeychainStore.saveString("\(dailyGoalMinutes)", key: dailyGoalKey)

        let mottoTrimmed = focusMotto.trimmingCharacters(in: .whitespacesAndNewlines)
        KeychainStore.saveString(mottoTrimmed, key: mottoKey)

        let v = reminderEnabled ? reminderMinutesBefore : 0
        KeychainStore.saveString("\(v)", key: reminderKey)

    }

    // MARK: - Image Pick
    private func handlePickedItem(_ item: PhotosPickerItem) async {
        guard let data = try? await item.loadTransferable(type: Data.self),
              let uiImage = UIImage(data: data) else { return }

        let resized = uiImage.resized(maxSide: 256) ?? uiImage
        let jpeg = resized.jpegData(compressionQuality: 0.7)

        await MainActor.run {
            profileUIImage = resized
        }

        if let jpeg {
            KeychainStore.saveData(jpeg, key: imageKey)
        }
    }
}

