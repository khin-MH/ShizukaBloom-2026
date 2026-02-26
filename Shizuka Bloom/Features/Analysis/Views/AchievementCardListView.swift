//
//  AchievementCardListView.swift
//  Shizuka Bloom
//

import SwiftUI
import CoreData
import FirebaseAuth

struct AchievementCardListView: View {
    @Environment(\.dismiss) private var dismiss
    @FetchRequest private var sessions: FetchedResults<Session>

    init() {
        let uid = Auth.auth().currentUser?.uid ?? "guest"
        _sessions = FetchRequest(
            sortDescriptors: [NSSortDescriptor(keyPath: \Session.endedAt, ascending: false)],
            predicate: NSPredicate(format: "uid == %@", uid),
            animation: .default
        )
    }

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground).ignoresSafeArea()

            VStack(spacing: 0) {
                header

                ScrollView {
                    VStack(spacing: 14) {
                        if filteredSessions.isEmpty {
                            emptyState
                                .padding(.top, 8)
                        } else {
                            ForEach(filteredSessions, id: \.objectID) { s in
                                AchievementCardRow(session: s)
                            }
                        }

                        Spacer(minLength: 24)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                    .padding(.bottom, 24)
                }
            }
        }
        .navigationBarHidden(true)
    }

    private var filteredSessions: [Session] {
        sessions.filter { s in
            let planned = Int(s.plannedSeconds)
            guard planned > 0 else { return false }
            let rate = Double(Int(s.focusedSeconds)) / Double(planned)
            return rate >= 0.9
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "sparkles")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(.secondary)

            Text("achievement_list_empty_title")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.primary)

            Text("achievement_list_empty_subtitle")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
    }

    private var header: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.42, green: 0.46, blue: 0.92),
                    Color(red: 0.53, green: 0.38, blue: 0.80)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .frame(height: 80)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .padding(.horizontal, 12)

            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(14)
                        .background(.white.opacity(0.18))
                        .clipShape(Circle())
                }

                Spacer()

                Text("achievement_list_title")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(.white)

                Spacer()
                Circle().fill(Color.clear).frame(width: 46, height: 46)
            }
            .padding(.horizontal, 22)
        }
        .padding(.top, 12)
    }
}

private struct AchievementCardRow: View {
    let session: Session
    @State private var shareImage: UIImage? = nil

    var body: some View {
        ZStack {
            AchievementCardView(session: session)

            VStack {
                Spacer()
                HStack {
                    Spacer()

                    Group {
                        if let img = shareImage {
                            ShareLink(
                                item: Image(uiImage: img),
                                preview: SharePreview("Shizuka Bloom", image: Image(uiImage: img))
                            ) {
                                shareIcon
                            }
                        } else {
                            Button {
                                let size = CGSize(width: 360, height: 150)
                                let card = AchievementCardView(session: session)
                                shareImage = renderCardImage(card, size: size)
                            } label: {
                                shareIcon
                            }
                        }
                    }
                    .padding(.trailing, 16)
                    .padding(.bottom, 16)
                }
            }
        }
        .frame(height: 150)
    }

    private var shareIcon: some View {
        Image(systemName: "square.and.arrow.up")
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(.white.opacity(0.95))
            .padding(10)
            .background(.white.opacity(0.15))
            .clipShape(Circle())
            .accessibilityLabel(Text("achievement_share"))
    }
}
