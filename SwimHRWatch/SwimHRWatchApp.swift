import SwiftUI
import WatchKit

final class AppDelegate: NSObject, WKApplicationDelegate {
    func handleActiveWorkoutRecovery() {
        Task { @MainActor in await WorkoutManager.shared.recover() }
    }
}

@main
struct SwimHRWatchApp: App {
    @WKApplicationDelegateAdaptor private var delegate: AppDelegate
    @StateObject private var workout = WorkoutManager.shared

    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(workout)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var workout: WorkoutManager

    var body: some View {
        Group {
            switch workout.phase {
            case .idle:
                NavigationStack { StartView() }
            case .countdown(let count):
                NavigationStack { CountdownView(count: count) }
            case .active:
                SessionView()
            case .saving:
                ProgressView("Saving")
            }
        }
        .sheet(isPresented: $workout.showingSummary) {
            NavigationStack { SummaryView() }.environmentObject(workout)
        }
        .alert("SwimHR", isPresented: Binding(get: { workout.errorMessage != nil },
                                              set: { if !$0 { workout.errorMessage = nil } })) {
            Button("OK") {}
        } message: {
            if let message = workout.errorMessage { Text(message) }
        }
    }
}
