//
//  NotificationHelpers.swift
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

extension Notification.Name {
    public static let BehaviorDidChangeForApp = Notification.Name("BehaviorDidChangeForApp")
    public static let SwitchMethodDidChange = Notification.Name("SwitchMethodDidChange")
    public static let TriggerSectionVisibilityDidChange = Notification.Name("TriggerSectionVisibilityDidChange")
    public static let MenuNeedsToClose = Notification.Name("MenuNeedsToClose")
}

@objc protocol ActiveApplicationDidChangeObserver {
    func activeApplicationDidChange(notification: Notification)
}

extension ActiveApplicationDidChangeObserver {
    func startObservingActiveApplicationDidChange() {
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(activeApplicationDidChange(notification:)), name: NSWorkspace.didActivateApplicationNotification, object: nil)
    }
    
    func stopObservingActiveApplicationDidChange() {
        NSWorkspace.shared.notificationCenter.removeObserver(self, name: NSWorkspace.didActivateApplicationNotification, object: nil)
    }
}

@objc protocol BehaviorDidChangeObserver {
    func behaviorDidChangeForApp(notification: Notification)
}

extension BehaviorDidChangeObserver {
    func startObservingBehaviorDidChange() {
        NotificationCenter.default.addObserver(self, selector: #selector(behaviorDidChangeForApp(notification:)), name: .BehaviorDidChangeForApp, object: nil)
    }
    func stopObservingBehaviorDidChange() {
        NotificationCenter.default.removeObserver(self, name: .BehaviorDidChangeForApp, object: nil)
    }
}

struct BehaviorDidChangePayload {
    let id: String
    let url: URL
    let behavior: AppBehavior
    let source: NotificationSource

    init(id: String, url: URL, behavior: AppBehavior, source: NotificationSource = .undefined) {
        self.id = id
        self.url = url
        self.behavior = behavior
        self.source = source
    }

    init?(userInfo: [AnyHashable: Any]?) {
        guard let userInfo,
              let id = userInfo[Key.id] as? String,
              let url = userInfo[Key.url] as? URL,
              let behavior = userInfo[Key.behavior] as? AppBehavior,
              let source = userInfo[Key.source] as? NotificationSource else { return nil }
        self.init(id: id, url: url, behavior: behavior, source: source)
    }

    var userInfo: [AnyHashable: Any] {
        [Key.id: id, Key.url: url, Key.behavior: behavior, Key.source: source]
    }

    private enum Key {
        static let id = "id"
        static let url = "url"
        static let behavior = "behavior"
        static let source = "source"
    }
}

protocol BehaviorDidChangePoster {
    func postBehaviorDidChangeNotification(id: String, url: URL, behavior: AppBehavior, source: NotificationSource)
}

extension BehaviorDidChangePoster {
    func postBehaviorDidChangeNotification(id: String, url: URL, behavior: AppBehavior, source: NotificationSource = .undefined) {
        let payload = BehaviorDidChangePayload(id: id, url: url, behavior: behavior, source: source)
        NotificationCenter.default.post(name: .BehaviorDidChangeForApp, object: self, userInfo: payload.userInfo)
    }
}

@objc protocol SwitchMethodDidChangeObserver {
    func switchMethodDidChange(notification: Notification)
}

extension SwitchMethodDidChangeObserver {
    func startObservingSwitchMethodDidChange() {
        NotificationCenter.default.addObserver(self, selector: #selector(switchMethodDidChange(notification:)), name: .SwitchMethodDidChange, object: nil)
    }
    func stopObservingSwitchMethodDidChange() {
        NotificationCenter.default.removeObserver(self, name: .SwitchMethodDidChange, object: nil)
    }
}

struct SwitchMethodDidChangePayload {
    let method: SwitchMethod

    init(method: SwitchMethod) {
        self.method = method
    }

    init?(userInfo: [AnyHashable: Any]?) {
        guard let method = userInfo?[Key.method] as? SwitchMethod else { return nil }
        self.init(method: method)
    }

    var userInfo: [AnyHashable: Any] {
        [Key.method: method]
    }

    private enum Key {
        static let method = "method"
    }
}

protocol SwitchMethodDidChangePoster {
    func postSwitchMethodDidChangeNotification(method: SwitchMethod)
}

extension SwitchMethodDidChangePoster {
    func postSwitchMethodDidChangeNotification(method: SwitchMethod) {
        let payload = SwitchMethodDidChangePayload(method: method)
        NotificationCenter.default.post(name: .SwitchMethodDidChange, object: self, userInfo: payload.userInfo)
    }
}

@objc protocol TriggerSectionVisibilityDidChangeObserver {
    func triggerSectionVisibilityDidChange(notification: Notification)
}

extension TriggerSectionVisibilityDidChangeObserver {
    func startObservingTriggerSectionVisibilityDidChange() {
        NotificationCenter.default.addObserver(self, selector: #selector(triggerSectionVisibilityDidChange(notification:)), name: .TriggerSectionVisibilityDidChange, object: nil)
    }
    func stopObservingTriggerSectionVisibilityDidChange() {
        NotificationCenter.default.removeObserver(self, name: .TriggerSectionVisibilityDidChange, object: nil)
    }
}

struct TriggerSectionVisibilityDidChangePayload {
    let visible: Bool

    init(visible: Bool) {
        self.visible = visible
    }

    init?(userInfo: [AnyHashable: Any]?) {
        guard let visible = userInfo?[Key.visible] as? Bool else { return nil }
        self.init(visible: visible)
    }

    var userInfo: [AnyHashable: Any] {
        [Key.visible: visible]
    }

    private enum Key {
        static let visible = "visible"
    }
}

protocol TriggerSectionVisibilityDidChangePoster {
    func postTriggerSectionVisibilityDidChange(visible: Bool)
}

extension TriggerSectionVisibilityDidChangePoster {
    func postTriggerSectionVisibilityDidChange(visible: Bool) {
        let payload = TriggerSectionVisibilityDidChangePayload(visible: visible)
        NotificationCenter.default.post(name: .TriggerSectionVisibilityDidChange, object: self, userInfo: payload.userInfo)
    }
}

@objc protocol MenuControlObserver {
    func menuNeedsToClose(notification: Notification)
}

extension MenuControlObserver {
    func startObservingMenuControlNotification() {
        NotificationCenter.default.addObserver(self, selector: #selector(menuNeedsToClose(notification:)), name: .MenuNeedsToClose, object: nil)

    }
    func stopObservingSwitchMenuControlNotification() {
        NotificationCenter.default.removeObserver(self, name: .MenuNeedsToClose, object: nil)
    }
}

struct MenuNeedsToClosePayload {
    let animated: Bool

    init(animated: Bool = true) {
        self.animated = animated
    }

    init?(userInfo: [AnyHashable: Any]?) {
        guard let animated = userInfo?[Key.animated] as? Bool else { return nil }
        self.init(animated: animated)
    }

    var userInfo: [AnyHashable: Any] {
        [Key.animated: animated]
    }

    private enum Key {
        static let animated = "animated"
    }
}

protocol MenuControlPoster {
    func postMenuNeedsToCloseNotification(animated: Bool)
}

extension MenuControlPoster {
    func postMenuNeedsToCloseNotification(animated: Bool = true) {
        let payload = MenuNeedsToClosePayload(animated: animated)
        NotificationCenter.default.post(name: .MenuNeedsToClose, object: self, userInfo: payload.userInfo)
    }
}
