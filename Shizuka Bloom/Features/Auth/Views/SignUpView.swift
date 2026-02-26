//
//  SignUpView.swift
//  ShizukaBloom_GroupSample
//
//  Created by cmStudent on 2026/01/07.
//

import SwiftUI

struct SignUpView: View {
    @EnvironmentObject var auth: AuthPresenter
    @Environment(\.dismiss) private var dismiss

    @State private var email: String = ""
    @State private var displayName: String = ""
    @State private var password: String = ""
    @State private var confirm: String = ""

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.72, green: 0.63, blue: 0.90),
                    Color(red: 0.77, green: 0.90, blue: 0.88)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 18) {
                Spacer(minLength: 20)

                VStack(spacing: 8) {
                    Text(NSLocalizedString("auth_create_account_title", comment: ""))
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.black.opacity(0.85))

                    Text(NSLocalizedString("auth_create_account_subtitle", comment: ""))
                        .font(.system(size: 14))
                        .foregroundStyle(.black.opacity(0.65))
                }

                VStack(spacing: 14) {
                    IconTextField(
                        systemImage: "person",
                        placeholder: NSLocalizedString("auth_displayname_placeholder", comment: ""),
                        text: $displayName
                    )

                    IconTextField(
                        systemImage: "envelope",
                        placeholder: NSLocalizedString("auth_email_placeholder", comment: ""),
                        text: $email
                    )

                    SecureIconTextField(
                        systemImage: "lock",
                        placeholder: NSLocalizedString("auth_password_create_placeholder", comment: ""),
                        text: $password
                    )

                    SecureIconTextField(
                        systemImage: "lock",
                        placeholder: NSLocalizedString("auth_password_confirm_placeholder", comment: ""),
                        text: $confirm
                    )

                    Button {
                        Task {
                            auth.errorMessage = nil
                            let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
                            let trimmedName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)

                            guard !trimmedName.isEmpty else {
                                auth.errorMessage = NSLocalizedString("auth_error_displayname_required", comment: "")
                                return
                            }
                            guard !trimmedEmail.isEmpty, !password.isEmpty else {
                                auth.errorMessage = NSLocalizedString("auth_error_email_password_required", comment: "")
                                return
                            }
                            guard password == confirm else {
                                auth.errorMessage = NSLocalizedString("auth_error_password_mismatch", comment: "")
                                return
                            }

                            await auth.signUp(
                                email: trimmedEmail,
                                password: password,
                                displayName: trimmedName
                            )
                        }
                    } label: {
                        Text(auth.isLoading
                             ? NSLocalizedString("auth_signup_loading", comment: "")
                             : NSLocalizedString("auth_signup_button", comment: "")
                        )
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.black.opacity(0.8))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.white.opacity(0.55))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(Color.black.opacity(0.08), lineWidth: 1)
                        )
                    }
                    .disabled(auth.isLoading)

                    Button(NSLocalizedString("auth_back_to_login", comment: "")) {
                        dismiss()
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.black.opacity(0.6))

                    if let msg = auth.errorMessage {
                        Text(msg)
                            .font(.system(size: 12))
                            .foregroundStyle(.red)
                    }
                }
                .padding(18)
                .background(Color.white.opacity(0.60))
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: .black.opacity(0.10), radius: 18, x: 0, y: 12)
                .padding(.horizontal, 28)

                Spacer()
            }
        }
        .navigationBarBackButtonHidden(true)
    }
}
