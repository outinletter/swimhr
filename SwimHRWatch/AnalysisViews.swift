import HealthKit
import SwiftUI

struct StatRow: View {
    let title: LocalizedStringKey
    let value: String

    var body: some View {
        HStack {
            Text(title).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7)
            Spacer()
            Text(value).monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}

private func lapTime(_ t: TimeInterval?) -> String { t.map(SwimFormat.duration) ?? "--" }
private func whole(_ v: Double?) -> String { v.map { "\(Int($0.rounded()))" } ?? "--" }

/// Last lap, best lap, strokes per length and SWOLF.
struct LapStats: View {
    @EnvironmentObject var workout: WorkoutManager

    var body: some View {
        VStack(spacing: 4) {
            StatRow(title: "Last lap", value: lapTime(workout.lapList.last?.duration))
            StatRow(title: "Best lap", value: lapTime(workout.bestLapTime))
            StatRow(title: "Average lap", value: lapTime(workout.averageLapTime))
            StatRow(title: "Strokes/lap", value: whole(workout.strokesPerLap))
            StatRow(title: "SWOLF", value: whole(workout.averageSWOLF))
        }
        .font(.footnote)
    }
}

struct ZoneStats: View {
    @EnvironmentObject var workout: WorkoutManager

    var body: some View {
        let longest = max(workout.zoneSeconds.values.max() ?? 0, 1)
        VStack(spacing: 4) {
            ForEach(HRZone.allCases) { zone in
                let seconds = workout.zoneSeconds[zone] ?? 0
                HStack(spacing: 6) {
                    Text(verbatim: "Z\(zone.rawValue)")
                    GeometryReader { geo in
                        Capsule().fill(zone.color)
                            .frame(width: max(4, geo.size.width * seconds / longest))
                    }
                    .frame(height: 8)
                    Text(SwimFormat.duration(seconds)).frame(minWidth: 36, alignment: .trailing)
                }
                .font(.caption2.monospacedDigit())
                .accessibilityElement(children: .combine)
            }
        }
    }
}

struct LapListView: View {
    @EnvironmentObject var workout: WorkoutManager

    var body: some View {
        List(workout.lapList.reversed()) { lap in
            HStack {
                Text(verbatim: "\(lap.id)").foregroundStyle(.secondary)
                if let name = styleName(lap.style) { Text(name).lineLimit(1) }
                Spacer()
                Text(SwimFormat.duration(lap.duration)).monospacedDigit()
            }
            .font(.footnote)
        }
        .navigationTitle("Laps")
    }

    private func styleName(_ style: HKSwimmingStrokeStyle?) -> LocalizedStringKey? {
        switch style {
        case .freestyle: "Freestyle"
        case .backstroke: "Backstroke"
        case .breaststroke: "Breaststroke"
        case .butterfly: "Butterfly"
        case .mixed: "Mixed"
        case .kickboard: "Kickboard"
        default: nil
        }
    }
}
