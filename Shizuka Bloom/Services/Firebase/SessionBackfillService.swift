//
//  SessionBackfillService.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/02/12.
//

import Foundation
import CoreData
import FirebaseAuth

@MainActor
final class SessionBackfillService {

    static let shared = SessionBackfillService()
    private init() {}

    private let repo = FirestoreSessionsRepository()

    func backfillAllSessions(context: NSManagedObjectContext) async {
        guard let uid = Auth.auth().currentUser?.uid else { return }

        let req: NSFetchRequest<Session> = Session.fetchRequest()
        req.predicate = NSPredicate(format: "uid == %@", uid)

        do {
            let sessions = try context.fetch(req)
            print("📦 Backfill target count:", sessions.count)

            for s in sessions {
                let dto = SessionDTO(
                    id: s.id?.uuidString ?? UUID().uuidString,
                    uid: uid,
                    goalTitle: s.goalTitle ?? "",
                    endedAt: s.endedAt ?? Date(),
                    focusedSeconds: Int(s.focusedSeconds),
                    plannedSeconds: Int(s.plannedSeconds),
                    interruptions: Int(s.interruptions),
                    usedScreen: s.usedScreen,
                    usedMotion: s.usedMotion,
                    usedSound: s.usedSound
                )
                try await repo.upsert(uid: uid, dto: dto)
            }

            print("✅ Backfill complete. Uploaded:", sessions.count)
        } catch {
            print("❌ Backfill failed:", error)
        }
    }
}
