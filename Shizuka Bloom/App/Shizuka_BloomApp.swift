//
//  Shizuka_BloomApp.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/01/12.
//


import SwiftUI
import GoogleSignIn

@main
struct ShizukaBloomApp: App {
    @StateObject private var session = FocusSessionManager()
    @StateObject private var sensorStore = SensorStore()
    @StateObject private var goalsStore = GoalsStore()
    let persistence = PersistenceController.shared

    // ✅ Splash state only
    @State private var showSplash = true

    init() {
        FirebaseBootstrap.configureIfNeeded()
        NotificationManager.shared.requestPermission()
        NotificationManager.shared.configure()
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                AppRouter()
                    .onOpenURL { url in
                        GIDSignIn.sharedInstance.handle(url)
                    }
                    .environmentObject(session)
                    .environmentObject(sensorStore)
                    .environmentObject(goalsStore)
                    .environment(\.managedObjectContext,
                                  persistence.container.viewContext)

                // ✅ Video Splash overlay
                if showSplash {
                    BloomSplashView()
                        .transition(.opacity)
                        .zIndex(999)
                }

            }
            .onAppear {
                // ✅ 5 seconds splash
                DispatchQueue.main.asyncAfter(deadline: .now() + 5.0) {
                    withAnimation(.easeInOut(duration: 0.7)) {
                        showSplash = false
                    }
                }

            }

        }
    }
}
