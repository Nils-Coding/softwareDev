import SwiftUI
import SwiftData

struct ContentView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var selectedTab: AppTab = .home
    @State private var detectionService = SoundDetectionService()
    @State private var hasCheckedModel = false
    @State private var isModelInstalled = false

    @State private var flashOpacity: Double = 0
    @State private var flashColor: Color = .red

    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                HomeView(detectionService: detectionService)
                    .tabItem { Label("Home", systemImage: "house.fill") }
                    .tag(AppTab.home)

                SoundsView()
                    .tabItem { Label("Sounds", systemImage: "waveform") }
                    .tag(AppTab.sounds)

                HistoryView()
                    .tabItem { Label("History", systemImage: "clock.fill") }
                    .tag(AppTab.history)

                ProfileView(detectionService: detectionService)
                    .tabItem { Label("Settings", systemImage: "gearshape.fill") }
                    .tag(AppTab.settings)
            }
            .fullScreenCover(isPresented: Binding(
                get: { detectionService.pendingAlert != nil },
                set: { if !$0 { detectionService.pendingAlert = nil } }
            )) {
                if let alert = detectionService.pendingAlert {
                    AlertModalView(alert: alert) {
                        detectionService.stopAlertAudio()
                        detectionService.pendingAlert = nil
                    }
                }
            }

            Color.clear
                .overlay(
                    flashColor
                        .opacity(flashOpacity)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                )
        }
        .onChange(of: detectionService.flashAlertLevel) { _, level in
            if let level {
                flashColor = SSColors.statusColor(for: level)
                triggerFlash(level: level)
            }
        }
        .fullScreenCover(isPresented: Binding(
            get: { !hasSeenOnboarding },
            set: { _ in }
        )) {
            OnboardingView {
                hasSeenOnboarding = true
            }
        }
    }

    private func triggerFlash(level: AlertLevel) {
        let (count, opacity, interval, onDuration): (Int, Double, Double, Double) = switch level {
        case .critical: (5, 0.90, 0.30, 0.20)
        case .warning:  (4, 0.80, 0.32, 0.18)
        case .info:     (3, 0.65, 0.35, 0.15)
        case .low:      (2, 0.45, 0.40, 0.15)
        }
        for i in 0..<count {
            let onDelay = Double(i) * interval
            DispatchQueue.main.asyncAfter(deadline: .now() + onDelay) {
                withAnimation(.easeIn(duration: 0.08)) { flashOpacity = opacity }
                DispatchQueue.main.asyncAfter(deadline: .now() + onDuration) {
                    withAnimation(.easeOut(duration: 0.12)) { flashOpacity = 0 }
                }
            }
        }
    }

    private func refreshModelState() async {
        isModelInstalled = await SSLAMDetectionBackend.isModelInstalled()
        hasCheckedModel = true
    }
}

enum AppTab: Hashable {
    case home, sounds, history, settings
}

#Preview {
    ContentView()
        .modelContainer(for: [SoundEventRecord.self, SoundCategoryRecord.self, AlertPreferenceRecord.self], inMemory: true)
}
