//
//  GoalListCard.swift
//  Shizuka Bloom
//

import SwiftUI

struct GoalListCard: View {
    let goal: Goal

    private var dateValue: String {
        goal.date.formatted(.dateTime.year().month().day())
    }

    private var timeValue: String {
        "\(goal.startTime.formatted(date: .omitted, time: .shortened))-\(goal.endTime.formatted(date: .omitted, time: .shortened))"
    }

    private var dateText: String {
        String.localizedStringWithFormat(
            NSLocalizedString("goal_list_date_format", comment: ""),
            dateValue
        )
    }

    private var timeText: String {
        String.localizedStringWithFormat(
            NSLocalizedString("goal_list_time_format", comment: ""),
            timeValue
        )
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(goal.flower.emoji)
                .font(.system(size: 22))

            VStack(alignment: .leading, spacing: 6) {
                Text(goal.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.black.opacity(0.85))

                Text(dateText)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.black.opacity(0.45))

                Text(timeText)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.black.opacity(0.45))
            }

            Spacer()
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.98, green: 0.96, blue: 0.98),
                    Color(red: 0.95, green: 0.93, blue: 0.99)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 10, x: 0, y: 6)
    }
}
