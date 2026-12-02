import SwiftUI
import UIKit

/// Design tokens, built on the design language of my Mise app (warm cream,
/// serif titles, rounded labels, flat cards) with M's own brand on top:
/// the wave logo, black-and-white ink, and M's lavender as the one accent.
/// Every colour has a light and a dark value. Views never hard-code colours.
enum Theme {
    /// Warm cream in light mode, near-black in dark mode.
    static let background = Color(light: 0xFAF7F2, dark: 0x12110F)
    /// Cards and bubbles.
    static let surface = Color(light: 0xFFFFFF, dark: 0x1C1A18)
    /// Pills, chips and quiet fills.
    static let surfaceMuted = Color(light: 0xF2EDE5, dark: 0x262320)
    /// Text and primary buttons.
    static let ink = Color(light: 0x1D1B18, dark: 0xF5F0E9)
    /// Text and icons placed on `ink`.
    static let onInk = Color(light: 0xFAF7F2, dark: 0x12110F)
    /// Hairline borders.
    static let border = Color(light: 0xE6DFD4, dark: 0x312D29)
    /// Subtle fill (same as surfaceMuted, kept for intent).
    static let fill = surfaceMuted

    /// M's lavender, sampled from M's brand video (#C797EB → #D2A9F1).
    /// Used as a fill and accent, never for small text on light backgrounds.
    static let lavender = Color(light: 0xC99BEB, dark: 0xB683E0)
    static let lavenderTop = Color(red: 0xC7 / 255, green: 0x97 / 255, blue: 0xEB / 255)
    static let lavenderBottom = Color(red: 0xD2 / 255, green: 0xA9 / 255, blue: 0xF1 / 255)
    /// Lavender for text and small icons, dark enough to read in light mode.
    static let lavenderInk = Color(light: 0x6E3FB0, dark: 0xD7B4F5)
    /// Dark text placed on a lavender fill.
    static let onLavender = Color(light: 0x1C0F2E, dark: 0x1C0F2E)

    /// Errors. M's #FF9E8F in dark mode; a deeper coral in light mode for contrast.
    static let error = Color(light: 0xB3402E, dark: 0xFF9E8F)
    static let errorFill = Color(light: 0xB3402E, dark: 0xFF9E8F).opacity(0.10)
    /// Live / done states.
    static let live = Color(light: 0x3E8E5B, dark: 0x6CC08B)
    /// Background for something happening right now (the cook is cooking).
    static let liveSoft = Color(light: 0xE7F3EA, dark: 0x16271B)
    /// Icons placed on `live`.
    static let onLive = Color(light: 0xFFFFFF, dark: 0x0E1A12)

    /// M's black (as on tellm.co) for hero surfaces. Lifted slightly in dark
    /// mode so it still reads as a card. White text on it passes contrast.
    static let heroTop = Color(light: 0x34302B, dark: 0x302C28)
    static let heroBottom = Color(light: 0x141210, dark: 0x1C1A18)

    /// Home's top wash, like Apple Health: a lilac band at the top that fades
    /// into the page. Deep violet into black in dark mode.
    static let pageTop = Color(light: 0xDCC7F7, dark: 0x3A2463)
    static let pageBase = Color(light: 0xF6F3F9, dark: 0x000000)
    static let hero = LinearGradient(colors: [heroTop, heroBottom],
                                     startPoint: .topLeading, endPoint: .bottomTrailing)

    /// Soft pastel backgrounds for avatars and icon badges, picked by name.
    static let pastels: [(fill: Color, ink: Color)] = [
        (Color(light: 0xEFE3FB, dark: 0x2E2140), Color(light: 0x6E3FB0, dark: 0xD7B4F5)),
        (Color(light: 0xE3F1E7, dark: 0x1B2E22), Color(light: 0x2F7A4B, dark: 0x8FD6A8)),
        (Color(light: 0xFCEBDD, dark: 0x3A2618), Color(light: 0xA4521C, dark: 0xF2B488)),
        (Color(light: 0xE2EEF8, dark: 0x1A2836), Color(light: 0x2C6496, dark: 0x9CC6EC)),
    ]

    static func pastel(for name: String) -> (fill: Color, ink: Color) {
        pastels[abs(name.unicodeScalars.reduce(0) { $0 + Int($1.value) }) % pastels.count]
    }

    static let corner: CGFloat = 24
    static let cornerSmall: CGFloat = 16
}

/// Type scale: serif for titles (warm, editorial), rounded for labels.
/// All built on text styles, so everything scales with Dynamic Type.
extension Font {
    static let display = Font.system(.largeTitle, design: .serif, weight: .semibold)
    static let titleSerif = Font.system(.title2, design: .serif, weight: .semibold)
    static let headlineRounded = Font.system(.headline, design: .rounded)
    static let eyebrow = Font.system(.caption2, design: .rounded, weight: .bold)
}

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(rgb: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(red: CGFloat((rgb >> 16) & 0xFF) / 255,
                  green: CGFloat((rgb >> 8) & 0xFF) / 255,
                  blue: CGFloat(rgb & 0xFF) / 255,
                  alpha: 1)
    }
}

extension Int {
    /// ₹1,234 style, no decimals.
    var rupees: String {
        "₹" + formatted(.number.locale(Locale(identifier: "en_IN")))
    }
}
