//
//  WaitingRoomView.swift
//  Shizuka Bloom
//

import SwiftUI

struct WaitingRoomView: View {

    let timeText: String               // ✅ FocusRoomViewから渡す
    let members: [GroupMember]         // ✅ メンバー表示

    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject private var prefs: AppPreferences

    // MARK: - Localize (IMPORTANT)
    private var langId: String? {
        // AppLanguage のcase名に合わせて必要ならここだけ調整してOK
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
        String(format: L(key),
               locale: Locale(identifier: langId ?? Locale.current.identifier),
               arguments: args)
    }

    var body: some View {
        GroupTheme.card(scheme: scheme) {
            VStack(alignment: .leading, spacing: 14) {

                Text(L("waiting_title"))
                    .font(.headline)

                Text(L("waiting_subtitle"))
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack(spacing: 10) {
                    Image(systemName: "clock")
                        .foregroundStyle(.green)

                    Text(LF("waiting_remaining_format", timeText))
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(.primary.opacity(0.9))
                }
                .padding(.top, 4)

                Divider().opacity(0.35)

                VStack(alignment: .leading, spacing: 8) {
                    Text(LF("waiting_members_count", members.count))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    if members.isEmpty {
                        Text(L("waiting_no_members"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 6)
                    } else {
                        ForEach(members.prefix(6)) { m in
                            HStack(spacing: 10) {
                                Text(flowerEmoji(from: m.flowerId))
                                Text(displayName(m))
                                    .font(.subheadline)
                                    .foregroundStyle(.primary.opacity(0.85))
                                Spacer()
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
        }
        .toolbar(.hidden, for: .tabBar)
    }

    private func displayName(_ m: GroupMember) -> String {
        if let nick = m.nickname?.trimmingCharacters(in: .whitespacesAndNewlines),
           !nick.isEmpty {
            return nick
        }
        return String(m.id.prefix(6)) + "…"
    }

    private func flowerEmoji(from flowerId: String?) -> String {
        guard let id = flowerId?.trimmingCharacters(in: .whitespacesAndNewlines),
              !id.isEmpty else { return "🌸" }

        switch id.lowercased() {
        case "sakura", "桜": return "🌸"
        case "sunflower", "ひまわり": return "🌻"
        case "rose", "バラ": return "🌹"
        case "tulip", "チューリップ": return "🌷"
        case "lotus", "蓮": return "🪷"
        case "lavender", "ラベンダー": return "💜"
        default: return "🌸"
        }
    }
}
