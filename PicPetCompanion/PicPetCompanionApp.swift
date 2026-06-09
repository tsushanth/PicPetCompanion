//
//  PicPetCompanionApp.swift
//  PicPetCompanion
//

import SwiftUI

@main
struct PicPetCompanionApp: App {
    @State private var engine = PetEventEngine.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(engine)
                .task {
                    _ = await engine.requestNotificationPermissions()
                }
        }
    }
}
