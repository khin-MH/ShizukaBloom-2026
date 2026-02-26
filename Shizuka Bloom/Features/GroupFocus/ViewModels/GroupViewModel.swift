//
//  GroupViewModel.swift
//

import Foundation
import FirebaseFirestore

final class GroupViewModel: ObservableObject {

    @Published var members: [GroupMember] = []
    @Published var durationSec: Int = 25 * 60
    @Published var startAt: Date?
    @Published var endAt: Date?
    @Published var groupTitle: String = ""
    @Published var status: SessionStatus = .scheduled

    private var memberListener: ListenerRegistration?
    private var sessionListener: ListenerRegistration?

    private var statusTimer: Timer?

    var participantCount: Int { members.count }
    var focusingCount: Int { members.filter { $0.isFocusing }.count }

    // MARK: - Members
    func startListening(groupId: String) {
        stopListeningMembersOnly()

        memberListener = Firestore.firestore()
            .collection("groups")
            .document(groupId)
            .collection("members")
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self else { return }

                if let error = error {
                    print("❌ Listen members failed:", error.localizedDescription)
                    return
                }

                let docs = snapshot?.documents ?? []
                let list: [GroupMember] = docs.map { doc in
                    GroupMember(
                        id: doc.documentID,
                        nickname: doc["nickname"] as? String,
                        flowerId: doc["flowerId"] as? String,
                        isFocusing: (doc["isFocusing"] as? Bool) ?? false,
                        avatarEmoji: doc["avatarEmoji"] as? String
                    )
                }

                DispatchQueue.main.async {
                    self.members = list
                }
            }
    }

    // MARK: - Session (read from group doc)
    func listenSession(groupId: String) {
        stopListeningSessionOnly()

        sessionListener = Firestore.firestore()
            .collection("groups")
            .document(groupId)
            .addSnapshotListener { [weak self] snapshot, _ in
                guard let self else { return }
                guard let data = snapshot?.data() else { return }

                DispatchQueue.main.async {
                    self.groupTitle = data["title"] as? String ?? ""
                    self.durationSec = data["durationSec"] as? Int ?? (25 * 60)

                    if let ts = data["startAt"] as? Timestamp {
                        let start = ts.dateValue()
                        self.startAt = start
                        self.endAt = start.addingTimeInterval(TimeInterval(self.durationSec))
                    } else {
                        self.startAt = nil
                        self.endAt = nil
                    }

                    self.updateStatus()
                    self.startStatusTimerIfNeeded()
                }
            }
    }

    private func startStatusTimerIfNeeded() {
        guard statusTimer == nil else { return }
        statusTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            DispatchQueue.main.async { self?.updateStatus() }
        }
    }

    private func updateStatus() {
        let now = Date()

        guard let start = startAt else {
            status = .scheduled
            return
        }

        let end = start.addingTimeInterval(TimeInterval(durationSec))

        if now < start {
            status = .waiting
        } else if now >= start && now < end {
            status = .active
        } else {
            status = .ended
        }
    }

    // MARK: - Stop
    func stopListening() {
        stopListeningMembersOnly()
        stopListeningSessionOnly()

        statusTimer?.invalidate()
        statusTimer = nil
    }

    private func stopListeningMembersOnly() {
        memberListener?.remove()
        memberListener = nil
    }

    private func stopListeningSessionOnly() {
        sessionListener?.remove()
        sessionListener = nil
    }
}
