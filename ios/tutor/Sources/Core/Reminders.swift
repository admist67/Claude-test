import Foundation

struct Reminder: Equatable {
    var id: String
    var fire: Date
    var title: String
    var body: String
    var day: Day?
}

extension Book {
    /// iOS keeps at most 64 pending notifications per app, so only the nearest ones are planned.
    /// The list is rebuilt on every change and every launch; the last entry asks to open the app
    /// before the planned ones run out.
    func reminders(now: Date, limit: Int = 60) -> [Reminder] {
        guard settings.remindersOn else { return [] }
        let horizon = 30
        let today = Day(now)
        var all: [Reminder] = []
        let ahead = lessons(in: today...(today + horizon)).filter { !$0.cancelled }

        for lesson in ahead where lesson.reminds {
            guard let student = student(lesson.studentID) else { continue }
            for lead in settings.leads {
                let fire = lesson.start.date.addingTimeInterval(Double(-lead * 60))
                guard fire > now else { continue }
                var body = Format.span(lesson)
                if !lesson.topic.isEmpty { body += " · \(lesson.topic)" }
                all.append(Reminder(id: "\(lesson.id)#\(lead)", fire: fire, title: title(student.name, lesson, lead),
                                    body: body, day: lesson.day))
            }
        }
        if settings.evening {
            for (day, lessons) in Dictionary(grouping: ahead, by: \.day) {
                let fire = (day - 1).date(minute: settings.eveningMinute)
                guard fire > now, let first = lessons.min(by: { $0.start < $1.start }) else { continue }
                all.append(Reminder(id: "evening#\(day.n)", fire: fire, title: "Завтра \(Format.lessons(lessons.count))",
                                    body: "Перший о \(Format.time(first.minute)), \(student(first.studentID)?.name ?? "")",
                                    day: day))
            }
        }
        all.sort { ($0.fire, $0.id) < ($1.fire, $1.id) }
        guard let last = all.last else { return [] }
        let cut = all.count > limit
        if cut { all = Array(all.prefix(limit)) }
        if cut || slots.contains(where: { $0.isActive(on: today + horizon) }) {
            all.append(Reminder(id: "refresh", fire: (cut ? all.last! : last).fire.addingTimeInterval(60),
                                title: "Відкрий розклад",
                                body: "Заплановані нагадування закінчились. Відкрий програму, і вона додасть наступні."))
        }
        return all
    }

    private func title(_ name: String, _ lesson: Lesson, _ lead: Int) -> String {
        switch lead {
        case 0: return "\(name): урок починається"
        case 1440...: return "Завтра о \(Format.time(lesson.minute)): \(name)"
        default: return "\(name) через \(Format.duration(lead))"
        }
    }
}

/// Places overlapping lessons side by side.
struct Placed: Identifiable {
    var lesson: Lesson
    var column: Int
    var columns: Int
    var id: String { lesson.id }

    static func layout(_ lessons: [Lesson]) -> [Placed] {
        var result: [Placed] = []
        var group: [Placed] = []
        var ends: [Int] = []
        func flush() {
            result += group.map { Placed(lesson: $0.lesson, column: $0.column, columns: ends.count) }
            group = []
            ends = []
        }
        for lesson in lessons.sorted(by: { ($0.minute, $0.id) < ($1.minute, $1.id) }) {
            if let latest = ends.max(), latest <= lesson.minute { flush() }
            if let free = ends.firstIndex(where: { $0 <= lesson.minute }) {
                ends[free] = lesson.endMinute
                group.append(Placed(lesson: lesson, column: free, columns: 0))
            } else {
                ends.append(lesson.endMinute)
                group.append(Placed(lesson: lesson, column: ends.count - 1, columns: 0))
            }
        }
        flush()
        return result
    }
}
