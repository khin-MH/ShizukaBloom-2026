//
//  FirestoreSessionsRepository.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/02/12.
//

import Foundation
import FirebaseFirestore
import CoreData

struct SessionDTO {
    let id: String
    let uid: String
    let goalTitle: String
    let endedAt: Date
    let focusedSeconds: Int
    let plannedSeconds: Int
    let interruptions: Int
    let usedScreen: Bool
    let usedMotion: Bool
    let usedSound: Bool

    var toFirestore: [String: Any] {
        [
            "id": id,
            "uid": uid,
            "goalTitle": goalTitle,
            "endedAt": endedAt,
            "focusedSeconds": focusedSeconds,
            "plannedSeconds": plannedSeconds,
            "interruptions": interruptions,
            "usedScreen": usedScreen,
            "usedMotion": usedMotion,
            "usedSound": usedSound
        ]
    }

    static func from(_ doc: DocumentSnapshot) -> SessionDTO? {
        let d = doc.data() ?? [:]
        guard
            let id = d["id"] as? String,
            let uid = d["uid"] as? String,
            let goalTitle = d["goalTitle"] as? String,
            let endedAt = (d["endedAt"] as? Timestamp)?.dateValue(),
            let focusedSeconds = d["focusedSeconds"] as? Int,
            let plannedSeconds = d["plannedSeconds"] as? Int,
            let interruptions = d["interruptions"] as? Int,
            let usedScreen = d["usedScreen"] as? Bool,
            let usedMotion = d["usedMotion"] as? Bool,
            let usedSound = d["usedSound"] as? Bool
        else { return nil }

        return .init(
            id: id, uid: uid, goalTitle: goalTitle, endedAt: endedAt,
            focusedSeconds: focusedSeconds, plannedSeconds: plannedSeconds,
            interruptions: interruptions,
            usedScreen: usedScreen, usedMotion: usedMotion, usedSound: usedSound
        )
    }
}

final class FirestoreSessionsRepository {
    private let db = Firestore.firestore()

    private func ref(uid: String) -> CollectionReference {
        db.collection("users").document(uid).collection("sessions")
    }

    // ✅ upload
    func upsert(uid: String, dto: SessionDTO) async throws {
        try await ref(uid: uid).document(dto.id).setData(dto.toFirestore, merge: true)
    }

    // ✅ realtime sync: Firestore → CoreData
    func listen(uid: String, context: NSManagedObjectContext) -> ListenerRegistration {
        ref(uid: uid)
            .order(by: "endedAt", descending: true)
            .addSnapshotListener { snap, err in
                if let err {
                    print("❌ sessions listen error:", err)
                    return
                }
                guard let changes = snap?.documentChanges else { return }

                // CoreDataはメインスレッドで触るのが安全
                DispatchQueue.main.async {
                    for change in changes {
                        let doc = change.document
                        guard let dto = SessionDTO.from(doc) else { continue }
                        guard let uuid = UUID(uuidString: dto.id) else { continue }

                        switch change.type {
                        case .added, .modified:
                            let fetch: NSFetchRequest<Session> = Session.fetchRequest()
                            fetch.fetchLimit = 1
                            fetch.predicate = NSPredicate(format: "id == %@", uuid as CVarArg)

                            let existing = (try? context.fetch(fetch))?.first
                            let s = existing ?? Session(context: context)

                            s.id = uuid
                            s.uid = uid
                            s.goalTitle = dto.goalTitle
                            s.endedAt = dto.endedAt
                            s.focusedSeconds = Int32(dto.focusedSeconds)
                            s.plannedSeconds = Int32(dto.plannedSeconds)
                            s.interruptions = Int16(dto.interruptions)
                            s.usedScreen = dto.usedScreen
                            s.usedMotion = dto.usedMotion
                            s.usedSound = dto.usedSound

                        case .removed:
                            let fetch: NSFetchRequest<Session> = Session.fetchRequest()
                            fetch.fetchLimit = 1
                            fetch.predicate = NSPredicate(format: "id == %@", uuid as CVarArg)
                            if let target = (try? context.fetch(fetch))?.first {
                                context.delete(target)
                            }

                        @unknown default:
                            break
                        }
                    }

                    do {
                           if context.hasChanges { try context.save() }
                       } catch {
                           print("❌ coredata save after sync:", error)
                       }
                }
            }
    }
}
