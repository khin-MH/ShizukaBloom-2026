//
//  JoinSessionView.swift
//  Shizuka Bloom
//

import SwiftUI

struct JoinSessionView: View {
    var prefillCode: String? = nil
    let onJoined: (String) -> Void   // ✅ groupId を返す

    @State private var inviteCode: String = ""
    @State private var nickname: String = ""
    @State private var selectedFlower: Flower = flowerCatalog[0]

    // ✅ avatar
    private let avatarOptions: [String] = ["🐰","🐻","🐼","🐶","🦊","🐱","🧋","🍓","🌙","⭐️","🧸","🐥","🐧","🦋","🌸"]
    @State private var selectedAvatar: String = "🐰"

    @State private var statusText: String = ""
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject private var prefs: AppPreferences

    private var canJoin: Bool {
        !inviteCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        && !nickname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: - Localize (IMPORTANT)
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

    // MARK: - Body
    var body: some View {
        GroupTheme.card(scheme: scheme) {
            VStack(alignment: .leading, spacing: 14) {

                Text(L("group_join_title"))
                    .font(.headline)

                Text(L("group_join_hint"))
                    .font(.caption)
                    .foregroundStyle(.gray)

                // ✅ Invite code
                GroupTheme.field(
                    L("group_join_placeholder"),
                    text: $inviteCode,
                    scheme: scheme
                )
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled(true)

                // ✅ Details title (always visible)
                Text(L("group_details_title"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)

                // ✅ Details content (always visible)
                VStack(spacing: 12) {

                    GroupTheme.field(
                        L("group_field_nickname_required"),
                        text: $nickname,
                        scheme: scheme
                    )

                    Picker(L("group_join_flower_label"), selection: $selectedFlower) {
                        ForEach(flowerCatalog) { f in
                            Text("\(f.emoji) \(f.name)").tag(f)
                        }
                    }
                    .pickerStyle(.menu)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(L("group_join_avatar_label"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        LazyVGrid(
                            columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 5),
                            spacing: 10
                        ) {
                            ForEach(avatarOptions, id: \.self) { emoji in
                                Text(emoji)
                                    .font(.system(size: 26))
                                    .frame(width: 44, height: 44)
                                    .background(
                                        Circle()
                                            .fill(
                                                selectedAvatar == emoji
                                                ? Color.green.opacity(0.25)
                                                : Color.primary.opacity(scheme == .dark ? 0.10 : 0.05)
                                            )
                                    )
                                    .overlay(
                                        Circle()
                                            .stroke(
                                                Color.green.opacity(selectedAvatar == emoji ? 0.8 : 0.0),
                                                lineWidth: 2
                                            )
                                    )
                                    .onTapGesture { selectedAvatar = emoji }
                            }
                        }
                    }
                    .padding(.top, 2)
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.primary.opacity(scheme == .dark ? 0.10 : 0.04))
                )

                // ✅ Join button
                GroupTheme.primaryButton(L("group_join_btn"), scheme: scheme) {
                    join()
                }
                .opacity(canJoin ? 1 : 0.45)
                .disabled(!canJoin)

                if !statusText.isEmpty {
                    Text(statusText)
                        .font(.caption)
                        .foregroundStyle(.gray)
                        .padding(.top, 2)
                }
            }
        }
        .onAppear {
            if let code = prefillCode, !code.isEmpty {
                inviteCode = code
            }
        }
    }

    // MARK: - Join
    private func join() {
        let code = inviteCode.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !code.isEmpty, !name.isEmpty else { return }

        GroupRepository.shared.joinGroupByCode(
            joinCode: code,
            nickname: name,
            flowerId: selectedFlower.id,
            avatarEmoji: selectedAvatar
        ) { groupId in
            DispatchQueue.main.async {
                if let groupId {
                    statusText = ""
                    onJoined(groupId)
                } else {
                    statusText = L("group_error_join_failed")
                }
            }
        }
    }
}
