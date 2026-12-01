import SwiftUI

@main
struct ValenFrenchApp: App {

    var body: some Scene {
        WindowGroup {
            LearningAppView()
                .ignoresSafeArea()
                .preferredColorScheme(.light)
        }
    }
}
