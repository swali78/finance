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

struct ProgressBarLine: View {
    let progress: Double
    var height: CGFloat = 2
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Rectangle().fill(Theme.Palette.hairline)
                Rectangle()
                    .fill(Theme.Palette.textPrimary)
                    .frame(width: geo.size.width * max(0, min(progress, 1)))
            }
        }
        .frame(height: height)
    }
}
