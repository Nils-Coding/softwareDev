import SwiftUI
import UserNotifications
import WatchConnectivity
import WatchKit

struct WatchAlertPayload: Identifiable, Equatable {
    let id = UUID()
    let name: String
    let icon: String
    let level: String
    let confidence: Double
}

@MainActor
final class WatchConnectivityReceiver: NSObject, ObservableObject {
    @Published var pendingAlert: WatchAlertPayload?

    private var seenPayloadKeys: Set<String> = []
    private var hapticTask: Task<Void, Never>?

    override init() {
        super.init()
        if WCSession.isSupported() {
            WCSession.default.delegate = self
            WCSession.default.activate()
        }
        UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .sound, .badge, .criticalAlert]
        ) { _, _ in }
    }

    func dismissAlert() {
        hapticTask?.cancel()
        hapticTask = nil
        pendingAlert = nil
    }

    fileprivate func handlePayload(_ message: [String: Any]) {

        let key = "\(message["category"] ?? "")-\(message["timestamp"] ?? "")"
        guard !seenPayloadKeys.contains(key) else { return }
        seenPayloadKeys.insert(key)
        if seenPayloadKeys.count > 32 {
            seenPayloadKeys = Set(seenPayloadKeys.suffix(16))
        }

        let level = message["level"] as? String ?? "info"
        let payload = WatchAlertPayload(
            name: message["name"] as? String ?? "Sound Detected",
            icon: message["icon"] as? String ?? "ear.fill",
            level: level,
            confidence: message["confidence"] as? Double ?? 0
        )
        pendingAlert = payload
        startHapticLoop(level: level)
        scheduleLocalNotification(for: payload)
    }

    private func startHapticLoop(level: String) {
        hapticTask?.cancel()
        let hapticType: WKHapticType = (level == "critical" || level == "warning")
            ? .notification
            : .click
        let device = WKInterfaceDevice.current()
        hapticTask = Task { @MainActor in
            while !Task.isCancelled {
                device.play(hapticType)

                if level == "critical" {
                    try? await Task.sleep(for: .milliseconds(180))
                    if Task.isCancelled { break }
                    device.play(.failure)
                    try? await Task.sleep(for: .milliseconds(700))
                } else {
                    try? await Task.sleep(for: .milliseconds(900))
                }
            }
        }
    }

    private func scheduleLocalNotification(for payload: WatchAlertPayload) {
        let content = UNMutableNotificationContent()
        content.title = "\(payload.name) Detected"
        content.body = "Confidence: \(Int(payload.confidence * 100))%"
        content.sound = payload.level == "critical"
            ? .defaultCritical
            : .default
        content.interruptionLevel = payload.level == "critical" ? .critical : .timeSensitive

        let request = UNNotificationRequest(
            identifier: "watch-alert-\(UUID().uuidString)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }
}

extension WatchConnectivityReceiver: WCSessionDelegate {
    nonisolated func session(_ session: WCSession,
                             activationDidCompleteWith activationState: WCSessionActivationState,
                             error: Error?) {}

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        Task { @MainActor in self.handlePayload(message) }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        Task { @MainActor in self.handlePayload(userInfo) }
    }
}

@main
struct SignalSenseWatchApp: App {
    @StateObject private var receiver = WatchConnectivityReceiver()

    var body: some Scene {
        WindowGroup {
            WatchAlertView()
                .environmentObject(receiver)
        }
    }
}
