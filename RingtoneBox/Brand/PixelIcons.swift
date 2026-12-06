import SwiftUI

/// 12x12 pixel icons drawn with `PixelSpriteView`. "k" is ink, "a" and "b" are per-icon accents.
enum PixelIcon: CaseIterable {
    case note, folder, play, pause, prev, next
    case doubleBack, doubleForward, singleBack, singleForward
    case sparkle, sliders, bell, copy, check, warning, question, share, heart, back, shield, info

    private func mirrored(_ rows: [String]) -> [String] { rows.map { String($0.reversed()) } }

    var grid: [String] {
        switch self {
        case .note: return [
            "......kkkk..", "......kkkkk.", "......k...kk", "......k....k", "......k.....", "......k.....",
            "......k.....", "...kkkk.....", "..kaaaak....", "..kaaaak....", "..kaaaak....", "...kkkk....."]
        case .folder: return [
            "............", ".kkkkk......", "kaaaaak.....", "kkkkkkkkkkk.", "kbbbbbbbbbk.", "kbbbbbbbbbk.",
            "kbbbbbbbbbk.", "kbbbbbbbbbk.", "kbbbbbbbbbk.", "kkkkkkkkkkk.", "............", "............"]
        case .play: return [
            "............", "..kk........", "..kkkk......", "..kakkkk....", "..kaaakkkk..", "..kaaaaakkk.",
            "..kaaaaakkk.", "..kaaakkkk..", "..kakkkk....", "..kkkk......", "..kk........", "............"]
        case .pause: return [
            "............", "..kkk..kkk..", "..kak..kak..", "..kak..kak..", "..kak..kak..", "..kak..kak..",
            "..kak..kak..", "..kak..kak..", "..kak..kak..", "..kak..kak..", "..kkk..kkk..", "............"]
        case .prev: return [
            "............", "............", ".k......k...", ".k.....kk...", ".k....kak...", ".k...kaak...",
            ".k...kaak...", ".k....kak...", ".k.....kk...", ".k......k...", "............", "............"]
        case .next: return mirrored(PixelIcon.prev.grid)
        case .doubleBack: return [
            "............", "............", "....k....k..", "...kk...kk..", "..kak..kak..", ".kaak.kaak..",
            ".kaak.kaak..", "..kak..kak..", "...kk...kk..", "....k....k..", "............", "............"]
        case .doubleForward: return mirrored(PixelIcon.doubleBack.grid)
        case .singleBack: return [
            "............", "............", "......kk....", ".....kak....", "....kaak....", "...kaaak....",
            "...kaaak....", "....kaak....", ".....kak....", "......kk....", "............", "............"]
        case .singleForward: return mirrored(PixelIcon.singleBack.grid)
        case .sparkle: return [
            ".....kk.....", "....kaak....", "....kaak....", "kkkkkaakkkkk", "kaaaaaaaaaak", "kaaaaaaaaaak",
            "kkkkkaakkkkk", "....kaak....", "....kaak....", ".....kk.....", "............", "............"]
        case .sliders: return [
            "............", "..kkk.......", "kkkakkkkkkkk", "..kkk.......", "............", "........kkk.",
            "kkkkkkkkkakk", "........kkk.", "............", "....kkk.....", "kkkkkakkkkkk", "....kkk....."]
        case .bell: return [
            ".....kk.....", "....kaak....", "...kaaaak...", "...kaaaak...", "...kaaaak...", "..kaaaaaak..",
            "..kaaaaaak..", ".kaaaaaaaak.", ".kkkkkkkkkk.", "....kbbk....", ".....kk.....", "............"]
        case .copy: return [
            "............", "kkkkkkk.....", "kaaaaak.....", "kaaakkkkkkk.", "kaaakbbbbbk.", "kaaakbbbbbk.",
            "kkkkkbbbbbk.", "....kbbbbbk.", "....kbbbbbk.", "....kkkkkkk.", "............", "............"]
        case .check: return [
            "............", "............", ".........kk.", "........kak.", ".......kak..", "k.....kak...",
            "kk...kak....", "kak.kak.....", ".kakak......", "..kak.......", "...k........", "............"]
        case .warning: return [
            "............", ".....kk.....", "....kkkk....", "...kakkak...", "..kaakkaak..", ".kaaakkaaak.",
            "kaaaakkaaaak", "kaaaaaaaaaak", "kaaaakkaaaak", "kkkkkkkkkkkk", "............", "............"]
        case .question: return [
            "...kkkkkk...", "..kaaaaaak..", ".kaaakkaaak.", ".kaakaakaak.", ".kaaaaakaak.", ".kaaaakaaak.",
            ".kaaaakaaak.", ".kaaaaaaaak.", ".kaaaakaaak.", "..kaaaaaak..", "...kkkkkk...", "............"]
        case .share: return [
            ".....kk.....", "....kaak....", "...kaaaak...", "....kaak....", "....kaak....", "kk..kaak..kk",
            "kb........bk", "kb........bk", "kb........bk", "kkkkkkkkkkkk", "............", "............"]
        case .heart: return [
            "............", "..kkk..kkk..", ".kaaakkaaak.", "kabaaaaaaaak", "kaaaaaaaaaak", ".kaaaaaaaak.",
            "..kaaaaaak..", "...kaaaak...", "....kaak....", ".....kk.....", "............", "............"]
        case .back: return [
            "............", "............", "....kk......", "...kak......", "..kaak......", ".kaaakkkkkk.",
            "kaaaaaaaaak.", ".kaaakkkkkk.", "..kaak......", "...kak......", "....kk......", "............"]
        case .shield: return [
            "..kkkkkkkk..", ".kaaaaaaaak.", ".kaaaaaabak.", ".kaabaabaak.", ".kaaabbaaak.", "..kaaaaaak..",
            "...kaaaak...", "....kaak....", ".....kk.....", "............", "............", "............"]
        case .info: return [
            "...kkkkkk...", "..kaaaaaak..", ".kaaakkaaak.", ".kaaaaaaaak.", ".kaaakkaaak.", ".kaaakkaaak.",
            ".kaaakkaaak.", ".kaaakkaaak.", ".kaaaaaaaak.", "..kaaaaaak..", "...kkkkkk...", "............"]
        }
    }

    var accent: (Color, Color) {
        switch self {
        case .note: (Palette.orange, Palette.orange)
        case .folder: (Color(hex: 0xFFC94D), Color(hex: 0xFFE08A))
        case .play, .pause, .prev, .next: (Palette.orange, Palette.orange)
        case .doubleBack, .doubleForward, .singleBack, .singleForward: (Color(hex: 0x5AB0FF), Color(hex: 0x5AB0FF))
        case .sparkle: (Color(hex: 0xFFD84D), Color(hex: 0xFFD84D))
        case .sliders: (Palette.orange, Palette.orange)
        case .bell: (Color(hex: 0xFFC94D), Color(hex: 0xFF8A1F))
        case .copy: (Color(hex: 0xA9D8FF), Color(hex: 0xFFFFFF))
        case .check: (Palette.shieldGreen, Palette.shieldGreen)
        case .warning: (Color(hex: 0xFFC94D), Color(hex: 0xFFC94D))
        case .question: (Color(hex: 0xC9B6FF), Color(hex: 0xC9B6FF))
        case .share: (Color(hex: 0x5AB0FF), Color(hex: 0xA9D8FF))
        case .heart: (Color(hex: 0xFF6FA5), Color(hex: 0xFFFFFF))
        case .back: (Color(hex: 0x5AB0FF), Color(hex: 0x5AB0FF))
        case .shield: (Palette.shieldGreen, Color(hex: 0xFFFFFF))
        case .info: (Color(hex: 0xA9D8FF), Color(hex: 0xA9D8FF))
        }
    }
}

/// Decorative pixel icon; buttons keep their text labels for VoiceOver.
struct PixelIconView: View {
    let icon: PixelIcon
    var size: CGFloat = 24

    var body: some View {
        let (a, b) = icon.accent
        PixelSpriteView(grid: icon.grid,
                        palette: ["k": Color(hex: 0x1E1E28), "a": a, "b": b],
                        pixelSize: size / 12)
            .accessibilityHidden(true)
    }
}

/// Button label: pixel icon on the left, text on the right.
struct PixelLabel: View {
    let title: String
    let icon: PixelIcon
    var size: CGFloat = 24

    init(_ title: String, icon: PixelIcon, size: CGFloat = 24) {
        self.title = title; self.icon = icon; self.size = size
    }

    var body: some View {
        HStack(spacing: 8) {
            PixelIconView(icon: icon, size: size)
            Text(title)
        }
    }
}
