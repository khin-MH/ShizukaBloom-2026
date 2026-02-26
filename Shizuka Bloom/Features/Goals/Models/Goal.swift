//
//  Goal.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/01/13.
//

import Foundation

struct Goal: Identifiable, Codable, Equatable {
    let id: String
    var title: String
    var date: Date
    var startTime: Date
    var endTime: Date

    // ✅ 複数センサー
    var sensors: Set<SensorType>

    var flower: FlowerType
    var isActive: Bool = true

    init(
        id: String = UUID().uuidString,
        title: String,
        date: Date,
        startTime: Date,
        endTime: Date,
        sensors: Set<SensorType>,
        flower: FlowerType
    ) {
        self.id = id
        self.title = title
        self.date = date
        self.startTime = startTime
        self.endTime = endTime
        self.sensors = sensors
        self.flower = flower
    }
}

// ✅ Set を Codable にするため（iOS 15+ならこれでOK）
enum SensorType: String, CaseIterable, Codable, Hashable {
    case screen = "画面"
    case motion = "動き"
    case sound = "音"

    var icon: String {
        switch self {
        case .screen: return "iphone"
        case .motion: return "hand.raised.fill"
        case .sound:  return "speaker.wave.2.fill"
        }
    }
}

enum FlowerType: String, CaseIterable, Codable {
    case sakura = "桜"
    case rose = "バラ"
    case sunflower = "ひまわり"
    case tulip = "チューリップ"

    var emoji: String {
        switch self {
        case .sakura: return "🌸"
        case .rose: return "🌹"
        case .sunflower: return "🌻"
        case .tulip: return "🌷"
        }
    }
}

extension Goal {
    // ✅ 1つだけだった sensorIcon は「複数の絵文字」に変更
    var sensorIcons: String {
        let order: [SensorType] = [.screen, .motion, .sound]
        return order.compactMap { s in
            guard sensors.contains(s) else { return nil }
            switch s {
            case .screen: return "📱"
            case .motion: return "✋"
            case .sound:  return "🔊"
            }
        }.joined()
    }
    
        var durationMinutes: Int {
            max(1, Int(endTime.timeIntervalSince(startTime) / 60))
        }

        var timeRangeText: String {
            "\(startTime.hhmm) 〜 \(endTime.hhmm)"
        }

        var dateText: String {
            date.yyyyMMddJP
        }

        var sensorsText: String {
            let order: [SensorType] = [.screen, .motion, .sound]
            return order.compactMap { sensors.contains($0) ? $0.rawValue : nil }
                .joined(separator: " / ")
        }
    }

    private extension Date {
        var hhmm: String {
            let f = DateFormatter()
            f.locale = Locale(identifier: "ja_JP")
            f.dateFormat = "HH:mm"
            return f.string(from: self)
        }

        var yyyyMMddJP: String {
            let f = DateFormatter()
            f.locale = Locale(identifier: "ja_JP")
            f.dateFormat = "M/d(EEE)"
            return f.string(from: self)
        }
    }





