# Implementation inventory

Target: macOS 27 Golden Gate. Reference order is provisional and must be verified on a real machine.

| Feature | State | Verification |
| --- | --- | --- |
| Sidebar and navigation | Implemented, unverified | Compare order, icon shapes, spacing and selection with real System Settings |
| Search | Direct subpage routing, unverified | Search pane names and known subpage names |
| General / About | Read-only | Compare OS, memory, CPU count |
| General / Storage | Read-only | Compare volume capacity; not a category breakdown |
| General / Date & Time | Read-only | Compare current zone and date |
| General / Language & Region | Read-only | Compare locale |
| Wallpaper | Direct write, unverified | Select a local image, confirm, compare actual desktop; restore with Apple's settings |
| Sound | Direct write if supported, unverified | Compare output volume and mute in both apps; test unsupported device |
| Displays | Read-only | Compare screen list and logical dimensions |
| Accessibility | Read-only | Change a display option in the real app and verify reflected state |
| Wi-Fi | Read-only | Compare powered state; no SSID collection |
| Appearance | Light/dark write via System Events, unverified | Explicitly select Light or Dark; verify actual appearance |
| Desktop & Dock | Five preference controls via System Events, unverified | Read Dock settings; test size, magnification, magnification size, auto-hide and animation; restore prior values |
| Battery | Read-only | Verify charge and charging state |
| Network | Read-only | Verify interface inventory |
| Printers & Scanners | Read-only | Compare configured printer list |
| Keyboard | Read-only | Compare repeat timing |
| All other pages | Navigation only / native handoff | Implement individually using authorized public APIs |

No implementation changes security, account, parental controls, managed configuration, or authentication settings. Protected pages remain in the genuine app.

## Reference material

- https://support.apple.com/en-mt/guide/mac-help/mchlp1119/27/mac/27
- https://macosxautomation.com/applescript/features/system-prefs.html
- https://developer.apple.com/documentation/foundation/nsapplescript
- https://developer.apple.com/documentation/iokit/iopowersources_h

- https://www.apple.com/os/macos/
- https://support.apple.com/en-us/guide/mac-help/mh15217/mac
- https://support.apple.com/en-us/guide/mac-help/mchl8d10839d/mac
- https://support.apple.com/en-mt/guide/mac-help/mchlp1119/27/mac/27
- https://support.apple.com/en-ie/guide/mac-help/mchl4af84660/27/mac/27
- https://geekschalk.com/macos-system-settings/
- https://developer.apple.com/documentation/appkit/nsworkspace
- https://developer.apple.com/documentation/coreaudio
- https://developer.apple.com/documentation/corewlan

## Next milestones

1. v0.1.0 successfully compiled and packaged on a hosted Mac; v0.2.0 compilation pending.
2. Visual comparison on macOS 27, including sidebar grouping and per-pane layouts.
3. Improve audio device support, full search routing, live updates, and hardware-specific visibility.
4. Add additional documented APIs with a per-control support matrix and manual test steps.

## v0.3 visual references and limitations

- https://512pixels.net/projects/aqua-screenshot-library/macos-27-golden-gate/ — reference sidebar order and pane inventory (hardware/account dependent).
- https://support.apple.com/en-euro/guide/mac-help/mchlp1225/27/mac/27 — Appearance option sequence.
- https://www.macrumors.com/2026/06/09/macos-golden-gate-liquid-glass/ — Appearance screenshot and layout.
- https://support.apple.com/en-ie/guide/mac-help/mchlp1119/27/mac/27 — Desktop & Dock section inventory.

v0.3.0 revises General, Appearance, Desktop & Dock, and shared layout. Original thumbnail/preview drawings are not Apple screenshots. Theme and Liquid Glass options are nonfunctional and identified as such. Sidebar group breaks and account-dependent rows require physical Mac comparison. Other panes still use preliminary layouts.

## v0.4.0 functionality pass

| Control | Status |
| --- | --- |
| Sound / Output device | Core Audio selection, runtime unverified |
| Sound / Input device | Core Audio selection, runtime unverified; no capture |
| Sound / Effects output | Core Audio selection, runtime unverified |
| Sound / Input volume | Master input gain when supported, runtime unverified |
| Dock / Position | System Events, conditional on available dictionary and authorization |
| Dock / Minimize animation | System Events, conditional on available dictionary and authorization |
| Appearance / Scroll bars | Effective NSScroller style read-only, not the stored three-way preference |

References: https://developer.apple.com/documentation/coreaudio/kaudiohardwarepropertydevices ; https://support.apple.com/en-ie/guide/mac-help/mchlp1119/27/mac/27 . Other unsupported controls remain explicitly labeled. No changes to parental, account, privacy, security or managed settings.

## v0.5.0 coverage

- Wallpaper: per-connected-display selection (not all Spaces), four static image positioning modes, session photo list, eight preset colors and custom color; generated color PNGs are stored locally in the app’s Application Support directory. No downloads, dynamic aerials or screen-saver changes.
- Appearance: experimental highlight color and scroll-click behavior via fixed System Events commands; errors reported when dictionary or authorization unavailable.
- Dock: corrected location property; legacy titlebar minimize setting only. No generalized preference writes.
- Displays: selected display, main/other status, logical and pixel dimensions, refresh rate and color profile (read-only).
- Accessibility: grouped index and two additional read-only display preferences. Mouse and Trackpad have layout-only rows.
- Keyboard, Printers, Language & Region and Date & Time: expanded read-only information. Printer add button opens genuine System Settings.
- Search: input audio tab and existing subpages route directly.

References: https://support.apple.com/en-tm/guide/mac-help/mchlp1103/27/mac/27 ; https://support.apple.com/en-ie/guide/mac-help/mh40768/27/mac/27 ; https://support.apple.com/en-ie/guide/mac-help/prtct004/27/mac/27 ; https://support.apple.com/en-hk/guide/mac-help/kbdm162/27/mac/27 ; https://support.apple.com/en-euro/guide/mac-help/mchlp1400/27/mac/27 ; https://developer.apple.com/documentation/appkit/nsworkspace/desktopimageoptionkey ; https://macosxautomation.com/applescript/features/system-prefs.html . Layouts are documentation-based approximations, not verified screenshots. All new writes require real Mac testing.

## v0.6.0 — ordered review, first six panes

See [sidebar checklist](SIDEBAR_CHECKLIST.md). First pass: Apple Account, Wi-Fi, Bluetooth, Network, VPN, Battery. Reference-based layout revisions are not pixel-tested; native handoffs open the actual System Settings application rather than attempting privileged changes. Wi-Fi link metrics, Bluetooth status, enabled network services, low power mode state and battery time estimates are read-only. No fabricated historical graphs. Existing settings below Battery are retained.

## v0.7.0 — General review

All fourteen existing General entries now route to dedicated views. Read-only hardware, OS/build, memory, displays, volume usage, installed version, date/time, region/format examples, computer name, local hostname and current startup volume are populated from the host. All Volumes sheet and System Report launch are functional. Remaining controls are explicitly marked as native handoffs; no changes to account, password, security, backup, startup or device management settings. No simulated update or backup state. See [General checklist](GENERAL_CHECKLIST.md). Layout is reference-based, not pixel-verified; real Mac tests pending.

## v0.8.0 — Accessibility

23 routed submenus based on Apple’s published category inventory. Actual switches, menus, sliders, checkboxes and buttons are rendered disabled where unavailable, rather than replacing individual settings with generic native-app links. Display and Motion use live read-only NSWorkspace values; caption preference is writable via MediaAccessibility, read back after change. VoiceOver Utility launch is implemented. Some sources were inaccessible, and secondary option lists, grouping, conditional visibility and geometry remain approximate. No microphone, screen, input capture, UI scripting, or security changes. See [Accessibility checklist](ACCESSIBILITY_CHECKLIST.md).

## v0.9.0 corrective pass

Five ordinary current-user preference controls (scroll visibility/click, sidebar size, accent color, titlebar double-click) use a fixed allowlist, management checks and saved-value readback. No privileged writes, arbitrary preference keys, process restarts or permission bypass. Dock `screen edge` terminology corrected; controls remain visible when unavailable. Previously generic rows in General, Appearance, Dock, Wallpaper, Displays, Keyboard, Mouse and Trackpad now use native disabled controls as appropriate. Route identity and actual GMT offset corrected. Exact physical UI comparison, unknown preferences and later sidebar panes remain outstanding. See V09_AUDIT.md.

## v0.10.0 stabilization

Automatic initial Dock and Bluetooth reads with genuine macOS consent if required; no separate read buttons. Dock row order and control labels revised using a Golden Gate reference. Read-only stored Dock flags are displayed where available, not written. Management checks precede Dock edits; no restart or bypass. Navigation scroll resets and search trims whitespace. No claim of complete visual fidelity. See V010_VISUAL_REVIEW.md.
