import SwiftUI

@main
struct MiniEmpireApp: App {
    @StateObject private var engine = TycoonEngine()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(engine)
        }
    }
}