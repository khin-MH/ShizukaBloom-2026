//
//  StatCard.swift
//  Shizuka Bloom
//

import SwiftUI

struct StatCard: View {
    let bg: LinearGradient
    let icon: String
    let titleKey: String
    let value: String
    let unitKey: String

    private var hasUnit: Bool {
        !unitKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(bg)
                .shadow(color: .black.opacity(0.10), radius: 10, x: 0, y: 8)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white.opacity(0.95))

                    Spacer()

                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(value)
                            .font(.system(size: 26, weight: .black))
                            .foregroundStyle(.white)

                        if hasUnit {
                            Text(LocalizedStringKey(unitKey))
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white.opacity(0.9))
                        }
                    }
                }

                Spacer(minLength: 2)

                Text(LocalizedStringKey(titleKey))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white.opacity(0.92))
            }
            .padding(14)
        }
        .frame(height: 88)
    }
}
