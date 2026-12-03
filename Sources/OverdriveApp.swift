import SwiftUI

@main
struct OverdriveApp: App {
    @StateObject private var manager = CarManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(manager)
                .preferredColorScheme(.dark)
        }
    }
}
