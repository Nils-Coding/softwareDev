import SwiftUI

struct AlertModalView: View {
    let alert: DetectionAlert
    let onDismiss: () -> Void

    @State private var isPulsing = false

    var body: some View {
        ZStack {
            SSColors.statusColor(for: alert.alertLevel)
                .opacity(0.92)
                .ignoresSafeArea()

            VStack(spacing: SSSpacing.lg) {
                Spacer()

                Image(systemName: alert.sfSymbol)
                    .font(.system(size: 96))
                    .foregroundStyle(.white)
                    .scaleEffect(isPulsing ? 1.15 : 1.0)
                    .animation(
                        .easeInOut(duration: 0.7).repeatForever(autoreverses: true),
                        value: isPulsing
                    )

                Text(alert.displayName)
                    .font(.largeTitle.bold())
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, SSSpacing.xl)

                HStack(spacing: SSSpacing.sm) {
                    StatusBadge(level: alert.alertLevel)
                    Text("\(Int(alert.confidence * 100))% confidence")
                        .font(.headline)
                        .foregroundStyle(.white.opacity(0.85))
                }

                Spacer()

                Button(action: onDismiss) {
                    Text("Dismiss")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, SSSpacing.md)
                        .overlay(
                            RoundedRectangle(cornerRadius: SSRadius.md)
                                .stroke(.white, lineWidth: 2)
                        )
                }
                .padding(.horizontal, SSSpacing.xl)
                .padding(.bottom, SSSpacing.xl)
            }
        }
        .onAppear {
            isPulsing = true
        }
    }
}
