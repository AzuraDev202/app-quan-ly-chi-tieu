import Foundation
import SwiftData

@Model
final class Expense {
    var title: String
    var amount: Int64
    var day: Date
    var createdAt: Date
    var room: String?

    init(title: String, amount: Int64, day: Date, room: String? = nil) {
        self.title = title
        self.amount = amount
        self.day = day
        self.createdAt = .now
        self.room = room
    }
}

enum ExpenseRoomFilter: Hashable {
    case all
    case unassigned
    case room(String)

    init(room: String?) {
        if let room, !room.isEmpty {
            self = .room(room.folding(options: .caseInsensitive, locale: ExpenseCalendar.locale))
        } else {
            self = .unassigned
        }
    }

    static func normalizedName(_ name: String) -> String {
        name.split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
            .precomposedStringWithCanonicalMapping
    }

    func includes(_ expense: Expense) -> Bool {
        self == .all || self == ExpenseRoomFilter(room: expense.room)
    }
}

enum ExpenseCalendar {
    static let locale = Locale(identifier: "vi_VN")
    static let timeZone = TimeZone(secondsFromGMT: 0)!
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        calendar.timeZone = timeZone
        calendar.firstWeekday = 2
        return calendar
    }()

    // Use UTC as a reference for calendar dates so travel cannot move a saved expense to another day.
    static var today: Date {
        var localCalendar = Calendar(identifier: .gregorian)
        localCalendar.timeZone = .autoupdatingCurrent
        let components = localCalendar.dateComponents([.year, .month, .day], from: .now)
        return calendar.date(from: components) ?? calendar.startOfDay(for: .now)
    }

    static func monthLabel(_ date: Date) -> String {
        let components = calendar.dateComponents([.month, .year], from: date)
        return "Tháng \(components.month ?? 1), \(components.year ?? 1)"
    }

    static func dayLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.calendar = calendar
        formatter.timeZone = timeZone
        formatter.dateFormat = "EEEE, dd/MM/yyyy"
        let label = formatter.string(from: date)
        return label.prefix(1).uppercased(with: locale) + String(label.dropFirst())
    }

    static func currency(_ amount: Decimal) -> String {
        amount.formatted(.currency(code: "VND").locale(locale).precision(.fractionLength(0)))
    }
}

struct ExpenseMonth {
    let calendarDays: [Date?]
    let expensesByDay: [Date: [Expense]]
    let total: Decimal

    init(containing date: Date, expenses: [Expense]) {
        let calendar = ExpenseCalendar.calendar
        guard let month = calendar.dateInterval(of: .month, for: date),
              let dates = calendar.range(of: .day, in: .month, for: date) else {
            calendarDays = []
            expensesByDay = [:]
            total = .zero
            return
        }

        let startWeekday = calendar.component(.weekday, from: month.start)
        let leadingDays = (startWeekday - calendar.firstWeekday + 7) % 7
        let days = dates.map { calendar.date(byAdding: .day, value: $0 - dates.lowerBound, to: month.start) }
        let trailingDays = (7 - (leadingDays + days.count) % 7) % 7
        calendarDays = Array(repeating: nil, count: leadingDays) + days + Array(repeating: nil, count: trailingDays)

        let monthlyExpenses = expenses.filter { $0.day >= month.start && $0.day < month.end }
        expensesByDay = Dictionary(grouping: monthlyExpenses) { calendar.startOfDay(for: $0.day) }
        total = Self.total(for: monthlyExpenses)
    }

    static func total(for expenses: [Expense]) -> Decimal {
        expenses.reduce(Decimal.zero) { $0 + Decimal($1.amount) }
    }
}
