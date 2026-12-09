import Foundation
import SwiftData

@Model
final class Expense {
    var title: String
    var amount: Int64
    var day: Date
    var createdAt: Date

    init(title: String, amount: Int64, day: Date) {
        self.title = title
        self.amount = amount
        self.day = day
        self.createdAt = .now
    }
}

enum ExpenseCalendar {
    static let locale = Locale(identifier: "vi_VN")
    static let timeZone = TimeZone(secondsFromGMT: 0)!
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        calendar.timeZone = timeZone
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
        formatter.dateFormat = "EEEE, dd/MM"
        let label = formatter.string(from: date)
        return label.prefix(1).uppercased(with: locale) + String(label.dropFirst())
    }

    static func currency(_ amount: Decimal) -> String {
        amount.formatted(.currency(code: "VND").locale(locale).precision(.fractionLength(0)))
    }
}

struct ExpenseDay: Identifiable {
    var id: Date { date }
    let date: Date
    let expenses: [Expense]

    var total: Decimal {
        expenses.reduce(Decimal.zero) { $0 + Decimal($1.amount) }
    }
}

struct ExpenseMonth {
    let days: [ExpenseDay]
    let count: Int
    let total: Decimal

    init(containing date: Date, expenses: [Expense]) {
        let calendar = ExpenseCalendar.calendar
        let month = calendar.dateInterval(of: .month, for: date)
        let monthlyExpenses = expenses.filter { expense in
            guard let month else { return false }
            return expense.day >= month.start && expense.day < month.end
        }
        let grouped = Dictionary(grouping: monthlyExpenses) { calendar.startOfDay(for: $0.day) }
        days = grouped.map { ExpenseDay(date: $0.key, expenses: $0.value) }
            .sorted { $0.date > $1.date }
        count = monthlyExpenses.count
        total = monthlyExpenses.reduce(Decimal.zero) { $0 + Decimal($1.amount) }
    }
}
