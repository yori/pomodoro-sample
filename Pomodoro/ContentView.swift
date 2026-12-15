import DeviceActivity
import FamilyControls
import ManagedSettings
import SwiftUI
import UserNotifications

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("minutes") private var minutes = 20
    @AppStorage("end") private var end: Double = 0
    @AppStorage("selection") private var savedSelection = Data()
    @State private var selection = FamilyActivitySelection()
    @State private var picking = false
    @State private var starting = false
    @State private var problem: String?

    private let center = DeviceActivityCenter()
    private let store = ManagedSettingsStore(named: .init("pomodoro"))
    private var deadline: Date { Date(timeIntervalSince1970: end) }

    var body: some View {
        TabView {
            timer.tabItem { Label("Timer", systemImage: "timer") }
            StatsView(selection: selection)
                .tabItem { Label("Stats", systemImage: "chart.bar") }
        }
        .task(id: end) {
            guard end > 0 else { return }
            try? await Task.sleep(for: .seconds(max(0, deadline.timeIntervalSinceNow)))
            if !Task.isCancelled { finish() }
        }
        .onChange(of: scenePhase, initial: true) {
            if scenePhase == .active && end > 0 && deadline <= .now { finish() }
        }
    }

    private var timerBackground: some View {
        Color(uiColor: .secondarySystemGroupedBackground).overlay(Color.red.opacity(0.08))
    }

    private var timer: some View {
        NavigationStack {
            Form {
                Image(.tomato)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 120)
                    .frame(maxWidth: .infinity)
                    .listRowBackground(timerBackground)
                    .listRowSeparator(.hidden)
                    .accessibilityHidden(true)

                if end == 0 {
                    Picker("Duration", selection: $minutes) {
                        ForEach([20, 30, 40], id: \.self) { Text("\($0) min") }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(timerBackground)

                    Section {
                        Button("Choose Apps") {
                            Task {
                                do {
                                    try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
                                    picking = true
                                } catch {
                                    problem = error.localizedDescription
                                }
                            }
                        }
                        ForEach(Array(selection.applicationTokens), id: \.self) { Label($0) }
                        ForEach(Array(selection.categoryTokens), id: \.self) { Label($0) }
                        ForEach(Array(selection.webDomainTokens), id: \.self) { Label($0) }
                    } footer: {
                        Text("Screen Time blocks your selection during the timer.")
                    }

                    Button("Start Timer") {
                        Task { await start() }
                    }
                } else {
                    Text(timerInterval: Date.distantPast...deadline, countsDown: true)
                        .font(.largeTitle.monospacedDigit())
                    Button("End Early", role: .destructive, action: finish)
                }
            }
            .navigationTitle("Pomodoro")
            .disabled(starting)
            .familyActivityPicker(isPresented: $picking, selection: $selection)
            .alert("Pomodoro", isPresented: Binding(
                get: { problem != nil }, set: { _ in problem = nil }
            )) { Button("OK") {} } message: { Text(problem ?? "") }
        }
        .onAppear {
            if let saved = try? JSONDecoder().decode(FamilyActivitySelection.self, from: savedSelection) {
                selection = saved
            }
        }
        .onChange(of: selection) { _, value in
            savedSelection = (try? JSONEncoder().encode(value)) ?? Data()
        }
    }

    private func start() async {
        guard !starting, end == 0 else { return }
        starting = true
        defer { starting = false }

        let apps = selection.applicationTokens
        let categories = selection.categoryTokens
        let sites = selection.webDomainTokens
        let needsShield = !apps.isEmpty || !categories.isEmpty || !sites.isEmpty
        if needsShield {
            // Screen Time starts each launch with an undetermined authorization status.
            do {
                try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            } catch {
                problem = error.localizedDescription
                return
            }
        }

        // Notification permission is optional. The timer still runs if declined.
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        let now = Date.now
        let stop = now.addingTimeInterval(Double(minutes * 60))
        if needsShield {
            // Schedule background cleanup before applying any shields.
            let parts: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
            let schedule = DeviceActivitySchedule(
                intervalStart: Calendar.current.dateComponents(parts, from: now),
                intervalEnd: Calendar.current.dateComponents(parts, from: stop),
                repeats: false,
                warningTime: DateComponents(minute: TimerWarning.minutes)
            )
            do {
                try center.startMonitoring(.init(UUID().uuidString), during: schedule)
            } catch {
                problem = error.localizedDescription
                return
            }
            store.shield.applications = apps
            store.shield.applicationCategories = .specific(categories)
            store.shield.webDomains = sites
            store.shield.webDomainCategories = .specific(categories)
        } else {
            // Without a selection there's no Device Activity monitor.
            TimerWarning.send(after: Double((minutes - TimerWarning.minutes) * 60))
        }
        end = stop.timeIntervalSince1970
        do {
            try SessionHistory().record(start: now, deadline: stop)
        } catch {
            problem = "The timer is running, but this session couldn’t be saved."
        }
    }

    private func finish() {
        let now = Date.now
        if now < deadline {
            do {
                try SessionHistory().endEarly(deadline: deadline, at: now)
            } catch {
                problem = "The timer stopped, but the session history couldn’t be updated."
            }
        }
        store.clearAllSettings()
        center.stopMonitoring()
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [TimerWarning.id])
        end = 0
    }
}

#Preview { ContentView() }
