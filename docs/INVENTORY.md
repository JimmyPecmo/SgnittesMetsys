# Implementation inventory

Target: macOS 27 Golden Gate. Reference order is provisional and must be verified on a real machine.

| Feature | State | Verification |
| --- | --- | --- |
| Sidebar and navigation | Implemented, unverified | Compare order, icon shapes, spacing and selection with real System Settings |
| Search | Implemented, unverified | Search pane names and known subpage names |
| General / About | Read-only | Compare OS, memory, CPU count |
| General / Storage | Read-only | Compare volume capacity; not a category breakdown |
| General / Date & Time | Read-only | Compare current zone and date |
| General / Language & Region | Read-only | Compare locale |
| Wallpaper | Direct write, unverified | Select a local image, confirm, compare actual desktop; restore with Apple's settings |
| Sound | Direct write if supported, unverified | Compare output volume and mute in both apps; test unsupported device |
| Displays | Read-only | Compare screen list and logical dimensions |
| Accessibility | Read-only | Change a display option in the real app and verify reflected state |
| Wi-Fi | Read-only | Compare powered state; no SSID collection |
| Appearance | Read-only | Compare effective light/dark state |
| All other pages | Navigation only / native handoff | Implement individually using authorized public APIs |

No implementation changes security, account, parental controls, managed configuration, or authentication settings. Protected pages remain in the genuine app.

## Reference material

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

1. Successful clean compile and packaging on a hosted Mac.
2. Visual comparison on macOS 27, including sidebar grouping and per-pane layouts.
3. Improve audio device support, full search routing, live updates, and hardware-specific visibility.
4. Add additional documented APIs with a per-control support matrix and manual test steps.
