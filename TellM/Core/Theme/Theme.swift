import SwiftUI

/// Design tokens, built on the design language of my Mise app (warm cream,
/// serif titles, rounded labels, flat cards) with M's own brand on top:
/// the wave logo, black-and-white ink, and M's lavender as the one accent.
///
/// Colours live in `Assets.xcassets/Theme` as Color Sets, each with a light
/// and a dark value; Xcode generates the type-safe names used here
/// (`Color(.ink)`). This file gives them the names the app uses, plus what an
/// asset catalog can't hold: gradients, radii and fonts.
/// Views never hard-code colours.
enum Theme {
    /// Warm cream in light mode, near-black in dark mode.
    static let background = Color(.background)
    /// Cards and bubbles.
    static let surface = Color(.surface)
    /// Pills, chips and quiet fills.
    static let surfaceMuted = Color(.surfaceMuted)
    /// Text and primary buttons.
    static let ink = Color(.ink)
    /// Text and icons placed on `ink`.
    static let onInk = Color(.onInk)
    /// Hairline borders.
    static let border = Color(.border)
    /// Subtle fill (same as surfaceMuted, kept for intent).
    static let fill = surfaceMuted

    /// M's lavender, sampled from M's brand video (#C797EB → #D2A9F1).
    /// Used as a fill and accent, never for small text on light backgrounds.
    static let lavender = Color(.lavender)
    static let lavenderTop = Color(.lavenderTop)
    static let lavenderBottom = Color(.lavenderBottom)
    /// Lavender for text and small icons, dark enough to read in light mode.
    static let lavenderInk = Color(.lavenderInk)
    /// Dark text placed on a lavender fill.
    static let onLavender = Color(.onLavender)

    /// Errors. M's #FF9E8F in dark mode; a deeper coral in light mode for contrast.
    static let error = Color(.error)
    static let errorFill = error.opacity(0.10)
    /// Live / done states.
    static let live = Color(.live)
    /// Background for something happening right now (the cook is cooking).
    static let liveSoft = Color(.liveSoft)
    /// Icons placed on `live`.
    static let onLive = Color(.onLive)

    /// M's black (as on tellm.co) for hero surfaces. Lifted slightly in dark
    /// mode so it still reads as a card. White text on it passes contrast.
    static let heroTop = Color(.heroTop)
    static let heroBottom = Color(.heroBottom)

    /// Home's top wash, like Apple Health: a lilac band at the top that fades
    /// into the page. Deep violet into black in dark mode.
    static let pageTop = Color(.pageTop)
    static let pageBase = Color(.pageBase)
    static let hero = LinearGradient(colors: [heroTop, heroBottom],
                                     startPoint: .topLeading, endPoint: .bottomTrailing)

    /// Soft pastel backgrounds for avatars and icon badges, picked by name.
    static let pastels: [(fill: Color, ink: Color)] = [
        (Color(.pastel1Fill), Color(.pastel1Ink)),
        (Color(.pastel2Fill), Color(.pastel2Ink)),
        (Color(.pastel3Fill), Color(.pastel3Ink)),
        (Color(.pastel4Fill), Color(.pastel4Ink)),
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

extension Int {
    /// ₹1,234 style, no decimals.
    var rupees: String {
        "₹" + formatted(.number.locale(Locale(identifier: "en_IN")))
    }
}
