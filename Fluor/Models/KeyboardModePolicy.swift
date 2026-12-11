import Foundation

enum KeyboardModePolicy {
    static func desiredMode(
        switchMethod: SwitchMethod,
        appBehavior: AppBehavior,
        defaultMode: FKeyMode
    ) -> FKeyMode {
        switch switchMethod {
        case .key:
            return defaultMode
        case .window, .hybrid:
            switch appBehavior {
            case .inferred:
                return defaultMode
            case .media:
                return .media
            case .function:
                return .function
            }
        }
    }
}
