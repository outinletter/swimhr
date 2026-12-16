import SwiftUI

/// Choose the pool length and start, like the Workout app's pool swim.
struct StartView: View {
    @EnvironmentObject var workout: WorkoutManager
    @AppStorage("maxHR") private var maxHR = 190.0

    var body: some View {
        List {
            Picker("Pool Length", selection: $workout.poolLength) {
                Text(verbatim: "25 m").tag(25.0)
                Text(verbatim: "50 m").tag(50.0)
                Text(verbatim: "33⅓ m").tag(100.0 / 3)
                Text(verbatim: "25 yd").tag(22.86)
            }
            Section {
                Button {
                    workout.start()
                } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: "figure.pool.swim").font(.largeTitle).foregroundStyle(.pCyan)
                        Text("Pool Swim").font(.headline)
                        Label("Start", systemImage: "play.fill").font(.footnote).foregroundStyle(.pCyan)
                    }
                    .frame(maxWidth: .infinity, minHeight: 80, alignment: .leading)
                    .padding(.vertical, 8)
                }
            }
            NavigationLink { HistoryView() } label: {
                Label("History", systemImage: "clock.arrow.circlepath")
            }
            Picker("Max Heart Rate", selection: $maxHR) {
                ForEach(Array(stride(from: 150.0, through: 220.0, by: 1)), id: \.self) {
                    Text(verbatim: "\(Int($0))").tag($0)
                }
            }
        }
        .navigationTitle("SwimHR")
        .task { await workout.requestAuthorization() }
    }
}

struct CountdownView: View {
    @EnvironmentObject var workout: WorkoutManager
    let count: Int

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle().stroke(Color.pCyan.opacity(0.25), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: CGFloat(count) / 3)
                    .stroke(Color.pCyan, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text(verbatim: "\(count)")
                    .font(.system(size: 54, weight: .bold, design: .rounded))
            }
            .frame(width: 110, height: 110)
            .accessibilityElement(children: .combine)
        }
        // Top-left close button, like the Workout app's countdown.
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button { workout.cancelStart() } label: { Image(systemName: "xmark") }
                    .accessibilityLabel("Cancel")
            }
        }
    }
}
