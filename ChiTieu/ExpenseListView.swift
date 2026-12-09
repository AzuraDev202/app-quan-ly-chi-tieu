import SwiftData
import SwiftUI
import UIKit

struct ExpenseListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: [
        SortDescriptor(\Expense.day, order: .reverse),
        SortDescriptor(\Expense.createdAt, order: .reverse)
    ]) private var expenses: [Expense]

    @State private var selectedMonth = ExpenseCalendar.today
    @State private var editor: Editor?
    @State private var pendingDeletion: Expense?
    @State private var showsDeletion = false
    @State private var showsError = false

    private let accent = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.49, green: 0.83, blue: 0.74, alpha: 1)
            : UIColor(red: 0.03, green: 0.38, blue: 0.30, alpha: 1)
    })

    var body: some View {
        let month = ExpenseMonth(containing: selectedMonth, expenses: expenses)

        NavigationStack {
            List {
                Section {
                    summary(month)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                if month.days.isEmpty {
                    ContentUnavailableView(
                        "Tháng này chưa có khoản chi",
                        systemImage: "tray",
                        description: Text("Thêm khoản chi đầu tiên để bắt đầu theo dõi.")
                    )
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }

                ForEach(month.days) { day in
                    Section {
                        ForEach(day.expenses) { expense in
                            expenseRow(expense)
                        }
                    } header: {
                        HStack(alignment: .firstTextBaseline) {
                            Text(ExpenseCalendar.dayLabel(day.date))
                            Spacer()
                            Text(ExpenseCalendar.currency(day.total))
                                .monospacedDigit()
                        }
                        .font(.subheadline.weight(.semibold))
                        .textCase(nil)
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Chi tiêu")
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Button(action: addExpense) {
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
            ExpenseEditor(expense: editor.expense, day: editor.day) { savedDay in
                selectedMonth = savedDay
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

    private func summary(_ month: ExpenseMonth) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                monthButton("chevron.left", label: "Tháng trước", offset: -1)
                Text(ExpenseCalendar.monthLabel(selectedMonth))
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .accessibilityAddTraits(.isHeader)
                monthButton("chevron.right", label: "Tháng sau", offset: 1)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Tổng chi trong tháng")
                    .font(.subheadline)
                    .foregroundStyle(Color.white.opacity(0.85))
                Text(ExpenseCalendar.currency(month.total))
                    .font(.system(.largeTitle, design: .rounded).weight(.bold))
                    .monospacedDigit()
                    .minimumScaleFactor(0.65)
                Text("\(month.count) khoản chi")
                    .font(.subheadline)
                    .foregroundStyle(Color.white.opacity(0.85))
            }
            .accessibilityElement(children: .combine)
        }
        .foregroundStyle(.white)
        .padding(20)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.04, green: 0.31, blue: 0.26),
                    Color(red: 0.06, green: 0.22, blue: 0.29)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 24)
        )
    }

    private func monthButton(_ icon: String, label: String, offset: Int) -> some View {
        Button {
            let calendar = ExpenseCalendar.calendar
            guard let start = calendar.dateInterval(of: .month, for: selectedMonth)?.start,
                  let month = calendar.date(byAdding: .month, value: offset, to: start) else { return }
            selectedMonth = month
        } label: {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .frame(width: 44, height: 44)
                .background(Color.white.opacity(0.13), in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func expenseRow(_ expense: Expense) -> some View {
        Button {
            editor = Editor(expense: expense, day: expense.day)
        } label: {
            HStack(spacing: 12) {
                Text(expense.title)
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(ExpenseCalendar.currency(Decimal(expense.amount)))
                    .fontWeight(.semibold)
                    .monospacedDigit()
                    .foregroundStyle(accent)
            }
            .contentShape(Rectangle())
            .padding(.vertical, 4)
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

    private func addExpense() {
        let today = ExpenseCalendar.today
        let calendar = ExpenseCalendar.calendar
        let day = calendar.isDate(today, equalTo: selectedMonth, toGranularity: .month)
            ? today
            : (calendar.dateInterval(of: .month, for: selectedMonth)?.start ?? selectedMonth)
        editor = Editor(expense: nil, day: day)
    }

    private func confirmDeletion(_ expense: Expense) {
        pendingDeletion = expense
        showsDeletion = true
    }

    private func deleteExpense(_ expense: Expense) {
        defer { pendingDeletion = nil }
        modelContext.delete(expense)
        do {
            try modelContext.save()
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
