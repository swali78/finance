import SwiftUI

enum FFFont {
    static func display(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    static func ui(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
}

struct MicroLabel: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(FFFont.mono(10, weight: .medium))
            .tracking(1.6)
            .foregroundStyle(Theme.Palette.textMuted)
            .textCase(.uppercase)
    }
}

struct SectionTitleModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(FFFont.ui(13, weight: .semibold))
            .tracking(0.4)
            .foregroundStyle(Theme.Palette.textPrimary)
            .textCase(.uppercase)
    }
}

extension View {
    func microLabel() -> some View { modifier(MicroLabel()) }
    func sectionTitle() -> some View { modifier(SectionTitleModifier()) }
}
