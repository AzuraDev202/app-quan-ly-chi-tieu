import SwiftData
import SwiftUI

struct ExpenseEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var room: String
    @State private var title: String
    @State private var amount: String
    @State private var day: Date
    @State private var showsError = false

    private let expense: Expense?
    private let rooms: [String]
    private let requiresRoom: Bool
    private let onSave: (Date, String?) -> Void

    init(
        expense: Expense?, day: Date, suggestedRoom: String?, rooms: [String],
        onSave: @escaping (Date, String?) -> Void
    ) {
        self.expense = expense
        self.rooms = rooms
        self.requiresRoom = expense == nil || expense?.room != nil
        self.onSave = onSave
        _room = State(initialValue: expense == nil ? (suggestedRoom ?? "") : (expense?.room ?? ""))
        _title = State(initialValue: expense?.title ?? "")
        _amount = State(initialValue: expense.map { String($0.amount) } ?? "")
        _day = State(initialValue: day)
    }

    private var normalizedRoom: String {
        ExpenseRoomFilter.normalizedName(room)
    }

    private var normalizedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var validAmount: Int64? {
        guard let value = Int64(amount.trimmingCharacters(in: .whitespacesAndNewlines)),
              value > 0 else { return nil }
        return value
    }

    private var canSave: Bool {
        !normalizedTitle.isEmpty && validAmount != nil && (!requiresRoom || !normalizedRoom.isEmpty)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Căn / phòng trọ", text: $room, prompt: Text("Ví dụ Căn A01"))
                        .textInputAutocapitalization(.words)
                    if !rooms.isEmpty {
                        Menu("Chọn căn đã dùng") {
                            ForEach(rooms, id: \.self) { name in
                                Button(name) { room = name }
                            }
                        }
                    }
                } header: {
                    Text("Căn / phòng trọ")
                }
                Section {
                    TextField("Nội dung khoản chi", text: $title, prompt: Text("Ví dụ Sửa vòi nước"))
                    HStack {
                        TextField("Số tiền", text: $amount, prompt: Text("Ví dụ 150000"))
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
                        .disabled(!canSave)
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
        guard canSave, let validAmount else { return }
        let date = ExpenseCalendar.calendar.startOfDay(for: day)
        let roomName = normalizedRoom
        let key = ExpenseRoomFilter(room: roomName)
        let savedRoom: String? = roomName.isEmpty ? nil : (rooms.first { ExpenseRoomFilter(room: $0) == key } ?? roomName)
        if let expense {
            expense.title = normalizedTitle
            expense.amount = validAmount
            expense.day = date
            expense.room = savedRoom
        } else {
            modelContext.insert(Expense(title: normalizedTitle, amount: validAmount, day: date, room: savedRoom))
        }
        do {
            try modelContext.save()
            onSave(date, savedRoom)
            dismiss()
        } catch {
            modelContext.rollback()
            showsError = true
        }
    }
}
