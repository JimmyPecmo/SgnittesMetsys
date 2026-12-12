# General: v0.7 ordered review

The Golden Gate screenshot library confirms General is the seventh sidebar category. The subpage layouts use Apple documentation, with independently drawn symbols and native SwiftUI rows. Exact control geometry and hardware-dependent visibility still require screenshots from a real macOS 27 installation. Native handoffs launch Apple's genuine app, not necessarily the exact pane.

| Subpage | Implemented in v0.7 | Outstanding |
|---|---|---|
| About | Host name, chip/model where exposed, memory, OS/build, displays, disk, System Report button | Exact hardware illustration and warranty details |
| Software Update | Installed OS version, native handoff | Availability, automatic/beta update management |
| Storage | Capacity, used/free bar, all volumes sheet, Finder action | Category breakdown and optimization |
| AppleCare & Warranty | Dedicated overview | Coverage and purchases native only |
| AirDrop & Continuity | Grouped rows | Device discovery and receiver preferences native only |
| AutoFill & Passwords | Dedicated rows | Password and account controls native only |
| Date & Time | Live clock, current zone and offset | System clock changes native only |
| Language & Region | Preferred languages, region, calendar, measurements, weekday, format examples | Language and format writes |
| Login Items & Extensions | Grouped rows | Full login-item inventory and changes |
| Sharing | Real computer name/hostname, service rows | Service status and configuration |
| Startup Disk | Current system volume and installed OS | Startup changes native only |
| Time Machine | Backup disk and options layout | Backup status/configuration native only |
| Transfer or Reset | Dedicated migration/reset rows | Native only |
| Device Management | Profile overview | Managed settings native only |

Sources:
- https://512pixels.net/projects/aqua-screenshot-library/macos-27-golden-gate/
- https://support.apple.com/en-euro/guide/mac-help/welcome/27/mac/27
- https://support.apple.com/en-us/108382
- https://support.apple.com/guide/mac-help/change-storage-settings-mchl3d437fbc/mac
- https://support.apple.com/en-gb/guide/mac-help/mchl6a407f99/26/mac/26 (prior version fallback; layout needs 27 comparison)
- https://support.apple.com/en-tm/guide/mac-help/mchlp1124/mac
- https://support.apple.com/ml-in/guide/mac-help/intl163/27/mac/27
- https://support.apple.com/en-euro/guide/mac-help/mtusr003/27/mac/27
- https://support.apple.com/en-lamr/guide/mac-help/mchlp2322/mac
- https://support.apple.com/en-za/guide/mac-help/mchl316386f7/27/mac/27
- https://support.apple.com/en-euro/guide/mac-help/mh14037/27/mac/27

Test every row against Apple System Settings. Check navigation, search, back/forward, light/dark appearance, external volumes, and localized formats. Verify no protected settings are changed or credentials requested. First-pass status is not completion.
