# v0.10.0 visual review and release gate

Reference inventory: https://512pixels.net/projects/aqua-screenshot-library/macos-27-golden-gate/ lists all 31 top-level panes in the same order as the current sidebar. That is evidence for ordering, not proof of identical layouts. Apple’s macOS 27 guide: https://support.apple.com/en-euro/guide/mac-help/welcome/27/mac .

## This release
- Desktop & Dock: https://mac.install.guide/mac-setup/dock (Golden Gate screenshot and ordered list); https://support.apple.com/en-mt/guide/mac-help/mchlp1119/27/mac/27 (search excerpt; full page could not be fetched); https://github.com/JXA-userland/JXA/blob/master/packages/%40jxa/types/tools/sdefs/System%20Events.sdef (scripting properties).
- Bluetooth: https://support.apple.com/en-hk/guide/mac-help/blth8111/27/mac/27 (feature documentation, not exact screenshot).
- Appearance: https://support.apple.com/en-lamr/guide/macbook-pro/apda66a73c14/2026/mac/27 (appearance options).
- Initial status loads on opening rather than manual read buttons. Authorization is OS-controlled. Dock reads five stored flags, which may be missing or stale; disabled means unavailable to edit.

## Per-pane release gates
| Pane | v0.10 status | Required before visual completion |
|---|---|---|
| Apple Account | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Wi-Fi | Status control shape revised | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Bluetooth | Automatic read; runtime pending | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Network | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| VPN | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Battery | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| General | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Accessibility | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Appearance | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Desktop & Dock | Row sequence checked against reference; runtime pending | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Displays | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Menu Bar | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Siri | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Spotlight | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Wallpaper | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Notifications | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Sound | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Focus | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Screen Time | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Lock Screen | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Privacy & Security | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Touch ID & Password | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Users & Groups | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Game Center | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| iCloud | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Internet Accounts | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Wallet & Apple Pay | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Keyboard | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Mouse | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Trackpad | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |
| Printers & Scanners | Previous implementation retained; not visually verified | Compare actual screenshot at matching window size; audit each row and conditional visibility |

Do not release 1.0 until verified. Real app screenshots, ideally with names, account details, network names and other private information redacted, are needed for pixel-level comparison. A successful compilation does not establish that a control works. Test Dock from fresh launch, with authorization accepted and refused; compare before/after values and restore; test Bluetooth consent and denied states; verify search with whitespace and back/forward scroll. Do not ask for credentials or change protected/managed settings.
