import HealthKit
import SwiftUI

/// Best swims seen on this watch. Stored separately because the watch drops old Health data.
struct SwimRecords: Codable {
    struct Record: Codable {
        var value: Double
        var date: Date
    }

    var distance: Record?
    var duration: Record?
    /// Seconds per 100 m over 400 m or more; lower is better.
    var pace: Record?
    var laps: Record?

    private static let key = "swimRecords"

    static func load() -> SwimRecords {
        UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(SwimRecords.self, from: $0) } ?? SwimRecords()
    }

    static func reset() { UserDefaults.standard.removeObject(forKey: key) }

    private func save() {
        UserDefaults.standard.set(try? JSONEncoder().encode(self), forKey: Self.key)
    }

    /// Merges the swims into the stored records and returns the result.
    @discardableResult
    static func update(with swims: [HKWorkout]) -> SwimRecords {
        var r = load()
        func keep(_ current: inout Record?, _ value: Double, _ date: Date, lowerIsBetter: Bool = false) {
            guard value > 0 else { return }
            if let old = current, lowerIsBetter ? old.value <= value : old.value >= value { return }
            current = Record(value: value, date: date)
        }
        for swim in swims where swim.meters > 0 {
            keep(&r.distance, swim.meters, swim.startDate)
            keep(&r.duration, swim.duration, swim.startDate)
            keep(&r.laps, Double(swim.workoutEvents?.filter { $0.type == .lap }.count ?? 0), swim.startDate)
            if swim.meters >= 400 {
                keep(&r.pace, swim.duration / swim.meters * 100, swim.startDate, lowerIsBetter: true)
            }
        }
        r.save()
        return r
    }
}

struct RecordsView: View {
    @EnvironmentObject var workout: WorkoutManager
    @State private var records: SwimRecords?
    @State private var confirmReset = false

    var body: some View {
        List {
            if let records {
                if records.distance == nil {
                    Text("No swims yet").foregroundStyle(.textSub)
                } else {
                    row("Longest distance", records.distance) { "\(Int($0)) m" }
                    row("Longest time", records.duration) { SwimFormat.duration($0) }
                    row("Best pace (400 m+)", records.pace) { SwimFormat.duration($0) + "/100m" }
                    row("Most laps", records.laps) { "\(Int($0))" }
                    Button("Reset records", role: .destructive) { confirmReset = true }
                }
            } else {
                ProgressView()
            }
        }
        .navigationTitle("Records")
        .task { await reload() }
        .confirmationDialog("Reset records", isPresented: $confirmReset) {
            Button("Reset records", role: .destructive) {
                SwimRecords.reset()
                Task { await reload() }
            }
        } message: {
            Text("Records are recalculated from the swims still on this watch.")
        }
    }

    private func reload() async {
        records = SwimRecords.update(with: await workout.allSwims())
    }

    @ViewBuilder
    private func row(_ title: LocalizedStringKey, _ record: SwimRecords.Record?, _ format: (Double) -> String) -> some View {
        if let record {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.caption2).foregroundStyle(.textSub)
                Text(verbatim: format(record.value))
                    .font(.system(.title3, design: .rounded).weight(.semibold).monospacedDigit())
                    .foregroundStyle(.pCyan)
                Text(record.date, format: .dateTime.year().month().day())
                    .font(.caption2).foregroundStyle(.textSub)
            }
            .accessibilityElement(children: .combine)
        }
    }
}

extension HKWorkout {
    var meters: Double {
        statistics(for: HKQuantityType(.distanceSwimming))?.sumQuantity()?.doubleValue(for: .meter()) ?? 0
    }
}
