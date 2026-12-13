//
//  RunningAppWindowController.swift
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

final class RunningAppWindowController: NSWindowController, StoryboardInstantiable {
    static let storyboardName: NSStoryboard.Name = .runningApps

    override func windowDidLoad() {
        super.windowDidLoad()
        // The toolbar search field needs ~400 pt of window width; this list is short and live.
        window?.toolbar = nil
        // The storyboard keeps a 55 pt top inset to clear a toolbar that no longer exists.
        if let scrollView = window?.contentViewController?.view.subviews.compactMap({ $0 as? NSScrollView }).first {
            scrollView.contentInsets.top = 28
        }
    }
    
    @IBAction func filterAppList(_ sender: NSSearchField) {
        let searchString = sender.stringValue
        if searchString != "" {
            let predicate = NSPredicate(format: "name CONTAINS[cd] %@", searchString)
            (self.contentViewController as? RunningAppsViewController)?.searchPredicate = predicate
        } else {
            (self.contentViewController as? RunningAppsViewController)?.searchPredicate = nil
        }
    }
}
