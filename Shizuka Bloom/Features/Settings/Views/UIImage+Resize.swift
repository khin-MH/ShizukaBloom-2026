//
//  UIImage+Resize.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/02/06.
//

import SwiftUI
import UIKit

extension UIImage {
    func resized(maxSide: CGFloat) -> UIImage? {
        let maxCurrentSide = max(size.width, size.height)
        guard maxCurrentSide > maxSide else { return self }

        let scale = maxSide / maxCurrentSide
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)

        UIGraphicsBeginImageContextWithOptions(newSize, false, 0)
        draw(in: CGRect(origin: .zero, size: newSize))
        let newImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return newImage
    }
}


