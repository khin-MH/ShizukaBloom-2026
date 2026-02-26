//
//  FirestoreUserRepository.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/01/12.
//

import Foundation
import FirebaseFirestore

final class FirestoreUserRepository {
    private let db = Firestore.firestore()

    func createUserIfNeeded(uid: String, email: String, displayName: String) async throws {
        let ref = db.collection("users").document(uid)
        let snapshot = try await ref.getDocument()

        if snapshot.exists {
            // If already exists, just update lastLoginAt
            try await ref.setData([
                "lastLoginAt": FieldValue.serverTimestamp()
            ], merge: true)
            return
        }

        try await ref.setData([
            "uid": uid,
            "email": email,
            "displayName": displayName,
            "createdAt": FieldValue.serverTimestamp(),
            "lastLoginAt": FieldValue.serverTimestamp()
        ])
    }

    func updateLastLogin(uid: String) async throws {
        let ref = db.collection("users").document(uid)
        try await ref.setData([
            "lastLoginAt": FieldValue.serverTimestamp()
        ], merge: true)
    }
}
