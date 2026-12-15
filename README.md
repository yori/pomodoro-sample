<p align="center">
  <img src="Pomodoro/Assets.xcassets/AppIcon.appiconset/Icon.png" alt="Pomodoro’s waving tomato app icon" width="128">
</p>

<h1 align="center">Pomodoro</h1>

A sample iPhone app that demonstrates Apple’s Screen Time API: FamilyControls, ManagedSettings and DeviceActivity, with all three Screen Time extension points it needs.

**Timer** lets you choose apps, categories, or websites to block during a 20, 30, or 40-minute focus session. Opening a blocked app shows a custom Screen Time shield. The block lifts when the timer finishes or you end the session early. If notifications are enabled, you’ll get a reminder with five minutes left.

**Stats** compares daily focus time with Screen Time usage for each selected app, category, or website. Choose a date to review past sessions, including ones you ended early. The app stores session history locally in SQLite.

<p align="center">
  <a href="https://github.com/user-attachments/assets/bb8b4b89-0b07-4d1e-9dc9-83c8c1193660">
    <img src="docs/demo-poster.png" width="300" alt="Pomodoro’s Screen Time shield over a blocked app. Opens the 35-second demo video.">
  </a>
  <br>
  <sub>▶ Watch the 35-second demo</sub>
</p>

## What it demonstrates

| Area | Where | What it does |
| --- | --- | --- |
| FamilyControls | `ContentView.swift` | Requests `.individual` authorization and presents `FamilyActivityPicker`. The selection is persisted as JSON. |
| ManagedSettings | `ContentView.swift` | Shields the selected apps, categories and websites through a named `ManagedSettingsStore`. |
| DeviceActivity | `ContentView.swift`, `Monitor/` | Schedules a one-off interval for each session with a five-minute `warningTime`. A `DeviceActivityMonitor` extension sends the warning and clears the shield when the interval ends, even if the app isn’t running. |
| Shield configuration | `Shield/` | A `ShieldConfigurationDataSource` extension gives apps and websites a branded “Pomodoro in progress” shield. |
| Device activity reports | `Report/`, `StatsView.swift` | A `DeviceActivityReportExtension` draws daily usage for each selected app, category or website. |
| SQLite | `SessionHistory.swift` | Records sessions with the SQLite C API, including sessions ended early. |

## Notes

- **DeviceActivity schedules must be at least 15 minutes long.** The session lengths (20, 30 and 40 minutes) all clear that minimum, and the five-minute warning uses the schedule’s `warningTime` rather than a separate schedule.
- **Clean-up doesn’t depend on the app.** The monitor extension lifts the shield when the interval ends. It ignores a late callback if a newer session has already started, and skips the warning for a session that was ended early.
- **A session’s planned end is also its default end.** History stays correct if the app was suspended when the timer finished; ending early updates the row.
- **No App Group is needed.** The monitor extension shares the app’s named `ManagedSettingsStore`, and each report receives the token it measures through its `DeviceActivityFilter`.
- **Report data can’t leave the report extension.** Focus time is calculated by the app, and Screen Time usage is drawn by the extension beside it. The extension draws every bar scale from one reading, so changing scale doesn’t restart the report.
- **The shield has no custom action.** Without a `ShieldActionDelegate`, its Close button simply dismisses the blocked app; sessions are ended from the app.

## Requirements

- Xcode with the iOS 17 SDK or later
- A physical iPhone running iOS 17 or later (Screen Time authorization doesn’t work in Simulator)
- A paid Apple Developer Program membership, to use the Family Controls capability

Development builds use the Family Controls (Development) capability, which needs no approval. TestFlight and App Store builds need Apple to approve the Family Controls (Distribution) entitlement separately for the app and for each of its three extensions.

## Run on an iPhone

Open `Pomodoro.xcodeproj` in Xcode. Select your development team for all four targets and replace `com.example.PomodoroSample` with a unique bundle ID, keeping the `.Monitor`, `.Shield`, and `.Report` suffixes for the extensions. If you use XcodeGen, make these changes in `project.yml` before regenerating the project.
