import Foundation
import HealthKit
import WatchKit

@MainActor
final class WorkoutManager: NSObject, ObservableObject {
    static let shared = WorkoutManager()

    enum Phase: Equatable { case idle, countdown(Int), active, saving }

    let healthStore = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?

    @Published var isRunning = false
    @Published var phase = Phase.idle
    @Published var errorMessage: LocalizedStringResource?
    private var startTask: Task<Void, Never>?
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
        isRunning = true; phase = .active
    }

    func requestAuthorization() async {
        if Self.isDemo { startDemo(); return }
        let read: Set<HKObjectType> = [
            HKQuantityType(.heartRate), HKQuantityType(.distanceSwimming),
            HKQuantityType(.swimmingStrokeCount), HKQuantityType(.activeEnergyBurned),
            HKObjectType.workoutType()
        ]
        do {
            try await healthStore.requestAuthorization(toShare: [HKObjectType.workoutType()], read: read)
        } catch {
            errorMessage = "Health access could not be requested. \(error.localizedDescription)"
        }
    }

    /// Countdown, then start the session, like the Workout app.
    func start() {
        guard phase == .idle else { return }
        phase = .countdown(3)
        startTask = Task { await runStart() }
    }

    func cancelStart() {
        startTask?.cancel()
        discardSession()
    }

    private func runStart() async {
        await requestAuthorization()
        guard !Task.isCancelled else { return }
        guard healthStore.authorizationStatus(for: .workoutType()) == .sharingAuthorized else {
            phase = .idle
            errorMessage = "Allow SwimHR to save workouts: on iPhone open Health, your profile, Apps, SwimHR."
            return
        }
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
            attach(session, configuration: config)
            session.prepare()
            for count in stride(from: 3, through: 1, by: -1) {
                phase = .countdown(count)
                WKInterfaceDevice.current().play(.click)
                try await Task.sleep(for: .seconds(1))
            }
            let now = Date()
            segmentStart = now
            session.startActivity(with: now)
            try await builder?.beginCollection(at: now)
            try Task.checkCancellation()
            isRunning = true
            phase = .active
            WKInterfaceDevice.current().play(.start)
            lockWater()
        } catch is CancellationError {
            return
        } catch {
            if !Task.isCancelled { fail(error) }
        }
    }

    private func attach(_ session: HKWorkoutSession, configuration: HKWorkoutConfiguration) {
        let builder = session.associatedWorkoutBuilder()
        builder.dataSource = HKLiveWorkoutDataSource(healthStore: healthStore, workoutConfiguration: configuration)
        session.delegate = self
        builder.delegate = self
        self.session = session
        self.builder = builder
    }

    /// Reconnects to a session that was still running when the app was terminated.
    func recover() async {
        guard phase == .idle,
              let session = try? await healthStore.recoverActiveWorkoutSession() else { return }
        let config = session.workoutConfiguration
        isOpenWater = config.swimmingLocationType == .openWater
        attach(session, configuration: config)
        segmentStart = builder?.startDate
        isRunning = session.state == .running
        phase = .active
    }

    private func discardSession() {
        let old = session
        session = nil
        builder?.discardWorkout()
        builder = nil
        old?.end()
        isRunning = false
        phase = .idle
    }

    fileprivate func fail(_ error: Error) {
        startTask?.cancel()
        discardSession()
        errorMessage = "The swim could not continue. \(error.localizedDescription)"
        WKInterfaceDevice.current().play(.failure)
    }

    fileprivate func stateChanged(_ changed: HKWorkoutSession, to state: HKWorkoutSessionState, date: Date) async {
        guard changed === session else { return }
        isRunning = state == .running
        guard state == .ended, let builder else { return }
        phase = .saving
        do {
            try await builder.endCollection(at: date)
            workout = try await builder.finishWorkout()
            showingSummary = workout != nil
            WKInterfaceDevice.current().play(.success)
        } catch {
            errorMessage = "The swim could not be saved. \(error.localizedDescription)"
        }
        session = nil
        self.builder = nil
        phase = .idle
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
        if Self.isDemo { phase = .idle; return }
        guard let session else { phase = .idle; return }
        phase = .saving
        session.end()
    }

    private func resetMetrics() {
        heartRate = nil; minHR = nil; maxHR = nil
        distance = 0; strokes = 0; energy = 0; laps = 0
        lastLapDuration = nil; workout = nil; segments = 0; lastLapDate = nil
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
        Task { @MainActor in await self.stateChanged(workoutSession, to: toState, date: date) }
    }

    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {
        Task { @MainActor in
            guard workoutSession === self.session else { return }
            self.fail(error)
        }
    }

    /// Pressing the Digital Crown and side button together pauses or resumes, even with Water Lock on.
    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didGenerate event: HKWorkoutEvent) {
        guard event.type == .pauseOrResumeRequest else { return }
        Task { @MainActor in self.togglePause() }
    }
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
