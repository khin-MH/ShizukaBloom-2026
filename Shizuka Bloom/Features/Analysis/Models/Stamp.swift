//
//  Stamp.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/02/13.
//

import Foundation
import SwiftUI

enum OverlayType: String, Codable {
    case text
    case emoji
}

struct Stamp: Identifiable {
    let id: UUID
    var type: OverlayType
    var text: String
    var position: CGSize
    var scale: CGFloat
    var rotation: Angle
    var width: CGFloat
    var fontSize: CGFloat
    var zIndex: Int

    init(
        id: UUID = UUID(),
        type: OverlayType = .text,
        text: String,
        position: CGSize = .zero,
        scale: CGFloat = 1,
        rotation: Angle = .zero,
        width: CGFloat = 200,
        fontSize: CGFloat = 40,
        zIndex: Int = 0
    ) {
        self.id = id
        self.type = type
        self.text = text
        self.position = position
        self.scale = scale
        self.rotation = rotation
        self.width = width
        self.fontSize = fontSize
        self.zIndex = zIndex
    }
}
