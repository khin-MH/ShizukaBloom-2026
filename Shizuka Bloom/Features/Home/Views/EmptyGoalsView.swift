//
//  EmptyGoalsView.swift
//  Shizuka Bloom
//

import SwiftUI

struct EmptyGoalsView: View {
    @Environment(\.colorScheme) private var scheme

    private var cardBG: Color { Color(.secondarySystemBackground) }
    private var secondaryText: Color { Color(.secondaryLabel) }
    private var stroke: Color { Color.black.opacity(scheme == .dark ? 0.28 : 0.08) }
    private var shadow: Color { Color.black.opacity(scheme == .dark ? 0.22 : 0.10) }

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(cardBG)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(stroke, lineWidth: 1)
                    )
                    .shadow(color: shadow, radius: 14, x: 0, y: 10)

                VStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(Color.purple.opacity(scheme == .dark ? 0.25 : 0.12))
                            .frame(width: 58, height: 58)

                        Image(systemName: "sparkles")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(Color.purple.opacity(0.9))
                    }

                    Text("home_empty_title")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color(.label))

                    Text("home_empty_subtitle")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(secondaryText)
                        .multilineTextAlignment(.center)
                }
                .padding(18)
            }
            .frame(height: 160)
        }
        .padding(.horizontal, 0)
    }
}
