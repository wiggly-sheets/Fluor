import XCTest
#if SWIFT_PACKAGE
@testable import Fluor
#endif

final class KeyboardModePolicyTests: XCTestCase {
    func testKeySwitchingUsesDefaultMode() {
        XCTAssertEqual(
            KeyboardModePolicy.desiredMode(
                switchMethod: .key,
                appBehavior: .media,
                defaultMode: .function
            ),
            .function
        )
    }

    func testWindowSwitchingUsesApplicationBehavior() {
        XCTAssertEqual(desiredMode(behavior: .inferred), .function)
        XCTAssertEqual(desiredMode(behavior: .media), .media)
        XCTAssertEqual(desiredMode(behavior: .function), .function)
    }

    private func desiredMode(behavior: AppBehavior) -> FKeyMode {
        KeyboardModePolicy.desiredMode(
            switchMethod: .window,
            appBehavior: behavior,
            defaultMode: .function
        )
    }
}
