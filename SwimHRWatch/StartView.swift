import SwiftUI

/// Workout-app style start screen: one large card per swim type.
struct StartView: View {
    @EnvironmentObject var workout: WorkoutManager

    var body: some View {
        List {
            NavigationLink {
                PoolLengthView()
            } label: {
                card("Pool Swim", "figure.pool.swim")
            }
            Button {
                workout.isOpenWater = true
                workout.start()
            } label: {
                card("Open Water Swim", "figure.open.water.swim")
            }
        }
        .listStyle(.carousel)
        .navigationTitle("SwimHR")
        .task { await workout.requestAuthorization() }
    }

    private func card(_ title: LocalizedStringKey, _ icon: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon).font(.largeTitle).foregroundStyle(.pCyan)
            Text(title).font(.headline)
        }
        .frame(maxWidth: .infinity, minHeight: 80, alignment: .leading)
        .padding(.vertical, 8)
    }
}

struct PoolLengthView: View {
    @EnvironmentObject var workout: WorkoutManager

    var body: some View {
        List {
            Picker("Pool Length", selection: $workout.poolLength) {
                Text(verbatim: "25 m").tag(25.0)
                Text(verbatim: "50 m").tag(50.0)
                Text(verbatim: "25 yd").tag(22.86)
            }
            .pickerStyle(.inline)
            Button {
                workout.isOpenWater = false
                workout.start()
            } label: {
                Label("Start", systemImage: "play.fill").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.pCyan)
            .listRowBackground(Color.clear)
        }
        .navigationTitle("Pool Swim")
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
            Button("Cancel") { workout.cancelStart() }
        }
    }
}
