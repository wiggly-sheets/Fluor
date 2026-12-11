import Foundation
import XCTest
#if SWIFT_PACKAGE
@testable import Fluor
#endif

final class FnKeyPressDetectorTests: XCTestCase {
    private let delay: TimeInterval = 280

    func testTapWithinDelayIsReported() {
        var detector = FnKeyPressDetector()

        XCTAssertFalse(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: true, timestamp: 10, maximumDelay: delay))
        XCTAssertTrue(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: false, timestamp: 10.12, maximumDelay: delay))
    }

    func testHoldBeyondDelayIsNotReported() {
        var detector = FnKeyPressDetector()

        XCTAssertFalse(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: true, timestamp: 10, maximumDelay: delay))
        XCTAssertFalse(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: false, timestamp: 10.281, maximumDelay: delay))
    }

    func testPressAtExactDelayIsReported() {
        var detector = FnKeyPressDetector()

        XCTAssertFalse(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: true, timestamp: 10, maximumDelay: delay))
        XCTAssertTrue(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: false, timestamp: 10.28, maximumDelay: delay))
    }

    func testNonFnModifierIgnoredAndCancelsPendingPress() {
        var detector = FnKeyPressDetector()

        XCTAssertFalse(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: true, timestamp: 10, maximumDelay: delay))
        // Another modifier being released while Fn is held ends the pending press.
        XCTAssertFalse(detector.flagsChanged(keyCode: 56, isFunctionPressed: false, timestamp: 10.05, maximumDelay: delay))
        XCTAssertFalse(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: false, timestamp: 10.1, maximumDelay: delay))
    }

    func testNonFnModifierPressClearsPendingPress() {
        var detector = FnKeyPressDetector()

        XCTAssertFalse(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: true, timestamp: 10, maximumDelay: delay))
        XCTAssertFalse(detector.flagsChanged(keyCode: 56, isFunctionPressed: true, timestamp: 10.05, maximumDelay: delay))
        XCTAssertFalse(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: false, timestamp: 10.1, maximumDelay: delay))
    }

    func testReleaseWithoutPressIsIgnoredAndResetsState() {
        var detector = FnKeyPressDetector()

        XCTAssertFalse(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: false, timestamp: 10, maximumDelay: delay))
        XCTAssertFalse(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: false, timestamp: 10.01, maximumDelay: delay))

        XCTAssertFalse(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: true, timestamp: 11, maximumDelay: delay))
        XCTAssertTrue(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: false, timestamp: 11.1, maximumDelay: delay))
        // A second release does not repeat the tap.
        XCTAssertFalse(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: false, timestamp: 11.2, maximumDelay: delay))
    }

    func testRepeatedFlagsChangedRestartsCountdown() {
        var detector = FnKeyPressDetector()

        XCTAssertFalse(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: true, timestamp: 10, maximumDelay: delay))
        XCTAssertFalse(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: true, timestamp: 10.4, maximumDelay: delay))
        // 400 ms after the first report, but 100 ms after the last one.
        XCTAssertTrue(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: false, timestamp: 10.5, maximumDelay: delay))
    }

    func testKeyDownCancelsPendingPress() {
        var detector = FnKeyPressDetector()

        XCTAssertFalse(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: true, timestamp: 10, maximumDelay: delay))
        detector.keyDown()
        XCTAssertFalse(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: false, timestamp: 10.1, maximumDelay: delay))
    }

    func testResetCancelsPendingPress() {
        var detector = FnKeyPressDetector()

        XCTAssertFalse(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: true, timestamp: 10, maximumDelay: delay))
        detector.reset()
        XCTAssertFalse(detector.flagsChanged(keyCode: FnKeyPressDetector.fnKeyCode, isFunctionPressed: false, timestamp: 10.1, maximumDelay: delay))
    }
}
