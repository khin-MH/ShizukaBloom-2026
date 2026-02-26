//
//  BloomSplashView.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/02/08.
//

import SwiftUI

struct BloomSplashView: View {
    @State private var bloom = false
    @State private var showTitle = false
    @State private var glow = false
    @State private var drift = false
    @State private var rotate = false

    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [
                    Color(red: 0.86, green: 0.83, blue: 0.98), // lavender (stronger)
                    Color(red: 0.80, green: 0.94, blue: 0.90), // mint (stronger)
                    Color(red: 0.98, green: 0.86, blue: 0.88)  // peach (stronger)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            // ✅ ほんのり暗いベール（薄い色でも読みやすくなる）
            Color.black.opacity(0.06).ignoresSafeArea()


            // Soft particles
            particles
                .opacity(0.28)

            VStack(spacing: 14) {
                BloomMark(isBloomed: bloom, glow: glow)
                    .frame(width: 180, height: 180)
                    .rotationEffect(.degrees(rotate ? 360 : 0))
                    .animation(
                        .linear(duration: 5.5)
                            .repeatForever(autoreverses: false),
                        value: rotate
                    )
                    .scaleEffect(rotate ? 1.0 : 0.985)
                    .animation(
                        .easeInOut(duration: 2.8)
                            .repeatForever(autoreverses: true),
                        value: rotate
                    )


                VStack(spacing: 6) {
                    Text("Shizuka Bloom")
                        .font(.system(size: 26, weight: .semibold, design: .rounded))
                        .foregroundStyle(.black.opacity(0.92))

                    Text("スマホを置いて、心を咲かせよう")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.black.opacity(0.68))
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .shadow(color: .black.opacity(0.10), radius: 16, x: 0, y: 8)
                .opacity(showTitle ? 1 : 0)
                .offset(y: showTitle ? 0 : 10)
                .animation(.easeOut(duration: 0.75).delay(0.25), value: showTitle)

            }
        }
        .onAppear {
            // staged + calm
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) { bloom = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { showTitle = true }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
                withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                    glow = true
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                   rotate = true
               }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
                withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true)) {
                    drift = true
                }
            }
        }
    }

    // MARK: - Particles
    private var particles: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<16, id: \.self) { i in
                    let size = CGFloat(6 + (i % 5) * 3)
                    Circle()
                        .fill(Color.white.opacity(0.75))
                        .frame(width: size, height: size)
                        .position(
                            x: seededRandom(i, 0...geo.size.width),
                            y: seededRandom(i + 99, 0...geo.size.height)
                        )
                        .blur(radius: 0.25)
                        .offset(y: drift ? -16 : 16)
                        .animation(
                            .easeInOut(duration: 2.6 + Double(i % 4) * 0.4)
                                .repeatForever(autoreverses: true)
                                .delay(Double(i) * 0.06),
                            value: drift
                        )
                }
            }
        }
        .ignoresSafeArea()
    }

    // simple deterministic random (no jitter each render)
    private func seededRandom(_ seed: Int, _ range: ClosedRange<CGFloat>) -> CGFloat {
        var x = UInt64(seed &* 1103515245 &+ 12345)
        x = (x / 65536) % 32768
        let t = CGFloat(x) / 32768.0
        return range.lowerBound + (range.upperBound - range.lowerBound) * t
    }
}

// MARK: - BloomMark
struct BloomMark: View {
    let isBloomed: Bool
    let glow: Bool

    var body: some View {
        ZStack {
            // glow ring
            Circle()
                .stroke(Color.white.opacity(0.9), lineWidth: 2)
                .blur(radius: 0.6)
                .scaleEffect(glow ? 1.03 : 0.98)
                .opacity(glow ? 0.75 : 0.45)

            // petals
            ForEach(0..<6, id: \.self) { i in
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.95),
                                Color(red: 0.90, green: 0.86, blue: 0.98).opacity(0.70), // lavender tint
                                Color(red: 0.78, green: 0.92, blue: 0.90).opacity(0.55)  // mint tint
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                    .frame(width: 36, height: 62)
                    .offset(y: isBloomed ? -38 : -10)
                    .rotationEffect(.degrees(Double(i) * 60))
                    .opacity(isBloomed ? 1 : 0)
                    .scaleEffect(isBloomed ? 1.0 : 0.55)
                    .animation(.easeOut(duration: 0.9).delay(0.08 * Double(i)), value: isBloomed)
            }

            // center bud
            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.92, green: 0.84, blue: 1.00),
                            Color(red: 0.78, green: 0.90, blue: 0.92)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 44, height: 44)
                .overlay(
                    Circle().stroke(Color.white.opacity(0.7), lineWidth: 2)
                )
                .scaleEffect(isBloomed ? 1.0 : 0.86)
                .animation(.easeOut(duration: 0.9), value: isBloomed)
        }
        .shadow(color: .black.opacity(0.08), radius: 18, x: 0, y: 10)
    }
}



#Preview {
    BloomSplashView()
}
