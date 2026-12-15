import DeviceActivity
import ManagedSettings

final class Monitor: DeviceActivityMonitor {
    override func intervalWillEndWarning(for activity: DeviceActivityName) {
        super.intervalWillEndWarning(for: activity)
        guard DeviceActivityCenter().activities.contains(activity) else { return }
        TimerWarning.send()
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        // Ignore a delayed callback if another session has already started.
        guard !DeviceActivityCenter().activities.contains(where: { $0 != activity }) else { return }
        ManagedSettingsStore(named: .init("pomodoro")).clearAllSettings()
    }
}
