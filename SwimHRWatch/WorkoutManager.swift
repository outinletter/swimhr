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
    /// Pool length in metres, remembered between launches.
    @Published var poolLength: Double = UserDefaults.standard.object(forKey: "poolLength") as? Double ?? 25 {
        didSet { UserDefaults.standard.set(poolLength, forKey: "poolLength") }
    }

    struct Lap: Identifiable {
        let id: Int
        let duration: TimeInterval
        let style: HKSwimmingStrokeStyle?
    }

    @Published var lapList: [Lap] = []
    @Published var averageHR: Double?
    @Published var zoneSeconds: [HRZone: TimeInterval] = [:]
    private var lastZoneSample: (date: Date, zone: HRZone)?

    var maxHRSetting: Double {
        let value = UserDefaults.standard.double(forKey: "maxHR")
        return value > 0 ? value : 190
    }
    var averageLapTime: TimeInterval? {
        lapList.isEmpty ? nil : lapList.map(\.duration).reduce(0, +) / Double(lapList.count)
    }
    var bestLapTime: TimeInterval? { lapList.map(\.duration).min() }
    var strokesPerLap: Double? { laps > 0 && strokes > 0 ? strokes / Double(laps) : nil }
    /// Average SWOLF: seconds plus strokes for one length.
    var averageSWOLF: Double? {
        guard let time = averageLapTime, let count = strokesPerLap else { return nil }
        return time + count
    }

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
        averageHR = 139
        zoneSeconds = [.z1: 240, .z2: 420, .z3: 600, .z4: 380, .z5: 82]
        lapList = (1...50).map { Lap(id: $0, duration: 28 + Double($0 % 5), style: .freestyle) }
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

    func allSwims() async -> [HKWorkout] {
        let query = HKSampleQueryDescriptor(
            predicates: [.workout(HKQuery.predicateForWorkouts(with: .swimming))],
            sortDescriptors: [SortDescriptor(\.startDate, order: .reverse)])
        return (try? await query.result(for: healthStore)) ?? []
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
        config.swimmingLocationType = .pool
        config.lapLength = HKQuantity(unit: .meter(), doubleValue: poolLength)
        config.locationType = .indoor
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
            lockWhenRunning()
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
        if state != .running { lastZoneSample = nil }
        // Also covers resume. At start, phase is not yet active if this arrives early.
        if state == .running, phase == .active { lockWhenRunning() }
        if state == .paused { WKInterfaceDevice.current().play(.stop) }
        guard state == .ended, let builder else { return }
        phase = .saving
        do {
            try await builder.endCollection(at: date)
            workout = try await builder.finishWorkout()
            if let workout { SwimRecords.update(with: [workout]) }
            showingSummary = workout != nil
            WKInterfaceDevice.current().play(.success)
        } catch {
            errorMessage = "The swim could not be saved. \(error.localizedDescription)"
        }
        session = nil
        self.builder = nil
        phase = .idle
    }

    /// Decides from the session's real state, and reports it if HealthKit ignores the request.
    func togglePause() {
        if Self.isDemo { isRunning.toggle(); return }
        guard let session else { return }
        let before = session.state
        if before == .paused { session.resume() } else { session.pause() }
        Task {
            try? await Task.sleep(for: .seconds(2))
            guard session === self.session, phase == .active, session.state == before else { return }
            errorMessage = "Pause or resume did not respond (state \(before.rawValue))."
        }
    }

    /// Turns on Water Lock. The system unlocks it when the user holds the Digital Crown.
    func lockWater() {
        guard !Self.isDemo else { return }
        let device = WKInterfaceDevice.current()
        device.enableWaterLock()
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            guard phase == .active, !device.isWaterLockEnabled else { return }
            let state = session?.state.rawValue ?? 0
            errorMessage = "Water Lock did not turn on (state \(state))."
        }
    }

    /// Water Lock needs a running session, so lock only once HealthKit reports it.
    private func lockWhenRunning() {
        Task {
            // Let the session screen appear first.
            try? await Task.sleep(for: .milliseconds(500))
            if phase == .active, isRunning { lockWater() }
        }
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
        lapList = []; averageHR = nil; zoneSeconds = [:]; lastZoneSample = nil
    }

    fileprivate func handle(_ stats: HKStatistics) {
        switch stats.quantityType {
        case HKQuantityType(.heartRate):
            let unit = HKUnit.count().unitDivided(by: .minute())
            guard let hr = stats.mostRecentQuantity()?.doubleValue(for: unit),
                  SwimFormat.plausibleHR.contains(hr) else { return }
            heartRate = hr
            averageHR = stats.averageQuantity()?.doubleValue(for: unit)
            addZoneTime(hr, at: stats.mostRecentQuantityDateInterval()?.end ?? Date())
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

    /// Each sample holds until the next one; gaps are capped at 60 s and pauses are skipped.
    private func addZoneTime(_ hr: Double, at date: Date) {
        if let last = lastZoneSample, isRunning, date > last.date {
            zoneSeconds[last.zone, default: 0] += min(date.timeIntervalSince(last.date), 60)
        }
        lastZoneSample = isRunning ? HRZone.zone(for: hr, maxHR: maxHRSetting).map { (date, $0) } : nil
    }

    fileprivate func handleEvents(_ events: [HKWorkoutEvent]) {
        let lapEvents = events.filter { $0.type == .lap }
        guard lapEvents.count != laps else { return }
        laps = lapEvents.count
        lapList = lapEvents.enumerated().map { index, event in
            let raw = event.metadata?[HKMetadataKeySwimmingStrokeStyle] as? NSNumber
            return Lap(id: index + 1, duration: event.dateInterval.duration,
                       style: raw.flatMap { HKSwimmingStrokeStyle(rawValue: $0.intValue) })
        }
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
