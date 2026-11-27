import Foundation
import HealthKit

struct LapSplit: Identifiable {
    let id: Int
    let duration: TimeInterval
    let strokes: Double
    let meters: Double
    var swolf: Double { duration + strokes }
}

struct HRPoint: Identifiable {
    let id = UUID()
    let date: Date
    let bpm: Double
}

struct SwimDetail {
    var hrPoints: [HRPoint] = []
    var minHR: Double?
    var avgHR: Double?
    var maxHR: Double?
    var laps: [LapSplit] = []
    var zoneSeconds: [HRZone: TimeInterval] = [:]
    /// Heart-rate drop 60 s after each rest begins (bpm).
    var recoveries: [Double] = []
    /// Aerobic decoupling: % drop in metres-per-beat from 1st to 2nd half.
    var decoupling: Double?
}

@MainActor
final class SwimStore: ObservableObject {
    let health = HKHealthStore()
    @Published var workouts: [HKWorkout] = []
    @Published var error: String?

    private let bpm = HKUnit.count().unitDivided(by: .minute())

    func load() async {
        guard HKHealthStore.isHealthDataAvailable() else {
            error = "Health data is not available on this device."
            return
        }
        let read: Set<HKObjectType> = [
            HKObjectType.workoutType(), HKQuantityType(.heartRate),
            HKQuantityType(.distanceSwimming), HKQuantityType(.swimmingStrokeCount),
            HKQuantityType(.activeEnergyBurned)
        ]
        do {
            try await health.requestAuthorization(toShare: [HKObjectType.workoutType()], read: read)
            let descriptor = HKSampleQueryDescriptor(
                predicates: [.workout(HKQuery.predicateForWorkouts(with: .swimming))],
                sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)],
                limit: 200)
            workouts = try await descriptor.result(for: health)
        } catch {
            self.error = error.localizedDescription
        }
    }

    func delete(_ workout: HKWorkout) async {
        do {
            try await health.delete(workout)
            workouts.removeAll { $0.uuid == workout.uuid }
        } catch {
            self.error = tr("Only swims recorded by SwimHR can be deleted.")
        }
    }

    func detail(for workout: HKWorkout, maxHR: Double) async -> SwimDetail {
        var d = SwimDetail()
        let inWorkout = HKQuery.predicateForObjects(from: workout)

        // Heart rate samples
        let hrQuery = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: HKQuantityType(.heartRate), predicate: inWorkout)],
            sortDescriptors: [SortDescriptor(\.startDate)])
        let samples = (try? await hrQuery.result(for: health)) ?? []
        d.hrPoints = samples
            .map { HRPoint(date: $0.startDate, bpm: $0.quantity.doubleValue(for: bpm)) }
            .filter { SwimFormat.plausibleHR.contains($0.bpm) }
        let values = d.hrPoints.map(\.bpm)
        d.minHR = values.min()
        d.maxHR = values.max()
        d.avgHR = values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)

        // Time in zones: each sample holds until the next one (gaps capped at 60 s).
        for (i, p) in d.hrPoints.enumerated() {
            let next = i + 1 < d.hrPoints.count ? d.hrPoints[i + 1].date : workout.endDate
            let dt = min(next.timeIntervalSince(p.date), 60)
            if let z = HRZone.zone(for: p.bpm, maxHR: maxHR) { d.zoneSeconds[z, default: 0] += dt }
        }

        // Laps with strokes
        let lapLength = (workout.metadata?[HKMetadataKeyLapLength] as? HKQuantity)?.doubleValue(for: .meter()) ?? 0
        let lapEvents = (workout.workoutEvents ?? []).filter { $0.type == .lap }
        for (i, e) in lapEvents.enumerated() {
            let strokes = await sum(.swimmingStrokeCount, unit: .count(), in: e.dateInterval)
            d.laps.append(LapSplit(id: i + 1, duration: e.dateInterval.duration, strokes: strokes, meters: lapLength))
        }

        // Recovery: HR drop over 60 s after each segment (set) ends.
        let segments = (workout.workoutEvents ?? []).filter { $0.type == .segment }
        for s in segments {
            let end = s.dateInterval.end
            guard let atEnd = nearestHR(to: end, in: d.hrPoints),
                  let after = nearestHR(to: end.addingTimeInterval(60), in: d.hrPoints) else { continue }
            d.recoveries.append(atEnd - after)
        }

        if workout.duration >= 600, d.hrPoints.count >= 6 {
            let mid = workout.startDate.addingTimeInterval(workout.duration / 2)
            let h1 = DateInterval(start: workout.startDate, end: mid)
            let h2 = DateInterval(start: mid, end: max(mid, workout.endDate))
            let m1 = await sum(.distanceSwimming, unit: .meter(), in: h1)
            let m2 = await sum(.distanceSwimming, unit: .meter(), in: h2)
            func avg(_ i: DateInterval) -> Double {
                let v = d.hrPoints.filter { i.contains($0.date) }.map(\.bpm)
                return v.isEmpty ? 0 : v.reduce(0, +) / Double(v.count)
            }
            let hr1 = avg(h1), hr2 = avg(h2)
            if m1 > 0, m2 > 0, hr1 > 0, hr2 > 0 {
                let ef1 = m1 / hr1, ef2 = m2 / hr2
                d.decoupling = (ef1 - ef2) / ef1 * 100
            }
        }
        return d
    }

    private func nearestHR(to date: Date, in points: [HRPoint]) -> Double? {
        points.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }
            .flatMap { abs($0.date.timeIntervalSince(date)) <= 20 ? $0.bpm : nil }
    }

    private func sum(_ id: HKQuantityTypeIdentifier, unit: HKUnit, in interval: DateInterval) async -> Double {
        let pred = HKQuery.predicateForSamples(withStart: interval.start, end: interval.end, options: [])
        let q = HKStatisticsQueryDescriptor(
            predicate: .quantitySample(type: HKQuantityType(id), predicate: pred), options: .cumulativeSum)
        return (try? await q.result(for: health))?.sumQuantity()?.doubleValue(for: unit) ?? 0
    }
}

extension HKWorkout {
    var swimMeters: Double {
        statistics(for: HKQuantityType(.distanceSwimming))?.sumQuantity()?.doubleValue(for: .meter()) ?? 0
    }
    var swimStrokes: Double {
        statistics(for: HKQuantityType(.swimmingStrokeCount))?.sumQuantity()?.doubleValue(for: .count()) ?? 0
    }
    var avgHR: Double? {
        statistics(for: HKQuantityType(.heartRate))?.averageQuantity()?
            .doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
    }
    var isOpenWater: Bool {
        (metadata?[HKMetadataKeySwimmingLocationType] as? NSNumber)?.intValue == HKWorkoutSwimmingLocationType.openWater.rawValue
    }
}
