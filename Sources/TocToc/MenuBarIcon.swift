import AppKit

/// The lion of the app icon in one color, drawn for the small size of the menu bar.
///
/// These are template images: macOS gives them the color of the other menu bar items.
enum MenuBarIcon: CaseIterable {
    case normal
    case paused
    /// A permission is missing, or the 1Password log cannot be read.
    case needsAttention

    @MainActor static let images = Dictionary(uniqueKeysWithValues: allCases.map { ($0, $0.draw()) })

    @MainActor var image: NSImage { Self.images[self]! }

    private func draw() -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.setFillColor(.black)
            drawLion(in: context)
            drawBadge(in: context)
            return true
        }
        image.isTemplate = true
        return image
    }

    /// The face is a hole in the mane, so that the eyes and the keyhole nose stay visible at this size.
    private func drawLion(in context: CGContext) {
        let petals = 11
        for index in 0..<petals {
            let angle = -CGFloat.pi / 2 + CGFloat(index) * 2 * .pi / CGFloat(petals)
            context.fillCircle(x: 9 + 6.2 * cos(angle), y: 9 + 6.2 * sin(angle), radius: 2.6)
        }
        context.fillCircle(x: 9, y: 9, radius: 6.2)

        context.setBlendMode(.clear)
        context.fillCircle(x: 4.9, y: 5.2, radius: 1.7)
        context.fillCircle(x: 13.1, y: 5.2, radius: 1.7)
        context.fillCircle(x: 9, y: 9.4, radius: 5.2)
        context.setBlendMode(.normal)

        context.fillCircle(x: 6.7, y: 8.3, radius: 0.95)
        context.fillCircle(x: 11.3, y: 8.3, radius: 0.95)
        context.fillCircle(x: 9, y: 10.2, radius: 1.45)
        context.addLines(between: [
            CGPoint(x: 8.35, y: 10.2), CGPoint(x: 9.65, y: 10.2), CGPoint(x: 10.35, y: 13.2),
            CGPoint(x: 7.65, y: 13.2),
        ])
        context.fillPath()
    }

    private func drawBadge(in context: CGContext) {
        guard self != .normal else { return }
        let center = CGPoint(x: 13.7, y: 13.7)
        context.setBlendMode(.clear)
        context.fillCircle(x: center.x, y: center.y, radius: 5.3)
        context.setBlendMode(.normal)
        context.fillCircle(x: center.x, y: center.y, radius: 4.3)
        context.setBlendMode(.clear)
        if self == .paused {
            context.fill([
                CGRect(x: center.x - 1.75, y: center.y - 2, width: 1.25, height: 4),
                CGRect(x: center.x + 0.5, y: center.y - 2, width: 1.25, height: 4),
            ])
        } else {
            context.fill(CGRect(x: center.x - 0.7, y: center.y - 2.8, width: 1.4, height: 3.4))
            context.fillCircle(x: center.x, y: center.y + 2.1, radius: 0.8)
        }
    }
}

extension CGContext {
    fileprivate func fillCircle(x: CGFloat, y: CGFloat, radius: CGFloat) {
        fillEllipse(in: CGRect(x: x - radius, y: y - radius, width: 2 * radius, height: 2 * radius))
    }
}
