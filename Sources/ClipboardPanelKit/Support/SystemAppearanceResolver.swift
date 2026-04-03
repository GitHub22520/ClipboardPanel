import AppKit
import Foundation

public enum SystemAppearanceResolver {
    public static func currentAppearance() -> NSAppearance {
        let isDarkMode = UserDefaults.standard.string(forKey: "AppleInterfaceStyle") == "Dark"
        let appearanceName: NSAppearance.Name = isDarkMode ? .darkAqua : .aqua
        return NSAppearance(named: appearanceName) ?? NSAppearance(named: .aqua) ?? NSAppearance()
    }
}
