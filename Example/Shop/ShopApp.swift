import SwiftUI

/// A tiny shop with each screen in two versions: with accessibility bugs and fixed.
/// `-showBugs` in the launch arguments chooses the version with bugs.
@main
struct ShopApp: App {
    private let showsBugs = ProcessInfo.processInfo.arguments.contains("-showBugs")

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                if showsBugs {
                    BuggySignInView()
                } else {
                    SignInView()
                }
            }
        }
    }
}
