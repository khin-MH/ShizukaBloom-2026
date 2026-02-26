//
//  AppRouter.swift
//  Shizuka Bloom
//

import SwiftUI
import FirebaseAuth

struct AppRouter: View {
    @StateObject private var authPresenter = AuthPresenter()
    @StateObject private var prefs = AppPreferences()

    @State private var isLoggedIn: Bool = Auth.auth().currentUser != nil

    var body: some View {
        Group {
            if isLoggedIn {
                MainTabView()
            } else {
                LoginView()
            }
        }
        .environmentObject(authPresenter)
        .environmentObject(prefs)
        .preferredColorScheme(prefs.themeMode.colorScheme)
        .environment(\.locale, prefs.language.locale)
        .onAppear {
            print("✅ test:", String(localized: "group_title_create_join", bundle: .main))
        }

        .onAppear {
            prefs.load()

            Auth.auth().addStateDidChangeListener { _, user in
                isLoggedIn = (user != nil)
                prefs.load()

                if user != nil {
                       SettingsSyncService.shared.start()
                   } else {
                       SettingsSyncService.shared.stop()
                   }
                
                if let uid = user?.uid {
                    // ✅ important: use SAME viewContext that UI uses
                    let context = PersistenceController.shared.container.viewContext
                    SessionSyncService.shared.start(uid: uid, context: context)
                   
                    Task {
                        await SessionBackfillService.shared.backfillAllSessions(context: context)
                    }

                } else {
                    SessionSyncService.shared.stop()
                }
            }
        }
    }
}
