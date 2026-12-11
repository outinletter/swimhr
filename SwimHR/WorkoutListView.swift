import SwiftUI
import Charts
import HealthKit

struct WorkoutListView: View {
    @EnvironmentObject var store: SwimStore
    @State private var showSettings = false
    @State private var pendingDelete: HKWorkout?
    @State private var period: StatPeriod = .week
    @State private var anchor = Date.now

    private var interval: DateInterval { period.interval(for: anchor) }
    private var previousInterval: DateInterval { period.interval(for: period.shift(anchor, by: -1)) }
    private var current: [HKWorkout] { workouts(in: interval) }

    private func workouts(in i: DateInterval) -> [HKWorkout] {
        store.workouts.filter { $0.startDate >= i.start && $0.startDate < i.end }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("", selection: $period) {
                        ForEach(StatPeriod.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .cardRow()
                    periodNavigator.cardRow()
                    summaryCard.cardRow()
                }
                Section {
                    NavigationLink {
                        AnalysisView(periodLabel: period.label(for: interval), current: current,
                                     previous: workouts(in: previousInterval))
                    } label: { analysisLink }
                }
                Section {
                    if current.isEmpty {
                        ContentUnavailableView(tr("No swims in this period"), systemImage: "applewatch",
                                               description: Text(tr("Start a swim with SwimHR on Apple Watch. It will appear here.")))
                            .listRowBackground(Color.clear)
                    }
                    ForEach(current, id: \.uuid) { w in
                        NavigationLink { WorkoutDetailView(workout: w) } label: { WorkoutRow(workout: w) }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                // No destructive role: it would animate the row away before confirmation.
                                Button { pendingDelete = w } label: {
                                    Label(tr("Delete"), systemImage: "trash")
                                }
                                .tint(.red)
                            }
                            .contextMenu {
                                Button(role: .destructive) { pendingDelete = w } label: {
                                    Label(tr("Delete"), systemImage: "trash")
                                }
                            }
                    }
                } header: {
                    Text(tr("Swims")).font(.title3.bold()).foregroundStyle(.primary).textCase(nil)
                }
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(12)
            .navigationTitle("SwimHR")
            .toolbar {
                Button { showSettings = true } label: { Image(systemName: "gearshape") }
                    .accessibilityLabel(tr("Settings"))
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .alert(tr("Delete this swim from Health?"),
                   isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
                   presenting: pendingDelete) { w in
                Button(tr("Delete"), role: .destructive) { Task { await store.delete(w) } }
                Button(tr("Cancel"), role: .cancel) {}
            } message: { w in
                Text(verbatim: "\(w.startDate.formatted(.dateTime.month().day().hour().minute().locale(AppLanguage.current.locale))) · \(Int(w.swimMeters)) m")
            }
            .alert(tr("Couldn't complete the action"), isPresented: Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(store.error ?? "")
            }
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
            VStack(alignment: .leading, spacing: 2) {
                BigValue(value: Int(cur.meters).formatted(), unit: "m",
                         font: .system(.largeTitle, design: .rounded).weight(.bold))
                if prev.meters > 0 {
                    HStack(spacing: 6) {
                        ChangeBadge(current: cur.meters, previous: prev.meters, neutral: true)
                        Text(tr("Compared with the previous period"))
                            .font(.caption).foregroundStyle(.textSub)
                    }
                }
            }
            .accessibilityElement(children: .combine)
            if let bucket = period.bucket {
                Chart(buckets(bucket), id: \.date) {
                    BarMark(x: .value(tr("Day"), $0.date, unit: bucket),
                            y: .value(tr("Distance"), $0.meters))
                        .foregroundStyle(.pCyan.gradient)
                        .cornerRadius(3)
                }
                .chartXAxis {
                    if period == .week {
                        AxisMarks(values: .stride(by: .day)) {
                            AxisValueLabel(format: .dateTime.weekday(.abbreviated).locale(AppLanguage.current.locale),
                                           centered: true)
                        }
                    } else {
                        AxisMarks()
                    }
                }
                .chartYAxis { AxisMarks(values: .automatic(desiredCount: 2)) }
                .frame(height: 100)
            }
            Divider()
            HStack(alignment: .top) {
                MetricTile(label: tr("Time"), value: SwimFormat.duration(cur.duration))
                MetricTile(label: tr("Pace"), value: cur.pace.map { SwimFormat.duration($0) } ?? "--", unit: "/100m")
                MetricTile(label: tr("Avg. Heart Rate"), value: cur.avgHR.map { "\(Int($0))" } ?? "--", unit: "bpm", tint: .pRed)
            }
        }
    }

    private var analysisLink: some View {
        Label(tr("Analysis"), systemImage: "chart.line.uptrend.xyaxis")
            .font(.headline)
            .frame(minHeight: 32)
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
                .font(.title2).foregroundStyle(.pCyan)
                .frame(width: 48, height: 48)
                .background(Color.pCyan.opacity(0.15), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(workout.isOpenWater ? tr("Open Water Swim") : tr("Pool Swim")).font(.subheadline)
                BigValue(value: "\(Int(workout.swimMeters))", unit: "m",
                         font: .system(.title2, design: .rounded).weight(.semibold))
                    .foregroundStyle(.pCyan)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text(workout.startDate, format: .dateTime.month(.abbreviated).day())
                    .font(.footnote).foregroundStyle(.textSub)
                Text(SwimFormat.duration(workout.duration)).font(.footnote.monospacedDigit())
                if let hr = workout.avgHR {
                    HStack(spacing: 3) {
                        Image(systemName: "heart.fill")
                        Text(verbatim: "\(Int(hr))")
                    }
                        .font(.footnote.monospacedDigit()).foregroundStyle(.pRed)
                }
            }
        }
        .padding(.vertical, 4)
        .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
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
                Section {
                    Link(tr("Privacy Policy"), destination: URL(string: "https://outinletter.github.io/privacy-policy/swimhr.html")!)
                } footer: {
                    Text(tr("SwimHR is not a medical device. Heart rate zones and training metrics are estimates for fitness use only."))
                }
            }
            .navigationTitle(tr("Settings"))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button(tr("Done")) { dismiss() } }
            }
        }
    }
}

private extension View {
    /// Shows a card as a borderless List row so it keeps its own background.
    func cardRow() -> some View {
        listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}
