import AppKit
import Testing

@testable import TocToc

struct MenuBarSymbolTests {
    @Test(arguments: MenuBarSymbol.allCases)
    func exists(symbol: MenuBarSymbol) {
        #expect(NSImage(systemSymbolName: symbol.rawValue, accessibilityDescription: nil) != nil)
    }
}
