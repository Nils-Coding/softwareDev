import SwiftUI

struct PrivacyPolicyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: SSSpacing.xxl) {
                privacySection(
                    title: "On-Device Processing Only",
                    symbol: "cpu.fill",
                    body: "All audio analysis happens on your iPhone. Audio is never recorded, stored as a file, or transmitted over any network."
                )

                privacySection(
                    title: "No Accounts or Registration",
                    symbol: "person.slash.fill",
                    body: "SignalSense requires no account, login, or personal information of any kind. The app works entirely offline."
                )

                privacySection(
                    title: "What the Microphone Accesses",
                    symbol: "mic.fill",
                    body: "The microphone provides a live audio stream that is analyzed in real time and immediately discarded. No audio is written to disk."
                )

                privacySection(
                    title: "Local Storage Only",
                    symbol: "internaldrive.fill",
                    body: "Detection events (sound type, confidence, timestamp) are stored locally on your device using Apple's SwiftData framework. This data never leaves your device."
                )

                privacySection(
                    title: "No Analytics or Tracking",
                    symbol: "eye.slash.fill",
                    body: "SignalSense contains no third-party analytics SDKs, crash reporting services, or advertising frameworks. Your usage is completely private."
                )

                privacySection(
                    title: "Offline Sound Recognition",
                    symbol: "doc.text.fill",
                    body: "The sound recognition engine is embedded in the app after setup and runs fully offline."
                )

                Text("Last updated: May 2025")
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, SSSpacing.md)
            }
            .padding(SSSpacing.xl)
        }
        .navigationTitle("Privacy Policy")
        .navigationBarTitleDisplayMode(.large)
    }

    private func privacySection(title: String, symbol: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: SSSpacing.sm) {
            Label(title, systemImage: symbol)
                .font(.headline)
                .foregroundStyle(Color.accentColor)

            Text(body)
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    NavigationStack {
        PrivacyPolicyView()
    }
}
