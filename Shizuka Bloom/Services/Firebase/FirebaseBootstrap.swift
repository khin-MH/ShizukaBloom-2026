//
//  FirebaseBootstrap.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/01/12.
//

import Foundation
import FirebaseCore

enum FirebaseBootstrap {
    static func configureIfNeeded() {
        guard FirebaseApp.app() == nil else { return }
        FirebaseApp.configure()
    }
}

