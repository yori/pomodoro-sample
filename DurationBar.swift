import DeviceActivity
import SwiftUI

enum UsageKind: String {
    case app, category, website

    var context: DeviceActivityReport.Context { .init(rawValue) }
}

// The extension draws all scales from one reading. The host shows one row
// at a time, so changing scale never restarts a DeviceActivityReport.
struct DurationBars: View {
    static let scales = [1, 4, 24]
    static let trackHeight: CGFloat = 10
    static let gap: CGFloat = 8

    let seconds: TimeInterval
    var color: Color = .blue

    var body: some View {
        GeometryReader { proxy in
            let height = proxy.size.height / CGFloat(Self.scales.count)
            VStack(spacing: 0) {
                ForEach(Self.scales, id: \.self) { hours in
                    let fraction = seconds / Double(hours * 3600)
                    VStack(spacing: Self.gap) {
                        HStack(spacing: 4) {
                            if fraction > 1 {
                                Image(systemName: "arrow.right.to.line")
                                    .accessibilityLabel("Exceeds scale")
                            }
                            Text(Duration.seconds(Int(seconds)).formatted(.time(pattern: .hourMinuteSecond)))
                                .monospacedDigit()
                        }
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)

                        Capsule().fill(Color.secondary.opacity(0.16))
                            .overlay(alignment: .leading) {
                                if seconds > 0 {
                                    Capsule().fill(color)
                                        .frame(width: max(2, proxy.size.width * min(1, fraction)))
                                }
                            }
                            .frame(height: Self.trackHeight)
                    }
                    .frame(height: height)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Duration.seconds(Int(seconds)).formatted(.units()))
        }
    }
}
