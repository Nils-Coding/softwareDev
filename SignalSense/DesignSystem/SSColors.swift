import SwiftUI

enum SSColors {

    static let success = Color(red: 0.22, green: 0.70, blue: 0.45)
    static let warning = Color(red: 0.93, green: 0.69, blue: 0.13)
    static let critical = Color(red: 0.88, green: 0.26, blue: 0.24)

    static let background = Color(.systemBackground)
    static let secondaryBackground = Color(.secondarySystemBackground)
    static let tertiaryBackground = Color(.tertiarySystemBackground)
    static let groupedBackground = Color(.systemGroupedBackground)
    static let secondaryGroupedBackground = Color(.secondarySystemGroupedBackground)

    static let textPrimary = Color(.label)
    static let textSecondary = Color(.secondaryLabel)
    static let textTertiary = Color(.tertiaryLabel)

    static let separator = Color(.separator)
    static let border = Color(.opaqueSeparator)

    static func statusColor(for level: AlertLevel) -> Color {
        switch level {
        case .critical: return critical
        case .warning: return warning
        case .info: return .blue
        case .low: return success
        }
    }
}
