import SwiftUI

@main
struct CuktechAppEntry: App {
    @StateObject private var bluetooth = BLEManager()

    var body: some Scene {
        WindowGroup {
            WebRootView()
                .environmentObject(bluetooth)
                .preferredColorScheme(.dark)
        }
    }
}
