//
//  FirestoreUserSettingsRepository.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/02/12.
//
import Foundation
import FirebaseFirestore

final class FirestoreUserSettingsRepository {

    private let db = Firestore.firestore()

    private func docRef(uid: String) -> DocumentReference {
        db.collection("users").document(uid).collection("settings").document("main")
    }

    func upsert(uid: String, dto: UserSettingsDTO) async throws {
        try await docRef(uid: uid).setData(dto.toFirestore, merge: true)
    }

    func fetchOnce(uid: String) async -> UserSettingsDTO? {
        do {
            let snap = try await docRef(uid: uid).getDocument()
            return UserSettingsDTO.from(snap)
        } catch {
            print("❌ settings fetchOnce:", error)
            return nil
        }
    }

    func listen(uid: String, onChange: @escaping (UserSettingsDTO) -> Void) -> ListenerRegistration {
        docRef(uid: uid).addSnapshotListener { snap, err in
            if let err {
                print("❌ settings listen:", err)
                return
            }
            guard let snap, snap.exists, let dto = UserSettingsDTO.from(snap) else { return }
            onChange(dto)
        }
    }
}
