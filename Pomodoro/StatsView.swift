import DeviceActivity
import FamilyControls
import ManagedSettings
import SwiftUI

struct StatsView: View {
    let selection: FamilyActivitySelection
    @State private var hours = 1
    @Environment(\.scenePhase) private var phase
    @State private var date = Date.now
    @State private var sessions: [Session] = []
    @State private var historyFailed = false
    @State private var authorized = false
    @State private var accessError: String?
    @State private var reportID = UUID()

    private var day: DateInterval {
        Calendar.current.dateInterval(of: .day, for: date)!
    }

    private var hasSelection: Bool {
        !selection.applicationTokens.isEmpty || !selection.categoryTokens.isEmpty || !selection.webDomainTokens.isEmpty
    }

    private func usage(_ kind: UsageKind, configure: (inout DeviceActivityFilter) -> Void,
                       @ViewBuilder label: @escaping () -> some View) -> some View {
        var filter = DeviceActivityFilter(segment: .daily(during: day), devices: .init([.iPhone]))
        configure(&filter)
        return ChartRow(hours: hours) {
            label().id(reportID)
        } bars: {
            DeviceActivityReport(kind.context, filter: filter).id(reportID)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                DatePicker("Day", selection: $date, in: ...Date.now, displayedComponents: .date)
                Section {
                    Picker("Bar scale", selection: $hours) {
                        ForEach(DurationBars.scales, id: \.self) { Text("\($0) hr") }
                    }
                    .pickerStyle(.segmented)
                    if !historyFailed {
                        TimelineView(.periodic(from: .now, by: 1)) { tick in
                            let total = sessions.reduce(0) { $0 + $1.elapsed(in: day, now: tick.date) }
                            ChartRow(hours: hours) {
                                Label("Focus time", systemImage: "timer")
                            } bars: {
                                DurationBars(seconds: total, color: .green)
                            }
                        }
                    }
                    if !hasSelection {
                        Text("Choose apps on the Timer tab to see screen time.")
                    } else if authorized {
                        ForEach(Array(selection.categoryTokens), id: \.self) { token in
                            usage(.category) { $0.categories = [token] } label: { Label(token) }
                        }
                        ForEach(Array(selection.applicationTokens), id: \.self) { token in
                            usage(.app) { $0.applications = [token] } label: { Label(token) }
                        }
                        ForEach(Array(selection.webDomainTokens), id: \.self) { token in
                            usage(.website) { $0.webDomains = [token] } label: { Label(token) }
                        }
                    } else if let accessError {
                        Text(accessError)
                    } else {
                        ProgressView("Loading screen time")
                    }
                }
                .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
                .id(day.start)

                Section("Sessions") {
                    if historyFailed {
                        Text("Couldn’t load session history.")
                    } else if sessions.isEmpty {
                        Text("No sessions on this day.").foregroundStyle(.secondary)
                    }
                    ForEach(sessions) { session in
                        TimelineView(.periodic(from: .now, by: session.end > .now ? 1 : 86400)) { tick in
                            LabeledContent {
                                Text(duration(session.elapsed(in: day, now: tick.date))).monospacedDigit()
                            } label: {
                                Text(max(day.start, session.start), style: .time)
                                Text(session.end > tick.date ? "In progress" :
                                     session.end < session.deadline ? "Ended early" : "Completed")
                            }
                        }
                    }
                }
            }
            .navigationTitle("Stats")
            .onChange(of: date) { loadSessions() }
            .refreshable {
                await reloadStats()
            }
            .task(id: phase) {
                guard phase == .active else { return }
                await reloadStats()
            }
        }
    }

    @MainActor
    private func reloadStats() async {
        loadSessions()
        guard hasSelection else { return }
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            guard !Task.isCancelled else { return }
            // Recreate both the token labels and reports if their helper disconnected.
            reportID = UUID()
            authorized = true
            accessError = nil
        } catch {
            guard !Task.isCancelled else { return }
            authorized = false
            accessError = error.localizedDescription
        }
    }

    private func loadSessions() {
        do {
            sessions = try SessionHistory().sessions(in: day)
            historyFailed = false
        } catch {
            sessions = []
            historyFailed = true
        }
    }

    private func duration(_ seconds: TimeInterval) -> String {
        Duration.seconds(Int(seconds)).formatted(.time(pattern: .hourMinuteSecond))
    }
}

private struct ChartRow<Title: View, Bars: View>: View {
    let hours: Int
    @ViewBuilder let title: () -> Title
    @ViewBuilder let bars: () -> Bars
    @ScaledMetric private var titleHeight: CGFloat = 38

    var body: some View {
        let height = titleHeight + DurationBars.gap + DurationBars.trackHeight
        let index = DurationBars.scales.firstIndex(of: hours) ?? 0
        bars()
            .frame(height: height * CGFloat(DurationBars.scales.count))
            .offset(y: -height * CGFloat(index))
            .frame(height: height, alignment: .top)
            .clipped()
            .overlay(alignment: .topLeading) {
                title()
                    .lineLimit(1)
                    .frame(height: titleHeight)
                    .padding(.trailing, titleHeight * 3)
                    .padding(.leading, 10)
                    .clipped()
                    .padding(.leading, -10)
            }
            .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
    }
}

#Preview { StatsView(selection: FamilyActivitySelection()) }

#Preview("Bar comparison") {
    List {
        Section {
            ForEach(DurationBars.scales, id: \.self) { hours in
                ChartRow(hours: hours) {
                    Label("\(hours) hr", systemImage: "timer")
                } bars: {
                    DurationBars(seconds: 2500, color: .green)
                }
            }
            ChartRow(hours: 1) {
                Label {
                    Text("Entertainment")
                } icon: {
                    Image(systemName: "popcorn.fill").font(.title)
                }
            } bars: {
                DurationBars(seconds: 4620)
            }
            ChartRow(hours: 24) {
                Text("Social")
            } bars: {
                DurationBars(seconds: 52)
            }
        }
        .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
    }
}
