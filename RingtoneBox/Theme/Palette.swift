import SwiftUI

extension Color {
    /// Creates a colour from a 0xRRGGBB value.
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

/// B2ND colour tokens.
enum Palette {
    static let sky = Color(hex: 0xBFE3FF)
    static let lavender = Color(hex: 0xE3D5FF)
    static let pink = Color(hex: 0xFFD6E8)
    static let peach = Color(hex: 0xFFE3CC)

    static let orange = Color(hex: 0xFF8A1F)
    static let orangeDeep = Color(hex: 0xE06A00)
    static let barPink = Color(hex: 0xF4B6C2)
    static let mint = Color(hex: 0xD8F5E1)
    static let shieldGreen = Color(hex: 0x2BA866)

    static let primaryFill = Color(hex: 0xA9D8FF)
    static let exportStart = Color(hex: 0xFFB088)
    static let exportEnd = Color(hex: 0xFF7F7F)
    /// Dark label colour used on the light button fills.
    static let ink = Color(hex: 0x1C1C1E)

    static let wordmarkGradient = LinearGradient(
        colors: [Color(hex: 0x3CCB7F), Color(hex: 0x4A90E2), Color(hex: 0x8A5CF6)],
        startPoint: .leading, endPoint: .trailing)
}
