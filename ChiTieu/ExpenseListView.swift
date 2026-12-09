import SwiftData
import SwiftUI
import UIKit

struct ExpenseListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: [
        SortDescriptor(\Expense.day, order: .reverse),
        SortDescriptor(\Expense.createdAt, order: .reverse)
    ]) private var expenses: [Expense]

    @State private var selectedDay = ExpenseCalendar.today
    @State private var roomFilter: ExpenseRoomFilter = .all
    @State private var editor: Editor?
    @State private var pendingDeletion: Expense?
    @State private var showsDeletion = false
    @State private var showsError = false

    private let accent = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.49, green: 0.83, blue: 0.74, alpha: 1)
            : UIColor(red: 0.03, green: 0.38, blue: 0.30, alpha: 1)
    })
    private let weekdays = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]

    private var rooms: [String] {
        var names: [ExpenseRoomFilter: String] = [:]
        for expense in expenses {
            if let room = expense.room {
                let key = ExpenseRoomFilter(room: room)
                if names[key] == nil { names[key] = room }
            }
        }
        return names.values.sorted {
            $0.compare($1, options: [.numeric, .caseInsensitive], locale: ExpenseCalendar.locale) == .orderedAscending
        }
    }

    var body: some View {
        let roomNames = rooms
        let month = ExpenseMonth(containing: selectedDay, expenses: expenses.filter(roomFilter.includes))
        let dayExpenses = month.expensesByDay[selectedDay] ?? []

        NavigationStack {
            List {
                Section {
                    roomPicker(roomNames)
                        .listRowInsets(EdgeInsets(top: 10, leading: 14, bottom: 10, trailing: 14))
                }
                Section {
                    monthCalendar(month)
                        .listRowInsets(EdgeInsets(top: 12, leading: 8, bottom: 10, trailing: 8))
                }
                Section {
                    if dayExpenses.isEmpty {
                        Text("Ngày này chưa có khoản chi.")
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 4)
                    }
                    ForEach(dayExpenses) { expense in
                        expenseRow(expense)
                    }
                } header: {
                    dayHeader(dayExpenses)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Lịch chi phí")
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Button {
                    editor = Editor(expense: nil, day: selectedDay)
                } label: {
                    Label("Thêm khoản chi", systemImage: "plus")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color(red: 0.03, green: 0.38, blue: 0.30))
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(.bar)
            }
        }
        .tint(accent)
        .sheet(item: $editor) { editor in
            ExpenseEditor(
                expense: editor.expense, day: editor.day,
                suggestedRoom: roomNames.first { ExpenseRoomFilter(room: $0) == roomFilter },
                rooms: roomNames
            ) { savedDay, savedRoom in
                selectedDay = savedDay
                if roomFilter != .all { roomFilter = ExpenseRoomFilter(room: savedRoom) }
            }
            .tint(accent)
        }
        .alert("Xóa khoản chi?", isPresented: $showsDeletion, presenting: pendingDeletion) { expense in
            Button("Xóa", role: .destructive) { deleteExpense(expense) }
            Button("Hủy", role: .cancel) { pendingDeletion = nil }
        } message: { expense in
            Text(expense.title)
        }
        .alert("Không thể xóa khoản chi", isPresented: $showsError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Khoản chi vẫn còn trong danh sách. Hãy thử lại.")
        }
    }

    private func roomPicker(_ roomNames: [String]) -> some View {
        let activeRoom: String
        switch roomFilter {
        case .all:
            activeRoom = "Tất cả căn / phòng"
        case .unassigned:
            activeRoom = "Chưa gán căn"
        case .room:
            activeRoom = roomNames.first { ExpenseRoomFilter(room: $0) == roomFilter } ?? "Căn / phòng trọ"
        }

        return Menu {
            Picker("Căn / phòng trọ", selection: $roomFilter) {
                Text("Tất cả căn / phòng").tag(ExpenseRoomFilter.all)
                ForEach(roomNames, id: \.self) { name in
                    Text(name).tag(ExpenseRoomFilter(room: name))
                }
                if expenses.contains(where: { $0.room == nil }) {
                    Text("Chưa gán căn").tag(ExpenseRoomFilter.unassigned)
                }
            }
        } label: {
            HStack {
                Image(systemName: "door.left.hand.closed")
                    .foregroundStyle(accent)
                Text(activeRoom)
                    .foregroundStyle(.primary)
                    .fontWeight(.semibold)
                Spacer()
                Image(systemName: "chevron.up.chevron.down")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .frame(minHeight: 32)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("Lọc theo căn / phòng trọ")
        .accessibilityValue(activeRoom)
    }

    private func monthCalendar(_ month: ExpenseMonth) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                monthButton("chevron.left", label: "Tháng trước", offset: -1)
                Text(ExpenseCalendar.monthLabel(selectedDay))
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .accessibilityAddTraits(.isHeader)
                monthButton("chevron.right", label: "Tháng sau", offset: 1)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Tổng chi tháng")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(ExpenseCalendar.currency(month.total))
                    .font(.system(.title, design: .rounded).weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(accent)
            }
            .padding(.horizontal, 8)
            .accessibilityElement(children: .combine)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 0), spacing: 2), count: 7), spacing: 2) {
                ForEach(weekdays, id: \.self) { weekday in
                    Text(weekday)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                ForEach(month.calendarDays.indices, id: \.self) { index in
                    if let day = month.calendarDays[index] {
                        dayButton(day, expenses: month.expensesByDay[day] ?? [])
                    } else {
                        Color.clear
                            .frame(height: 44)
                            .accessibilityHidden(true)
                    }
                }
            }

            Button("Hôm nay") { selectedDay = ExpenseCalendar.today }
                .buttonStyle(.borderless)
                .frame(minHeight: 44)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.horizontal, 8)
        }
    }

    private func dayButton(_ day: Date, expenses: [Expense]) -> some View {
        let isSelected = day == selectedDay
        let isToday = day == ExpenseCalendar.today
        return Button {
            selectedDay = day
        } label: {
            VStack(spacing: 3) {
                Text(String(ExpenseCalendar.calendar.component(.day, from: day)))
                    .font(.subheadline.weight(isSelected || isToday ? .bold : .medium))
                    .foregroundStyle(isSelected || isToday ? accent : Color.primary)
                Circle()
                    .fill(expenses.isEmpty ? Color.clear : accent)
                    .frame(width: 5, height: 5)
            }
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(isSelected ? accent.opacity(0.13) : Color.clear, in: RoundedRectangle(cornerRadius: 9))
            .overlay {
                if isSelected || isToday {
                    RoundedRectangle(cornerRadius: 9)
                        .strokeBorder(accent.opacity(isSelected ? 1 : 0.5), lineWidth: isSelected ? 2 : 1)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(ExpenseCalendar.dayLabel(day) + (isToday ? ", hôm nay" : ""))
        .accessibilityValue(expenses.isEmpty ? "Chưa có khoản chi" : ExpenseCalendar.currency(ExpenseMonth.total(for: expenses)))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func monthButton(_ icon: String, label: String, offset: Int) -> some View {
        Button {
            let calendar = ExpenseCalendar.calendar
            guard let start = calendar.dateInterval(of: .month, for: selectedDay)?.start,
                  let month = calendar.date(byAdding: .month, value: offset, to: start) else { return }
            let today = ExpenseCalendar.today
            selectedDay = calendar.isDate(today, equalTo: month, toGranularity: .month) ? today : month
        } label: {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .frame(width: 44, height: 44)
                .background(accent.opacity(0.12), in: Circle())
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(label)
    }

    private func dayHeader(_ expenses: [Expense]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(ExpenseCalendar.dayLabel(selectedDay))
                .font(.headline)
                .foregroundStyle(.primary)
            Text("Tổng chi ngày \(ExpenseCalendar.currency(ExpenseMonth.total(for: expenses)))")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(accent)
        }
        .textCase(nil)
        .accessibilityElement(children: .combine)
    }

    private func expenseRow(_ expense: Expense) -> some View {
        Button {
            editor = Editor(expense: expense, day: expense.day)
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(expense.title)
                        .foregroundStyle(.primary)
                    Text(expense.room ?? "Chưa gán căn")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(ExpenseCalendar.currency(Decimal(expense.amount)))
                    .fontWeight(.semibold)
                    .monospacedDigit()
                    .foregroundStyle(accent)
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Mở để sửa khoản chi")
        .swipeActions(allowsFullSwipe: false) {
            Button(role: .destructive) { confirmDeletion(expense) } label: {
                Label("Xóa", systemImage: "trash")
            }
        }
        .accessibilityAction(named: Text("Xóa")) { confirmDeletion(expense) }
    }

    private func confirmDeletion(_ expense: Expense) {
        pendingDeletion = expense
        showsDeletion = true
    }

    private func deleteExpense(_ expense: Expense) {
        defer { pendingDeletion = nil }
        let keepFilter = expenses.contains { $0.id != expense.id && roomFilter.includes($0) }
        modelContext.delete(expense)
        do {
            try modelContext.save()
            if !keepFilter { roomFilter = .all }
        } catch {
            modelContext.rollback()
            showsError = true
        }
    }

    private struct Editor: Identifiable {
        let id = UUID()
        let expense: Expense?
        let day: Date
    }
}
