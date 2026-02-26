//
//  GoalCard.swift
//  Shizuka Bloom
//

import SwiftUI

struct GoalCard: View {
    @Environment(\.locale) private var locale
    let goal: Goal

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: .black.opacity(0.10), radius: 10, x: 0, y: 8)

            HStack(alignment: .top, spacing: 12) {
                Text(goal.flower.emoji)
                    .font(.system(size: 26))
                    .padding(.top, 2)

                VStack(alignment: .leading, spacing: 8) {
                    Text(goal.title)
                        .font(.system(size: 18, weight: .heavy))
                        .foregroundStyle(.primary)

                    VStack(alignment: .leading, spacing: 4) {
                        infoRow(labelKey: "goalcard_label_date", value: dateString(goal.date))
                        infoRow(labelKey: "goalcard_label_time", value: "\(timeString(goal.startTime))-\(timeString(goal.endTime))")
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(16)
        }
        .frame(height: 96)
    }

    private func infoRow(labelKey: String, value: String) -> some View {
        HStack(spacing: 6) {
            Text("\(NSLocalizedString(labelKey, comment: ""))：")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.primary)
        }
    }

    private func dateString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.dateStyle = .medium
        f.timeStyle = .none
        return f.string(from: date)
    }

    private func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.dateStyle = .none
        f.timeStyle = .short
        return f.string(from: date)
    }
}
