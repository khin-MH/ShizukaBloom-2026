//
//  AchievementCardView.swift
//  Shizuka Bloom
//

import SwiftUI
import CoreData

struct AchievementCardView: View {
    let session: Session
    @Environment(\.locale) private var locale

    private var goalTitleText: String {
        session.goalTitle ?? NSLocalizedString("achievement_default_goal", comment: "")
    }

    private var titleText: String {
        // "%@ 完了！" / "%@ Completed!"
        String.localizedStringWithFormat(
            NSLocalizedString("achievement_title_format", comment: ""),
            goalTitleText
        )
    }

    private var minutesText: String {
        let sec = Int(session.focusedSeconds)
        let min = sec / 60
        let h = min / 60
        let m = min % 60

        if h > 0 {
            // "集中時間: %dh%dm" / "Focus: %d h %d min"
            return String.localizedStringWithFormat(
                NSLocalizedString("achievement_focus_hm_format", comment: ""),
                h, m
            )
        } else {
            // "集中時間: %d分" / "Focus: %d min"
            return String.localizedStringWithFormat(
                NSLocalizedString("achievement_focus_m_format", comment: ""),
                m
            )
        }
    }

    private var dateText: String {
        guard let d = session.endedAt else { return "" }
        let f = DateFormatter()
        f.locale = locale
        f.setLocalizedDateFormatFromTemplate("yMMMd") // localized date
        return f.string(from: d)
    }

    private var tagText: String {
        var tags: [String] = []
        if session.usedScreen { tags.append(NSLocalizedString("tag_screen", comment: "")) }
        if session.usedMotion { tags.append(NSLocalizedString("tag_motion", comment: "")) }
        if session.usedSound  { tags.append(NSLocalizedString("tag_sound", comment: "")) }
        return tags.isEmpty ? NSLocalizedString("tag_focus", comment: "") : tags.joined(separator: "・")
    }

    private var emoji: String {
        if session.usedSound { return "🌿" }
        if session.usedMotion { return "🌻" }
        return "🌸"
    }

    private var gradient: LinearGradient {
        if session.usedSound {
            return LinearGradient(
                colors: [Color.green.opacity(0.85), Color.teal.opacity(0.80)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        }
        if session.usedMotion {
            return LinearGradient(
                colors: [Color.orange.opacity(0.85), Color.red.opacity(0.80)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        }
        return LinearGradient(
            colors: [Color.indigo.opacity(0.85), Color.purple.opacity(0.80)],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(gradient)

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(emoji).font(.system(size: 20))
                    Spacer()
                    Text(dateText)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                }

                Text(titleText)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.white)

                Text(minutesText)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))

                HStack {
                    Text(tagText)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                        .padding(.vertical, 6)
                        .padding(.horizontal, 10)
                        .background(.white.opacity(0.18))
                        .clipShape(Capsule())

                    Spacer()
                }
            }
            .padding(16)
        }
        .frame(height: 150)
        .shadow(color: .black.opacity(0.12), radius: 12, x: 0, y: 8)
    }
}
