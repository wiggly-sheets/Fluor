import Foundation
import XCTest
#if SWIFT_PACKAGE
@testable import Fluor
#endif

final class NotificationPayloadTests: XCTestCase {

    func testBehaviorDidChangeRoundTrip() {
        let url = URL(string: "https://example.com/app")!
        for behavior in [AppBehavior.media, .function, .inferred] {
            let payload = BehaviorDidChangePayload(id: "com.example.app", url: url, behavior: behavior, source: .fnKey)
            let decoded = BehaviorDidChangePayload(userInfo: payload.userInfo)
            XCTAssertEqual(decoded?.id, payload.id)
            XCTAssertEqual(decoded?.url, payload.url)
            XCTAssertEqual(decoded?.behavior, payload.behavior)
            XCTAssertEqual(decoded?.source, payload.source)
        }
    }

    func testBehaviorDidChangeDefaultSourceRoundTrip() {
        let payload = BehaviorDidChangePayload(id: "com.example.app", url: URL(string: "https://example.com/app")!, behavior: .media)
        let decoded = BehaviorDidChangePayload(userInfo: payload.userInfo)
        XCTAssertEqual(decoded?.source, .undefined)
    }

    func testBehaviorDidChangeDecodeNilAndEmpty() {
        XCTAssertNil(BehaviorDidChangePayload(userInfo: nil))
        XCTAssertNil(BehaviorDidChangePayload(userInfo: [:]))
    }

    func testBehaviorDidChangeDecodeWrongTypeAndMissingKey() {
        let url = URL(string: "https://example.com/app")!
        let wrongBehavior: [AnyHashable: Any] = ["id": "com.example.app", "url": url, "behavior": "media", "source": NotificationSource.rule]
        XCTAssertNil(BehaviorDidChangePayload(userInfo: wrongBehavior))
        let wrongID: [AnyHashable: Any] = ["id": 42, "url": url, "behavior": AppBehavior.media, "source": NotificationSource.rule]
        XCTAssertNil(BehaviorDidChangePayload(userInfo: wrongID))
        let missingSource: [AnyHashable: Any] = ["id": "com.example.app", "url": url, "behavior": AppBehavior.media]
        XCTAssertNil(BehaviorDidChangePayload(userInfo: missingSource))
        let invalidRawBehavior: [AnyHashable: Any] = ["id": "com.example.app", "url": url, "behavior": 99, "source": NotificationSource.rule]
        XCTAssertNil(BehaviorDidChangePayload(userInfo: invalidRawBehavior))
    }

    func testBehaviorDidChangeDecodeMissingURL() {
        let missingURL: [AnyHashable: Any] = ["id": "com.example.app", "behavior": AppBehavior.media, "source": NotificationSource.rule]
        XCTAssertNil(BehaviorDidChangePayload(userInfo: missingURL))
    }

    func testBehaviorDidChangeDecodeWrongTypeURL() {
        let wrongURL: [AnyHashable: Any] = ["id": "com.example.app", "url": 42, "behavior": AppBehavior.media, "source": NotificationSource.rule]
        XCTAssertNil(BehaviorDidChangePayload(userInfo: wrongURL))
    }

    func testSwitchMethodRoundTrip() {
        for method in [SwitchMethod.window, .hybrid, .key] {
            let payload = SwitchMethodDidChangePayload(method: method)
            XCTAssertEqual(SwitchMethodDidChangePayload(userInfo: payload.userInfo)?.method, method)
        }
    }

    func testSwitchMethodDecodeNilEmptyWrongTypeAndInvalidRaw() {
        XCTAssertNil(SwitchMethodDidChangePayload(userInfo: nil))
        XCTAssertNil(SwitchMethodDidChangePayload(userInfo: [:]))
        XCTAssertNil(SwitchMethodDidChangePayload(userInfo: ["method": "hybrid"]))
        XCTAssertNil(SwitchMethodDidChangePayload(userInfo: ["method": 99]))
    }

    func testTriggerSectionVisibilityRoundTrip() {
        for visible in [true, false] {
            let payload = TriggerSectionVisibilityDidChangePayload(visible: visible)
            XCTAssertEqual(TriggerSectionVisibilityDidChangePayload(userInfo: payload.userInfo)?.visible, visible)
        }
    }

    func testTriggerSectionVisibilityDecodeNilEmptyWrongType() {
        XCTAssertNil(TriggerSectionVisibilityDidChangePayload(userInfo: nil))
        XCTAssertNil(TriggerSectionVisibilityDidChangePayload(userInfo: [:]))
        XCTAssertNil(TriggerSectionVisibilityDidChangePayload(userInfo: ["visible": "true"]))
    }

    func testMenuNeedsToCloseRoundTrip() {
        for animated in [true, false] {
            let payload = MenuNeedsToClosePayload(animated: animated)
            XCTAssertEqual(MenuNeedsToClosePayload(userInfo: payload.userInfo)?.animated, animated)
        }
        XCTAssertEqual(MenuNeedsToClosePayload(userInfo: MenuNeedsToClosePayload().userInfo)?.animated, true)
    }

    func testMenuNeedsToCloseDecodeNilEmptyWrongType() {
        XCTAssertNil(MenuNeedsToClosePayload(userInfo: nil))
        XCTAssertNil(MenuNeedsToClosePayload(userInfo: [:]))
        XCTAssertNil(MenuNeedsToClosePayload(userInfo: ["animated": "true"]))
    }
}
