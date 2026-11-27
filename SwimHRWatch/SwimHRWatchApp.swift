import SwiftUI

@main
struct SwimHRWatchApp: App {
    @StateObject private var workout = WorkoutManager()

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                StartView()
            }
            .environmentObject(workout)
            .sheet(isPresented: $workout.showingSummary) {
                SummaryView().environmentObject(workout)
            }
        }
    }
}
