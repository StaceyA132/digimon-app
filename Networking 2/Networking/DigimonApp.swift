import SwiftUI

@main
struct DigimonApp: App {
    @State private var isOpen = false

    var body: some Scene {
        WindowGroup {
            ZStack {
                DigimonListView()
                if !isOpen {
                    OpeningView { withAnimation(.easeOut(duration: 0.4)) { isOpen = true } }
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
        }
    }
}
