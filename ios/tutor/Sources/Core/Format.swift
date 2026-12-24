import Foundation

/// Ukrainian texts for dates, amounts and counts.
enum Format {
    static let weekdayShort = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Нд"]
    static let weekdayFull = ["Понеділок", "Вівторок", "Середа", "Четвер", "Пʼятниця", "Субота", "Неділя"]
    static let months = ["Січень", "Лютий", "Березень", "Квітень", "Травень", "Червень",
                         "Липень", "Серпень", "Вересень", "Жовтень", "Листопад", "Грудень"]
    static let monthsOf = ["січня", "лютого", "березня", "квітня", "травня", "червня",
                           "липня", "серпня", "вересня", "жовтня", "листопада", "грудня"]

    static func time(_ minute: Int) -> String {
        String(format: "%d:%02d", minute % 1440 / 60, minute % 60)
    }

    static func span(_ lesson: Lesson) -> String { "\(time(lesson.minute))–\(time(lesson.endMinute))" }

    static func month(_ day: Day) -> String { "\(months[day.month - 1]) \(day.year)" }

    /// "24 грудня"
    static func date(_ day: Day) -> String { "\(day.dayOfMonth) \(monthsOf[day.month - 1])" }

    /// "Сьогодні, 24 грудня" or "Середа, 24 грудня"
    static func full(_ day: Day, today: Day = .today) -> String {
        "\(relative(day, today: today) ?? weekdayFull[day.weekday]), \(date(day))"
    }

    /// "ср, 24 грудня"
    static func short(_ day: Day) -> String { "\(weekdayShort[day.weekday].lowercased()), \(date(day))" }

    static func relative(_ day: Day, today: Day) -> String? {
        switch day - today {
        case -1: return "Вчора"
        case 0: return "Сьогодні"
        case 1: return "Завтра"
        default: return nil
        }
    }

    static func plural(_ n: Int, _ one: String, _ few: String, _ many: String) -> String {
        let form: String
        if n % 10 == 1 && n % 100 != 11 {
            form = one
        } else if (2...4).contains(n % 10) && !(12...14).contains(n % 100) {
            form = few
        } else {
            form = many
        }
        return "\(n) \(form)"
    }

    static func lessons(_ n: Int) -> String { plural(n, "урок", "уроки", "уроків") }

    static func duration(_ minutes: Int) -> String {
        let (h, m) = (minutes / 60, minutes % 60)
        if h == 0 { return "\(m) хв" }
        return m == 0 ? "\(h) год" : "\(h) год \(m) хв"
    }

    static func money(_ amount: Int, _ currency: String) -> String {
        var out = ""
        for (i, ch) in String(abs(amount)).reversed().enumerated() {
            if i > 0 && i % 3 == 0 { out.append("\u{00A0}") }
            out.append(ch)
        }
        return (amount < 0 ? "−" : "") + String(out.reversed()) + "\u{00A0}" + currency
    }

    /// Turns what a tutor pastes ("zoom.us/j/1", "@nick", a full link) into an address to open.
    static func link(_ text: String) -> URL? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty || t.contains(where: \.isWhitespace) { return nil }
        if t.hasPrefix("@") { return t.count > 1 ? URL(string: "https://t.me/\(t.dropFirst())") : nil }
        if t.contains("://") { return URL(string: t) }
        return t.contains(".") ? URL(string: "https://\(t)") : nil
    }

    static func phone(_ text: String) -> URL? {
        let digits = text.filter { $0.isNumber || $0 == "+" }
        return digits.count >= 5 ? URL(string: "tel:\(digits)") : nil
    }
}
