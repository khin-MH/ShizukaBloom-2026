//
//  Flower.swift
//  ShizukaBloom_GroupSample
//
//  Created by cmStudent on 2025/12/23.
//

import Foundation

struct Flower: Identifiable, Hashable {
    let id: String        // Firestoreに入れる flowerId
    let name: String      // 表示名
    let emoji: String     // 画像の代わり（あとでassetに置換OK）
}

let flowerCatalog: [Flower] = [
    .init(id: "sakura", name: "桜", emoji: "🌸"),
    .init(id: "sunflower", name: "ひまわり", emoji: "🌻"),
    .init(id: "rose", name: "バラ", emoji: "🌹"),
    .init(id: "tulip", name: "チューリップ", emoji: "🌷"),
    .init(id: "lotus", name: "蓮", emoji: "🪷"),
    .init(id: "lavender", name: "ラベンダー", emoji: "💜")
]
