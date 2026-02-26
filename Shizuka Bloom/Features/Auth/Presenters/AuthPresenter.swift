//
//  AuthPresenter.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/01/12.
//

import Foundation
import FirebaseAuth

@MainActor
final class AuthPresenter: ObservableObject {
    @Published var isLoading: Bool = false
    @Published var errorMessage: String? = nil

    private let authRepo: AuthRepository
    private let userRepo: FirestoreUserRepository

    init(authRepo: AuthRepository = FirebaseAuthRepository(),
         userRepo: FirestoreUserRepository = FirestoreUserRepository()) {
        self.authRepo = authRepo
        self.userRepo = userRepo
    }

    func sendPasswordReset(email: String) async throws {
        try await Auth.auth().sendPasswordReset(withEmail: email)
    }

    // MARK: - Helpers

    /// ✅ FirebaseAuth の displayName を必ずセット（空なら何もしない）
    private func setAuthDisplayNameIfNeeded(_ name: String) async throws {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard let current = Auth.auth().currentUser else { return }

        let existing = (current.displayName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if existing == trimmed { return }

        let req = current.createProfileChangeRequest()
        req.displayName = trimmed
        try await req.commitChanges()
        try await current.reload()
    }

    /// ✅ Keychainにも保存（SettingsViewが即反映する）
    private func saveNameToKeychain(uid: String, displayName: String) {
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let key = "\(uid)_profile_name"
        KeychainStore.saveString(trimmed, key: key)
    }

    // MARK: - Auth

    func signUp(email: String, password: String, displayName: String) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            // 1) create user
            let user = try await authRepo.signUp(email: email, password: password)

            // 2) ✅ SET FirebaseAuth displayName (IMPORTANT)
            try await setAuthDisplayNameIfNeeded(displayName)

            // 3) create/update Firestore profile
            try await userRepo.createUserIfNeeded(uid: user.uid, email: email, displayName: displayName)

            // 4) ✅ save locally for immediate UI
            saveNameToKeychain(uid: user.uid, displayName: displayName)

        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func signIn(email: String, password: String) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let user = try await authRepo.signIn(email: email, password: password)

            // last login update
            try await userRepo.updateLastLogin(uid: user.uid)

            // ✅ 保険：Auth側displayNameが空の時、Keychain or Firestoreの値を入れておく
            // まずKeychainを見て、なければ "User" は入れない（変な上書き防止）
            let keychainKey = "\(user.uid)_profile_name"
            let kcName = (KeychainStore.loadString(key: keychainKey) ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)

            if !kcName.isEmpty {
                try await setAuthDisplayNameIfNeeded(kcName)
            }

        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func signInWithGoogle() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let user = try await authRepo.signInWithGoogle()

            // Google may not always provide displayName/email reliably every time.
            let email = user.email ?? ""
            let displayName = (user.displayName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

            // ✅ Firestore側には必ず作る（displayName空なら "User" で保存）
            let safeName = displayName.isEmpty ? "User" : displayName
            try await userRepo.createUserIfNeeded(uid: user.uid, email: email, displayName: safeName)

            // ✅ Auth側 displayName も空ならセット（Google sign-inでも安定）
            if (Auth.auth().currentUser?.displayName ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               !safeName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               safeName != "User" { // Userで上書きしたくない時は外してOK
                try await setAuthDisplayNameIfNeeded(safeName)
            }

            // ✅ Keychainにも保存
            saveNameToKeychain(uid: user.uid, displayName: safeName)

        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func signOut() {
        do {
            try authRepo.signOut()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
