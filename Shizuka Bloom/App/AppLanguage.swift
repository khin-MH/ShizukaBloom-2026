//
//  AppLanguage.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/02/12.
//
import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case ja = "ja"
    case en = "en"

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .ja: return "lang_ja_title"
        case .en: return "lang_en_title"
        }
    }

    var subtitleKey: String {
        switch self {
        case .ja: return "lang_ja_sub"
        case .en: return "lang_en_sub"
        }
    }

    var locale: Locale {
        switch self {
        case .ja: return Locale(identifier: "ja")
        case .en: return Locale(identifier: "en")
        }
    }
}
