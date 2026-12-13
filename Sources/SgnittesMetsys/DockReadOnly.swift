import SwiftUI
import CoreFoundation

// Read only the fixed ordinary Dock options; never manipulate managed values or
// terminate the Dock. These flags may not exist on all macOS versions.
enum DockReadOnly {
    static let domain = "com.apple.dock" as CFString
    static let keys = ["minimize-to-application", "show-process-indicators", "show-recents", "mru-spaces", "expose-group-by-app"]

    static func read(_ key: String) -> Bool? {
        guard keys.contains(key) else { return nil }
        _ = CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        return (CFPreferencesCopyAppValue(key as CFString, domain) as? NSNumber)?.boolValue
    }

    static func managed(_ scriptProperty: String) -> Bool {
        let map = ["dock size": ("tilesize", "size-immutable"),
                   "magnification": ("magnification", "magnify-immutable"),
                   "magnification size": ("largesize", "magnify-immutable"),
                   "autohide": ("autohide", "autohide-immutable"),
                   "animate": ("launchanim", "launchanim-immutable"),
                   "screen edge": ("orientation", "position-immutable"),
                   "minimize effect": ("mineffect", "mineffect-immutable")]
        guard let (key, immutable) = map[scriptProperty] else { return true }
        return CFPreferencesAppValueIsForced(key as CFString, domain)
            || ((CFPreferencesCopyAppValue(immutable as CFString, domain) as? NSNumber)?.boolValue == true)
    }
}
struct DockStoredSwitch: View {
    let label: String
    let key: String
    var body: some View {
        TimelineView(.periodic(from: .now, by: 3)) { _ in
            let actual = DockReadOnly.read(key)
            Toggle(label, isOn: .constant(actual ?? false)).toggleStyle(.switch).disabled(true)
                .help(actual == nil ? "Stored state unavailable" : "Stored state; system-wide editing is unavailable")
        }
    }
}
