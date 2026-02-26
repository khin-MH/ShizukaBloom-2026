//
//  AuthViews.swift
//  ShizukaBloom_GroupSample
//
//  Localizable対応版
//

import SwiftUI

// MARK: - LoginView

struct LoginView: View {
    @EnvironmentObject var auth: AuthPresenter

    @State private var email: String = ""
    @State private var password: String = ""
    @State private var rememberMe: Bool = false

    @State private var showResetAlert = false
    @State private var resetMessage = ""
    @State private var isSendingReset = false

    var body: some View {
        NavigationStack {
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
                        Text(NSLocalizedString("auth_app_title", comment: ""))
                            .font(.system(size: 20, weight: .semibold, design: .serif))
                            .foregroundStyle(.black.opacity(0.85))

                        Text(NSLocalizedString("auth_app_tagline", comment: ""))
                            .font(.system(size: 14))
                            .foregroundStyle(.black.opacity(0.65))
                    }

                    Spacer(minLength: 8)

                    VStack(spacing: 14) {
                        Text(NSLocalizedString("auth_login_title", comment: ""))
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.black.opacity(0.85))
                            .padding(.top, 10)

                        HStack(spacing: 6) {
                            Text(NSLocalizedString("auth_no_account", comment: ""))
                                .font(.system(size: 12))
                                .foregroundStyle(.black.opacity(0.5))

                            NavigationLink {
                                SignUpView()
                            } label: {
                                Text(NSLocalizedString("auth_signup_link", comment: ""))
                                    .font(.system(size: 12, weight: .semibold))
                            }
                        }
                        .padding(.bottom, 6)

                        IconTextField(
                            systemImage: "envelope",
                            placeholder: NSLocalizedString("auth_email_placeholder", comment: ""),
                            text: $email
                        )

                        SecureIconTextField(
                            systemImage: "lock",
                            placeholder: NSLocalizedString("auth_password_placeholder", comment: ""),
                            text: $password
                        )

                        HStack {
                            CheckboxToggle(
                                isOn: $rememberMe,
                                title: NSLocalizedString("auth_remember_me", comment: "")
                            )

                            Spacer()

                            Button(isSendingReset
                                   ? NSLocalizedString("auth_reset_sending", comment: "")
                                   : NSLocalizedString("auth_forgot_password", comment: "")
                            ) {
                                Task { await sendReset() }
                            }
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.black.opacity(0.55))
                            .disabled(isSendingReset)
                            .alert(NSLocalizedString("auth_reset_alert_title", comment: ""), isPresented: $showResetAlert) {
                                Button(NSLocalizedString("common_ok", comment: ""), role: .cancel) {}
                            } message: {
                                Text(resetMessage)
                            }
                        }
                        .padding(.horizontal, 4)

                        Button {
                            Task {
                                let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
                                guard !trimmedEmail.isEmpty, !password.isEmpty else {
                                    auth.errorMessage = NSLocalizedString("auth_error_email_password_required", comment: "")
                                    return
                                }
                                await auth.signIn(email: trimmedEmail, password: password)
                            }
                        } label: {
                            Text(auth.isLoading
                                 ? NSLocalizedString("auth_login_loading", comment: "")
                                 : NSLocalizedString("auth_login_button", comment: "")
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

                        Text(NSLocalizedString("auth_or_continue", comment: ""))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.black.opacity(0.45))
                            .padding(.top, 2)

                        Button {
                            Task { await auth.signInWithGoogle() }
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "g.circle.fill")
                                    .font(.system(size: 18, weight: .semibold))

                                Text(auth.isLoading
                                     ? NSLocalizedString("auth_login_loading", comment: "")
                                     : NSLocalizedString("auth_google_button", comment: "")
                                )
                                .font(.system(size: 14, weight: .semibold))
                            }
                            .foregroundStyle(.black.opacity(0.8))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.white.opacity(0.9))
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(Color.black.opacity(0.10), lineWidth: 1)
                            )
                        }
                        .disabled(auth.isLoading)

                        if let msg = auth.errorMessage {
                            Text(msg)
                                .font(.system(size: 12))
                                .foregroundStyle(.red)
                                .multilineTextAlignment(.center)
                                .padding(.top, 4)
                        }
                    }
                    .padding(18)
                    .background(Color.white.opacity(0.60))
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24)
                            .stroke(Color.white.opacity(0.35), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.10), radius: 18, x: 0, y: 12)
                    .padding(.horizontal, 28)

                    Spacer(minLength: 20)
                }
            }
            .navigationBarHidden(true)
        }
    }

    private func sendReset() async {
        auth.errorMessage = nil
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedEmail.isEmpty else {
            resetMessage = NSLocalizedString("auth_reset_enter_email_first", comment: "")
            showResetAlert = true
            return
        }

        isSendingReset = true
        defer { isSendingReset = false }

        do {
            try await auth.sendPasswordReset(email: trimmedEmail)

            // ✅ “メールアドレスを文中に入れる” のため format を使う
            let fmt = NSLocalizedString("auth_reset_sent_message_fmt", comment: "")
            resetMessage = String(format: fmt, trimmedEmail)

        } catch {
            // error.localizedDescription はそのまま（Firebaseの英語が混ざるのは許容）
            resetMessage = error.localizedDescription
        }

        showResetAlert = true
    }
}
