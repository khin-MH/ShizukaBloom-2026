//
//  CompletionView.swift
//  Shizuka Bloom
//

import SwiftUI

struct CompletionView: View {
    let result: FocusResult
    let flowerImageName: String
    let progressPercent: Int
    let goalMinutes: Int
    let onBackHome: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var float = false

    var body: some View {
        ZStack {
            background

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 18) {
                    Spacer(minLength: 10)

                    Text("completion_title")
                        .font(.system(size: 28, weight: .heavy))
                        .foregroundStyle(.primary)

                    flowerHero

                    VStack(spacing: 4) {
                        Text(result.totalTimeText)
                            .font(.system(size: 44, weight: .black))
                            .foregroundStyle(.primary)

                        Text("completion_total_focus")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }

                    card(background: cardGradientPink) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("completion_today_result")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(.primary)

                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 10) {
                                    Text(String.localizedStringWithFormat(
                                        NSLocalizedString("completion_goal_minutes_format", comment: ""),
                                        goalMinutes
                                    ))
                                    Text(String.localizedStringWithFormat(
                                        NSLocalizedString("completion_achievement_format", comment: ""),
                                        progressPercent
                                    ))
                                    Text(String.localizedStringWithFormat(
                                        NSLocalizedString("completion_interrupt_format", comment: ""),
                                        result.interruptionCount
                                    ))
                                }
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.primary.opacity(0.88))

                                Spacer()

                                VStack(alignment: .trailing, spacing: 6) {
                                    Text("completion_focus_theme")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(.secondary)

                                    Text(result.goalTitle)
                                        .font(.system(size: 14, weight: .bold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(Color(.systemBackground).opacity(0.65))
                                        .clipShape(Capsule())
                                }
                            }
                        }
                    }

                    card(background: cardGradientBlue) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("focus_sensor_status")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(.primary)

                            statusRow(
                                titleKey: "sensor_row_motion",
                                label: motionLabel,
                                sub: result.sensor.isMoving
                                ? NSLocalizedString("sensor_motion_moving", comment: "")
                                : NSLocalizedString("sensor_motion_still", comment: ""),
                                style: motionStyle
                            )

                            statusRow(
                                titleKey: "sensor_row_sound",
                                label: soundLabel,
                                sub: String.localizedStringWithFormat(
                                    NSLocalizedString("sensor_sound_db_format", comment: ""),
                                    Int(result.sensor.noiseDB)
                                ),
                                style: soundStyle
                            )

                            statusRow(
                                titleKey: "sensor_row_screen",
                                label: screenLabel(result.sensor.screen),
                                sub: screenSub(result.sensor.screen),
                                style: screenStyle(for: result.sensor.screen)
                            )
                        }
                    }

                    Button(action: onBackHome) {
                        Text("completion_back_home")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.green.opacity(colorScheme == .dark ? 0.25 : 0.35))
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .padding(.horizontal, 60)
                    .padding(.bottom, 18)
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
                // ✅ 最低高さを確保して、内容が少ない端末でも中央寄りに見える
                .frame(maxWidth: .infinity)
            }
        }
        .onAppear { float = true }
    }

    private var flowerHero: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(colorScheme == .dark ? 0.12 : 0.30))
                .frame(width: 190, height: 190)
                .blur(radius: 12)

            Image(flowerImageName)
                .resizable()
                .scaledToFit()
                .frame(width: 150, height: 150)
                .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.25 : 0.10),
                        radius: 14, x: 0, y: 10)
                .scaleEffect(float ? 1.03 : 0.98)
                .offset(y: float ? -6 : 6)
                .animation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true), value: float)
        }
        .padding(.bottom, 6)
    }

    // MARK: - Background
    private var background: some View {
        LinearGradient(
            colors: completionGradientColors,
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }

    private var completionGradientColors: [Color] {
        if colorScheme == .dark {
            return [
                Color(red: 0.10, green: 0.14, blue: 0.16),
                Color(red: 0.14, green: 0.10, blue: 0.18)
            ]
        } else {
            return [
                Color(red: 0.86, green: 0.98, blue: 0.92).opacity(0.85),
                Color(red: 0.98, green: 0.86, blue: 0.92).opacity(0.85)
            ]
        }
    }

    // MARK: - Card
    private func card<Content: View>(
        background: LinearGradient,
        @ViewBuilder _ content: () -> Content
    ) -> some View {
        content()
            .padding(16)
            .frame(maxWidth: .infinity)
            .background(
                background
                    .opacity(colorScheme == .dark ? 0.40 : 0.95)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(colorScheme == .dark ? 0.12 : 0.45), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.18 : 0.08),
                    radius: 12, x: 0, y: 10)
    }

    private var cardGradientPink: LinearGradient {
        LinearGradient(
            colors: [
                Color(.systemBackground).opacity(0.65),
                Color(red: 1.00, green: 0.87, blue: 0.95).opacity(colorScheme == .dark ? 0.35 : 0.85)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var cardGradientBlue: LinearGradient {
        LinearGradient(
            colors: [
                Color(.systemBackground).opacity(0.65),
                Color(red: 0.86, green: 0.90, blue: 1.00).opacity(colorScheme == .dark ? 0.35 : 0.85)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    // MARK: - Status Row
    private func statusRow(titleKey: String, label: String, sub: String, style: StatusChipStyle) -> some View {
        HStack(spacing: 10) {
            Text(LocalizedStringKey(titleKey))
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.primary.opacity(0.85))
                .frame(width: 52, alignment: .leading)

            Text(sub)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)

            Spacer()

            Text(label)
                .font(.system(size: 13, weight: .bold))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(style.bg.opacity(0.95))
                .foregroundStyle(style.fg)
                .clipShape(Capsule())
        }
    }

    // MARK: - Labels / Styles
    private var motionLabel: String {
        result.sensor.isMoving ? NSLocalizedString("sensor_status_caution", comment: "")
                               : NSLocalizedString("sensor_status_good", comment: "")
    }

    private var soundLabel: String {
        result.sensor.noiseDB > -40 ? NSLocalizedString("sensor_status_caution", comment: "")
                                    : NSLocalizedString("sensor_status_quiet", comment: "")
    }

    private func screenLabel(_ state: ScreenState) -> String {
        switch state {
        case .active: return NSLocalizedString("sensor_screen_active", comment: "")
        case .background: return NSLocalizedString("sensor_screen_background", comment: "")
        case .locked: return NSLocalizedString("sensor_screen_locked", comment: "")
        }
    }

    private func screenSub(_ state: ScreenState) -> String {
        switch state {
        case .active: return NSLocalizedString("sensor_screen_sub_active", comment: "")
        case .background: return NSLocalizedString("sensor_screen_sub_background", comment: "")
        case .locked: return NSLocalizedString("sensor_screen_sub_locked", comment: "")
        }
    }

    private var motionStyle: StatusChipStyle {
        result.sensor.isMoving
        ? .init(bg: Color.orange.opacity(0.55), fg: .black.opacity(0.85))
        : .init(bg: Color.green.opacity(0.55), fg: .black.opacity(0.85))
    }

    private var soundStyle: StatusChipStyle {
        result.sensor.noiseDB > -40
        ? .init(bg: Color.orange.opacity(0.55), fg: .black.opacity(0.85))
        : .init(bg: Color.yellow.opacity(0.55), fg: .black.opacity(0.85))
    }

    private func screenStyle(for state: ScreenState) -> StatusChipStyle {
        switch state {
        case .active:
            return .init(bg: Color.yellow.opacity(0.60), fg: .black.opacity(0.85))
        case .background, .locked:
            return .init(bg: Color.gray.opacity(0.35), fg: .black.opacity(0.7))
        }
    }
}

private struct StatusChipStyle {
    let bg: Color
    let fg: Color
}
