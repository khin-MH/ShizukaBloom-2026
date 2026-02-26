//
//  SettingsView.swift
//  Shizuka Bloom
//

import SwiftUI
import FirebaseAuth
import PhotosUI

struct SettingsView: View {

    // MARK: - Environment
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject var prefs: AppPreferences

    // MARK: - Auth
    private var uid: String { Auth.auth().currentUser?.uid ?? "guest" }
    private var email: String { Auth.auth().currentUser?.email ?? "" }

    // MARK: - Local profile keys (per-user)
    private var nameKey: String { "\(uid)_profile_name" }
    private var imageKey: String { "\(uid)_profile_image_jpeg" }

    // MARK: - Profile state
    @State private var localName: String = "User"
    @State private var profileUIImage: UIImage?

    // MARK: - UI State (kept)
    @State private var selectedItem: PhotosPickerItem?
    @State private var showEditName = false
    @State private var tempName = ""

    // MARK: - Delete Account
    @State private var showDeleteConfirm = false
    @State private var showReauthSheet = false
    @State private var passwordForReauth: String = ""
    @State private var deleteError: String? = nil
    @State private var deleteDone = false
    @State private var isDeleting = false

    // MARK: - Colors
    private var pageBG: Color { Color(.systemBackground) }
    private var cardBG: Color { Color(.secondarySystemBackground) }
    private var primaryText: Color { Color(.label) }
    private var secondaryText: Color { Color(.secondaryLabel) }
    private var divider: Color { Color(.separator) }

    // MARK: - Theme binding (prefs)
    private var isDark: Binding<Bool> {
        Binding(
            get: { prefs.themeMode == .dark },
            set: { newValue in prefs.setTheme(isDark: newValue) }
        )
    }

    // ✅ Test Mode binding (prefs)
    private var testModeBinding: Binding<Bool> {
        Binding(
            get: { prefs.isTestMode },
            set: { newValue in prefs.setTestMode(newValue) }
        )
    }

    // ✅ Presets
    private let testSecondPresets: [Int] = [15, 30, 60, 120, 300]

    var body: some View {
        ZStack(alignment: .top) {
            pageBG.ignoresSafeArea()

            VStack(spacing: 0) {
                headerBar

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        profileSection

                        settingsCard
                            .padding(.horizontal, 18)

                        Spacer(minLength: 26)
                    }
                    .padding(.top, 12)
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .sheet(isPresented: $showEditName) { editNameSheet }
        .sheet(isPresented: $showReauthSheet) { reauthSheet }
        .onAppear { loadLocalProfile() }
        .onChange(of: Auth.auth().currentUser?.uid) { _ in
            resetUI()
            loadLocalProfile()
            prefs.load()
        }

        // ✅ Delete confirm
        .alert("Delete Account", isPresented: $showDeleteConfirm) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                Task { await deleteAccountFlow() }
            }
        } message: {
            Text("This will permanently delete your Firebase account.")
        }

        // ✅ Error alert
        .alert("Error", isPresented: Binding(
            get: { deleteError != nil },
            set: { if !$0 { deleteError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(deleteError ?? "")
        }

        // ✅ Done alert
        .alert("Deleted", isPresented: $deleteDone) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your account has been deleted.")
        }
    }

    // MARK: - Header
    private var headerBar: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(SBTheme.headerGradient(for: scheme))
                .frame(height: 80)
                .shadow(color: .black.opacity(0.10), radius: 14, x: 0, y: 10)

            Text(LocalizedStringKey("settings_title"))
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.18), radius: 6, x: 0, y: 4)

            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(.white.opacity(0.20))
                        .clipShape(Circle())
                }
                Spacer()
            }
            .padding(.horizontal, 14)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    // MARK: - Profile (VIEW ONLY)
    private var profileSection: some View {
        VStack(spacing: 10) {
            avatar
                .frame(width: 84, height: 84)

            Text(localName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(primaryText)

            Text(email)
                .font(.system(size: 12, weight: .regular))
                .foregroundStyle(secondaryText)
        }
        .padding(.top, 2)
    }

    private var avatar: some View {
        Group {
            if let ui = profileUIImage {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFill()
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(Color(.systemGray5))
                    .overlay(
                        Image(systemName: "person.crop.circle.fill")
                            .font(.system(size: 78))
                            .foregroundStyle(Color(.systemGray3))
                    )
            }
        }
    }

    // MARK: - Settings Card
    private var settingsCard: some View {
        VStack(spacing: 0) {
            sectionHeader("settings_section_general")

            NavigationLink {
                EditProfileView()
            } label: {
                navRow(
                    icon: "person.crop.circle",
                    titleKey: "settings_edit_profile_title",
                    subtitleKey: "settings_edit_profile_subtitle",
                    tint: .purple
                )
            }
            .buttonStyle(.plain)

            Divider().background(divider)

            toggleRow(
                icon: "moon.stars.fill",
                titleKey: "settings_darkmode_title",
                subtitleKey: "settings_darkmode_subtitle",
                isOn: isDark,
                tint: .purple
            )

            Divider().background(divider)

            languageRow

            // ✅ Test Mode section (localized)
            Divider().background(divider)

            toggleRowPlainTextKeyed(
                icon: "wrench.and.screwdriver.fill",
                titleKey: "settings_testmode_title",
                subtitleKey: "settings_testmode_subtitle",
                isOn: testModeBinding,
                tint: .orange
            )

            if prefs.isTestMode {
                Divider().background(divider)
                testSecondsMenuRow
            }

            Divider().background(divider)

            sectionHeader("settings_section_data")

            destructiveRow(icon: "minus.circle", titleKey: "settings_delete_account") {
                showDeleteConfirm = true
            }

            Divider().background(divider)

            sectionHeader("settings_section_account")

            destructiveRow(icon: "rectangle.portrait.and.arrow.right", titleKey: "settings_logout") {
                try? Auth.auth().signOut()
            }
        }
        .background(cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.black.opacity(scheme == .dark ? 0.22 : 0.08), lineWidth: 1)
        )
        .shadow(color: .black.opacity(scheme == .dark ? 0.25 : 0.10), radius: 12, x: 0, y: 10)
    }

    // ✅ Test seconds menu row (only when test mode ON) - localized
    private var testSecondsMenuRow: some View {
        Menu {
            ForEach(testSecondPresets, id: \.self) { sec in
                Button {
                    prefs.setTestSeconds(sec)
                } label: {
                    // ✅ "%ds" localized
                    Text(String.localizedStringWithFormat(
                        NSLocalizedString("settings_testduration_option_seconds", comment: ""),
                        sec
                    ))
                }
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "timer")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.orange)
                    .frame(width: 26)

                VStack(alignment: .leading, spacing: 3) {
                    Text(LocalizedStringKey("settings_testduration_title"))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(primaryText)

                    Text(LocalizedStringKey("settings_testduration_subtitle"))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(secondaryText)
                }

                Spacer()

                // ✅ current seconds text localized
                Text(String.localizedStringWithFormat(
                    NSLocalizedString("settings_testduration_current_format", comment: ""),
                    prefs.testSeconds
                ))
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(secondaryText)

                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(secondaryText.opacity(0.8))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Components
    private func sectionHeader(_ titleKey: String) -> some View {
        Text(LocalizedStringKey(titleKey))
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(secondaryText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 8)
    }

    private func toggleRow(
        icon: String,
        titleKey: String,
        subtitleKey: String,
        isOn: Binding<Bool>,
        tint: Color
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 26)

            VStack(alignment: .leading, spacing: 3) {
                Text(LocalizedStringKey(titleKey))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(primaryText)

                Text(LocalizedStringKey(subtitleKey))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(secondaryText)
            }

            Spacer()

            Toggle("", isOn: isOn).labelsHidden()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }

    // ✅ plain text toggle row (localized keys)
    private func toggleRowPlainTextKeyed(
        icon: String,
        titleKey: String,
        subtitleKey: String,
        isOn: Binding<Bool>,
        tint: Color
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 26)

            VStack(alignment: .leading, spacing: 3) {
                Text(LocalizedStringKey(titleKey))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(primaryText)

                Text(LocalizedStringKey(subtitleKey))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(secondaryText)
            }

            Spacer()

            Toggle("", isOn: isOn).labelsHidden()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }

    private func navRow(
        icon: String,
        titleKey: String,
        subtitleKey: String,
        tint: Color
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 26)

            VStack(alignment: .leading, spacing: 3) {
                Text(LocalizedStringKey(titleKey))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(primaryText)

                Text(LocalizedStringKey(subtitleKey))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(secondaryText)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(secondaryText.opacity(0.7))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }

    // ✅ Language row
    private var languageRow: some View {
        Menu {
            ForEach(AppLanguage.allCases) { lang in
                Button {
                    prefs.setLanguage(lang)
                } label: {
                    if lang == prefs.language {
                        Label(LocalizedStringKey(lang.titleKey), systemImage: "checkmark")
                    } else {
                        Text(LocalizedStringKey(lang.titleKey))
                    }
                }
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "globe")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.blue)
                    .frame(width: 26)

                VStack(alignment: .leading, spacing: 3) {
                    Text(LocalizedStringKey("settings_language_title"))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(primaryText)

                    Text(LocalizedStringKey(prefs.language.subtitleKey))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(secondaryText)
                }

                Spacer()

                Text(LocalizedStringKey(prefs.language.titleKey))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(secondaryText)

                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(secondaryText.opacity(0.8))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func destructiveRow(icon: String, titleKey: String, action: @escaping () -> Void) -> some View {
        Button(role: .destructive, action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.red)
                    .frame(width: 26)

                Text(LocalizedStringKey(titleKey))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.red)

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.red.opacity(0.6))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Reauth sheet
    private var reauthSheet: some View {
        NavigationStack {
            VStack(spacing: 14) {
                Text("For security, please enter your password.")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)

                SecureField("Password", text: $passwordForReauth)
                    .textContentType(.password)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                Button {
                    Task { await reauthAndDelete() }
                } label: {
                    HStack(spacing: 8) {
                        if isDeleting { ProgressView() }
                        Text(isDeleting ? "Deleting..." : "Re-authenticate & Delete")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .disabled(passwordForReauth.isEmpty || isDeleting)

                Spacer()
            }
            .padding()
            .navigationTitle("Confirm Password")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showReauthSheet = false }
                }
            }
        }
    }

    // MARK: - Edit Name Sheet (kept)
    private var editNameSheet: some View {
        NavigationStack {
            VStack(spacing: 14) {
                TextField("settings_edit_name_placeholder", text: $tempName)
                    .textInputAutocapitalization(.words)
                    .disableAutocorrection(true)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                Spacer()
            }
            .padding()
            .navigationTitle(Text("settings_edit_name_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("settings_close") { showEditName = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("settings_save") {
                        let trimmed = tempName.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        localName = trimmed
                        KeychainStore.saveString(trimmed, key: nameKey)
                        showEditName = false
                    }
                }
            }
        }
    }

    // MARK: - Local load/save
    private func loadLocalProfile() {
        let keychainName = (KeychainStore.loadString(key: nameKey) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let authName = (Auth.auth().currentUser?.displayName ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        if !keychainName.isEmpty {
            localName = keychainName
        } else if !authName.isEmpty {
            localName = authName
            KeychainStore.saveString(authName, key: nameKey)
        } else {
            localName = "User"
        }

        if let data = KeychainStore.loadData(key: imageKey),
           let ui = UIImage(data: data) {
            profileUIImage = ui
        } else {
            profileUIImage = nil
        }
    }

    private func resetUI() {
        localName = "User"
        profileUIImage = nil
    }

    // MARK: - Account delete flow
    @MainActor
    private func deleteAccountFlow() async {
        guard let user = Auth.auth().currentUser else {
            deleteError = "Not logged in."
            return
        }

        isDeleting = true
        defer { isDeleting = false }

        do {
            KeychainStore.remove(nameKey)
            KeychainStore.remove(imageKey)

            try await user.delete()

            resetUI()
            deleteDone = true

        } catch {
            let ns = error as NSError
            if ns.domain == AuthErrorDomain,
               ns.code == AuthErrorCode.requiresRecentLogin.rawValue {

                if isEmailPasswordUser(user) {
                    showReauthSheet = true
                } else {
                    deleteError = "For Google sign-in, please log out, sign in again, then try deleting your account."
                }
                return
            }

            deleteError = error.localizedDescription
        }
    }

    @MainActor
    private func reauthAndDelete() async {
        guard let user = Auth.auth().currentUser else { return }
        let mail = user.email ?? ""
        guard !mail.isEmpty else {
            deleteError = "Email not found."
            return
        }

        isDeleting = true
        defer { isDeleting = false }

        do {
            let cred = EmailAuthProvider.credential(withEmail: mail, password: passwordForReauth)
            try await user.reauthenticate(with: cred)

            KeychainStore.remove(nameKey)
            KeychainStore.remove(imageKey)

            try await user.delete()

            showReauthSheet = false
            passwordForReauth = ""

            resetUI()
            deleteDone = true

        } catch {
            deleteError = error.localizedDescription
        }
    }

    private func isEmailPasswordUser(_ user: User) -> Bool {
        user.providerData.contains { $0.providerID == "password" }
    }

    // MARK: - Image Pick (kept; unused now)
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
