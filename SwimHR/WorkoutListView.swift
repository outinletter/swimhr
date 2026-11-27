import SwiftUI
import Charts
import HealthKit

struct WorkoutListView: View {
    @EnvironmentObject var store: SwimStore
    @State private var showSettings = false
    @State private var period: StatPeriod = .week
    @State private var anchor = Date.now

    private let grid = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]

    private var interval: DateInterval { period.interval(for: anchor) }
    private var previousInterval: DateInterval { period.interval(for: period.shift(anchor, by: -1)) }
    private var current: [HKWorkout] { workouts(in: interval) }

    private func workouts(in i: DateInterval) -> [HKWorkout] {
        store.workouts.filter { $0.startDate >= i.start && $0.startDate < i.end }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    if let error = store.error {
                        Text(error).foregroundStyle(.red)
                    }
                    Picker("", selection: $period) {
                        ForEach(StatPeriod.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    periodNavigator
                    summaryCard
                    if let bucket = period.bucket {
                        HealthCard(title: tr("Distance"), systemImage: "figure.pool.swim") {
                            Chart(buckets(bucket), id: \.date) {
                                BarMark(x: .value(tr("Day"), $0.date, unit: bucket),
                                        y: .value(tr("Distance"), $0.meters))
                                    .foregroundStyle(.cyan.gradient)
                                    .cornerRadius(3)
                            }
                            .frame(height: 150)
                        }
                    }
                    NavigationLink { AnalysisView() } label: { analysisLink }
                        .buttonStyle(.plain)
                    SectionHeader(title: tr("Swims"))
                    if current.isEmpty {
                        HealthCard(title: tr("No swims in this period"), systemImage: "applewatch") {
                            Text(tr("Start a swim with SwimHR on Apple Watch. It will appear here."))
                                .foregroundStyle(.secondary)
                        }
                    }
                    ForEach(current, id: \.uuid) { w in
                        NavigationLink { WorkoutDetailView(workout: w) } label: { WorkoutRow(workout: w) }
                            .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("SwimHR")
            .toolbar {
                Button { showSettings = true } label: { Image(systemName: "gearshape") }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .task { await store.load() }
            .refreshable { await store.load() }
            .onChange(of: period) { anchor = .now }
        }
    }

    private var periodNavigator: some View {
        HStack {
            Button { anchor = period.shift(anchor, by: -1) } label: {
                Image(systemName: "chevron.left").padding(8)
            }
            Spacer()
            Text(period.label(for: interval)).font(.headline)
            Spacer()
            Button { anchor = period.shift(anchor, by: 1) } label: {
                Image(systemName: "chevron.right").padding(8)
            }
            .disabled(interval.end > .now)
        }
    }

    private var summaryCard: some View {
        let cur = PeriodStats(current)
        let prev = PeriodStats(workouts(in: previousInterval))
        return HealthCard(title: tr("Summary"), systemImage: "chart.bar.xaxis",
                          trailing: String(format: tr("%d swims"), cur.count)) {
            LazyVGrid(columns: grid, alignment: .leading, spacing: 14) {
                CompareTile(label: tr("Distance"), value: "\(Int(cur.meters))", unit: "m", tint: .cyan,
                            current: cur.meters, previous: prev.meters)
                CompareTile(label: tr("Time"), value: SwimFormat.duration(cur.duration), tint: .yellow,
                            current: cur.duration, previous: prev.duration)
                CompareTile(label: tr("Pace"), value: cur.pace.map { SwimFormat.duration($0) } ?? "--", unit: "/100m",
                            current: cur.pace, previous: prev.pace, lowerIsBetter: true)
                CompareTile(label: tr("Avg. Heart Rate"), value: cur.avgHR.map { "\(Int($0))" } ?? "--", unit: "bpm", tint: .red,
                            current: cur.avgHR, previous: prev.avgHR, lowerIsBetter: true)
                CompareTile(label: tr("Active Energy"), value: "\(Int(cur.energy))", unit: "kcal", tint: .pink,
                            current: cur.energy, previous: prev.energy)
                CompareTile(label: tr("Training Load"), value: "\(Int(cur.trimp))", tint: .purple,
                            current: cur.trimp, previous: prev.trimp)
            }
            Text(tr("Compared with the previous period"))
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private var analysisLink: some View {
        HStack(spacing: 12) {
            Image(systemName: "brain.head.profile")
                .font(.title2).foregroundStyle(.purple)
                .frame(width: 44, height: 44)
                .background(Color.purple.opacity(0.15), in: Circle())
            VStack(alignment: .leading) {
                Text(tr("Analysis")).font(.headline)
                Text(tr("Training load, CSS, trends and personal bests"))
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
    }

    private func buckets(_ b: Calendar.Component) -> [(date: Date, meters: Double)] {
        let cal = Calendar.current
        var out: [(date: Date, meters: Double)] = []
        var d = interval.start
        while d < interval.end, let next = cal.date(byAdding: b, value: 1, to: d) {
            let m = store.workouts.filter { $0.startDate >= d && $0.startDate < next }.reduce(0) { $0 + $1.swimMeters }
            out.append((d, m))
            d = next
        }
        return out
    }
}

struct WorkoutRow: View {
    let workout: HKWorkout

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: workout.isOpenWater ? "figure.open.water.swim" : "figure.pool.swim")
                .font(.title2).foregroundStyle(.cyan)
                .frame(width: 48, height: 48)
                .background(Color.cyan.opacity(0.15), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(workout.isOpenWater ? tr("Open Water Swim") : tr("Pool Swim")).font(.subheadline)
                BigValue(value: "\(Int(workout.swimMeters))", unit: "m",
                         font: .system(.title2, design: .rounded).weight(.semibold))
                    .foregroundStyle(.cyan)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text(workout.startDate, format: .dateTime.month(.abbreviated).day())
                    .font(.footnote).foregroundStyle(.secondary)
                Text(SwimFormat.duration(workout.duration)).font(.footnote.monospacedDigit())
                if let hr = workout.avgHR {
                    Label("\(Int(hr))", systemImage: "heart.fill")
                        .font(.footnote.monospacedDigit()).foregroundStyle(.red)
                }
            }
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}

struct SettingsView: View {
    @AppStorage("maxHR") private var maxHR = 190.0
    @AppStorage("restHR") private var restHR = 60.0
    @AppStorage("css400") private var css400 = ""
    @AppStorage("css200") private var css200 = ""
    @AppStorage(AppLanguage.storageKey) private var language = AppLanguage.system.rawValue
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section(tr("Language")) {
                    Picker(tr("Language"), selection: $language) {
                        ForEach(AppLanguage.allCases) { Text($0.displayName).tag($0.rawValue) }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
                Section {
                    Stepper(String(format: tr("Max heart rate: %d bpm"), Int(maxHR)), value: $maxHR, in: 140...220)
                    Stepper(String(format: tr("Resting heart rate: %d bpm"), Int(restHR)), value: $restHR, in: 35...100)
                } header: {
                    Text(tr("Heart Rate"))
                } footer: {
                    Text(tr("Used for heart rate zones. A common estimate is 220 minus your age."))
                }
                Section {
                    LabeledContent(tr("400 m time (m:ss)")) {
                        TextField("7:00", text: $css400).multilineTextAlignment(.trailing).keyboardType(.numbersAndPunctuation)
                    }
                    LabeledContent(tr("200 m time (m:ss)")) {
                        TextField("3:20", text: $css200).multilineTextAlignment(.trailing).keyboardType(.numbersAndPunctuation)
                    }
                } header: {
                    Text(tr("CSS test"))
                } footer: {
                    Text(tr("Swim 400 m and 200 m all-out with full rest between. Used to calculate Critical Swim Speed."))
                }
            }
            .navigationTitle(tr("Settings"))
            .toolbar { Button(tr("Done")) { dismiss() } }
        }
    }
}
