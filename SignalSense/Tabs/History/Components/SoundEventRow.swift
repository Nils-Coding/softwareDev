import SwiftUI

struct SoundEventRow: View {
    let event: SoundEventRecord

    var body: some View {
        Label {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(event.displayName)
                        .font(.body)
                    Text(event.confidenceLabel + " confidence")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(event.relativeTime)
                        .font(.footnote)
                        .foregroundStyle(.tertiary)
                    StatusBadge(level: event.alertLevel)
                }
            }
        } icon: {
            Image(systemName: event.sfSymbol)
                .foregroundStyle(SSColors.statusColor(for: event.alertLevel))
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(event.displayName), \(event.confidenceLabel) confidence, \(event.relativeTime)")
    }
}
