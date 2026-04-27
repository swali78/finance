import SwiftUI

enum Theme {
    enum Palette {
        static let background  = Color(red: 0.00, green: 0.00, blue: 0.00)
        static let surface     = Color(red: 0.04, green: 0.04, blue: 0.04)
        static let surfaceHi   = Color(red: 0.07, green: 0.07, blue: 0.07)
        static let hairline    = Color(red: 0.12, green: 0.12, blue: 0.12)
        static let textPrimary = Color.white
        static let textMuted   = Color(red: 0.58, green: 0.58, blue: 0.58)
        static let textDim     = Color(red: 0.38, green: 0.38, blue: 0.38)
        static let accent      = Color(red: 0.18, green: 0.87, blue: 0.55)
        static let income      = Color(red: 0.18, green: 0.87, blue: 0.55)
        static let expense     = Color(red: 0.95, green: 0.35, blue: 0.38)
        static let up          = Color(red: 0.18, green: 0.87, blue: 0.55)
        static let down        = Color(red: 0.95, green: 0.35, blue: 0.38)
        static let danger      = Color(red: 0.95, green: 0.30, blue: 0.30)
    }

    enum Spacing {
        static let xs: CGFloat = 4
        static let s:  CGFloat = 8
        static let m:  CGFloat = 12
        static let l:  CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
    }

    enum Radius {
        static let s: CGFloat = 2
        static let m: CGFloat = 4
        static let l: CGFloat = 8
    }
}

extension View {
    func fillScreen() -> some View {
        background(Theme.Palette.background.ignoresSafeArea())
    }

    func cardStyle() -> some View {
        padding(Theme.Spacing.l)
            .background(Theme.Palette.surface)
            .overlay(
                Rectangle().stroke(Theme.Palette.hairline, lineWidth: 0.5)
            )
    }
}
