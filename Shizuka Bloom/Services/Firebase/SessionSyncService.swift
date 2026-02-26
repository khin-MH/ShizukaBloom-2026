//
//  SessionSyncService.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/02/12.
//

import Foundation
import FirebaseFirestore
import CoreData

@MainActor
final class SessionSyncService: ObservableObject {

    static let shared = SessionSyncService()

    private let repo = FirestoreSessionsRepository()
    private var listener: ListenerRegistration?

    private init() {}

    func start(uid: String, context: NSManagedObjectContext) {
        stop()
        listener = repo.listen(uid: uid, context: context)
        print("✅ SessionSyncService started (uid=\(uid))")
    }

    func stop() {
        listener?.remove()
        listener = nil
    }
}
