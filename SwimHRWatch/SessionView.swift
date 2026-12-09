import SwiftUI

struct SessionView: View {
    @EnvironmentObject var workout: WorkoutManager
    private static let demoPage = Int(UserDefaults.standard.string(forKey: "SwimHRDemoPage") ?? "") ?? 1
    @State private var page = demoPage == 0 ? 0 : 1
    @State private var metricsPage = demoPage == 2 ? 1 : 0

    var body: some View {
        // Standard workout layout: swipe right for controls, turn the crown for more metrics.
        TabView(selection: $page) {
            ControlsView(onAction: { withAnimation { page = 1 } }).tag(0)
            TabView(selection: $metricsPage) {
                MetricsView().tag(0)
                page(title: "Lap analysis") { LapStats() }.tag(1)
                page(title: "Heart rate zones") { ZoneStats() }.tag(2)
            }
            .tabViewStyle(.verticalPage)
            .tag(1)
        }
        .tabViewStyle(.page(indexDisplayMode: .automatic))
    }

    private func page(title: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.caption.bold()).foregroundStyle(.pCyan)
            content()
        }
        .padding(.horizontal, 6)
    }
}

struct MetricsView: View {
    @EnvironmentObject var workout: WorkoutManager

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let elapsed = workout.elapsed(at: ctx.date)
            VStack(alignment: .leading, spacing: 3) {
                if !workout.isRunning {
                    Label("Paused", systemImage: "pause.fill").font(.caption2.bold()).foregroundStyle(.pYellow)
                } else if workout.segments > 0 {
                    Label("Split \(workout.segments)", systemImage: "flag.fill")
                        .font(.caption2.bold()).foregroundStyle(.pGreen)
                }
                HStack(alignment: .firstTextBaseline) {
                    Text(SwimFormat.duration(elapsed))
                        .font(.system(.title3, design: .rounded).weight(.semibold).monospacedDigit())
                        .foregroundStyle(.pYellow)
                    Spacer()
                    Text("\(Int(workout.distance)) m")
                        .font(.system(.title3, design: .rounded).weight(.semibold).monospacedDigit())
                }
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Image(systemName: "heart.fill").foregroundStyle(.pRed).font(.footnote)
                    Text(workout.heartRate.map { "\(Int($0))" } ?? "--")
                        .font(.system(size: 40, weight: .semibold, design: .rounded).monospacedDigit())
                    Text("bpm").font(.caption2).foregroundStyle(.secondary)
                }
                HRRangeBar(minHR: workout.minHR, maxHR: workout.maxHR, current: workout.heartRate)
                HStack {
                    Text("MIN").foregroundStyle(.pBlue)
                    Spacer()
                    Text("MAX").foregroundStyle(.pRed)
                }
                .font(.system(size: 9, weight: .bold))
                HStack {
                    Text("\(workout.laps) laps")
                    Spacer()
                    Text(SwimFormat.pace(seconds: elapsed, meters: workout.distance) + "/100")
                    Spacer()
                    Text("\(Int(workout.energy)) kcal")
                }
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
        }
    }
}

struct ControlsView: View {
    @EnvironmentObject var workout: WorkoutManager
    var onAction: () -> Void = {}

    var body: some View {
        Grid(horizontalSpacing: 10, verticalSpacing: 8) {
            GridRow {
                control("Water Lock", "drop.fill", .pCyan) { workout.lockWater() }
                control("Split", "flag.fill", .pGreen) { workout.markSegment() }
            }
            GridRow {
                control("End", "xmark", .pRed, returns: false) { workout.end() }
                control(workout.isRunning ? "Pause" : "Resume",
                        workout.isRunning ? "pause.fill" : "arrow.clockwise", .pYellow) { workout.togglePause() }
            }
        }
        .padding(.horizontal, 4)
    }

    private func control(_ title: LocalizedStringKey, _ icon: String, _ tint: Color,
                         returns: Bool = true, action: @escaping () -> Void) -> some View {
        VStack(spacing: 4) {
            Button {
                action()
                if returns { onAction() }
            } label: {
                Image(systemName: icon).font(.title3.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .accessibilityLabel(Text(title))
            .tint(tint)
            .buttonStyle(.bordered)
            .buttonBorderShape(.roundedRectangle(radius: 14))
            Text(title).font(.caption2).lineLimit(1).minimumScaleFactor(0.7).accessibilityHidden(true)
        }
    }
}
