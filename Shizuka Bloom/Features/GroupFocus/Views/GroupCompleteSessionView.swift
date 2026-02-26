//
//  GroupCompleteSessionView.swift
//  Shizuka Bloom
//

import SwiftUI

struct GroupCompleteSessionView: View {
    let groupId: String
    @ObservedObject var vm: GroupViewModel
    let onExit: () -> Void

    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject private var prefs: AppPreferences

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

    private func LF(_ key: String, _ args: CVarArg...) -> String {
        String(format: L(key),
               locale: Locale(identifier: langId ?? Locale.current.identifier),
               arguments: args)
    }

    private var durationText: String {
        let m = max(vm.durationSec, 0) / 60
        return LF("complete_duration_format", m)
    }

    private var participantText: String {
        LF("complete_people_fmt", vm.participantCount)
    }

    private var focusingText: String {
        LF("complete_focusing_fmt", vm.focusingCount)
    }

    var body: some View {
        GroupTheme.card(scheme: scheme) {
            ScrollView {
                VStack(spacing: 16) {

                    Text(L("complete_title"))
                        .font(.title3)
                        .fontWeight(.semibold)

                    if !vm.groupTitle.isEmpty {
                        Text(vm.groupTitle)
                            .font(.headline)
                            .foregroundStyle(.secondary)
                    }

                    HStack(spacing: 12) {
                        summaryPill(title: L("complete_label_time"), value: durationText)
                        summaryPill(title: L("complete_label_members"), value: participantText)
                        summaryPill(title: L("complete_label_focus"), value: focusingText)
                    }

                    Divider().opacity(0.35)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(L("complete_member_list"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        if vm.members.isEmpty {
                            Text(L("complete_no_members"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.vertical, 6)
                        } else {
                            ForEach(vm.members.prefix(8)) { m in
                                HStack {
                                    Text(flowerEmoji(from: m.flowerId))
                                    Text(displayName(m)).font(.subheadline)
                                    Spacer()
                                    Text(m.isFocusing ? L("group_status_focusing_emoji")
                                                      : L("group_status_sleep_emoji"))
                                }
                                .foregroundStyle(.primary.opacity(0.85))
                                .padding(.vertical, 2)
                            }
                        }
                    }

                    GroupTheme.primaryButton(
                        L("complete_back_button"),
                        scheme: scheme
                    ) { onExit() }
                    .padding(.top, 4)

                    Text(L("complete_note"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(.top, 2)
                }
                .padding(.vertical, 8)
            }
            // ✅ iPhone小さい端末でも「下の余白」があって押しやすい
            .safeAreaInset(edge: .bottom) {
                Color.clear.frame(height: 12)
            }
        }
        .toolbar(.hidden, for: .tabBar)
    }

    private func summaryPill(title: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.headline)
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color.black.opacity(scheme == .dark ? 0.22 : 0.04))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func displayName(_ m: GroupMember) -> String {
        if let nick = m.nickname?.trimmingCharacters(in: .whitespacesAndNewlines),
           !nick.isEmpty { return nick }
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
        default:
            if id.contains("🌸") || id.contains("🌻") || id.contains("🌹") ||
                id.contains("🌷") || id.contains("🪷") || id.contains("💜") { return id }
            return "🌸"
        }
    }
}
