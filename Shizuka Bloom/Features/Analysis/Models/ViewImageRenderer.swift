//
//  ViewImageRenderer.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/02/07.
//

import SwiftUI

@MainActor
func renderCardImage<V: View>(_ view: V, size: CGSize) -> UIImage {
    let renderer = ImageRenderer(
        content: view
            .frame(width: size.width, height: size.height)
    )
    renderer.scale = UIScreen.main.scale
    return renderer.uiImage ?? UIImage()
}

