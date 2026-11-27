import Foundation
import HealthKit
import WatchKit

@MainActor
final class WorkoutManager: NSObject, ObservableObject {
    let healthStore = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?

    @Published var isRunning = false
    @Published var isActive = false
    @Published var showingSummary = false
    @Published var poolLength: Double = 25
    @Published var isOpenWater = false

    @Published var heartRate: Double?
    @Published var minHR: Double?
    @Published var maxHR: Double?
    @Published var distance: Double = 0
    @Published var strokes: Double = 0
    @Published var energy: Double = 0
    @Published var laps = 0
    @Published var lastLapDuration: TimeInterval?
    @Published var workout: HKWorkout?
    @Published var segments = 0
    private var segmentStart: Date?

    private var lastLapDate: Date?

    /// Screenshot demo mode, enabled only by the UI test launch argument.
    static let isDemo = ProcessInfo.processInfo.arguments.contains("-SwimHRDemo")
    private var demoStart: Date?

    var startDate: Date? { builder?.startDate ?? demoStart }

    /// Active time excluding pauses.
    func elapsed(at date: Date) -> TimeInterval {
        if let builder { return builder.elapsedTime(at: date) }
        return demoStart.map { date.timeIntervalSince($0) } ?? 0
    }

    func startDemo() {
        demoStart = Date().addingTimeInterval(-(28 * 60 + 42))
        heartRate = 148; minHR = 104; maxHR = 171
        distance = 1250; strokes = 512; energy = 318; laps = 50
        isRunning = true; isActive = true
    }

    func requestAuthorization() async {
        if Self.isDemo { startDemo(); return }
        let read: Set<HKObjectType> = [
            HKQuantityType(.heartRate), HKQuantityType(.distanceSwimming),
            HKQuantityType(.swimmingStrokeCount), HKQuantityType(.activeEnergyBurned),
            HKObjectType.workoutType()
        ]
        try? await healthStore.requestAuthorization(toShare: [HKObjectType.workoutType()], read: read)
    }

    func start() {
        resetMetrics()
        let config = HKWorkoutConfiguration()
        config.activityType = .swimming
        config.swimmingLocationType = isOpenWater ? .openWater : .pool
        if !isOpenWater {
            config.lapLength = HKQuantity(unit: .meter(), doubleValue: poolLength)
        }
        config.locationType = isOpenWater ? .outdoor : .indoor
        do {
            let session = try HKWorkoutSession(healthStore: healthStore, configuration: config)
            let builder = session.associatedWorkoutBuilder()
            builder.dataSource = HKLiveWorkoutDataSource(healthStore: healthStore, workoutConfiguration: config)
            session.delegate = self
            builder.delegate = self
            self.session = session
            self.builder = builder
            let now = Date()
            lastLapDate = now
            segmentStart = now
            session.startActivity(with: now)
            Task {
                try? await builder.beginCollection(at: now)
            }
            isActive = true
            isRunning = true
            lockWater()
        } catch {
            isActive = false
        }
    }

    func togglePause() {
        guard let session else { return }
        if isRunning {
            session.pause()
        } else {
            session.resume()
            lockWater()
        }
    }

    /// Turns on Water Lock. The system unlocks it when the user turns the Digital Crown.
    func lockWater() {
        guard !Self.isDemo else { return }
        WKInterfaceDevice.current().enableWaterLock()
    }

    /// Marks a split (segment) from the previous split to now, like the Workout app.
    func markSegment() {
        let now = Date()
        let start = segmentStart ?? startDate ?? now
        segmentStart = now
        segments += 1
        WKInterfaceDevice.current().play(.notification)
        guard let builder, now > start else { return }
        let event = HKWorkoutEvent(type: .segment, dateInterval: DateInterval(start: start, end: now), metadata: nil)
        builder.addWorkoutEvents([event]) { _, _ in }
    }

    func end() {
        session?.end()
    }

    private func resetMetrics() {
        heartRate = nil; minHR = nil; maxHR = nil
        distance = 0; strokes = 0; energy = 0; laps = 0
        lastLapDuration = nil; workout = nil; segments = 0
    }

    fileprivate func handle(_ stats: HKStatistics) {
        switch stats.quantityType {
        case HKQuantityType(.heartRate):
            let unit = HKUnit.count().unitDivided(by: .minute())
            guard let hr = stats.mostRecentQuantity()?.doubleValue(for: unit),
                  SwimFormat.plausibleHR.contains(hr) else { return }
            heartRate = hr
            minHR = Swift.min(minHR ?? hr, hr)
            maxHR = Swift.max(maxHR ?? hr, hr)
        case HKQuantityType(.distanceSwimming):
            distance = stats.sumQuantity()?.doubleValue(for: .meter()) ?? distance
        case HKQuantityType(.swimmingStrokeCount):
            strokes = stats.sumQuantity()?.doubleValue(for: .count()) ?? strokes
        case HKQuantityType(.activeEnergyBurned):
            energy = stats.sumQuantity()?.doubleValue(for: .kilocalorie()) ?? energy
        default: break
        }
    }

    fileprivate func handleEvents(_ events: [HKWorkoutEvent]) {
        let lapEvents = events.filter { $0.type == .lap }
        guard lapEvents.count != laps else { return }
        laps = lapEvents.count
        if let last = lapEvents.last {
            lastLapDuration = last.dateInterval.duration > 0 ? last.dateInterval.duration : nil
            lastLapDate = last.dateInterval.end
        }
        WKInterfaceDevice.current().play(.click)
    }
}

extension WorkoutManager: HKWorkoutSessionDelegate {
    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession,
                                    didChangeTo toState: HKWorkoutSessionState,
                                    from fromState: HKWorkoutSessionState, date: Date) {
        Task { @MainActor in
            self.isRunning = toState == .running
            if toState == .ended {
                guard let builder = self.builder else { return }
                try? await builder.endCollection(at: date)
                self.workout = try? await builder.finishWorkout()
                self.isActive = false
                self.showingSummary = true
            }
        }
    }

    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {}
}

extension WorkoutManager: HKLiveWorkoutBuilderDelegate {
    nonisolated func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {
        let events = workoutBuilder.workoutEvents
        Task { @MainActor in self.handleEvents(events) }
    }

    nonisolated func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder,
                                    didCollectDataOf collectedTypes: Set<HKSampleType>) {
        for type in collectedTypes {
            guard let qt = type as? HKQuantityType,
                  let stats = workoutBuilder.statistics(for: qt) else { continue }
            Task { @MainActor in self.handle(stats) }
        }
    }
}
