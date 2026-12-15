import DeviceActivity
import ExtensionKit
import SwiftUI

@main
struct UsageReport: DeviceActivityReportExtension {
    var body: some DeviceActivityReportScene {
        SelectedUsage(kind: .app)
        SelectedUsage(kind: .category)
        SelectedUsage(kind: .website)
    }
}

struct SelectedUsage: DeviceActivityReportScene {
    let kind: UsageKind
    var context: DeviceActivityReport.Context { kind.context }
    let content: (TimeInterval) -> DurationBars = { DurationBars(seconds: $0) }

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> TimeInterval {
        // Each filter contains exactly one token. Read its level of the hierarchy.
        var seconds: TimeInterval = 0
        for await segment in data.flatMap({ $0.activitySegments }) {
            for await category in segment.categories {
                switch kind {
                case .category:
                    seconds += category.totalActivityDuration
                case .app:
                    for await app in category.applications { seconds += app.totalActivityDuration }
                case .website:
                    for await site in category.webDomains { seconds += site.totalActivityDuration }
                }
            }
        }
        return seconds
    }
}
