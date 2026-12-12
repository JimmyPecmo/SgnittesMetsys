# v0.9.0 corrective review

This is a corrective pass, not a claim of complete or pixel-identical implementation.

| Area | Correction | Remaining verification |
|---|---|---|
| Dock | Restore actual System Events property screen edge; keep sliders and controls visible before authorization; read back boolean and enum settings | Test on macOS 27 |
| Appearance | Accent choices, scroll bars, scroll-click and sidebar icon size use current-user preferences, checked for management and read back | Confirm native settings and application behavior after reopening |
| Dock | Four-choice titlebar action picker with stored value | Confirm Fill/Zoom/Minimize/No Action mapping on 27 |
| General | Replace generic per-row Open buttons with disabled switches, menus or actions, as appropriate | Compare all 14 subpages to actual screenshots; account/security/managed operations remain native-only |
| Displays, Wallpaper, Mouse, Trackpad, Keyboard | More native disabled control shapes | Implement only documented/safe setters; verify hardware conditional visibility |
| Navigation | Reset view identity by route so state from one subpage cannot leak to another | Verify back/forward and direct search |
| Date & Time | Correct GMT offset to numeric offset; show readable zone city label | Compare multiple locales and time zones |

References:
- https://support.apple.com/en-euro/guide/mac-help/mchlp1225/27/mac/27
- https://support.apple.com/en-mt/guide/mac-help/mchlp1119/27/mac/27
- https://github.com/JXA-userland/JXA/blob/master/packages/%40jxa/types/tools/sdefs/System%20Events.sdef
- https://developer.apple.com/documentation/corefoundation/cfpreferencesappvalueisforced
- https://developer.apple.com/documentation/corefoundation/cfpreferencessetvalue
- https://fullmetalmac.com/defaults/
- https://macos.readthedocs.io/en/v1.35.0/_modules/macos/windows.html

The Apple guide search excerpts were accessible but full pages did not load. Control geometry, exact row order, hardware-specific variants, default values and undocumented preference behavior have not been verified on macOS 27. The global preference keys are community-documented, not an Apple System Settings API. No changes to managed or protected controls. Unknown values stay visibly unavailable. Test by recording previous values, editing one preference, checking actual native System Settings and restoring the previous value. No automatic preference writes on page load.
