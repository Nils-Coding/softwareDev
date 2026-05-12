import SwiftUI

struct SSCardModifier: ViewModifier {
    var padding: CGFloat = SSSpacing.md

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(SSColors.secondaryGroupedBackground)
            .clipShape(RoundedRectangle(cornerRadius: SSRadius.lg, style: .continuous))
    }
}

extension View {
    func ssCard(padding: CGFloat = SSSpacing.md) -> some View {
        modifier(SSCardModifier(padding: padding))
    }
}
