import XCTest
@testable import SignalSense

final class AlertSuppressionPolicyTests: XCTestCase {
    private var calendar: Calendar!

    override func setUp() {
        super.setUp()
        calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    }

    func testPriorityOnlySuppressesInfoAndLowAlerts() throws {
        let policy = AlertSuppressionPolicy(
            priorityOnlyEnabled: true,
            nightModeEnabled: false,
            repeatAlertsEnabled: false,
            calendar: calendar
        )
        let now = makeDate(hour: 12)

        XCTAssertFalse(policy.allowsAlert(for: try category("speech"), lastAlertDate: nil, now: now))
        XCTAssertFalse(policy.allowsAlert(for: try category("music"), lastAlertDate: nil, now: now))
        XCTAssertTrue(policy.allowsAlert(for: try category("doorbell"), lastAlertDate: nil, now: now))
        XCTAssertTrue(policy.allowsAlert(for: try category("smoke_alarm"), lastAlertDate: nil, now: now))
    }

    func testNightModeSuppressesInfoAndLowAlertsBetweenTenPMAndSevenAM() throws {
        let policy = AlertSuppressionPolicy(
            priorityOnlyEnabled: false,
            nightModeEnabled: true,
            repeatAlertsEnabled: false,
            calendar: calendar
        )

        XCTAssertFalse(policy.allowsAlert(for: try category("speech"), lastAlertDate: nil, now: makeDate(hour: 22)))
        XCTAssertFalse(policy.allowsAlert(for: try category("music"), lastAlertDate: nil, now: makeDate(hour: 6)))
        XCTAssertTrue(policy.allowsAlert(for: try category("speech"), lastAlertDate: nil, now: makeDate(hour: 7)))
    }

    func testCriticalAlertsPassDuringNightMode() throws {
        let policy = AlertSuppressionPolicy(
            priorityOnlyEnabled: false,
            nightModeEnabled: true,
            repeatAlertsEnabled: false,
            calendar: calendar
        )

        XCTAssertTrue(policy.allowsAlert(for: try category("smoke_alarm"), lastAlertDate: nil, now: makeDate(hour: 23)))
    }

    func testCooldownBlocksRepeatedAlertsForConfiguredDuration() throws {
        let noRepeatPolicy = AlertSuppressionPolicy(
            priorityOnlyEnabled: false,
            nightModeEnabled: false,
            repeatAlertsEnabled: false,
            calendar: calendar
        )
        let repeatPolicy = AlertSuppressionPolicy(
            priorityOnlyEnabled: false,
            nightModeEnabled: false,
            repeatAlertsEnabled: true,
            calendar: calendar
        )
        let now = makeDate(hour: 12)
        let warning = try category("doorbell")

        XCTAssertFalse(noRepeatPolicy.allowsAlert(
            for: warning,
            lastAlertDate: now.addingTimeInterval(-29),
            now: now
        ))
        XCTAssertTrue(noRepeatPolicy.allowsAlert(
            for: warning,
            lastAlertDate: now.addingTimeInterval(-30),
            now: now
        ))
        XCTAssertFalse(repeatPolicy.allowsAlert(
            for: warning,
            lastAlertDate: now.addingTimeInterval(-59),
            now: now
        ))
        XCTAssertTrue(repeatPolicy.allowsAlert(
            for: warning,
            lastAlertDate: now.addingTimeInterval(-60),
            now: now
        ))
    }

    private func category(_ id: String) throws -> SoundCategory {
        try XCTUnwrap(SoundCategoryRegistry.category(forID: id))
    }

    private func makeDate(hour: Int) -> Date {
        calendar.date(from: DateComponents(
            timeZone: calendar.timeZone,
            year: 2026,
            month: 5,
            day: 12,
            hour: hour
        ))!
    }
}
