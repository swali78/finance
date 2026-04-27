import SwiftUI

struct ProgressBarLine: View {
    let progress: Double

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Rectangle()
                    .fill(Theme.Palette.hairline)

                Rectangle()
                    .fill(Theme.Palette.textPrimary)
                    .frame(width: geo.size.width * min(max(progress, 0), 1))
            }
        }
    }
}
