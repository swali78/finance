import SwiftUI

struct IconTile: View {
    let systemName: String
    var size: CGFloat = 36
    var body: some View {
        ZStack {
            Rectangle()
                .fill(Theme.Palette.surfaceHi)
                .overlay(
                    Rectangle().stroke(Theme.Palette.hairline, lineWidth: 0.5)
                )
            Image(systemName: systemName)
                .font(.system(size: size * 0.42, weight: .regular))
                .foregroundStyle(Theme.Palette.textPrimary)
        }
        .frame(width: size, height: size)
    }
}
