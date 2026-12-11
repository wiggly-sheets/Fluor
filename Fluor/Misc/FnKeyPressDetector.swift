import Foundation

/// Tells a short Fn key tap apart from a held key.
///
/// Feed it the events of an `NSEvent` monitor that matches `.flagsChanged` and
/// `.keyDown`. It keeps only the pending press timestamp, so it can be tested
/// without AppKit.
struct FnKeyPressDetector {
    /// The key code macOS reports for the Fn modifier key.
    static let fnKeyCode: UInt16 = 63

    private var pressTimestamp: TimeInterval?

    /// Forgets any pending press, for example when monitoring stops.
    mutating func reset() {
        pressTimestamp = nil
    }

    /// Feeds a `.flagsChanged` event.
    ///
    /// - Returns: `true` when the Fn key was pressed and released within
    ///   `maximumDelay` milliseconds. The delay is measured from the last event
    ///   that reported the Fn flag, so repeated `.flagsChanged` events restart
    ///   the countdown.
    mutating func flagsChanged(
        keyCode: UInt16,
        isFunctionPressed: Bool,
        timestamp: TimeInterval,
        maximumDelay: TimeInterval
    ) -> Bool {
        guard isFunctionPressed else {
            defer { pressTimestamp = nil }
            guard keyCode == Self.fnKeyCode, let start = pressTimestamp else { return false }
            return (timestamp - start) * 1000 <= maximumDelay
        }

        pressTimestamp = keyCode == Self.fnKeyCode ? timestamp : nil
        return false
    }

    /// Another key was pressed, so the pending Fn press was part of a shortcut.
    mutating func keyDown() {
        pressTimestamp = nil
    }
}
