import SwiftUI

@main
struct ClaudeCodeApp: App {
    @StateObject private var appConfig = AppConfig()
    
    var body: some Scene {
        WindowGroup {
            MainView()
                .environmentObject(appConfig)
                .preferredColorScheme(.dark)
                .tint(.orange)
        }
    }
}
