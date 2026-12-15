import ManagedSettings
import ManagedSettingsUI
import UIKit

final class TomatoShield: ShieldConfigurationDataSource {
    private var shield: ShieldConfiguration {
        ShieldConfiguration(
            backgroundColor: .systemBackground,
            icon: UIImage(resource: .tomato),
            title: .init(text: "Pomodoro in progress", color: .label),
            subtitle: .init(text: "Come back when your timer ends.", color: .secondaryLabel),
            primaryButtonLabel: .init(text: "Close", color: .white),
            primaryButtonBackgroundColor: UIColor(red: 0.76, green: 0.08, blue: 0.12, alpha: 1)
        )
    }

    override func configuration(shielding application: Application) -> ShieldConfiguration { shield }
    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration { shield }
    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration { shield }
    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration { shield }
}
