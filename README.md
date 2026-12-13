# SgnittesMetsys

SystemSettings, backwards. An independent native macOS settings reconstruction experiment, targeting the macOS 27 Golden Gate interface. Not an Apple product or a replacement for protected system services.

## Current milestone — 0.10.0

- 0.1.0 successfully compiled and packaged in GitHub Actions. 0.2.0 adds experimental system appearance and Dock controls (explicit macOS authorization), direct subpage search, and read-only battery, printer, network and keyboard views.
- Native SwiftUI split-view, grouped sidebar, SF Symbol icons, search by pane and child name, back/forward navigation.
- Real wallpaper selection through AppKit (main display; user confirmation).
- Real output volume and mute through Core Audio **when the hardware exposes writable master properties**.
- Read-only About, Storage, Displays, Accessibility, Appearance, Wi-Fi state, Date & Time, Language & Region.
- Unimplemented pages clearly labeled; no simulated system switches.
- Original application name, icon and bundle ID; no credential collection, telemetry, private frameworks, privilege escalation, or bypass of system restrictions.

v0.3.0 focuses on visual fidelity: revised sidebar order from the Golden Gate screenshot archive, a compact grouped General page, a reference-based Appearance page and expanded Dock section structure. Unsupported controls are marked, never simulated as functional. Illustrations are original approximations and layout has not been pixel-tested.

v0.4.0 adds audio input/output and sound-effects device selection, input gain where exposed, and experimental Dock position and minimize animation controls. No microphone audio is recorded. Unsupported devices and permissions are reported. The effective scroll bar style is displayed read-only. macOS 27-specific and protected controls remain unimplemented.

v0.5.0 expands wallpaper selection, per-display targeting, image position and generated color wallpapers; adds experimental System Events highlight color, scroll-click action and legacy titlebar-minimize controls; corrects Dock position dictionary terminology; expands Display, Keyboard, Accessibility, Mouse and Trackpad layouts and read-only information. Unsupported rows remain labeled. The native screenshot comparison and runtime verification remain open.

v0.6.0 starts a sequential sidebar review. The first six pages have revised layouts; Wi-Fi signal and link details, Bluetooth adapter status (on explicit request), configured network service information, and live battery state are read-only. Account and VPN management are native handoffs. No credentials, network changes, or fake graphs. See [ordered checklist](docs/SIDEBAR_CHECKLIST.md).

v0.7.0 is the ordered General review: dedicated pages for all fourteen General entries, enhanced About, measured storage and mounted volumes, locale and time information, current installed OS/build, computer name and current startup volume. Protected or unsupported settings use clearly identified native handoffs. Storage categories and backup history are not fabricated. See [General checklist](docs/GENERAL_CHECKLIST.md).

v0.8.0 rebuilds Accessibility with 23 individually routed submenus and native disabled control shapes instead of generic handoff rows. Caption preference uses public MediaAccessibility APIs; display state is read-only; VoiceOver Utility launches when available. Unknown disabled values are illustrative. Full visual matching is not verified. See [Accessibility review](docs/ACCESSIBILITY_CHECKLIST.md).

v0.9.0 corrects Dock scripting terminology, adds saved-and-read-back ordinary appearance preference controls, restores native disabled control shapes across prior pages, and fixes route identity and GMT offset. Preference keys are established but not a documented macOS 27 settings API; apps may need reopening. Managed settings are not written. See [corrective audit](docs/V09_AUDIT.md).

v0.10.0 is a corrective pre-1.0 build: automatic Dock and Bluetooth loading (normal OS authorization), documented Dock row ordering, combined magnification slider, five read-only stored Dock flags, managed-Dock checks, trimmed search, per-route scroll reset, and less custom toolbar/status clutter. See [visual verification matrix](docs/V010_VISUAL_REVIEW.md). Exact matching and runtime testing remain open.

## Build

Requires macOS 15+ and Swift 6 / Xcode command-line tools. Open Package.swift in Xcode to inspect the project, or run:

```sh
bash Scripts/build-app.sh
open dist/SgnittesMetsys.app
```

The build script produces an ad-hoc signed local test app and ZIP. It is not Developer ID signed or notarized; distribution requires appropriate signing and notarization. Do not disable macOS security protections to run it.

## Status

This is a first implementation, not a pixel-perfect replica. Sidebar order and hardware-specific entries are provisional pending comparison against a real macOS 27 installation. The application uses ordinary public controls and follows the host system appearance; macOS 27-specific appearance controls have not been implemented. Actual Mac testing is required for all system writes.

See [implementation inventory](docs/INVENTORY.md) for planned verification and documentation sources.
