import SwiftUI
import Charts
import HealthKit

struct AnalysisView: View {
    @EnvironmentObject var store: SwimStore
    @AppStorage("css400") private var css400 = ""
    @AppStorage("css200") private var css200 = ""
    let periodLabel: String
    let current: [HKWorkout]
    let previous: [HKWorkout]

    var body: some View {
        let load = LoadStatus(workouts: store.workouts)
        let weeks = weeklySeries(store.workouts, weeks: 12)
        ScrollView {
            VStack(spacing: 12) {
                periodCard
                loadCard(load, weeks)
                cssCard
                trendCard(weeks)
                bestsCard
                Text(tr("Training load uses Banister TRIMP from average heart rate. ACWR compares the last 7 days with the 28-day weekly average (Gabbett, 2016). CSS = (T400 − T200) / 2 per 100 m (Wakayoshi, 1992)."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(tr("Analysis"))
    }

    private var periodCard: some View {
        let cur = PeriodStats(current)
        let prev = PeriodStats(previous)
        return HealthCard(title: periodLabel, systemImage: "calendar") {
            HStack(alignment: .top) {
                CompareTile(label: tr("Active Energy"), value: "\(Int(cur.energy))", unit: "kcal",
                            current: cur.energy, previous: prev.energy)
                CompareTile(label: tr("Training Load"), value: "\(Int(cur.trimp))",
                            current: cur.trimp, previous: prev.trimp)
            }
            Text(tr("Compared with the previous period"))
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private func loadCard(_ load: LoadStatus, _ weeks: [(start: Date, stats: PeriodStats)]) -> some View {
        HealthCard(title: tr("Training Load (ACWR)"), systemImage: "gauge.with.dots.needle.50percent",
                   tint: .pPurple, trailing: tr("Last 7 vs 28 days")) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                BigValue(value: load.ratio.map { String(format: "%.2f", $0) } ?? "--")
                Text(load.title).font(.headline).foregroundStyle(load.color)
            }
            Text(load.message).font(.footnote).foregroundStyle(.secondary)
            HStack {
                MetricTile(label: tr("7-day load"), value: "\(Int(load.acute))", tint: .pPurple)
                MetricTile(label: tr("Weekly avg (28 days)"), value: "\(Int(load.chronicWeekly))")
            }
            Chart(weeks, id: \.start) {
                BarMark(x: .value(tr("Week"), $0.start, unit: .weekOfYear),
                        y: .value("TRIMP", $0.stats.trimp))
                    .foregroundStyle(.pPurple.gradient)
                    .cornerRadius(3)
            }
            .frame(height: 120)
        }
    }

    private var cssCard: some View {
        HealthCard(title: tr("Critical Swim Speed"), systemImage: "stopwatch", tint: .pCyan, trailing: "CSS") {
            if let t4 = CSS.parse(css400), let t2 = CSS.parse(css200), let p = CSS.pace(t400: t4, t200: t2) {
                BigValue(value: SwimFormat.duration(p), unit: "/100m")
                let d = SwimFormat.duration
                zoneRow(tr("Easy"), "> \(d(p + 15))", .pBlue)
                zoneRow(tr("Endurance"), "\(d(p + 3)) – \(d(p + 15))", .pGreen)
                zoneRow(tr("Threshold"), "\(d(p - 3)) – \(d(p + 3))", .pOrange)
                zoneRow(tr("Speed"), "< \(d(p - 3))", .pRed)
            } else {
                Text(tr("Enter your 400 m and 200 m test times in Settings to calculate your threshold pace."))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func zoneRow(_ name: String, _ range: String, _ color: Color) -> some View {
        HStack {
            Circle().fill(color).frame(width: 10, height: 10)
            Text(name)
            Spacer()
            Text(range + " /100m").monospacedDigit().foregroundStyle(.secondary)
        }
        .font(.subheadline)
    }

    private func trendCard(_ weeks: [(start: Date, stats: PeriodStats)]) -> some View {
        let pace = weeks.compactMap { w in w.stats.pace.map { (start: w.start, value: $0) } }
        let eff = weeks.compactMap { w in w.stats.efficiency.map { (start: w.start, value: $0) } }
        return HealthCard(title: tr("Trends"), systemImage: "chart.line.uptrend.xyaxis", tint: .pOrange,
                          trailing: tr("Last 12 weeks")) {
            Text(tr("Avg. Pace")).font(.footnote).foregroundStyle(.secondary)
            Chart(pace, id: \.start) {
                LineMark(x: .value(tr("Week"), $0.start, unit: .weekOfYear), y: .value(tr("Pace"), $0.value))
                    .foregroundStyle(.pCyan)
                PointMark(x: .value(tr("Week"), $0.start, unit: .weekOfYear), y: .value(tr("Pace"), $0.value))
                    .foregroundStyle(.pCyan)
            }
            .chartYScale(domain: .automatic(includesZero: false, reversed: true))
            .chartYAxis {
                AxisMarks { v in
                    AxisGridLine()
                    AxisValueLabel { if let s = v.as(Double.self) { Text(SwimFormat.duration(s)) } }
                }
            }
            .frame(height: 120)
            Text(tr("Efficiency (speed per heartbeat)")).font(.footnote).foregroundStyle(.secondary)
            Chart(eff, id: \.start) {
                LineMark(x: .value(tr("Week"), $0.start, unit: .weekOfYear), y: .value("EF", $0.value))
                    .foregroundStyle(.pOrange)
                PointMark(x: .value(tr("Week"), $0.start, unit: .weekOfYear), y: .value("EF", $0.value))
                    .foregroundStyle(.pOrange)
            }
            .chartYScale(domain: .automatic(includesZero: false))
            .frame(height: 120)
            Text(tr("Rising efficiency means you swim faster at the same heart rate."))
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private var bestsCard: some View {
        let ws = store.workouts
        let longest = ws.max { $0.swimMeters < $1.swimMeters }
        let fastest = ws.filter { $0.swimMeters >= 400 }.min { ($0.pacePer100 ?? .infinity) < ($1.pacePer100 ?? .infinity) }
        let longestTime = ws.max { $0.duration < $1.duration }
        let byWeek = Dictionary(grouping: ws) { StatPeriod.week.interval(for: $0.startDate).start }
            .mapValues { $0.reduce(0) { $0 + $1.swimMeters } }
        let bigWeek = byWeek.max { $0.value < $1.value }
        return HealthCard(title: tr("Personal Bests"), systemImage: "trophy.fill", tint: .pYellow) {
            if let w = longest { bestRow(tr("Longest swim"), "\(Int(w.swimMeters)) m", w.startDate) }
            if let w = fastest, let p = w.pacePer100 { bestRow(tr("Fastest pace (400 m+)"), SwimFormat.duration(p) + "/100m", w.startDate) }
            if let w = longestTime { bestRow(tr("Longest time"), SwimFormat.duration(w.duration), w.startDate) }
            if let b = bigWeek { bestRow(tr("Biggest week"), "\(Int(b.value)) m", b.key) }
            if ws.isEmpty { Text(tr("Not enough data")).foregroundStyle(.secondary) }
        }
    }

    private func bestRow(_ label: String, _ value: String, _ date: Date) -> some View {
        HStack {
            Text(label)
            Spacer()
            VStack(alignment: .trailing) {
                Text(value).font(.headline.monospacedDigit())
                Text(date.formatted(.dateTime.year().month().day().locale(AppLanguage.current.locale)))
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
