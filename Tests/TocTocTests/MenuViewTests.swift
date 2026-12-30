import AppKit
import SwiftUI
import Testing

@testable import TocToc

@MainActor struct MenuViewTests {
    @Test func manyRequestsDoNotMakeTheMenuTallerThanTheScreen() {
        let file = FileManager.default.temporaryDirectory.appending(path: "toctoc-\(UUID().uuidString)/history.json")
        let model = AppModel(updates: nil, history: History(file: file))
        func height(requests: Int) -> CGFloat {
            while model.history.listed.count < requests { _ = model.history.add(.now) }
            return NSHostingView(rootView: MenuView().environment(model)).fittingSize.height
        }
        let few = height(requests: 5)
        let many = height(requests: 6)
        #expect(many < few + 60)
        #expect(height(requests: 40) == many)
    }
}
