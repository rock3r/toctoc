import SwiftUI

extension View {
    /// A panel with a glass edge and an almost solid center.
    ///
    /// Glass alone takes its color from the windows behind it, so small gray text becomes hard to read.
    func solidGlass(cornerRadius: CGFloat) -> some View {
        background(Color.panel, in: .rect(cornerRadius: cornerRadius))
            // Behind the content, not on it. Glass makes the gray text on top of it lighter.
            .background { Color.clear.glassEffect(.regular, in: .rect(cornerRadius: cornerRadius)) }
    }
}

extension Color {
    /// Follows light and dark mode. A little of the glass stays visible.
    static let panel = Color(nsColor: .windowBackgroundColor).opacity(0.94)
}
