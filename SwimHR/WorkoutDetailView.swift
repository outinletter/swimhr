import SwiftUI
import Charts
import HealthKit

struct WorkoutDetailView: View {
    let workout: HKWorkout
    @EnvironmentObject var store: SwimStore
    @AppStorage("maxHR") private var maxHR = 190.0
    @State private var detail: SwimDetail?

    private let grid = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                header
                HealthCard(title: tr("Workout Details"), systemImage: "list.bullet", tint: .secondary) {
                    LazyVGrid(columns: grid, alignment: .leading, spacing: 14) {
                        MetricTile(label: tr("Workout Time"), value: SwimFormat.duration(workout.duration), tint: .pYellow)
                        MetricTile(label: tr("Distance"), value: "\(Int(workout.swimMeters))", unit: "m", tint: .pCyan)
                        MetricTile(label: tr("Avg. Pace"), value: SwimFormat.pace(seconds: workout.duration, meters: workout.swimMeters), unit: "/100m", tint: .pCyan)
                        MetricTile(label: tr("Laps"), value: detail.map { "\($0.laps.count)" } ?? "--", tint: .pCyan)
                        MetricTile(label: tr("Strokes"), value: "\(Int(workout.swimStrokes))", tint: .pGreen)
                        MetricTile(label: tr("Avg. SWOLF"), value: avgSWOLF.map { "\(Int($0))" } ?? "--", tint: .pGreen)
                        MetricTile(label: tr("Avg. Heart Rate"), value: workout.avgHR.map { "\(Int($0))" } ?? "--", unit: "bpm", tint: .pRed)
                        MetricTile(label: tr("Training Load"), value: "\(Int(workout.trimp(.current)))", tint: .pPurple)
                    }
                }
                compareCard
                if let d = detail {
                    heartCard(d)
                    zoneCard(d)
                    if let v = d.decoupling { decouplingCard(v) }
                    if !d.recoveries.isEmpty { recoveryCard(d) }
                    if !d.laps.isEmpty { lapsCard(d) }
                } else {
                    ProgressView().padding()
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(workout.startDate.formatted(.dateTime.weekday(.wide).month().day()))
        .navigationBarTitleDisplayMode(.inline)
        .task { detail = await store.detail(for: workout, maxHR: maxHR) }
    }

    private var compareCard: some View {
        let from = workout.startDate.addingTimeInterval(-30 * 86400)
        let others = store.workouts.filter { $0.uuid != workout.uuid && $0.startDate >= from && $0.startDate < workout.startDate }
        let base = PeriodStats(others)
        let n = Double(max(base.count, 1))
        let s = TrainingSettings.current
        return HealthCard(title: tr("vs. 30-Day Average"), systemImage: "arrow.left.arrow.right.circle", tint: .pTeal) {
            if others.isEmpty {
                Text(tr("Not enough earlier swims to compare.")).foregroundStyle(.secondary)
            } else {
                VStack(spacing: 10) {
                    compareRow(tr("Distance"), workout.swimMeters, base.meters / n, { "\(Int($0)) m" })
                    Divider()
                    compareRow(tr("Pace"), workout.pacePer100, base.pace, { SwimFormat.duration($0) + " /100m" }, lowerIsBetter: true)
                    Divider()
                    compareRow(tr("Avg. Heart Rate"), workout.avgHR, base.avgHR, { "\(Int($0)) bpm" }, lowerIsBetter: true)
                    Divider()
                    compareRow(tr("Training Load"), workout.trimp(s), base.trimp / n, { "\(Int($0))" })
                }
            }
        }
    }

    private func compareRow(_ label: String, _ cur: Double?, _ avg: Double?, _ fmt: (Double) -> String,
                            lowerIsBetter: Bool = false) -> some View {
        HStack(alignment: .center) {
            Text(label).font(.subheadline).foregroundStyle(.secondary)
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                HStack(spacing: 6) {
                    ChangeBadge(current: cur, previous: avg, lowerIsBetter: lowerIsBetter)
                    Text(cur.map(fmt) ?? "--")
                        .font(.system(.body, design: .rounded).weight(.semibold)).monospacedDigit()
                }
                Text(String(format: tr("Avg %@"), avg.map(fmt) ?? "--"))
                    .font(.caption).monospacedDigit().foregroundStyle(.secondary)
            }
        }
    }

    private func decouplingCard(_ v: Double) -> some View {
        HealthCard(title: tr("Aerobic Decoupling"), systemImage: "waveform.path.ecg", tint: .pIndigo,
                   trailing: tr("1st vs 2nd half")) {
            BigValue(value: String(format: "%.1f", v), unit: "%")
            Text(v < 5 ? tr("Under 5%: your aerobic base held up well.")
                       : tr("5% or more: heart rate drifted up relative to pace. Build more aerobic base."))
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private func hrStat(_ label: String, _ v: Double?, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            BigValue(value: v.map { "\(Int($0))" } ?? "--", unit: "bpm",
                     font: .system(.title, design: .rounded).weight(.semibold))
                .foregroundStyle(color)
        }
    }

    private var avgSWOLF: Double? {
        guard let laps = detail?.laps, !laps.isEmpty else { return nil }
        return laps.map(\.swolf).reduce(0, +) / Double(laps.count)
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: workout.isOpenWater ? "figure.open.water.swim" : "figure.pool.swim")
                .font(.largeTitle).foregroundStyle(.pCyan)
                .frame(width: 64, height: 64)
                .background(Color.pCyan.opacity(0.15), in: Circle())
            VStack(alignment: .leading) {
                Text(workout.isOpenWater ? tr("Open Water Swim") : tr("Pool Swim")).font(.system(.title2, design: .rounded).weight(.bold))
                Text("\(workout.startDate.formatted(date: .omitted, time: .shortened)) – \(workout.endDate.formatted(date: .omitted, time: .shortened))")
                    .font(.subheadline).foregroundStyle(.secondary)
                if let src = workout.sourceRevision.source.name as String? {
                    Label(src, systemImage: "applewatch").font(.footnote).foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .padding(.vertical, 6)
    }

    private func heartCard(_ d: SwimDetail) -> some View {
        let avg = workout.avgHR ?? d.avgHR
        return HealthCard(title: tr("Heart Rate"), systemImage: "heart.fill", tint: .pRed) {
            HStack(alignment: .lastTextBaseline) {
                hrStat(tr("Min"), d.minHR, .pBlue)
                Spacer()
                hrStat(tr("Avg"), avg, .primary)
                Spacer()
                hrStat(tr("Max"), d.maxHR, .pRed)
            }
            HRRangeBar(minHR: d.minHR, maxHR: d.maxHR, current: avg, showsLabels: false)
            Text(tr("Dot shows average heart rate within the session range."))
                .font(.caption).foregroundStyle(.secondary)
            Chart(d.hrPoints) {
                AreaMark(x: .value(tr("Time"), $0.date), yStart: .value("Min", d.minHR ?? 0), yEnd: .value("BPM", $0.bpm))
                    .foregroundStyle(.pRed.opacity(0.15).gradient)
                LineMark(x: .value(tr("Time"), $0.date), y: .value("BPM", $0.bpm))
                    .foregroundStyle(.pRed)
                    .interpolationMethod(.catmullRom)
            }
            .chartYScale(domain: .automatic(includesZero: false))
            .frame(height: 170)
        }
    }

    private func zoneCard(_ d: SwimDetail) -> some View {
        HealthCard(title: tr("Heart Rate Zones"), systemImage: "chart.bar.fill", tint: .pRed,
                   trailing: String(format: tr("Max %d BPM"), Int(maxHR))) {
            ZoneBars(seconds: d.zoneSeconds, maxHR: maxHR)
        }
    }

    private func recoveryCard(_ d: SwimDetail) -> some View {
        HealthCard(title: tr("Recovery"), systemImage: "arrow.down.heart.fill", tint: .pPink,
                   trailing: tr("60 s after each set")) {
            let avg = d.recoveries.reduce(0, +) / Double(d.recoveries.count)
            BigValue(value: "−\(Int(avg))", unit: tr("BPM avg"))
            Chart(Array(d.recoveries.enumerated()), id: \.offset) { i, drop in
                BarMark(x: .value("Set", "\(i + 1)"), y: .value("Drop", drop))
                    .foregroundStyle(.pPink.gradient).cornerRadius(3)
            }
            .frame(height: 110)
        }
    }

    private func lapsCard(_ d: SwimDetail) -> some View {
        HealthCard(title: tr("Laps"), systemImage: "arrow.left.arrow.right", tint: .pCyan,
                   trailing: tr("Lower SWOLF is better")) {
            Chart(d.laps) {
                BarMark(x: .value(tr("Lap"), $0.id), y: .value("SWOLF", $0.swolf))
                    .foregroundStyle(.pCyan.gradient).cornerRadius(3)
            }
            .frame(height: 130)
            Grid(alignment: .trailing, verticalSpacing: 6) {
                GridRow {
                    Text(tr("Lap")); Text(tr("Time")); Text(tr("Strokes")); Text("SWOLF")
                }
                .font(.caption.bold()).foregroundStyle(.secondary)
                Divider()
                ForEach(d.laps) { lap in
                    GridRow {
                        Text("\(lap.id)").foregroundStyle(.secondary)
                        Text(SwimFormat.duration(lap.duration))
                        Text("\(Int(lap.strokes))")
                        Text("\(Int(lap.swolf))").foregroundStyle(.pCyan)
                    }
                    .font(.callout.monospacedDigit())
                }
            }
        }
    }
}

struct ZoneBars: View {
    let seconds: [HRZone: TimeInterval]
    let maxHR: Double

    var body: some View {
        let total = max(seconds.values.reduce(0, +), 1)
        VStack(spacing: 8) {
            ForEach(HRZone.allCases.reversed()) { z in
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(String(format: tr("Zone %d"), z.rawValue)).font(.footnote.weight(.semibold))
                        Text("\(Int(z.lowerFraction * maxHR))+ BPM").font(.caption2).foregroundStyle(.secondary)
                    }
                    .frame(width: 72, alignment: .leading)
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color(.tertiarySystemFill))
                            Capsule().fill(z.color)
                                .frame(width: g.size.width * (seconds[z, default: 0] / total))
                        }
                    }
                    .frame(height: 10)
                    Text(SwimFormat.duration(seconds[z, default: 0]))
                        .font(.footnote.monospacedDigit()).frame(width: 48, alignment: .trailing)
                }
            }
        }
    }
}
