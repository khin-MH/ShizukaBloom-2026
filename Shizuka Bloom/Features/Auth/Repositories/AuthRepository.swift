//
//  AuthRepository.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/01/12.
//

import Foundation
import FirebaseAuth

protocol AuthRepository {
    func signUp(email: String, password: String) async throws -> User
    func signIn(email: String, password: String) async throws -> User
    func signInWithGoogle() async throws -> User
    func signOut() throws
}
