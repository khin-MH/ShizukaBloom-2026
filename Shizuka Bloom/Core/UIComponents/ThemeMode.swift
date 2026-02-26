//
//  ThemeMode.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/02/04.
//

import SwiftUI

enum ThemeMode: String, CaseIterable, Identifiable {
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .light: return "ライト"
        case .dark:  return "ダーク"
        }
    }

    var colorScheme: ColorScheme {
        switch self {
        case .light: return .light
        case .dark:  return .dark
        }
    }
}
