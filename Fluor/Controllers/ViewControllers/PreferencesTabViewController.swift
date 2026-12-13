//
//  PreferencesTabViewController.swift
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

class PreferencesTabViewController: NSTabViewController, TriggerSectionVisibilityDidChangePoster, SwitchMethodDidChangePoster {
    override func viewDidLoad() {
        super.viewDidLoad()
        // The storyboard names are legacy AppKit images; some no longer resolve on macOS 26.
        let symbols = [
            "general_tab": "gearshape",
            "notification_tab": "bell",
            "advanced_tab": "slider.horizontal.3"
        ]
        for item in tabViewItems {
            guard let identifier = item.identifier as? String, let symbol = symbols[identifier] else { continue }
            item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: item.label)
        }
    }

    @IBAction func requestAccessibilityPermission(_ sender: Any) {
        guard !AXIsProcessTrusted() else { return }
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeRetainedValue(): true]
        AXIsProcessTrustedWithOptions(options)
    }

    @IBAction func changeTriggerSectionVisibility(_ sender: NSButton) {
        let visible = sender.state == .off
        if !visible {
            self.postSwitchMethodDidChangeNotification(method: .window)
            AppManager.default.switchMethod = .window
        }
        self.postTriggerSectionVisibilityDidChange(visible: visible)
    }
}
