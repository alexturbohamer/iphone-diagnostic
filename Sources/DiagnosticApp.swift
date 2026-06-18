import SwiftUI

@main
struct DiagnosticApp: App {
    @StateObject private var state = DiagnosticState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(state)
                .preferredColorScheme(.dark)
        }
    }
}
