import SwiftUI
import HealthKit

enum StatPeriod: String, CaseIterable, Identifiable {
    case day, week, month, year
    var id: String { rawValue }

    var title: String {
        switch self {
        case .day: tr("Day")
        case .week: tr("Week")
        case .month: tr("Month")
        case .year: tr("Year")
        }
    }

    var component: Calendar.Component {
        switch self {
        case .day: .day
        case .week: .weekOfYear
        case .month: .month
        case .year: .year
        }
    }

    /// Chart bucket inside the period.
    var bucket: Calendar.Component? {
        switch self {
        case .day: nil
        case .week, .month: .day
        case .year: .month
        }
    }

    func interval(for date: Date) -> DateInterval {
        Calendar.current.dateInterval(of: component, for: date) ?? DateInterval(start: date, duration: 86400)
    }

    func shift(_ date: Date, by n: Int) -> Date {
        Calendar.current.date(byAdding: component, value: n, to: date) ?? date
    }

    func label(for i: DateInterval) -> String {
        let loc = AppLanguage.current.locale
        switch self {
        case .day:
            return i.start.formatted(.dateTime.year().month().day().weekday().locale(loc))
        case .week:
            let end = i.end.addingTimeInterval(-1)
            return i.start.formatted(.dateTime.month().day().locale(loc)) + " – " + end.formatted(.dateTime.month().day().locale(loc))
        case .month:
            return i.start.formatted(.dateTime.year().month(.wide).locale(loc))
        case .year:
            return i.start.formatted(.dateTime.year().locale(loc))
        }
    }
}

struct TrainingSettings {
    var maxHR: Double
    var restHR: Double

    static var current: TrainingSettings {
        let d = UserDefaults.standard
        let m = d.double(forKey: "maxHR"), r = d.double(forKey: "restHR")
        return TrainingSettings(maxHR: m > 0 ? m : 190, restHR: r > 0 ? r : 60)
    }
}

extension HKWorkout {
    var energy: Double {
        statistics(for: HKQuantityType(.activeEnergyBurned))?.sumQuantity()?.doubleValue(for: .kilocalorie()) ?? 0
    }

    /// Banister TRIMP from average heart rate: minutes × HRr × 0.64·e^(1.92·HRr).
    func trimp(_ s: TrainingSettings) -> Double {
        guard let hr = avgHR, s.maxHR > s.restHR else { return 0 }
        let r = min(max((hr - s.restHR) / (s.maxHR - s.restHR), 0), 1)
        return duration / 60 * r * 0.64 * exp(1.92 * r)
    }

    var pacePer100: Double? { swimMeters > 0 ? duration / swimMeters * 100 : nil }
}

struct PeriodStats {
    var count = 0
    var meters = 0.0
    var duration = 0.0
    var energy = 0.0
    var trimp = 0.0
    private var hrWeighted = 0.0
    private var hrDuration = 0.0

    init(_ workouts: [HKWorkout], settings: TrainingSettings = .current) {
        // Accidental starts (no distance, under a minute) stay in the list but not in statistics.
        for w in workouts where w.swimMeters > 0 || w.duration >= 60 {
            count += 1
            meters += w.swimMeters
            duration += w.duration
            energy += w.energy
            trimp += w.trimp(settings)
            if let hr = w.avgHR {
                hrWeighted += hr * w.duration
                hrDuration += w.duration
            }
        }
    }

    var avgHR: Double? { hrDuration > 0 ? hrWeighted / hrDuration : nil }
    var pace: Double? { meters > 0 ? duration / meters * 100 : nil }
    /// Efficiency factor: metres per minute divided by heart rate, ×100.
    var efficiency: Double? {
        guard let hr = avgHR, hr > 0, duration > 0, meters > 0 else { return nil }
        return meters / (duration / 60) / hr * 100
    }
}

/// Acute:chronic workload ratio (Gabbett 2016) on TRIMP.
struct LoadStatus {
    let acute: Double
    let chronicWeekly: Double

    init(workouts: [HKWorkout], now: Date = .now, settings: TrainingSettings = .current) {
        let d7 = now.addingTimeInterval(-7 * 86400), d28 = now.addingTimeInterval(-28 * 86400)
        acute = workouts.filter { $0.startDate >= d7 }.reduce(0) { $0 + $1.trimp(settings) }
        chronicWeekly = workouts.filter { $0.startDate >= d28 }.reduce(0) { $0 + $1.trimp(settings) } / 4
    }

    var ratio: Double? { chronicWeekly > 0 ? acute / chronicWeekly : nil }

    var title: String {
        guard let r = ratio else { return tr("Not enough data") }
        switch r {
        case ..<0.8: return tr("Detraining")
        case ..<1.3: return tr("Optimal")
        case ..<1.5: return tr("Caution")
        default: return tr("High risk")
        }
    }

    var message: String {
        guard let r = ratio else { return tr("Swim with heart rate for a few weeks to see this.") }
        switch r {
        case ..<0.8: return tr("Load is well below your usual. Fitness may decline.")
        case ..<1.3: return tr("Load matches your recent training (0.8–1.3).")
        case ..<1.5: return tr("Load is rising quickly (1.3–1.5). Add recovery.")
        default: return tr("A load spike above 1.5 is linked to higher injury risk.")
        }
    }

    var color: Color {
        guard let r = ratio else { return .textSub }
        switch r {
        case ..<0.8: return .pBlue
        case ..<1.3: return .pGreen
        case ..<1.5: return .pOrange
        default: return .pRed
        }
    }
}

enum CSS {
    /// Parses "m:ss" or seconds.
    static func parse(_ s: String) -> Double? {
        let parts = s.split(separator: ":").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
        switch parts.count {
        case 2: return parts[0] * 60 + parts[1]
        case 1: return parts[0]
        default: return nil
        }
    }

    /// Seconds per 100 m: (T400 − T200) / 2 (Wakayoshi 1992, Ginn 1993).
    static func pace(t400: Double, t200: Double) -> Double? {
        let d = t400 - t200
        return d > 0 ? d / 2 : nil
    }
}

func weeklySeries(_ workouts: [HKWorkout], weeks: Int, now: Date = .now) -> [(start: Date, stats: PeriodStats)] {
    let cal = Calendar.current
    let thisWeek = StatPeriod.week.interval(for: now).start
    return (0..<weeks).reversed().compactMap { i in
        guard let start = cal.date(byAdding: .weekOfYear, value: -i, to: thisWeek),
              let end = cal.date(byAdding: .weekOfYear, value: 1, to: start) else { return nil }
        return (start, PeriodStats(workouts.filter { $0.startDate >= start && $0.startDate < end }))
    }
}

/// Percentage change badge; green when the change is an improvement.
struct ChangeBadge: View {
    let current: Double?
    let previous: Double?
    var lowerIsBetter = false
    var neutral = false
    /// Pace is seconds per 100 m, so a lower value reads as "faster" instead of a down arrow.
    var isPace = false

    var body: some View {
        if let c = current, let p = previous, p > 0 {
            let pct = (c - p) / p * 100
            let good = lowerIsBetter ? pct < 0 : pct > 0
            HStack(spacing: 2) {
                if isPace && abs(pct) >= 0.5 {
                    Text(String(format: tr(pct < 0 ? "%.0f%% faster" : "%.0f%% slower"), abs(pct)))
                } else {
                    Image(systemName: pct >= 0 ? "arrow.up" : "arrow.down")
                    Text(String(format: "%.0f%%", abs(pct)))
                }
            }
                .font(.caption.weight(.semibold))
                .foregroundStyle(neutral || abs(pct) < 0.5 ? Color.textSub : (good ? Color.pGreen : Color.pOrange))
        }
    }
}

/// Metric tile with a change badge against a previous value.
struct CompareTile: View {
    let label: String
    let value: String
    var unit = ""
    var tint: Color = .primary
    let current: Double?
    let previous: Double?
    var lowerIsBetter = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            MetricTile(label: label, value: value, unit: unit, tint: tint)
            ChangeBadge(current: current, previous: previous, lowerIsBetter: lowerIsBetter)
        }
    }
}
