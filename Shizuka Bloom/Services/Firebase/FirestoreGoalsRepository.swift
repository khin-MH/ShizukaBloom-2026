//
//  FirestoreGoalsRepository.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/02/06.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

final class FirestoreGoalsRepository {

    private let db = Firestore.firestore()

    private func ref(uid: String) -> CollectionReference {
        db.collection("users").document(uid).collection("goals")
    }

    func listen(uid: String, onChange: @escaping ([Goal]) -> Void) -> ListenerRegistration {
        ref(uid: uid)
            .addSnapshotListener { snap, err in
                if let err { print("❌ listen:", err); return }
                let goals: [Goal] = snap?.documents.compactMap { doc in
                    let d = doc.data()

                    guard
                        let id = d["id"] as? String,
                        let title = d["title"] as? String,
                        let date = (d["date"] as? Timestamp)?.dateValue(),
                        let startTime = (d["startTime"] as? Timestamp)?.dateValue(),
                        let endTime = (d["endTime"] as? Timestamp)?.dateValue(),
                        let sensors = d["sensors"] as? [String],
                        let flower = d["flower"] as? String,
                        let isActive = d["isActive"] as? Bool
                    else { return nil }

                    return Goal(
                        id: id,
                        title: title,
                        date: date,
                        startTime: startTime,
                        endTime: endTime,
                        sensors: Set(sensors.compactMap { SensorType(rawValue: $0) }),
                        flower: FlowerType(rawValue: flower) ?? .sakura
                    ).withActive(isActive)
                } ?? []

                onChange(goals)
            }
    }

    func upsert(uid: String, goal: Goal) async throws {
        try await ref(uid: uid).document(goal.id).setData([
            "id": goal.id,
            "title": goal.title,
            "date": goal.date,
            "startTime": goal.startTime,
            "endTime": goal.endTime,
            "sensors": goal.sensors.map { $0.rawValue },
            "flower": goal.flower.rawValue,
            "isActive": goal.isActive
        ], merge: true)
    }

    func setActive(uid: String, goalId: String, isActive: Bool) async throws {
        try await ref(uid: uid).document(goalId).updateData(["isActive": isActive])
    }

    func delete(uid: String, goalId: String) async throws {
        try await ref(uid: uid).document(goalId).delete()
    }
}

private extension Goal {
    func withActive(_ active: Bool) -> Goal {
        var copy = self
        copy.isActive = active
        return copy
    }
}
