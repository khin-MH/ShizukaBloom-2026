//
//  GoalRowCard.swift
//  Shizuka Bloom
//

import SwiftUI

struct GoalRowCard: View {
    let goal: Goal
    let now: Date

    @Environment(\.colorScheme) private var colorScheme

    private var cardBG: Color { Color(.secondarySystemBackground) }
    private var primaryText: Color { Color(.label) }
    private var secondaryText: Color { Color(.secondaryLabel) }
    private var stroke: Color { Color.black.opacity(colorScheme == .dark ? 0.30 : 0.10) }
    private var shadow: Color { Color.black.opacity(colorScheme == .dark ? 0.28 : 0.14) }

    private var isPast: Bool { goal.startDateTime < now }

    private var durationText: String {
        String.localizedStringWithFormat(
            NSLocalizedString("goal_duration_minutes_format", comment: ""),
            goal.durationMinutes
        )
    }

    var body: some View {
        HStack(spacing: 14) {
            // 左：花
            ZStack {
                Circle()
                    .fill(Color.purple.opacity(colorScheme == .dark ? 0.22 : 0.12))
                    .frame(width: 44, height: 44)

                Text(goal.flower.emoji)
                    .font(.system(size: 22))
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(goal.title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(primaryText)
                        .lineLimit(1)

                    Spacer()

                    Text(durationText)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(secondaryText)
                }

                HStack(spacing: 8) {
                    // ここは goal.dateText / goal.timeRangeText 自体が表示用なのでそのままでOK
                    Text(goal.dateText)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(secondaryText)

                    Text(goal.timeRangeText)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(secondaryText)

                    Spacer()

                    Text(goal.sensorIcons)
                        .font(.system(size: 13))
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(stroke, lineWidth: 1))
        .shadow(color: shadow, radius: 10, x: 0, y: 8)
        .opacity(isPast ? 0.75 : 1.0)
    }
}
