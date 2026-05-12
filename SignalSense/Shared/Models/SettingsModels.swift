import Foundation

struct ProfileItem: Identifiable {
    let id: UUID
    let title: String
    let subtitle: String?
    let sfSymbol: String
    let style: ProfileItemStyle

    enum ProfileItemStyle {
        case navigation
        case toggle(Bool)
        case value(String)
    }
}

struct SettingsSection: Identifiable {
    let id: UUID
    let title: String
    let items: [ProfileItem]
}
