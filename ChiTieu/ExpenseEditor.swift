import SwiftData
import SwiftUI

struct ExpenseEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var title: String
    @State private var amount: String
    @State private var day: Date
    @State private var showsError = false

    private let expense: Expense?
    private let onSave: (Date) -> Void

    init(expense: Expense?, day: Date, onSave: @escaping (Date) -> Void) {
        self.expense = expense
        self.onSave = onSave
        _title = State(initialValue: expense?.title ?? "")
        _amount = State(initialValue: expense.map { String($0.amount) } ?? "")
        _day = State(initialValue: day)
    }

    private var normalizedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var validAmount: Int64? {
        guard let value = Int64(amount.trimmingCharacters(in: .whitespacesAndNewlines)),
              value > 0 else { return nil }
        return value
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Nội dung khoản chi", text: $title, prompt: Text("Ví dụ: Ăn trưa"))
                    HStack {
                        TextField("Số tiền", text: $amount, prompt: Text("Ví dụ: 50000"))
                            .keyboardType(.numberPad)
                        Text("₫")
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                    }
                    DatePicker("Ngày chi", selection: $day, displayedComponents: .date)
                        .environment(\.calendar, ExpenseCalendar.calendar)
                        .environment(\.timeZone, ExpenseCalendar.timeZone)
                        .environment(\.locale, ExpenseCalendar.locale)
                } footer: {
                    if !amount.isEmpty && validAmount == nil {
                        Text("Nhập số tiền nguyên lớn hơn 0, không dùng dấu phân cách.")
                    }
                }
            }
            .navigationTitle(expense == nil ? "Thêm khoản chi" : "Sửa khoản chi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu", action: save)
                        .disabled(normalizedTitle.isEmpty || validAmount == nil)
                }
            }
            .alert("Không thể lưu khoản chi", isPresented: $showsError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Thông tin bạn nhập vẫn còn trên màn hình. Hãy thử lưu lại.")
            }
        }
    }

    private func save() {
        guard !normalizedTitle.isEmpty, let validAmount else { return }
        let date = ExpenseCalendar.calendar.startOfDay(for: day)
        if let expense {
            expense.title = normalizedTitle
            expense.amount = validAmount
            expense.day = date
        } else {
            modelContext.insert(Expense(title: normalizedTitle, amount: validAmount, day: date))
        }
        do {
            try modelContext.save()
            onSave(date)
            dismiss()
        } catch {
            modelContext.rollback()
            showsError = true
        }
    }
}
