//
//  GroupTheme.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/01/24.
//

import SwiftUI

enum GroupTheme {

    // MARK: - Background
    static func background(for scheme: ColorScheme) -> some View {
        LinearGradient(
            colors: scheme == .dark
            ? [Color(.systemBackground), Color(.secondarySystemBackground)]
            : [Color(red: 0.92, green: 0.97, blue: 0.95), Color(.systemBackground)],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    // MARK: - Header (optional)
    static func header(titleKey: String, scheme: ColorScheme) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: scheme == .dark
                        ? [Color(red: 0.25, green: 0.30, blue: 0.45),
                           Color(red: 0.15, green: 0.18, blue: 0.30)]
                        : [Color(red: 0.74, green: 0.86, blue: 0.80),
                           Color(red: 0.80, green: 0.90, blue: 0.86)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(height: 56)
                .shadow(color: Color.black.opacity(scheme == .dark ? 0.35 : 0.12),
                        radius: 10, x: 0, y: 6)

            // ✅ ここが重要：Textのローカライズに任せる
            Text(LocalizedStringKey(titleKey))
                .font(.headline)
                .foregroundStyle(scheme == .dark ? .white : .black.opacity(0.85))
        }
        .padding(.horizontal, 18)
    }


    // MARK: - Card
    static func card<Content: View>(scheme: ColorScheme, @ViewBuilder content: () -> Content) -> some View {
        VStack { content() }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color(.secondarySystemBackground).opacity(scheme == .dark ? 0.95 : 0.88))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.black.opacity(scheme == .dark ? 0.35 : 0.10), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(scheme == .dark ? 0.35 : 0.12),
                    radius: 18, x: 0, y: 10)
    }

    // MARK: - Text Field
    static func field(_ placeholder: String, text: Binding<String>, scheme: ColorScheme) -> some View {
        HStack(spacing: 10) {
            TextField(placeholder, text: text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            Image(systemName: "pencil")
                .foregroundStyle(.secondary.opacity(0.8))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(.systemBackground).opacity(scheme == .dark ? 0.70 : 0.95))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.black.opacity(scheme == .dark ? 0.35 : 0.12), lineWidth: 1)
        )
    }

    // MARK: - Primary Button ✅ (this fixes your error)
    static func primaryButton(_ title: String, scheme: ColorScheme, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .fontWeight(.semibold)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .foregroundStyle(scheme == .dark ? .white : .black.opacity(0.85))
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            scheme == .dark
                            ? Color(red: 0.25, green: 0.55, blue: 0.45)
                            : Color(red: 0.78, green: 0.90, blue: 0.84)
                        )
                )
                .shadow(color: Color.black.opacity(scheme == .dark ? 0.35 : 0.10),
                        radius: 10, x: 0, y: 6)
        }
        .buttonStyle(.plain)
    }
}
