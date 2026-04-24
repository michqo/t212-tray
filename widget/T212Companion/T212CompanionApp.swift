import SwiftUI
import WidgetKit

@main
struct T212CompanionApp: App {
    var body: some Scene {
        WindowGroup("Trading212 Companion") {
            ContentView()
                .frame(
                    minWidth: 420, idealWidth: 420, maxWidth: 500,
                    minHeight: 320, idealHeight: 340, maxHeight: 420
                )
        }
        .windowResizability(.contentSize)
    }
}
