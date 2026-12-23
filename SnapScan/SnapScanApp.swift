import SwiftUI
import SwiftData

@main
struct SnapScanApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: Receipt.self)
    }
}
