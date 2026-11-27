import SwiftUI

struct SessionView: View {
    @EnvironmentObject var workout: WorkoutManager
    @State private var page = 1

    var body: some View {
        TabView(selection: $page) {
            ControlsView().tag(0)
            MetricsView().tag(1)
            HeartRangeView().tag(2)
        }
        .tabViewStyle(.page(indexDisplayMode: .automatic))
    }
}

struct MetricsView: View {
    @EnvironmentObject var workout: WorkoutManager

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let elapsed = workout.startDate.map { ctx.date.timeIntervalSince($0) } ?? 0
            VStack(alignment: .leading, spacing: 2) {
                Text(SwimFormat.duration(elapsed))
                    .font(.system(.title, design: .rounded).monospacedDigit())
                    .foregroundStyle(.yellow)
                Text("\(Int(workout.distance)) m")
                    .font(.system(.title2, design: .rounded).monospacedDigit())
                HStack {
                    Text("\(workout.laps) laps")
                    Spacer()
                    Text(SwimFormat.pace(seconds: elapsed, meters: workout.distance) + "/100")
                }
                .font(.footnote.monospacedDigit())
                HStack {
                    Image(systemName: "heart.fill").foregroundStyle(.red)
                    Text(workout.heartRate.map { "\(Int($0))" } ?? "--")
                    Spacer()
                    Text("\(Int(workout.energy)) kcal")
                }
                .font(.footnote.monospacedDigit())
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
        }
    }
}

struct HeartRangeView: View {
    @EnvironmentObject var workout: WorkoutManager

    var body: some View {
        VStack(spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Image(systemName: "heart.fill").foregroundStyle(.red)
                Text(workout.heartRate.map { "\(Int($0))" } ?? "--")
                    .font(.system(size: 44, weight: .semibold, design: .rounded).monospacedDigit())
                Text("bpm").font(.caption).foregroundStyle(.secondary)
            }
            HRRangeBar(minHR: workout.minHR, maxHR: workout.maxHR, current: workout.heartRate)
            HStack {
                Text("MIN").foregroundStyle(.blue)
                Spacer()
                Text("MAX").foregroundStyle(.red)
            }
            .font(.caption2.bold())
        }
        .padding(.horizontal, 6)
    }
}

struct ControlsView: View {
    @EnvironmentObject var workout: WorkoutManager

    var body: some View {
        HStack(spacing: 12) {
            VStack {
                Button { workout.end() } label: { Image(systemName: "xmark") }
                    .tint(.red).font(.title2)
                Text("End")
            }
            VStack {
                Button { workout.togglePause() } label: {
                    Image(systemName: workout.isRunning ? "pause" : "play")
                }
                .tint(.yellow).font(.title2)
                Text(workout.isRunning ? "Pause" : "Resume")
            }
        }
    }
}
