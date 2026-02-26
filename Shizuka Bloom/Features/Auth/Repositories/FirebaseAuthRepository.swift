//
//  FirebaseAuthRepository.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/01/12.
//

import Foundation
import FirebaseAuth
import GoogleSignIn
import UIKit

final class FirebaseAuthRepository: AuthRepository {

    func signUp(email: String, password: String) async throws -> User {
        let result = try await Auth.auth().createUser(withEmail: email, password: password)
        return result.user
    }

    func signIn(email: String, password: String) async throws -> User {
        let result = try await Auth.auth().signIn(withEmail: email, password: password)
        return result.user
    }

    @MainActor
    func signInWithGoogle() async throws -> User {
        guard let clientID = Auth.auth().app?.options.clientID else {
            throw NSError(domain: "Auth", code: -10,
                          userInfo: [NSLocalizedDescriptionKey: "Missing Firebase clientID"])
        }

        guard let presentingVC = UIApplication.shared.topMostViewController else {
            throw NSError(domain: "Auth", code: -11,
                          userInfo: [NSLocalizedDescriptionKey: "Cannot find presenting view controller"])
        }

        let config = GIDConfiguration(clientID: clientID)
        GIDSignIn.sharedInstance.configuration = config

        // Google UI
        let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: presentingVC)

        guard let idToken = result.user.idToken?.tokenString else {
            throw NSError(domain: "Auth", code: -12,
                          userInfo: [NSLocalizedDescriptionKey: "Missing Google ID token"])
        }

        let accessToken = result.user.accessToken.tokenString
        let credential = GoogleAuthProvider.credential(withIDToken: idToken, accessToken: accessToken)

        let authResult = try await Auth.auth().signIn(with: credential)
        return authResult.user
    }

    func signOut() throws {
        try Auth.auth().signOut()
        GIDSignIn.sharedInstance.signOut()
    }
}

extension UIApplication {
    var topMostViewController: UIViewController? {
        guard let scene = connectedScenes.first as? UIWindowScene else { return nil }
        guard let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else { return nil }
        return root.topMostPresented()
    }
}

private extension UIViewController {
    func topMostPresented() -> UIViewController {
        if let presented = presentedViewController { return presented.topMostPresented() }
        if let nav = self as? UINavigationController, let visible = nav.visibleViewController {
            return visible.topMostPresented()
        }
        if let tab = self as? UITabBarController, let selected = tab.selectedViewController {
            return selected.topMostPresented()
        }
        return self
    }
}
