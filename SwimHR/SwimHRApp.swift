import SwiftUI

@main
struct SwimHRApp: App {
    @StateObject private var store = SwimStore()
    @AppStorage(AppLanguage.storageKey) private var language = AppLanguage.system.rawValue

    var body: some Scene {
        WindowGroup {
            WorkoutListView()
                .environmentObject(store)
                .environment(\.locale, (AppLanguage(rawValue: language) ?? .system).locale)
                .id(language)
        }
    }
}
