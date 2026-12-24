import Foundation

struct Student: Identifiable, Codable, Hashable {
    var id = UUID()
    var name = ""
    /// Free text: "9 клас", "НМТ".
    var grade = ""
    var color = 0
    /// Price of one lesson; 0 means payments are not tracked for this student.
    var price = 0
    var duration = 60
    var link = ""
    var phone = ""
    var note = ""
    var archived = false
}

/// A place in the permanent weekly timetable. `start` is its first lesson and sets the weekday.
struct Slot: Identifiable, Codable, Hashable {
    var id = UUID()
    var studentID: UUID
    var start: Day
    /// Last day the slot is in force, nil = no end.
    var end: Day?
    var minute: Int
    var duration: Int
    /// 1 = every week, 2 = every other week.
    var interval = 1
    var reminds = true

    func occurs(on day: Day) -> Bool {
        day >= start && day <= (end ?? day) && (day - start) % (7 * interval) == 0
    }

    func isActive(on day: Day) -> Bool { (end ?? day) >= day }
}

/// One lesson. Lessons of a slot are computed on the fly and are stored only
/// after something about that particular lesson changes.
struct Lesson: Identifiable, Codable, Hashable {
    var uid = UUID()
    var studentID: UUID
    var slotID: UUID?
    /// The date the timetable gives this lesson; with `slotID` it identifies the lesson even after a move.
    var original: Day?
    var day: Day
    var minute: Int
    var duration: Int
    var movedFrom: Moment?
    var cancelled = false
    var paid = false
    /// Fixed when paid or when the student's price changes; nil = the student's current price.
    var price: Int?
    var topic = ""
    var homework = ""
    var note = ""
    var reminds = true

    var id: String {
        if let slotID, let original { return "\(slotID)/\(original.n)" }
        return uid.uuidString
    }
    var isWeekly: Bool { slotID != nil }
    var start: Moment { Moment(day: day, minute: minute) }
    var endMinute: Int { minute + duration }
    func isOver(at now: Date) -> Bool { day.date(minute: endMinute) <= now }
    func overlaps(minute m: Int, duration d: Int) -> Bool { minute < m + d && m < endMinute }
}

struct Settings: Codable, Hashable {
    var remindersOn = true
    /// Minutes before a lesson.
    var leads = [15]
    var evening = false
    var eveningMinute = 20 * 60
    var dayStart = 8
    var dayEnd = 21
    var currency = "₴"
}
