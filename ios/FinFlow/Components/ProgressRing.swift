import SwiftUI

struct ProgressRing: View {
    let progress: Double  // 0...1
    var size: CGFloat = 96
    var lineWidth: CGFloat = 3
    var label: String = ""

    var body: some View {
        ZStack {
            Circle()
                .stroke(Theme.Palette.hairline, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0, min(progress, 1)))
                .stroke(Theme.Palette.textPrimary, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                .rotationEffect(.degrees(-90))
            Text(label)
                .font(FFFont.mono(11, weight: .semibold))
                .tracking(1.2)
                .foregroundStyle(Theme.Palette.textPrimary)
        }
        .frame(width: size, height: size)
    }
}
