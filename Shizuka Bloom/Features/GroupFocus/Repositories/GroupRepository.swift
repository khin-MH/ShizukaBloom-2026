//
//  GroupRepository.swift
//  ShizukaBloom_GroupSample
//

import Foundation
import FirebaseFirestore
import FirebaseAuth

final class GroupRepository {
    static let shared = GroupRepository()
    private init() {}

    let db = Firestore.firestore()

    // Waiting room opens X minutes before start
    private let waitingOpenMinutes: Int = 10

    // ✅ Short join code settings
    private let joinCodeLength: Int = 6
    private let joinCodeAlphabet: [Character] = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789") // ambiguous 제외: I,O,1,0

    // MARK: - Create Group (Temporary Session)
    /// groups/{groupId} contains startAt/durationSec/endAt/status + joinCode
    func createGroupWithFirstSession(
        title: String,
        purpose: String,
        durationSec: Int,
        startAt: Date,
        sensorConfig: SensorConfig,
        completion: @escaping (_ groupId: String?, _ joinCode: String?) -> Void
    ) {
        guard let uid = Auth.auth().currentUser?.uid else {
            completion(nil, nil)
            return
        }

        // ✅ generate unique short code first
        generateUniqueJoinCode { [weak self] code in
            guard let self, let joinCode = code else {
                completion(nil, nil)
                return
            }

            let groupRef = self.db.collection("groups").document()
            let groupId = groupRef.documentID

            let sessionRef = groupRef.collection("sessions").document()
            let sessionId = sessionRef.documentID

            let start = startAt
            let end = start.addingTimeInterval(TimeInterval(durationSec))

            let groupData: [String: Any] = [
                "title": title,
                "purpose": purpose,
                "ownerUid": uid,
                "createdAt": FieldValue.serverTimestamp(),
                "inviteEnabled": true,

                // ✅ short join code
                "joinCode": joinCode,
                "joinCodeLower": joinCode.lowercased(),

                "sensorConfig": [
                    "screen": sensorConfig.screen,
                    "motion": sensorConfig.motion,
                    "sound": sensorConfig.sound
                ],
                "status": "scheduled",
                "startAt": Timestamp(date: start),
                "durationSec": durationSec,
                "endAt": Timestamp(date: end),
                "activeSessionId": sessionId
            ]

            let sessionData: [String: Any] = [
                "status": "scheduled",
                "startAt": Timestamp(date: start),
                "durationSec": durationSec,
                "endAt": Timestamp(date: end),
                "createdBy": uid,
                "createdAt": FieldValue.serverTimestamp()
            ]

            let batch = self.db.batch()
            batch.setData(groupData, forDocument: groupRef)
            batch.setData(sessionData, forDocument: sessionRef)

            batch.commit { error in
                if let error = error {
                    print("❌ createGroupWithFirstSession failed:", error.localizedDescription)
                    completion(nil, nil)
                } else {
                    print("✅ Group + Session created:", groupId, "joinCode:", joinCode)
                    completion(groupId, joinCode)
                }
            }
        }
    }

    // MARK: - Resolve groupId by joinCode
    func resolveGroupId(byJoinCode joinCode: String, completion: @escaping (String?) -> Void) {
        let code = joinCode.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !code.isEmpty else { completion(nil); return }

        db.collection("groups")
            .whereField("joinCodeLower", isEqualTo: code)
            .limit(to: 1)
            .getDocuments { snap, error in
                if let error = error {
                    print("❌ resolveGroupId failed:", error.localizedDescription)
                    completion(nil)
                    return
                }
                let groupId = snap?.documents.first?.documentID
                completion(groupId)
            }
    }

    // MARK: - Join group by short code (time-window validation)
    func joinGroupByCode(
        joinCode: String,
        nickname: String,
        flowerId: String,
        avatarEmoji: String,
        completion: @escaping (String?) -> Void // ✅ returns groupId if success
    ) {
        resolveGroupId(byJoinCode: joinCode) { [weak self] groupId in
            guard let self, let groupId else {
                print("❌ joinGroupByCode: group not found for code:", joinCode)
                completion(nil)
                return
            }

            self.joinGroup(
                groupId: groupId,
                nickname: nickname,
                flowerId: flowerId,
                avatarEmoji: avatarEmoji
            ) { ok in
                completion(ok ? groupId : nil)
            }
        }
    }

    // MARK: - Join group (with time-window validation) by groupId (internal)
    func joinGroup(
        groupId: String,
        nickname: String,
        flowerId: String,
        avatarEmoji: String,
        completion: @escaping (Bool) -> Void
    ) {
        guard let uid = Auth.auth().currentUser?.uid else { completion(false); return }

        let trimmed = groupId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { completion(false); return }

        let groupRef = db.collection("groups").document(trimmed)

        groupRef.getDocument { [weak self] snap, error in
            guard let self else { completion(false); return }

            if let error = error {
                print("❌ joinGroup read group failed:", error.localizedDescription)
                completion(false)
                return
            }
            guard let data = snap?.data() else {
                print("❌ joinGroup: group not found")
                completion(false)
                return
            }

            // invite enabled?
            let inviteEnabled = (data["inviteEnabled"] as? Bool) ?? false
            if !inviteEnabled {
                print("❌ joinGroup: invite disabled")
                completion(false)
                return
            }

            // timing validation
            guard let startTS = data["startAt"] as? Timestamp,
                  let endTS = data["endAt"] as? Timestamp else {
                print("❌ joinGroup: missing startAt/endAt")
                completion(false)
                return
            }

            let startAt = startTS.dateValue()
            let endAt = endTS.dateValue()
            let now = Date()

            let waitingOpenAt = Calendar.current.date(byAdding: .minute, value: -self.waitingOpenMinutes, to: startAt)
            ?? startAt.addingTimeInterval(-Double(self.waitingOpenMinutes) * 60)

            // can join only during waiting window (10 min before start → start time)
            if now < waitingOpenAt {
                print("❌ joinGroup: too early (waiting not open yet)")
                completion(false)
                return
            }

            // Block join after start (no late join)
            if now >= startAt {
                print("❌ joinGroup: session already started (late join blocked)")
                completion(false)
                return
            }

            if now >= endAt {
                print("❌ joinGroup: session ended")
                completion(false)
                return
            }

            // ✅ write member
            let memberRef = groupRef.collection("members").document(uid)
            memberRef.setData([
                "uid": uid,
                "nickname": nickname,
                "flowerId": flowerId,
                "avatarEmoji": avatarEmoji,
                "joinedAt": FieldValue.serverTimestamp(),
                "isFocusing": false,
                "updatedAt": FieldValue.serverTimestamp()
            ], merge: true) { error in
                if let error = error {
                    print("❌ Join group failed:", error.localizedDescription)
                    completion(false)
                } else {
                    print("✅ Joined group:", trimmed)
                    completion(true)
                }
            }
        }
    }

    // MARK: - Update focusing
    func setFocusing(groupId: String, isFocusing: Bool) {
        guard let uid = Auth.auth().currentUser?.uid else { return }

        db.collection("groups")
            .document(groupId)
            .collection("members")
            .document(uid)
            .setData([
                "isFocusing": isFocusing,
                "updatedAt": FieldValue.serverTimestamp()
            ], merge: true) { error in
                if let error = error {
                    print("❌ setFocusing failed:", error.localizedDescription)
                }
            }
    }

    // MARK: - ✅ Leave group (remove member doc so others see)
    func leaveGroup(groupId: String, uid: String? = nil, completion: @escaping (Bool) -> Void) {
        let groupId = groupId.trimmingCharacters(in: .whitespacesAndNewlines)
        let uid = uid ?? Auth.auth().currentUser?.uid

        guard !groupId.isEmpty, let uid, !uid.isEmpty else {
            completion(false)
            return
        }

        let memberRef = db.collection("groups")
            .document(groupId)
            .collection("members")
            .document(uid)

        // 退出前に念のため focusing を false（他端末の表示が綺麗）
        memberRef.setData([
            "isFocusing": false,
            "updatedAt": FieldValue.serverTimestamp()
        ], merge: true) { [weak self] _ in
            self?.db.collection("groups")
                .document(groupId)
                .collection("members")
                .document(uid)
                .delete { error in
                    if let error = error {
                        print("❌ leaveGroup delete failed:", error.localizedDescription)
                        completion(false)
                    } else {
                        print("✅ left group:", groupId, "uid:", uid)
                        completion(true)
                    }
                }
        }
    }

    // MARK: - Optional: lock invite after end
    func closeSession(groupId: String) {
        db.collection("groups").document(groupId).setData([
            "inviteEnabled": false,
            "status": "ended"
        ], merge: true)
    }
}

// MARK: - Join code generator
private extension GroupRepository {

    func generateUniqueJoinCode(maxAttempts: Int = 20, completion: @escaping (String?) -> Void) {
        func attempt(_ n: Int) {
            guard n < maxAttempts else {
                print("❌ generateUniqueJoinCode: exceeded attempts")
                completion(nil)
                return
            }

            let code = randomJoinCode(length: joinCodeLength)
            let lower = code.lowercased()

            db.collection("groups")
                .whereField("joinCodeLower", isEqualTo: lower)
                .limit(to: 1)
                .getDocuments { snap, error in
                    if let error = error {
                        print("❌ generateUniqueJoinCode query failed:", error.localizedDescription)
                        completion(nil)
                        return
                    }

                    if let snap, !snap.documents.isEmpty {
                        // collision -> retry
                        attempt(n + 1)
                    } else {
                        completion(code)
                    }
                }
        }
        attempt(0)
    }

    func randomJoinCode(length: Int) -> String {
        var chars: [Character] = []
        chars.reserveCapacity(length)
        for _ in 0..<length {
            chars.append(joinCodeAlphabet.randomElement() ?? "A")
        }
        return String(chars)
    }
}
