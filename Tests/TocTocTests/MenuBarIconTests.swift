import AppKit
import Testing

@testable import TocToc

/// An icon that draws nothing hides TocToc from the menu bar.
@MainActor struct MenuBarIconTests {
    @Test func iconsAreVisibleAndDifferent() throws {
        var drawings: Set<Data> = []
        for icon in MenuBarIcon.allCases {
            let data = try #require(icon.image.tiffRepresentation)
            let bitmap = try #require(NSBitmapImageRep(data: data))
            let hasVisiblePixels = (0..<bitmap.pixelsWide).contains { x in
                (0..<bitmap.pixelsHigh).contains { y in (bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.9 }
            }
            #expect(hasVisiblePixels)
            drawings.insert(data)
        }
        #expect(drawings.count == MenuBarIcon.allCases.count)
    }
}
