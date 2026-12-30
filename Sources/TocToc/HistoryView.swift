import SwiftUI

struct HistoryView: View {
    static let windowID = "history"

    let history: History
    @State private var search = ""
    @State private var order = [KeyPathComparator(\Request.date, order: .reverse)]
    @State private var asksToClear = false

    private var rows: [Request] { history.requests.filter { $0.matches(search) }.sorted(using: order) }

    var body: some View {
        Table(rows, sortOrder: $order) {
            TableColumn("Time", value: \.date) { request in
                Text(request.date, format: .dateTime.weekday().day().month().hour().minute())
            }
            .width(min: 120, ideal: 145)
            TableColumn("Tool", value: \.command).width(min: 50, ideal: 70)
            TableColumn("Probable app", value: \.app).width(min: 80, ideal: 105)
            TableColumn("Folder", value: \.folder) { Text($0.folder).truncationMode(.middle).help($0.folder) }
                .width(min: 90, ideal: 145)
            TableColumn("Result", value: \.result) { Text($0.result).help($0.result) }
                .width(min: 90, ideal: 215)
        }
        .overlay {
            if history.requests.isEmpty {
                ContentUnavailableView(
                    "No requests", systemImage: "clock",
                    description: Text("SSH requests that 1Password hides appear here for 7 days."))
            } else if rows.isEmpty {
                ContentUnavailableView.search(text: search)
            }
        }
        .searchable(text: $search, prompt: "Search requests")
        .toolbar {
            Button("Clear History…", systemImage: "trash") { asksToClear = true }
                .help("Clear the history")
                .disabled(history.requests.count == history.listed.count)
        }
        .confirmationDialog("Clear the history?", isPresented: $asksToClear) {
            Button("Clear History", role: .destructive) { history.clear() }
        } message: {
            Text(
                "This removes all requests, not only the ones in the search. Requests that wait in the menu stay. You cannot undo it."
            )
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Text("TocToc keeps requests for 7 days, only on this Mac. The tool and the app are guesses.")
                .font(.caption).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16).padding(.vertical, 8)
                .background(.bar)
        }
        .frame(minWidth: 620, minHeight: 300)
    }
}
