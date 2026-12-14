# Changelog

## [Unreleased]

### Changed

- The Xcode project is generated from `project.yml` with XcodeGen; `make project` refreshes it.
- The build is now Swift Package Manager only: `make app` assembles the bundle with `swift build`, ibtool and actool, and no Xcode project is checked in. Open `Package.swift` in Xcode to work on the code.
- The media keys glyph is the globe symbol used in the menu bar icon.
- The About window uses a system font for the app name and evenly sized buttons.
- Settings labels and their controls line up in one column, and the shortcut is cleared with a labelled button.
- The menu no longer mixes icons and plain items.

### Fixed

- Opening Rules or Running Applications no longer terminates the app.
- Rows in the rules editor keep their height instead of overlapping.
- The rules editor keeps its search field and its title visible instead of moving the search into an overflow menu.
- The running apps panel shows its full title and no longer carries a toolbar with a search field it had no room for.
- Settings tabs show real symbols instead of a placeholder rectangle.

## [2.8.1] - 2026-11-23

### Changed

- The release publishes one disk image per architecture, `Fluor-<version>-arm64.dmg` and `Fluor-<version>-x86_64.dmg`, with `checksums.txt`.

## [2.8.0] - 2026-11-23

### Added

- Hide the menu bar icon in a chosen keyboard mode.

### Changed

- Run the test suite in the release workflow before it builds the artifacts, so a failing test blocks the release.

### Fixed

- Stop the Settings toolbar from overlapping pane content and space notification rows evenly.

<!-- pre-versioning -->

## 2.7.0 — 2026-08-15

- Adopt the `com.zm.fluor` bundle identity and safely migrate current settings without carrying stale menu-bar placement or Accessibility refusal state.
- Repair menu-bar item visibility and use an optically centered globe indicator for media-key mode, with an optional keycap background.
- Replace the legacy raster app-icon set with a macOS 26 Icon Composer source that fills the native icon shape.
- Refresh the README hero artwork and use a dedicated, web-sized app icon.
- Remove the DefaultsWrapper package and store settings and per-app rules with native `UserDefaults` types.
- Simplify the About and Settings interfaces, remove obsolete in-app release-note/update code, and clean up deprecated layout behavior.
- Make notification and Accessibility permission handling reflect current system authorization state.

## 2.6.0 — 2026-08-15

- Add a configurable global shortcut for toggling function/media-key mode, including a native recorder and clear button.
- Redesign Settings for current macOS, rename Preferences to Settings, and add menu-bar visibility controls.
- Add centered globe menu-bar indicators for media-key mode, with optional keycap background.
- Make reopening Fluor show Settings when the app is already running.
- Repair Accessibility permission state and prompts.
- Replace legacy launch-at-login code with `SMAppService`.
- Target macOS 26 and remove obsolete IOKit, Objective-C bridging, LetsMove, Sparkle, CoreGeometry, and SmoothOperators code or dependencies.
- Rename the app and documentation assets consistently to Fluor, while retaining the original author credit.
