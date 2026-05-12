import XCTest
@testable import SignalSense

final class AudioCaptureWindowTests: XCTestCase {
    func testSSLAMCaptureWindowCoversFullFeatureContext() {
        XCTAssertEqual(AudioCapture.sampleRate, 16_000)
        XCTAssertEqual(AudioCapture.sslamFrameSamples, 164_080)
    }

    func testSSLAMCaptureStartsAfterTwoSecondWarmup() {
        XCTAssertEqual(AudioCapture.initialFrameSamples, 32_000)
    }

    func testSSLAMCaptureHopEmitsAtOneSecondCadence() {
        XCTAssertEqual(AudioCapture.hopSamples, 16_000)
    }
}
