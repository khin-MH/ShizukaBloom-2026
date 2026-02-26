//
//  UserProfile.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/01/12.
//

import Foundation
import FirebaseFirestore

struct UserProfile: Codable, Identifiable {
    var id: String              // uid
    var email: String
    var displayName: String
    var createdAt: Timestamp?
    var lastLoginAt: Timestamp?

    init(id: String,
         email: String,
         displayName: String,
         createdAt: Timestamp? = nil,
         lastLoginAt: Timestamp? = nil) {
        self.id = id
        self.email = email
        self.displayName = displayName
        self.createdAt = createdAt
        self.lastLoginAt = lastLoginAt
    }
}
