<div align="center">

  <img src="resources/app-icon-native.png" width="256" alt="Fluor app icon" />

  <h1>Fluor</h1>

  <p><strong>Make your Mac’s function keys fit the app you’re using.</strong></p>

  <p>
    A small, open-source menu bar utility for switching between media keys and<br />
    standard F1–F12 keys—automatically, per app, or with a shortcut.
  </p>

  <p>
    <img src="https://img.shields.io/badge/macOS-26%2B-000000?style=flat&logo=apple&logoColor=white" alt="macOS 26 or later" />
    <a href="https://developer.apple.com/xcode/swift/"><img src="https://img.shields.io/badge/Swift-5.0-F05138?style=flat&logo=swift&logoColor=white" alt="Swift" /></a>
    <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-71787A?style=flat" alt="MIT License" /></a>
  </p>

  <p>
    <a href="https://github.com/wiggly-sheets/fluor/releases/latest"><strong>Download</strong></a>
    &nbsp;·&nbsp;
    <a href="#how-it-works">How it works</a>
    &nbsp;·&nbsp;
    <a href="#macos-26">macOS 26</a>
    &nbsp;·&nbsp;
    <a href="#open-source">Contribute</a>
  </p>

  <img src="resources/banner-v2.png" width="720" alt="Fluor" />

</div>

---

Fluor keeps the top row of your keyboard in the mode that makes sense for the app in front of you. Use media controls everywhere, use F1–F12 everywhere, or let Fluor choose on an app-by-app basis.

## Features

- **Two keyboard modes** — switch between media-key behavior and standard function keys.
- **Per-app rules** — give an app its own behavior, while unconfigured apps follow your default.
- **A clear menu bar indicator** — see the active mode at a glance and change it from the menu.
- **Configurable global shortcut** — toggle modes from any app. The default shortcut is <kbd>⌃⌥⌘F</kbd>, and it can be replaced or cleared in **Settings → General**.
- **Flexible triggering** — switch by active window, the Fn key, or a hybrid of both.
- **Lightweight controls** — configure launch at login, notifications, menu-bar appearance, and whether the menu-bar item is shown.

## How it works

<div align="center">
  <img src="resources/statusbar.png" width="327" alt="Fluor’s menu bar indicator" />
</div>

Fluor lives in the menu bar. Its icon reflects the current keyboard mode, and its menu lets you change the default behavior, open Settings, edit rules, or temporarily disable Fluor. When disabled, Fluor restores the keyboard behavior it found when it launched.

### Rules

<div align="center">
  <img src="resources/ruleseditor.png" width="412" alt="Fluor Rules window" />
</div>

Rules let you set a mode for an individual app. Add an application, choose its behavior, and Fluor applies it when that app becomes active. Apps without a rule inherit the default mode.

For processes that are difficult to select in the Rules window, **Running Applications** lets you create the same rule from the apps currently open on your Mac.

<div align="center">
  <img src="resources/runningapps.png" width="412" alt="Fluor Running Applications window" />
</div>

## macOS 26

Fluor targets macOS 26 and later. It uses the current macOS keyboard preference and asks the system to apply mode changes; the legacy `IOHIDSystem` write path has been removed. Launch at login uses Apple’s native `SMAppService` API.

The configurable global shortcut requires **Accessibility** permission. Open **Settings → Advanced**, select **Grant Access…**, enable Fluor in System Settings, then return to Fluor. Permission is not required when you only use window-based switching.

## Install

### Install with Homebrew

```bash
brew install --cask wiggly-sheets/tap/fluor
```

Homebrew verifies the download checksum for you, and `brew upgrade --cask fluor` updates it later.

### Install manually

Download the latest disk image from [GitHub Releases](https://github.com/wiggly-sheets/fluor/releases/latest): `Fluor-<version>-arm64.dmg` for Apple silicon or `Fluor-<version>-x86_64.dmg` for Intel. Open it and drag Fluor to Applications. Each release also publishes `checksums.txt`, so you can check a download with `shasum -a 256 -c checksums.txt`. The current community build is ad-hoc signed rather than notarized, so on first launch you may need to Control-click Fluor in Finder and choose **Open**.

## Build and install from source

To build and install Fluor yourself, you need:

- macOS 26 or later
- Xcode 27.2 or later
- An Apple Silicon or Intel Mac
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) when you change the project structure (`brew install xcodegen`)

The Xcode project is generated from `project.yml`. The generated `Fluor.xcodeproj` is committed, so a clone opens and builds without the tool; run `make project` after editing the spec.

Clone the repository, open the project, and run the **Fluor** scheme:

```bash
git clone https://github.com/wiggly-sheets/fluor.git
cd fluor
open Fluor.xcodeproj
```

You can also build from Terminal:

```bash
xcodebuild -project Fluor.xcodeproj -scheme Fluor -configuration Release build
```

Copy the resulting `Fluor.app` to `/Applications`. Locally built copies are ad-hoc signed, so macOS may ask you to open the app once with Finder’s **Open** command.

The project builds for Apple Silicon and Intel. In Xcode, select the **Fluor** scheme and press <kbd>⌘R</kbd> to run a Debug build, or use the Release command above. The Sparkle updater has been removed, so updating a locally built copy means rebuilding and replacing the app in `/Applications`.

### Building from the command line

The repository carries a Makefile, so the same commands work in every product repository. Run `make help` for the full list.

```bash
make project           # regenerate Fluor.xcodeproj from project.yml
make build             # debug build of the package
make test              # changelog check and the test suite
make verify            # check architecture, version and signature
make run               # install into ~/Applications and launch
make app               # build dist/Fluor-arm64.app and dist/Fluor-x86_64.app
make dmg               # build both disk images under release/
make release-artifacts # build both disk images and their verified checksums file
make release-notes VERSION=2.8.0  # preview the changelog section
```

The release publishes one disk image per architecture, `release/Fluor-<version>-arm64.dmg` and `release/Fluor-<version>-x86_64.dmg`, with one `release/checksums.txt`. The app and the disk images are built with Xcode, because Xcode compiles the storyboards, the xib files, the asset catalog and the app icon, and the app looks its resources up in the main bundle. `make release VERSION=2.8.0` moves `[Unreleased]` to that version, runs the tests, builds and verifies the artifacts, commits the changelog bump and creates the tag locally, then prints the commands that push the commit and the tag.

The release workflow runs the test suite first, so a failing test blocks a release.

## Updating

`brew upgrade --cask fluor` installs the latest release over the old one. A manual install is a
swap: download the new disk image, drag Fluor to Applications and choose **Replace**. Your rules
and settings live outside the app, so they survive the update.

## Open source

Fluor began as a small utility to make the keyboard behave the way its author needed: simple, thoughtfully designed, free, and useful to anyone with the same need. It remains open source so its behavior can be inspected, improved, and shared.

Contributions are welcome—fork it, hack on it, and open a pull request.

Original Fluor by [Pierre Tacchi (Pyroh)](https://github.com/Pyroh/Fluor).

## License

Fluor is released under the [MIT License](LICENSE).
