//
//  BehaviorController.swift
// 
//  Fluor
//
//  MIT License
//
//  Copyright (c) 2020 Pierre Tacchi
//
//  Permission is hereby granted, free of charge, to any person obtaining a copy
//  of this software and associated documentation files (the "Software"), to deal
//  in the Software without restriction, including without limitation the rights
//  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
//  copies of the Software, and to permit persons to whom the Software is
//  furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included in all
//  copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
//  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
//  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
//  SOFTWARE.
//




import Cocoa
import os.log

class BehaviorController: NSObject, BehaviorDidChangeObserver, DefaultModeViewControllerDelegate, SwitchMethodDidChangeObserver, ActiveApplicationDidChangeObserver {
    @IBOutlet weak var statusMenuController: StatusMenuController!
    @IBOutlet var defaultModeViewController: DefaultModeViewController!

    @objc dynamic private var isKeySwitchCapable: Bool = false
    private var globalEventManager: Any?
    private var localEventManager: Any?
    private var fnKeyDetector = FnKeyPressDetector()

    private let modeCoordinator = FKeyModeCoordinator()
    private(set) var currentMode: FKeyMode = .media
    private var onLaunchKeyboardMode: FKeyMode = .media
    private var pendingMode: FKeyMode?
    private var currentAppID: String = ""
    private var currentAppURL: URL?
    private var currentAppName: String?
    private var switchMethod: SwitchMethod = .window
    private(set) var applicationIsEnabled = true
    private var modeRequestGeneration = 0
    private var behaviorChangeObserverToken: NSObjectProtocol?
    private var switchMethodObserverToken: NSObjectProtocol?
    private var activeApplicationObserverToken: NSObjectProtocol?
    private var didPerformTerminationCleaning = false
    private var isSuspended = false

    func setupController() {
        self.onLaunchKeyboardMode = modeCoordinator.currentFKeyMode().getOrFailWith { error -> Never in
            AppErrorManager.terminateApp(withReason: error.localizedDescription)
        }
        self.currentMode = onLaunchKeyboardMode
        self.switchMethod = AppManager.default.switchMethod
        self.applicationIsEnabled = !AppManager.default.isDisabled

        applyAsObserver()

        let workspaceCenter = NSWorkspace.shared.notificationCenter
        workspaceCenter.addObserver(self, selector: #selector(appMustSleep(notification:)), name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        workspaceCenter.addObserver(self, selector: #selector(appMustSleep(notification:)), name: NSWorkspace.willSleepNotification, object: nil)
        workspaceCenter.addObserver(self, selector: #selector(appMustWake(notification:)), name: NSWorkspace.sessionDidBecomeActiveNotification, object: nil)
        workspaceCenter.addObserver(self, selector: #selector(appMustWake(notification:)), name: NSWorkspace.didWakeNotification, object: nil)

        if let currentApp = NSWorkspace.shared.frontmostApplication {
            _ = updateCurrentApplication(currentApp)
        }

        statusMenuController.refreshStatus()
        if applicationIsEnabled {
            adaptModeForCurrentApp()
        }
    }

    deinit {
        resignAsObserver()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }

    func setApplicationIsEnabled(_ enabled: Bool) {
        applicationIsEnabled = enabled
        AppManager.default.isDisabled = !enabled
        statusMenuController.refreshStatus()

        if enabled {
            adaptModeForCurrentApp()
        } else {
            applyKeyboard(mode: onLaunchKeyboardMode, sendsModeNotification: false)
        }
    }

    func performTerminationCleaning() {
        guard !didPerformTerminationCleaning else { return }
        didPerformTerminationCleaning = true
        guard AppManager.default.shouldRestoreStateOnQuit else { return }

        let state = AppManager.default.shouldRestorePreviousState
            ? onLaunchKeyboardMode
            : AppManager.default.onQuitState

        modeRequestGeneration += 1
        if case .failure(let error) = modeCoordinator.applySynchronously(state) {
            os_log("Unable to restore FKey mode on quit: %@", type: .error, error.localizedDescription)
        }
    }

    func adaptToAccessibilityTrust() {
        if AXIsProcessTrusted() {
            isKeySwitchCapable = true
            ensureMonitoringFlagKey()
        } else {
            isKeySwitchCapable = false
            stopMonitoringFlagKey()
        }
    }

    func activeApplicationDidChange(notification: Notification) {
        adaptToAccessibilityTrust()
        guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
        if updateCurrentApplication(app), applicationIsEnabled {
            adaptModeForCurrentApp()
        }
    }

    func behaviorDidChangeForApp(notification: Notification) {
        guard applicationIsEnabled,
              let payload = BehaviorDidChangePayload(userInfo: notification.userInfo),
              payload.id == currentAppID else { return }

        adaptModeForCurrentApp(sendsModeNotification: payload.source != .fnKey) { [weak self] succeeded in
            guard succeeded,
                  payload.source == .fnKey,
                  let appName = self?.currentAppName else { return }
            UserNotificationHelper.sendFKeyChangedAppBehaviorTo(payload.behavior, appName: appName)
        }
    }

    func switchMethodDidChange(notification: Notification) {
        guard let payload = SwitchMethodDidChangePayload(userInfo: notification.userInfo) else { return }
        let method = payload.method
        switchMethod = method
        switch method {
        case .window, .hybrid:
            startObservingBehaviorChangesIfNeeded()
            if applicationIsEnabled {
                adaptModeForCurrentApp()
            }
        case .key:
            stopObservingBehaviorChangesIfNeeded()
            if applicationIsEnabled {
                applyKeyboard(mode: AppManager.default.defaultFKeyMode)
            }
        }
    }

    func defaultModeController(_ controller: DefaultModeViewController, didChangeModeTo mode: FKeyMode) {
        guard applicationIsEnabled else { return }
        switch switchMethod {
        case .window, .hybrid:
            adaptModeForCurrentApp()
        case .key:
            applyKeyboard(mode: mode)
        }
    }

    @objc private func appMustSleep(notification: Notification) {
        guard !isSuspended else { return }
        isSuspended = true
        modeRequestGeneration += 1
        if case .failure(let error) = modeCoordinator.applySynchronously(onLaunchKeyboardMode) {
            os_log("Unable to reset FKey mode to pre-launch mode: %@", type: .error, error.localizedDescription)
        }
        resignAsObserver()
    }

    @objc private func appMustWake(notification: Notification) {
        guard isSuspended else { return }
        isSuspended = false
        applyAsObserver()
        guard applicationIsEnabled else {
            statusMenuController.refreshStatus()
            return
        }
        applyKeyboard(mode: currentMode, sendsModeNotification: false)
    }

    private func applyAsObserver() {
        if switchMethod != .key {
            startObservingBehaviorChangesIfNeeded()
        }
        startObservingSwitchMethodChangesIfNeeded()
        startObservingActiveApplicationChangesIfNeeded()
        adaptToAccessibilityTrust()
    }

    private func resignAsObserver() {
        stopObservingBehaviorChangesIfNeeded()
        stopObservingSwitchMethodChangesIfNeeded()
        stopObservingActiveApplicationChangesIfNeeded()
        stopMonitoringFlagKey()
    }

    // Observer tokens keep the started/stopped state, so the start and stop
    // calls stay idempotent across sleep and wake.
    private func startObservingBehaviorChangesIfNeeded() {
        guard behaviorChangeObserverToken == nil else { return }
        behaviorChangeObserverToken = NotificationCenter.default.addObserver(
            forName: .BehaviorDidChangeForApp,
            object: nil,
            queue: nil
        ) { [weak self] notification in
            self?.behaviorDidChangeForApp(notification: notification)
        }
    }

    private func stopObservingBehaviorChangesIfNeeded() {
        guard let token = behaviorChangeObserverToken else { return }
        NotificationCenter.default.removeObserver(token)
        behaviorChangeObserverToken = nil
    }

    private func startObservingSwitchMethodChangesIfNeeded() {
        guard switchMethodObserverToken == nil else { return }
        switchMethodObserverToken = NotificationCenter.default.addObserver(
            forName: .SwitchMethodDidChange,
            object: nil,
            queue: nil
        ) { [weak self] notification in
            self?.switchMethodDidChange(notification: notification)
        }
    }

    private func stopObservingSwitchMethodChangesIfNeeded() {
        guard let token = switchMethodObserverToken else { return }
        NotificationCenter.default.removeObserver(token)
        switchMethodObserverToken = nil
    }

    private func startObservingActiveApplicationChangesIfNeeded() {
        guard activeApplicationObserverToken == nil else { return }
        activeApplicationObserverToken = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: nil
        ) { [weak self] notification in
            self?.activeApplicationDidChange(notification: notification)
        }
    }

    private func stopObservingActiveApplicationChangesIfNeeded() {
        guard let token = activeApplicationObserverToken else { return }
        NSWorkspace.shared.notificationCenter.removeObserver(token)
        activeApplicationObserverToken = nil
    }

    @discardableResult
    private func updateCurrentApplication(_ app: NSRunningApplication) -> Bool {
        guard let id = app.bundleIdentifier ?? app.executableURL?.lastPathComponent else { return false }
        currentAppID = id
        currentAppURL = app.bundleURL ?? app.executableURL
        currentAppName = app.localizedName
        return true
    }

    private func adaptModeForCurrentApp(
        sendsModeNotification: Bool = true,
        completion: ((Bool) -> Void)? = nil
    ) {
        let behavior = AppManager.default.behaviorForApp(id: currentAppID)
        let mode = KeyboardModePolicy.desiredMode(
            switchMethod: switchMethod,
            appBehavior: behavior,
            defaultMode: AppManager.default.defaultFKeyMode
        )
        applyKeyboard(mode: mode, sendsModeNotification: sendsModeNotification, completion: completion)
    }

    private func applyKeyboard(
        mode: FKeyMode,
        sendsModeNotification: Bool = true,
        completion: ((Bool) -> Void)? = nil
    ) {
        pendingMode = mode
        modeRequestGeneration += 1
        let requestGeneration = modeRequestGeneration
        modeCoordinator.apply(mode) { [weak self] result in
            guard let self else { return }
            guard requestGeneration == self.modeRequestGeneration else {
                completion?(false)
                return
            }

            if self.pendingMode == mode {
                self.pendingMode = nil
            }

            switch result {
            case .success(let didChange):
                self.currentMode = mode
                self.statusMenuController.refreshStatus()
                if didChange && sendsModeNotification && self.applicationIsEnabled {
                    UserNotificationHelper.sendModeChangedTo(mode)
                }
                completion?(true)
            case .failure(let error):
                os_log("Unable to change FKey mode: %@", type: .error, error.localizedDescription)
                AppErrorManager.showError(withReason: error.localizedDescription)
                completion?(false)
            }
        }
    }

    @discardableResult
    private func manageKeyPress(event: NSEvent) -> Bool {
        guard applicationIsEnabled else { return false }

        if event.type == .keyDown, matchesToggleShortcut(event) {
            fnKeyDetector.keyDown()
            toggleKeyboardMode()
            return true
        }

        guard switchMethod != .window else { return false }

        guard event.type == .flagsChanged else {
            fnKeyDetector.keyDown()
            return false
        }

        guard fnKeyDetector.flagsChanged(
            keyCode: event.keyCode,
            isFunctionPressed: event.modifierFlags.contains(.function),
            timestamp: event.timestamp,
            maximumDelay: AppManager.default.fnKeyMaximumDelay
        ) else { return false }

        switch switchMethod {
        case .key:
            fnKeyPressedImpactsGlobal()
        case .hybrid:
            fnKeyPressedImpactsApp()
        case .window:
            break
        }
        return false
    }

    private func matchesToggleShortcut(_ event: NSEvent) -> Bool {
        guard AppManager.default.toggleShortcutEnabled,
              let storedKeyCode = UInt16(exactly: AppManager.default.toggleShortcutKeyCode) else { return false }
        return KeyboardShortcut(
            keyCode: storedKeyCode,
            modifiers: NSEvent.ModifierFlags(rawValue: UInt(AppManager.default.toggleShortcutModifiers))
        ).matches(
            keyCode: event.keyCode,
            modifiers: event.modifierFlags,
            isRepeat: event.isARepeat
        )
    }

    func toggleKeyboardMode() {
        guard applicationIsEnabled else { return }
        let mode = (pendingMode ?? currentMode).counterPart
        applyKeyboard(mode: mode)
    }

    private func fnKeyPressedImpactsGlobal() {
        let mode = (pendingMode ?? currentMode).counterPart
        applyKeyboard(mode: mode, sendsModeNotification: false) { succeeded in
            guard succeeded else { return }
            AppManager.default.defaultFKeyMode = mode
            UserNotificationHelper.sendGlobalModeChangedTo(mode)
        }
    }

    private func fnKeyPressedImpactsApp() {
        guard applicationIsEnabled, let url = currentAppURL else {
            os_log("Ignoring Fn key because the active application could not be identified", type: .error)
            return
        }
        let appBehavior = AppManager.default.behaviorForApp(id: currentAppID)
        let defaultBehavior = AppManager.default.defaultFKeyMode.behavior
        // Same cycle as before: inferred -> default counterpart -> default -> inferred.
        let newAppBehavior: AppBehavior
        if appBehavior == .inferred {
            newAppBehavior = defaultBehavior.counterPart
        } else if appBehavior == defaultBehavior.counterPart {
            newAppBehavior = defaultBehavior
        } else {
            newAppBehavior = .inferred
        }

        AppManager.default.propagate(behavior: newAppBehavior, forApp: currentAppID, at: url, from: .fnKey)
    }

    private func ensureMonitoringFlagKey() {
        guard isKeySwitchCapable else { return }
        if globalEventManager == nil {
            globalEventManager = NSEvent.addGlobalMonitorForEvents(
                matching: [.flagsChanged, .keyDown]
            ) { [weak self] event in
                _ = self?.manageKeyPress(event: event)
            }
        }
        if localEventManager == nil {
            localEventManager = NSEvent.addLocalMonitorForEvents(
                matching: [.flagsChanged, .keyDown]
            ) { [weak self] event in
                if NSApp.keyWindow?.firstResponder is HotkeyRecorderButton {
                    return event
                }
                return self?.manageKeyPress(event: event) == true ? nil : event
            }
        }
    }

    private func stopMonitoringFlagKey() {
        fnKeyDetector.reset()
        if let gem = globalEventManager {
            NSEvent.removeMonitor(gem)
            globalEventManager = nil
        }
        if let lem = localEventManager {
            NSEvent.removeMonitor(lem)
            localEventManager = nil
        }
    }
}
