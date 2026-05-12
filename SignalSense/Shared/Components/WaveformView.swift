import SwiftUI

struct WaveformView: View {
    let amplitude: Float
    let isActive: Bool
    let color: Color

    @State private var breathingScale: CGFloat = 1.0

    var body: some View {
        ZStack {

            Circle()
                .strokeBorder(color.opacity(0.12), lineWidth: 2)
                .frame(width: 120, height: 120)
                .scaleEffect(isActive ? activeScale(base: 1.0, multiplier: 0.55) : breathingScale * 0.95)

            Circle()
                .strokeBorder(color.opacity(0.22), lineWidth: 2)
                .frame(width: 120, height: 120)
                .scaleEffect(isActive ? activeScale(base: 1.0, multiplier: 0.35) : breathingScale * 0.97)

            Circle()
                .fill(color.opacity(0.15))
                .frame(width: 96, height: 96)
                .scaleEffect(isActive ? activeScale(base: 1.0, multiplier: 0.12) : 1.0)

            Circle()
                .fill(color.opacity(0.22))
                .frame(width: 68, height: 68)
        }
        .animation(.easeOut(duration: 0.12), value: amplitude)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                breathingScale = 1.10
            }
        }
    }

    private func activeScale(base: CGFloat, multiplier: CGFloat) -> CGFloat {
        base + CGFloat(amplitude) * multiplier
    }
}

#Preview {
    VStack(spacing: 40) {
        WaveformView(amplitude: 0.0, isActive: false, color: .gray)
        WaveformView(amplitude: 0.6, isActive: true, color: SSColors.success)
        WaveformView(amplitude: 1.0, isActive: true, color: SSColors.critical)
    }
    .padding()
}
