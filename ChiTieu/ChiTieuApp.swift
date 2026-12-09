import SwiftData
import SwiftUI

@main
struct ChiTieuApp: App {
    private let storage: Result<ModelContainer, Error> = Result {
        try ModelContainer(for: Expense.self)
    }

    var body: some Scene {
        WindowGroup {
            switch storage {
            case .success(let container):
                ExpenseListView()
                    .modelContainer(container)
            case .failure:
                ContentUnavailableView(
                    "Không thể mở dữ liệu",
                    systemImage: "exclamationmark.triangle",
                    description: Text("Hãy đóng rồi mở lại ứng dụng để thử lại.")
                )
            }
        }
    }
}
