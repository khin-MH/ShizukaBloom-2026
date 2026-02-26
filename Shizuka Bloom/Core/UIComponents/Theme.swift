//
//  Theme.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/02/04.
//

import SwiftUI

enum SBTheme {
    static func headerGradient(for scheme: ColorScheme) -> LinearGradient {
        if scheme == .dark {
            return LinearGradient(
                colors: [
                    Color(red: 0.45, green: 0.38, blue: 0.78),
                    Color(red: 0.34, green: 0.28, blue: 0.62)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            return LinearGradient(
                colors: [
                    Color(red: 0.76, green: 0.71, blue: 0.94),
                    Color(red: 0.63, green: 0.56, blue: 0.89)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    static func screenBackground(_ scheme: ColorScheme) -> Color {
        Color(.systemBackground)
    }

    static func cardBackground(_ scheme: ColorScheme) -> Color {
        Color(.secondarySystemBackground)
    }

    static func cardStroke(_ scheme: ColorScheme) -> Color {
        Color.black.opacity(scheme == .dark ? 0.30 : 0.10)
    }

    static func shadowOpacity(_ scheme: ColorScheme) -> Double {
        scheme == .dark ? 0.35 : 0.18
    }
}
