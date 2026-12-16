import HealthKit
import SwiftUI

/// Recent swims from Health. The watch only keeps recent data; the iPhone app has the full history.
struct HistoryView: View {
    @EnvironmentObject var workout: WorkoutManager
    @State private var swims: [HKWorkout]?

    var body: some View {
        Group {
            if let swims {
                if swims.isEmpty {
                    Text("No swims yet").foregroundStyle(.textSub)
                } else {
                    List(swims, id: \.uuid) { swim in
                        NavigationLink { HistoryDetailView(swim: swim) } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(swim.startDate, format: .dateTime.month().day().hour().minute())
                                    .font(.caption2).foregroundStyle(.textSub)
                                HStack {
                                    Text(verbatim: "\(Int(swim.meters)) m").foregroundStyle(.pCyan)
                                    Spacer()
                                    Text(verbatim: SwimFormat.duration(swim.duration))
                                }
                                .font(.headline.monospacedDigit())
                            }
                        }
                    }
                }
            } else {
                ProgressView()
            }
        }
        .navigationTitle("History")
        .task { swims = await workout.recentSwims() }
    }
}

struct HistoryDetailView: View {
    let swim: HKWorkout

    var body: some View {
        List {
            StatRow(title: "Time", value: SwimFormat.duration(swim.duration))
            StatRow(title: "Distance", value: "\(Int(swim.meters)) m")
            StatRow(title: "Pace", value: SwimFormat.pace(seconds: swim.duration, meters: swim.meters) + "/100m")
            StatRow(title: "Strokes", value: "\(Int(swim.sum(.swimmingStrokeCount, .count())))")
            StatRow(title: "Energy", value: "\(Int(swim.sum(.activeEnergyBurned, .kilocalorie()))) kcal")
            StatRow(title: "Average HR", value: swim.averageHR.map { "\(Int($0)) bpm" } ?? "--")
        }
        .navigationTitle(Text(swim.startDate, format: .dateTime.month().day()))
    }
}

extension HKWorkout {
    func sum(_ type: HKQuantityTypeIdentifier, _ unit: HKUnit) -> Double {
        statistics(for: HKQuantityType(type))?.sumQuantity()?.doubleValue(for: unit) ?? 0
    }
    var meters: Double { sum(.distanceSwimming, .meter()) }
    var averageHR: Double? {
        statistics(for: HKQuantityType(.heartRate))?.averageQuantity()?
            .doubleValue(for: .count().unitDivided(by: .minute()))
    }
}
