
import SwiftUI

@main
struct Echo_Path_DestinyApp: App {
    init() {
        FontRegistrar.registerCinzelIfNeeded()
    }

    var body: some Scene {
        WindowGroup {
            AppRootView()
        }
    }
}
