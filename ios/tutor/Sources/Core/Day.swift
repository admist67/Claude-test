import Foundation

extension Calendar {
    /// Gregorian, Monday first, in the phone's current time zone.
    static var tutor: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = .current
        c.firstWeekday = 2
        return c
    }
}

/// A calendar date without a time zone. Lessons are kept in wall-clock terms,
/// so "Monday 15:00" stays at 15:00 through daylight-saving changes.
struct Day: Hashable, Comparable, Identifiable {
    /// Days since 1970-01-01.
    let n: Int
    var id: Int { n }

    private static let utc: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(secondsFromGMT: 0)!
        return c
    }()

    init(n: Int) { self.n = n }

    init(_ year: Int, _ month: Int, _ day: Int) {
        let date = Day.utc.date(from: DateComponents(year: year, month: month, day: day))!
        n = Int((date.timeIntervalSince1970 / 86400).rounded(.down))
    }

    init(_ date: Date, calendar: Calendar = .tutor) {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(c.year!, c.month!, c.day!)
    }

    static var today: Day { Day(Date()) }

    private var parts: DateComponents {
        Day.utc.dateComponents([.year, .month, .day], from: Date(timeIntervalSince1970: Double(n) * 86400))
    }
    var year: Int { parts.year! }
    var month: Int { parts.month! }
    var dayOfMonth: Int { parts.day! }

    /// 0 = Monday … 6 = Sunday (1970-01-01 was a Thursday).
    var weekday: Int { ((n + 3) % 7 + 7) % 7 }
    var monday: Day { self - weekday }
    var week: [Day] { (0..<7).map { monday + $0 } }
    var firstOfMonth: Day { self - (dayOfMonth - 1) }
    var nextMonth: Day { month == 12 ? Day(year + 1, 1, 1) : Day(year, month + 1, 1) }
    var previousMonth: Day { (firstOfMonth - 1).firstOfMonth }

    func date(minute: Int = 0, calendar: Calendar = .tutor) -> Date {
        let p = parts
        return calendar.date(from: DateComponents(
            year: p.year, month: p.month, day: p.day! + minute / 1440,
            hour: minute % 1440 / 60, minute: minute % 60))!
    }

    static func < (a: Day, b: Day) -> Bool { a.n < b.n }
    static func + (a: Day, days: Int) -> Day { Day(n: a.n + days) }
    static func - (a: Day, days: Int) -> Day { Day(n: a.n - days) }
    static func - (a: Day, b: Day) -> Int { a.n - b.n }
}

extension Day: Codable {
    init(from decoder: Decoder) throws {
        let box = try decoder.singleValueContainer()
        let p = try box.decode(String.self).split(separator: "-").compactMap { Int($0) }
        guard p.count == 3, (1...12).contains(p[1]), (1...31).contains(p[2]) else {
            throw DecodingError.dataCorruptedError(in: box, debugDescription: "Bad date")
        }
        self.init(p[0], p[1], p[2])
    }

    func encode(to encoder: Encoder) throws {
        var box = encoder.singleValueContainer()
        let p = parts
        try box.encode(String(format: "%04d-%02d-%02d", p.year!, p.month!, p.day!))
    }
}

/// A day plus minutes from midnight.
struct Moment: Hashable, Comparable, Codable {
    var day: Day
    var minute: Int

    init(day: Day, minute: Int) {
        self.day = day
        self.minute = minute
    }

    init(_ date: Date, calendar: Calendar = .tutor) {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        self.init(day: Day(date, calendar: calendar), minute: c.hour! * 60 + c.minute!)
    }

    var date: Date { day.date(minute: minute) }

    static func < (a: Moment, b: Moment) -> Bool { (a.day.n, a.minute) < (b.day.n, b.minute) }
}
