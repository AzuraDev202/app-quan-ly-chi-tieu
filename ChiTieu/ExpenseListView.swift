import Foundation
import SwiftData
import SwiftUI
import UIKit

struct ExpenseListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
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
    private let previewLimit = 3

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
                    ForEach(dayExpenses.prefix(previewLimit)) { expense in
                        expenseRow(expense)
                    }
                    if dayExpenses.count > previewLimit {
                        NavigationLink(value: ExpenseDaySelection(day: selectedDay, filter: roomFilter)) {
                            Text("Xem cả \(dayExpenses.count) khoản chi")
                                .fontWeight(.semibold)
                                .foregroundStyle(accent)
                        }
                    }
                } header: {
                    dayHeader(dayExpenses)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Lịch chi phí")
            .navigationDestination(for: ExpenseDaySelection.self) { selection in
                ExpenseDayDetail(selection: selection, accent: accent) {
                    expenseRow($0, showsRoom: false)
                }
            }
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
        let count = expenses.count
        return Button {
            selectedDay = day
        } label: {
            VStack(spacing: 3) {
                Text(String(ExpenseCalendar.calendar.component(.day, from: day)))
                    .font(.subheadline.weight(isSelected || isToday ? .bold : .medium))
                    .foregroundStyle(isSelected || isToday ? accent : Color.primary)
                Text(count > 99 ? "99+" : String(count))
                    .font(.caption2.weight(.semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .padding(.horizontal, 4)
                    .background(accent.opacity(0.13), in: Capsule())
                    .foregroundStyle(accent)
                    .opacity(count == 0 ? 0 : 1)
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
        .accessibilityValue(count == 0
            ? "Chưa có khoản chi"
            : "\(count) khoản chi, \(ExpenseCalendar.currency(ExpenseMonth.total(for: expenses)))")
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
            Text("\(expenses.count) khoản chi · \(ExpenseCalendar.currency(ExpenseMonth.total(for: expenses)))")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(accent)
        }
        .textCase(nil)
        .accessibilityElement(children: .combine)
    }

    private func expenseRow(_ expense: Expense, showsRoom: Bool = true) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
        return Button {
            editor = Editor(expense: expense, day: expense.day)
        } label: {
            layout {
                VStack(alignment: .leading, spacing: 4) {
                    Text(expense.title)
                        .foregroundStyle(.primary)
                    if showsRoom {
                        Text(expense.room ?? "Chưa gán căn")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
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

private struct ExpenseDaySelection: Hashable {
    let day: Date
    let filter: ExpenseRoomFilter
}

private struct ExpenseDayDetail<Row: View>: View {
    @Query private var expenses: [Expense]
    @State private var search = ""

    let selection: ExpenseDaySelection
    let accent: Color
    let row: (Expense) -> Row

    init(selection: ExpenseDaySelection, accent: Color, row: @escaping (Expense) -> Row) {
        self.selection = selection
        self.accent = accent
        self.row = row

        let start = selection.day
        let end = start.addingTimeInterval(86_400) // Expense dates use midnight UTC.
        _expenses = Query(
            filter: #Predicate<Expense> { $0.day >= start && $0.day < end },
            sort: [SortDescriptor(\Expense.createdAt, order: .reverse)]
        )
    }

    var body: some View {
        let dayExpenses = expenses.filter(selection.filter.includes)
        let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
        let matches = term.isEmpty ? dayExpenses : dayExpenses.filter {
            $0.title.localizedStandardContains(term)
                || ($0.room ?? "Chưa gán căn").localizedStandardContains(term)
        }
        let groups = expenseGroups(matches)

        List {
            Section {
                VStack(alignment: .leading, spacing: 5) {
                    Text(ExpenseCalendar.dayLabel(selection.day))
                        .font(.headline)
                    Text("Tổng chi ngày")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(ExpenseCalendar.currency(ExpenseMonth.total(for: dayExpenses)))
                        .font(.title2.weight(.bold))
                        .foregroundStyle(accent)
                        .monospacedDigit()
                    if term.isEmpty {
                        Text("\(dayExpenses.count) khoản chi")
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Tìm thấy \(matches.count) / \(dayExpenses.count) khoản")
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
            }

            if groups.isEmpty {
                Section {
                    Text(term.isEmpty ? "Ngày này chưa có khoản chi." : "Không tìm thấy khoản chi phù hợp.")
                        .foregroundStyle(.secondary)
                }
            }
            ForEach(groups) { group in
                Section {
                    ForEach(group.expenses) { expense in
                        row(expense)
                    }
                } header: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(group.name)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        if selection.filter == .all {
                            Text("\(group.expenses.count) khoản · \(ExpenseCalendar.currency(ExpenseMonth.total(for: group.expenses)))")
                                .font(.subheadline)
                                .foregroundStyle(accent)
                        }
                    }
                    .textCase(nil)
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Khoản chi trong ngày")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Tìm nội dung hoặc căn trọ")
    }

    private func expenseGroups(_ expenses: [Expense]) -> [RoomGroup] {
        let grouped = Dictionary(grouping: expenses) { ExpenseRoomFilter(room: $0.room) }
        return grouped.map { key, group in
            RoomGroup(id: key, name: group.first?.room ?? "Chưa gán căn", expenses: group)
        }.sorted { left, right in
            if left.id == .unassigned { return false }
            if right.id == .unassigned { return true }
            return left.name.compare(
                right.name, options: [.numeric, .caseInsensitive], locale: ExpenseCalendar.locale
            ) == .orderedAscending
        }
    }

    private struct RoomGroup: Identifiable {
        let id: ExpenseRoomFilter
        let name: String
        let expenses: [Expense]
    }
}
