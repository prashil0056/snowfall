
import SwiftUI

@main
struct SnowfallApp: App {
    var body: some Scene {
        MenuBarExtra("Snowfall", systemImage: "snowflake") {
            ContentView()
        }
        .menuBarExtraStyle(.window)
    }
}
