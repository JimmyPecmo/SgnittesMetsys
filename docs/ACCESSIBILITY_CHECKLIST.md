# Accessibility — v0.8 review

Status: documentation-based first pass, not pixel-perfect. Source availability: Apple’s Accessibility index loaded; detailed search results confirmed some options, but multiple linked pages failed to open. The screenshot library lists the Accessibility index, not screenshots of every submenu. The table below records evidence and remaining gaps; don't claim exact layouts before visual comparison. Hardware-specific pages are included rather than silently omitted.

| Pane | Reference | Verification |
|---|---|---|
| VoiceOver | https://support.apple.com/guide/mac-help/change-voiceover-settings-for-accessibility-mh40578/mac | Training and Utility controls documented; geometry pending |
| Zoom | https://support.apple.com/en-euro/guide/mac-help/mh40579/27/mac/27 | Keyboard zoom confirmed; remaining details approximate |
| Hover Text | Apple Accessibility index | Approximate; detailed source unavailable |
| Display | Apple Accessibility index; https://www.idownloadblog.com/2026/09/24/show-borders-ios-macos/ | Show Borders confirmed; exact order pending |
| Motion | https://support.apple.com/en-euro/guide/mac-help/mchlc03f57a1/27/mac/27 | Animation and cursor controls confirmed; geometry pending |
| Read & Speak | https://support.apple.com/en-my/guide/mac-help/spch638/mac | System speech language confirmed; remaining rows approximate |
| Audio Descriptions | Apple Accessibility index | Approximate |
| Hearing Devices | Apple Accessibility index | Hardware-dependent; approximate |
| Audio | Apple Accessibility index | Approximate |
| RTT | Apple Accessibility index | Conditional; approximate |
| Captions | https://support.apple.com/en-kw/guide/mac-help/mh43180/27/mac/27 | Style list and SDH confirmed; preview/style editor pending |
| Live Captions | Apple Accessibility index | Approximate |
| Name Recognition | Apple Accessibility index | Approximate |
| Voice Control | https://support.apple.com/en-euro/guide/mac-help/mchl9899c8a5/27/mac/27 | Overlay and commands documented; exact order pending |
| Keyboard | https://support.apple.com/en-in/guide/mac-help/mchlae61a6de/mac | Full Keyboard Access, Sticky Keys, Slow Keys, Accessibility Keyboard confirmed |
| Pointer Control | https://support.apple.com/en-ie/guide/mac-help/unac899/27/mac/27 | Double-click speed confirmed; geometry pending |
| Switch Control | https://support.apple.com/en-sg/guide/mac-help/mh43181/27/mac/27 | Timing documented; tab and row arrangement approximate |
| Touch | Apple Accessibility index | Hardware-dependent; approximate |
| Live Speech | https://support.apple.com/en-bh/guide/mac-help/mchl4876c66a/mac | Voice confirmed; remaining rows approximate |
| Personal Voice | Apple Accessibility index | Approximate; no voice recording |
| Vocal Shortcuts | https://support.apple.com/en-tm/guide/mac-help/mchlf4548bb6/27/mac/27 | Feature confirmed; controls approximate |
| Siri | Apple Accessibility index | Atypical speech confirmed |
| Shortcut | Apple Accessibility index | Feature selection confirmed; exact list pending |

Primary index: https://support.apple.com/en-kg/guide/mac-help/mchlp1400/mac
Screenshot archive: https://512pixels.net/projects/aqua-screenshot-library/macos-27-golden-gate/
Caption API: https://developer.apple.com/documentation/mediaaccessibility/captions

Functional checks: toggle Prefer closed captions and SDH and compare actual Apple preference; restore initial setting. Test display state after changing preferences in native app. Open VoiceOver Utility. Test navigation/search across all 23 pages. Gray controls with unknown values are illustrative, not stored settings. No changes to security or permissions. Check actual macOS 27 screenshots before marking rows visually verified.
