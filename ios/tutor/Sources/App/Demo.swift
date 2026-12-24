#if targetEnvironment(simulator)
import Foundation

/// Sample data for automatic screenshots: DEMO=<screen> in the simulator's environment. Not part of the iPhone build.
enum Demo: String {
    case day, week, lesson, move, editor, students, student, summary, settings, empty

    static let screen = ProcessInfo.processInfo.environment["DEMO"].flatMap(Demo.init(rawValue:))

    var tab: AppModel.Tab {
        switch self {
        case .students, .student: return .students
        case .summary: return .summary
        case .settings: return .settings
        default: return .schedule
        }
    }

    static func book(now: Date) -> Book {
        var b = Book()
        guard screen != .empty else { return b }
        let today = Day(now)
        let from = today.monday - 21
        let people: [(String, String, Int, Int, String)] = [
            ("Марко", "9 клас", 450, 60, "zoom.us/j/123456"), ("Софія", "11 клас, НМТ", 600, 90, "meet.google.com/abc"),
            ("Данило", "7 клас", 400, 60, ""), ("Анна", "10 клас", 450, 60, "@anna"), ("Тимофій", "5 клас", 350, 45, ""),
        ]
        for (i, p) in people.enumerated() {
            b.save(Student(name: p.0, grade: p.1, color: i, price: p.2, duration: p.3, link: p.4,
                           note: i == 0 ? "Любить геометрію, плутає знаки в рівняннях." : ""), now: now)
        }
        let plan: [(Int, Set<Int>, Int)] = [(0, [0, 3], 15 * 60), (1, [1, 3, 5], 17 * 60), (2, [2, 4], 16 * 60),
                                            (3, [0, 2, 3], 18 * 60 + 45), (4, [1, 4], 14 * 60)]
        for (i, days, minute) in plan {
            b.addWeekly(student: b.students[i].id, from: Moment(day: from, minute: minute), weekdays: days,
                        duration: people[i].3, interval: 1, reminds: true)
        }
        b.addOnce(student: b.students[2].id, at: Moment(day: today, minute: 11 * 60), duration: 60, reminds: true)
        let past = b.past(now: now)
        for (i, lesson) in past.enumerated() where i > 5 { b.setPaid(lesson, true) }
        if var last = b.past(student: b.students[0].id, now: now).first {
            last.topic = "Квадратні рівняння"
            last.homework = "§12, № 340–348"
            b.save(last)
        }
        if let moved = b.lessons(on: today.monday + 4).last {
            b.move(moved, to: Moment(day: today.monday + 5, minute: 11 * 60), duration: 60, scope: .one)
        }
        if let off = b.lessons(on: today.monday + 2).first { b.cancel(off, scope: .one, today: today) }
        return b
    }

    /// The lesson shown on the detail screen: Marko's, because he has a past topic and a link.
    @MainActor static func lesson() -> Lesson? {
        let book = AppModel.shared.book
        return book.students.first.flatMap { book.upcoming(student: $0.id, now: Date(), limit: 1).first }
    }
}
#endif
