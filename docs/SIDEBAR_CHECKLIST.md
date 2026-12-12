# macOS 27 sidebar — ordered development checklist

Review each pane top-to-bottom. A pass does not mean pixel-perfect or runtime verified. Compare on macOS 27 with original screenshots at matching window size, appearance and hardware. Keep existing features working. Never collect authentication details or change protected or managed settings.

| # | Pane | First-pass status |
|---|---|---|
| 1 | Apple Account | v0.6 layout overview; genuine app handles account and sign-in |
| 2 | Wi-Fi | v0.6 grouped layout, live read-only radio/link info; native handoff for connection and configuration |
| 3 | Bluetooth | v0.6 grouped layout, authorized adapter state; no scanning or pairing |
| 4 | Network | v0.6 configured service list and enabled state, not connection status; native handoff |
| 5 | VPN | v0.6 overview; genuine app handles configuration |
| 6 | Battery | v0.6 charge/time/power status; history not implemented; native options |
| 7 | General | v0.7 first pass across all fourteen subpages; see GENERAL_CHECKLIST.md |
| 8 | Accessibility | v0.8 first pass: 23 routed pages; control shapes, caption preference and read-only state; visual verification pending |
| 9 | Appearance | Next ordered review after corrective pass |
| 10 | Desktop & Dock | Pending ordered review |
| 11 | Displays | Pending ordered review |
| 12 | Menu Bar | Pending ordered review |
| 13 | Siri | Pending ordered review |
| 14 | Spotlight | Pending ordered review |
| 15 | Wallpaper | Pending ordered review |
| 16 | Notifications | Pending ordered review |
| 17 | Sound | Pending ordered review |
| 18 | Focus | Pending ordered review |
| 19 | Screen Time | Native management only |
| 20 | Lock Screen | Pending ordered review; protected settings native only |
| 21 | Privacy & Security | Native management only |
| 22 | Touch ID & Password | Native management only |
| 23 | Users & Groups | Pending ordered review; protected settings native only |
| 24 | Game Center | Pending ordered review |
| 25 | iCloud | Native management only |
| 26 | Internet Accounts | Native management only |
| 27 | Wallet & Apple Pay | Native management only |
| 28 | Keyboard | Pending ordered review |
| 29 | Mouse | Pending ordered review |
| 30 | Trackpad | Pending ordered review |
| 31 | Printers & Scanners | Pending ordered review |

References:
- https://512pixels.net/projects/aqua-screenshot-library/macos-27-golden-gate/ (category order)
- https://support.apple.com/en-mide/guide/mac-help/mh11935/27/mac/27 (Wi-Fi)
- https://support.apple.com/en-za/guide/mac-help/blth8111/27/mac/27 (Bluetooth)
- https://support.apple.com/en-mide/guide/mac-help/mchlee7b367f/27/mac/27 (Network)
- https://support.apple.com/en-tm/guide/mac-help/mchlp1579/27/mac/27 (VPN)
- https://support.apple.com/en-euro/guide/mac-help/mchlfc3b7879/27/mac/27 (Battery)

Runtime verification: test read-only status on Wi-Fi on/off, Bluetooth denied/allowed, battery/desktop hardware and network service list. Account/VPN pages must never solicit credentials or change system settings. Compare layout against original, including rows, icon colors, group spacing and scroll behavior. All handoff buttons launch the genuine app; direct pane routing is not guaranteed.
