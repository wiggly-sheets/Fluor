//
//  StatusMenuController.swift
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

class StatusMenuController: NSObject, NSMenuDelegate, NSWindowDelegate, MenuControlObserver {
    @IBOutlet weak var statusMenu: NSMenu!
    @IBOutlet var menuItemsController: MenuItemsController!
    @IBOutlet var behaviorController: BehaviorController!
    @IBOutlet weak var launchAtLoginController: LaunchAtLoginController!

    private var rulesController: RulesEditorWindowController?
    private var aboutController: AboutWindowController?
    private var preferencesController: PreferencesWindowController?
    private var runningAppsController: RunningAppWindowController?

    /// Mirrors the tags of the matching items in MainMenu.xib.
    private enum MenuItemTag {
        static let launchAtLogin = 7
        static let hideMenuBarItem = 8
        static let applicationDisabled = 9
    }

    /// Live state, read from BehaviorController so this controller keeps no copy.
    private var currentMode: FKeyMode { behaviorController?.currentMode ?? .media }
    private var applicationIsEnabled: Bool { behaviorController?.applicationIsEnabled ?? true }

    var statusItem: NSStatusItem!

    override func awakeFromNib() {
        setupStatusMenu()
        self.menuItemsController.setupController()
        self.behaviorController.setupController()
        startObservingUsesLightIcon()
        startObservingMenuBarVisibility()
        startObservingMenuControlNotification()
    }
    
    deinit {
        stopObservingUsesLightIcon()
        stopObservingMenuBarVisibility()
        stopObservingSwitchMenuControlNotification()
    }
    
    func windowWillClose(_ notification: Notification) {
        guard let object = notification.object as? NSWindow else { return }
        NotificationCenter.default.removeObserver(self, name: NSWindow.willCloseNotification, object: object)
        if object.isEqual(rulesController?.window) {
            rulesController = nil
        } else if object.isEqual(aboutController?.window) {
            aboutController = nil
        } else if object.isEqual(preferencesController?.window) {
            preferencesController = nil
        } else if object.isEqual(runningAppsController?.window) {
            runningAppsController = nil
        }
    }
    
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        switch keyPath {
        case SettingsKey.useLightIcon?:
            adaptStatusMenuIcon()
        case SettingsKey.hideMenuBarItem?, SettingsKey.hideMenuBarItemMode?:
            applyMenuBarVisibility()
        default:
            return
        }
    }
    
    private func setupStatusMenu() {
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.statusItem.autosaveName = "FluorStatusItem"
        self.statusItem.menu = statusMenu
        // Menu icons were dropped from the xib so the list reads evenly; clear any that AppKit
        // restores for standard actions.
        for item in statusMenu.items where !item.isSeparatorItem {
            item.image = nil
        }
        // Visibility is applied by refreshStatus() once the real mode is known; applying it
        // here would use the default .media mode.
        adaptStatusMenuIcon()
    }

    private func applyMenuBarVisibility() {
        statusItem.isVisible = !AppManager.default.hidesMenuBarItem(for: currentMode)
    }
    
    func setStatusImage(_ image: NSImage) {
        statusItem.button?.title = ""
        statusItem.button?.image = image
    }

    /// Refreshes the icon and menu bar visibility from BehaviorController's current state.
    func refreshStatus() {
        adaptStatusMenuIcon()
        applyMenuBarVisibility()
    }

    private func adaptStatusMenuIcon() {
        let usesLightIcon = AppManager.default.useLightIcon
        let image: NSImage
        if applicationIsEnabled {
            switch currentMode {
            case .media:
                image = MediaModeIcon.image(usesBackground: !usesLightIcon)
            case .function:
                image = usesLightIcon
                    ? #imageLiteral(resourceName: "OtherMode")
                    : #imageLiteral(resourceName: "IconOtherMode")
            }
        } else {
            image = usesLightIcon
                ? #imageLiteral(resourceName: "LighIconDisabled")
                : #imageLiteral(resourceName: "IconDisabled")
        }
        setStatusImage(image)

        let stateDescription = applicationIsEnabled
            ? currentMode.label
            : NSLocalizedString("Disabled", comment: "")
        statusItem.button?.toolTip = "Fluor — \(stateDescription)"
        statusItem.button?.setAccessibilityLabel("Fluor")
        statusItem.button?.setAccessibilityValue(stateDescription)
    }
    
    private func startObservingUsesLightIcon() {
        UserDefaults.standard.addObserver(self, forKeyPath: SettingsKey.useLightIcon, options: [], context: nil)
    }
    
    private func stopObservingUsesLightIcon() {
        UserDefaults.standard.removeObserver(self, forKeyPath: SettingsKey.useLightIcon, context: nil)
    }

    private func startObservingMenuBarVisibility() {
        UserDefaults.standard.addObserver(self, forKeyPath: SettingsKey.hideMenuBarItem, options: [], context: nil)
        UserDefaults.standard.addObserver(self, forKeyPath: SettingsKey.hideMenuBarItemMode, options: [], context: nil)
    }

    private func stopObservingMenuBarVisibility() {
        UserDefaults.standard.removeObserver(self, forKeyPath: SettingsKey.hideMenuBarItem, context: nil)
        UserDefaults.standard.removeObserver(self, forKeyPath: SettingsKey.hideMenuBarItemMode, context: nil)
    }
    
    
    func menuWillOpen(_ menu: NSMenu) {
        self.behaviorController.adaptToAccessibilityTrust()
        let states: [(item: NSMenuItem, isOn: Bool)] = [
            (item: self.statusMenu.item(withTag: MenuItemTag.launchAtLogin), isOn: self.launchAtLoginController.launchAtLogin),
            (item: self.statusMenu.item(withTag: MenuItemTag.hideMenuBarItem), isOn: AppManager.default.hideMenuBarItem),
            (item: self.statusMenu.item(withTag: MenuItemTag.applicationDisabled), isOn: AppManager.default.isDisabled)
        ].compactMap { state in state.item.map { (item: $0, isOn: state.isOn) } }
        states.forEach { $0.item.state = $0.isOn ? .on : .off }
    }
    
    
    func menuNeedsToClose(notification: Notification) {
        if let payload = MenuNeedsToClosePayload(userInfo: notification.userInfo), !payload.animated {
            self.statusMenu.cancelTrackingWithoutAnimation()
        } else {
            self.statusMenu.cancelTracking()
        }
    }
    
    
    @IBAction func editRules(_ sender: AnyObject) {
        presentWindow(&rulesController) { RulesEditorWindowController.instantiate() }
    }
    
    @IBAction func showAbout(_ sender: AnyObject) {
        presentWindow(&aboutController) { AboutWindowController.instantiate() }
    }
    
    @IBAction func showPreferences(_ sender: AnyObject) {
        showPreferencesWindow()
    }

    func showPreferencesWindow() {
        presentWindow(&preferencesController) { PreferencesWindowController.instantiate() }
    }
    
    @IBAction func showRunningApps(_ sender: AnyObject) {
        presentWindow(&runningAppsController) { RunningAppWindowController.instantiate() }
    }

    /// Shows a window, or brings the existing one back, and makes it the main window.
    private func presentWindow<Controller: NSWindowController>(
        _ controller: inout Controller?,
        make factory: () -> Controller
    ) {
        if controller == nil {
            controller = factory()
            controller?.window?.delegate = self
        }
        controller?.window?.makeKeyAndOrderFront(self)
        if controller?.window?.canBecomeMain == true {
            controller?.window?.makeMain()
        }
        NSApp.activate(ignoringOtherApps: true)
    }
    
    
    @IBAction func toggleApplicationState(_ sender: NSMenuItem) {
        let wasOff = sender.state == .off
        self.behaviorController.setApplicationIsEnabled(!wasOff)
    }

    @IBAction func toggleLaunchAtLogin(_ sender: NSMenuItem) {
        launchAtLoginController.launchAtLogin = sender.state == .off
    }

    @IBAction func toggleHideMenuBarItem(_ sender: NSMenuItem) {
        AppManager.default.hideMenuBarItem = sender.state == .off
    }

    @IBAction func toggleKeyboardMode(_ sender: Any?) {
        self.behaviorController.toggleKeyboardMode()
    }
    
    @IBAction func quitApplication(_ sender: AnyObject) {
        NSApp.terminate(self)
    }
}
