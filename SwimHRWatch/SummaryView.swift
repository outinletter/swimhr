import SwiftUI

struct SummaryView: View {
    @EnvironmentObject var workout: WorkoutManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                row("Time", SwimFormat.duration(workout.workout?.duration ?? 0))
                row("Distance", "\(Int(workout.distance)) m")
                row("Laps", "\(workout.laps)")
                row("Pace", SwimFormat.pace(seconds: workout.workout?.duration ?? 0, meters: workout.distance) + "/100m")
                row("Strokes", "\(Int(workout.strokes))")
                row("Energy", "\(Int(workout.energy)) kcal")
                row("Average HR", workout.averageHR.map { "\(Int($0)) bpm" } ?? "--")
                Text("Heart rate range").font(.caption).foregroundStyle(.secondary)
                HRRangeBar(minHR: workout.minHR, maxHR: workout.maxHR, current: nil)
                Text("Heart rate zones").font(.caption).foregroundStyle(.secondary)
                ZoneStats()
                Text("Lap analysis").font(.caption).foregroundStyle(.secondary)
                LapStats()
                if !workout.lapList.isEmpty {
                    NavigationLink("Laps") { LapListView() }
                }
            }
        }
        .navigationTitle("Summary")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
    }

    private func row(_ title: LocalizedStringKey, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value).monospacedDigit()
        }
    }
}
