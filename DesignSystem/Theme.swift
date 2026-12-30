import SwiftUI

public enum HBTheme {
    // Deep OLED blacks & graphite surfaces
    public static let oledBlack = Color(red: 0.024, green: 0.027, blue: 0.047)
    public static let obsidian = Color(red: 0.055, green: 0.063, blue: 0.094)
    public static let graphite = Color(red: 0.094, green: 0.106, blue: 0.149)
    public static let graphiteElevated = Color(red: 0.133, green: 0.149, blue: 0.204)
    public static let subtleBorder = Color.white.opacity(0.09)

    // Signature HIGH BUDDY accents
    public static let violet = Color(red: 0.545, green: 0.361, blue: 0.965)      // #8B5CF6
    public static let purple = Color(red: 0.659, green: 0.333, blue: 0.969)      // #A855F7
    public static let emerald = Color(red: 0.063, green: 0.725, blue: 0.506)     // #10B981
    public static let cyan = Color(red: 0.024, green: 0.714, blue: 0.831)        // #06B6D4
    public static let amber = Color(red: 0.961, green: 0.620, blue: 0.043)       // #F59E0B
    public static let coral = Color(red: 0.957, green: 0.247, blue: 0.369)       // #F43F5E

    public static func primaryAccent(for palette: AccentPalette) -> Color {
        switch palette {
        case .auroraViolet: return violet
        case .emeraldPulse: return emerald
        case .cyanNebula: return cyan
        case .twilightPrism: return purple
        }
    }

    public static func secondaryAccent(for palette: AccentPalette) -> Color {
        switch palette {
        case .auroraViolet: return cyan
        case .emeraldPulse: return cyan
        case .cyanNebula: return violet
        case .twilightPrism: return emerald
        }
    }

    public static func accentGradient(for palette: AccentPalette) -> LinearGradient {
        LinearGradient(
            colors: [primaryAccent(for: palette), secondaryAccent(for: palette)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    public static func background(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? oledBlack : Color(red: 0.955, green: 0.960, blue: 0.980)
    }

    public static func surface(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? graphite : Color.white
    }

    public static func elevatedSurface(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? graphiteElevated : Color(red: 0.975, green: 0.978, blue: 0.992)
    }

    public static func cardStroke(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? Color.white.opacity(0.10) : Color.black.opacity(0.07)
    }

    public static func primaryText(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? .white : Color(red: 0.07, green: 0.08, blue: 0.12)
    }

    public static func secondaryText(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? Color.white.opacity(0.68) : Color(red: 0.34, green: 0.37, blue: 0.45)
    }

    public static func color(fromHex hex: String) -> Color {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        return Color(red: r, green: g, blue: b)
    }
}
