import SwiftUI

struct HairlineDivider: View {
    var color: Color = Theme.Palette.hairline
    var body: some View {
        Rectangle()
            .fill(color)
            .frame(height: 0.5)
    }
}
