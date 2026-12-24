// Tests of the timetable rules. Run: swiftc Sources/Core/*.swift Tests/main.swift -o /tmp/t && /tmp/t
import Foundation

setenv("TZ", "Europe/Kyiv", 1)
NSTimeZone.default = TimeZone(identifier: "Europe/Kyiv")!

var failed = 0
var passed = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) {
    if ok { passed += 1 } else { failed += 1; print("FAIL line \(line): \(what)") }
}
func eq<T: Equatable>(_ a: T, _ b: T, _ what: String, line: Int = #line) {
    check(a == b, "\(what): got \(a), expected \(b)", line: line)
}

let thu = Day(2026, 12, 24)
let mon = Day(2026, 12, 28)
let now = thu.date(minute: 12 * 60)

func sample(_ price: Int = 400) -> (Book, Student) {
    var b = Book()
    let s = Student(name: "Марко", price: price)
    b.save(s, now: now)
    return (b, s)
}
func days(_ b: Book, _ r: ClosedRange<Day>) -> [Int] { b.lessons(in: r).map(\.day.n) }

// Dates
eq(thu.weekday, 3, "24 Dec 2026 is a Thursday")
eq(thu.monday, Day(2026, 12, 21), "monday")
eq(Day(1969, 12, 29).weekday, 0, "weekday before 1970")
eq(Day(2026, 12, 31) + 1, Day(2027, 1, 1), "year change")
eq(Day(2026, 12, 5).nextMonth, Day(2027, 1, 1), "next month")
eq(Day(2027, 1, 5).previousMonth, Day(2026, 12, 1), "previous month")
eq(Day(thu.date(minute: 1439)), thu, "date round trip")
eq(Moment(thu.date(minute: 905)).minute, 905, "minute round trip")
eq(Moment(Day(2027, 3, 28).date(minute: 900)).minute, 900, "15:00 on the day clocks change")
eq(Day(thu.date(minute: 1500)), thu + 1, "past midnight")

// Weekly timetable
do {
    var (b, s) = sample()
    b.addWeekly(student: s.id, from: Moment(day: thu, minute: 900), weekdays: [0, 3], duration: 60, interval: 1, reminds: true)
    eq(b.slots.map(\.start), [mon, thu], "first dates")
    eq(days(b, thu...(thu + 13)), [thu.n, mon.n, thu.n + 7, mon.n + 7], "two weeks")
    eq(b.lessons(in: (thu - 30)...(thu - 1)).count, 0, "nothing before the start")
    eq(b.lessons(on: Day(2027, 4, 1)).first?.minute, 900, "same wall clock after the clock change")
    eq(b.scheduleText(student: s.id, today: thu), "Пн, Чт 15:00", "schedule text")

    // One lesson moved to another day
    let first = b.lessons(on: thu)[0]
    b.move(first, to: Moment(day: thu + 1, minute: 600), duration: 90, scope: .one)
    eq(b.lessons(on: thu).count, 0, "left the old day")
    let moved = b.lessons(on: thu + 1)[0]
    eq(moved.movedFrom, Moment(day: thu, minute: 900), "remembers where from")
    eq(b.lessons(on: thu + 7).count, 1, "next week untouched")
    b.move(moved, to: Moment(day: thu + 2, minute: 600), duration: 60, scope: .one)
    eq(b.lessons(on: thu + 2)[0].movedFrom, Moment(day: thu, minute: 900), "second move keeps the first origin")
    b.move(b.lessons(on: thu + 2)[0], to: Moment(day: thu, minute: 900), duration: 60, scope: .one)
    eq(b.lessons(on: thu)[0].movedFrom, nil, "moved back")
    eq(b.lessons.count, 1, "one stored record")

    // Cancel one, restore
    b.cancel(b.lessons(on: mon)[0], scope: .one, today: thu)
    check(b.lessons(on: mon)[0].cancelled, "cancelled stays visible")
    check(!b.lessons(on: mon + 7)[0].cancelled, "others not cancelled")
    b.restore(b.lessons(on: mon)[0])
    check(!b.lessons(on: mon)[0].cancelled, "restored")
}

// Every other week
do {
    var (b, s) = sample()
    b.addWeekly(student: s.id, from: Moment(day: thu, minute: 900), weekdays: [3], duration: 60, interval: 2, reminds: true)
    eq(days(b, (thu + 1)...(thu + 30)), [thu.n + 14, thu.n + 28], "every other week")
}

// Move this and all following
do {
    var (b, s) = sample()
    b.addWeekly(student: s.id, from: Moment(day: thu, minute: 900), weekdays: [3], duration: 60, interval: 1, reminds: true)
    var noted = b.lessons(on: thu + 14)[0]
    noted.topic = "Похідна"
    b.save(noted)
    b.cancel(b.lessons(on: thu + 21)[0], scope: .one, today: thu)
    b.move(b.lessons(on: thu + 28)[0], to: Moment(day: thu + 29, minute: 500), duration: 60, scope: .one)
    b.move(b.lessons(on: thu + 7)[0], to: Moment(day: thu + 5, minute: 1000), duration: 90, scope: .following)
    eq(days(b, thu...(thu + 34)), [0, 5, 12, 19, 29, 33].map { thu.n + $0 }, "old time before, new time after, hand-moved kept")
    eq(b.lessons(on: thu)[0].minute, 900, "past keeps its time")
    eq(b.lessons(on: thu + 12)[0].topic, "Похідна", "notes travel")
    eq(b.lessons(on: thu + 12)[0].minute, 1000, "noted lesson has the new time")
    eq(b.lessons(on: thu + 12)[0].duration, 90, "noted lesson has the new duration")
    check(b.lessons(on: thu + 19)[0].cancelled, "cancelled week stays cancelled")
    eq(b.slots.count, 2, "two slots")
    // From the very first lesson: the old slot disappears.
    b.move(b.lessons(on: thu)[0], to: Moment(day: thu, minute: 960), duration: 60, scope: .following)
    eq(b.slots.count, 2, "no empty slot left")
    eq(b.lessons(on: thu)[0].minute, 960, "new time")
    eq(b.lessons(on: thu + 7).count, 0, "the end of the old slot still holds")
}

// Move to a later week together with the rest
do {
    var (b, s) = sample()
    b.addWeekly(student: s.id, from: Moment(day: thu, minute: 900), weekdays: [3], duration: 60, interval: 1, reminds: true)
    b.move(b.lessons(on: thu)[0], to: Moment(day: thu + 8, minute: 900), duration: 60, scope: .following)
    eq(days(b, thu...(thu + 20)), [thu.n + 8, thu.n + 15], "starts a week later on Friday")
}

// Cancel this and all following
do {
    var (b, s) = sample()
    b.addWeekly(student: s.id, from: Moment(day: thu - 14, minute: 900), weekdays: [3], duration: 60, interval: 1, reminds: true)
    b.setPaid(b.lessons(on: thu + 14)[0], true)
    var topic = b.lessons(on: thu + 21)[0]
    topic.topic = "x"
    b.save(topic)
    b.cancel(b.lessons(on: thu + 7)[0], scope: .following, today: thu)
    eq(b.lessons(in: (thu - 14)...(thu + 60)).filter { !$0.cancelled }.map(\.day.n), [-14, -7, 0].map { thu.n + $0 }, "only earlier ones left")
    eq(b.lessons(on: thu + 14).map(\.paid), [true], "the prepaid one is kept, cancelled")
    b.cancel(b.lessons(on: thu - 14)[0], scope: .following, today: thu)
    eq(b.slots.count, 0, "slot gone")
}

// Single lessons
do {
    var (b, s) = sample()
    b.addOnce(student: s.id, at: Moment(day: thu, minute: 600), duration: 45, reminds: false)
    b.move(b.lessons(on: thu)[0], to: Moment(day: mon, minute: 610), duration: 45, scope: .one)
    eq(b.lessons(on: thu).count, 0, "single moved")
    eq(b.lessons(on: mon)[0].movedFrom?.minute, 600, "single origin")
    b.cancel(b.lessons(on: mon)[0], scope: .one, today: thu)
    eq(b.lessons(on: mon).count, 1, "single cancelled")
    b.delete(b.lessons(on: mon)[0])
    eq(b.lessons(on: mon).count, 0, "single deleted")
}

// Clashes and free time
do {
    var (b, s) = sample()
    b.addWeekly(student: s.id, from: Moment(day: mon, minute: 600), weekdays: [0], duration: 60, interval: 1, reminds: true)
    b.addOnce(student: s.id, at: Moment(day: mon, minute: 700), duration: 45, reminds: true)
    let l = b.lessons(on: mon)[0]
    eq(b.conflicts(at: Moment(day: mon, minute: 659), duration: 30).count, 1, "one minute overlap")
    eq(b.conflicts(at: Moment(day: mon, minute: 660), duration: 40).count, 0, "back to back is fine")
    eq(b.conflicts(at: Moment(day: mon, minute: 610), duration: 30, ignoring: l).count, 0, "not with itself")
    eq(b.weeklyConflict(from: Moment(day: mon - 21, minute: 720), duration: 60, interval: 1)?.day, mon, "weekly clash weeks ahead")
    eq(b.weeklyConflict(from: Moment(day: mon, minute: 630), duration: 30, interval: 1, ignoring: l), nil, "not with its own slot")
    let free = b.freeStarts(on: mon, duration: 60, now: now)
    check(!free.contains(570) && !free.contains(600) && !free.contains(660), "busy times are not offered")
    check(free.contains(540) && free.contains(745) && free.contains(1200), "free times are offered")
    check(!free.contains(1230), "must end within working hours")
    check(b.freeStarts(on: thu, duration: 60, now: now).allSatisfy { $0 > 720 }, "today only later than now")
    b.cancel(l, scope: .one, today: thu)
    check(b.freeStarts(on: mon, duration: 60, now: now).contains(600), "cancelled time is free")
    b.cancelDay(mon, now: now)
    check(b.lessons(on: mon).allSatisfy(\.cancelled), "whole day off")
    check(b.lessons(on: mon + 7).allSatisfy { !$0.cancelled }, "next week works")
}

// Payments
do {
    var (b, s) = sample()
    b.addWeekly(student: s.id, from: Moment(day: thu - 21, minute: 900), weekdays: [3], duration: 60, interval: 1, reminds: true)
    eq(b.debt(student: s.id, now: now), 1200, "three held, today's still ahead")
    b.setPaid(b.lessons(on: thu - 21)[0], true)
    eq(b.debt(student: s.id, now: now), 800, "one paid")
    b.cancel(b.lessons(on: thu - 14)[0], scope: .one, today: thu)
    eq(b.debt(student: s.id, now: now), 400, "cancelled costs nothing")
    s.price = 500
    b.save(s, now: now)
    eq(b.debt(student: s.id, now: now), 400, "a new price leaves the past alone")
    eq(b.price(of: b.lessons(on: thu)[0]), 500, "new price from now on")
    let sum = b.summary(month: thu, now: now)
    eq(sum, Book.Summary(held: 2, minutes: 120, earned: 800, paid: 400, cancelled: 1, ahead: 2), "month summary")
    b.payAll(student: s.id, now: now)
    eq(b.debt(student: s.id, now: now), 0, "all paid")
    b.archive(s.id, today: thu)
    eq(b.lessons(in: (thu + 1)...(thu + 60)).count, 0, "archived: nothing ahead")
    eq(b.past(student: s.id, now: now).count, 3, "archived: history kept")
    b.deleteStudent(s.id)
    check(b.students.isEmpty && b.slots.isEmpty && b.lessons.isEmpty, "deleted")
}

// Reminders
do {
    var (b, s) = sample()
    b.settings.leads = [15, 1440]
    b.settings.evening = true
    b.addWeekly(student: s.id, from: Moment(day: thu, minute: 900), weekdays: [3], duration: 60, interval: 1, reminds: true)
    var r = b.reminders(now: now)
    eq(r[0].title, "Марко через 15 хв", "title")
    eq(r[0].fire, thu.date(minute: 885), "15 minutes before")
    eq(r[1].title, "Завтра о 15:00: Марко", "a day before")
    eq(r[2].title, "Завтра 1 урок", "evening")
    eq(r.last?.id, "refresh", "asks to reopen")
    eq(Set(r.map(\.id)).count, r.count, "unique ids")
    b.cancel(b.lessons(on: thu)[0], scope: .one, today: thu)
    r = b.reminders(now: now)
    check(!r.contains { $0.fire == thu.date(minute: 885) }, "cancelled lesson is silent")
    b.move(b.lessons(on: thu + 7)[0], to: Moment(day: thu + 8, minute: 600), duration: 60, scope: .one)
    check(b.reminders(now: now).contains { $0.fire == (thu + 8).date(minute: 585) }, "moved lesson reminds at the new time")
    b.setReminds(b.lessons(on: thu + 14)[0], false)
    check(b.reminders(now: now).allSatisfy { $0.id.hasPrefix("evening") || $0.id == "refresh" }, "slot switched off")
    b.settings.evening = false
    eq(b.reminders(now: now).count, 0, "nothing to remind")
    for h in 8..<20 {
        b.addWeekly(student: s.id, from: Moment(day: thu, minute: h * 60), weekdays: [0, 1, 2, 3, 4], duration: 60, interval: 1, reminds: true)
    }
    eq(b.reminders(now: now).count, 61, "stays under the system limit of 64")
    b.settings.remindersOn = false
    eq(b.reminders(now: now).count, 0, "switched off")
}

// Side by side
do {
    let s = UUID()
    func at(_ m: Int, _ d: Int) -> Lesson { Lesson(studentID: s, day: thu, minute: m, duration: d) }
    let p = Placed.layout([at(600, 60), at(630, 60), at(660, 60), at(720, 60)])
    eq(p.map(\.column), [0, 1, 0, 0], "columns")
    eq(p.map(\.columns), [2, 2, 2, 1], "widths")
}

// Texts
eq([1, 2, 5, 11, 12, 21, 22, 111].map(Format.lessons), ["1 урок", "2 уроки", "5 уроків", "11 уроків", "12 уроків", "21 урок", "22 уроки", "111 уроків"], "plurals")
eq(Format.money(1234500, "₴"), "1\u{00A0}234\u{00A0}500\u{00A0}₴", "money")
eq(Format.duration(90), "1 год 30 хв", "duration")
eq(Format.full(thu, today: thu), "Сьогодні, 24 грудня", "today")
eq(Format.link("zoom.us/j/1")?.absoluteString, "https://zoom.us/j/1", "bare link")
eq(Format.link("@marko")?.absoluteString, "https://t.me/marko", "telegram")
eq(Format.link("https://meet.google.com/a")?.absoluteString, "https://meet.google.com/a", "full link")
eq(Format.link("колись потім"), nil, "not a link")
eq(Format.phone("+38 (067) 123-45-67")?.absoluteString, "tel:+380671234567", "phone")

// Saving to a file
do {
    var (b, s) = sample()
    b.addWeekly(student: s.id, from: Moment(day: thu, minute: 900), weekdays: [0, 3], duration: 60, interval: 1, reminds: true)
    b.move(b.lessons(on: thu)[0], to: Moment(day: thu + 1, minute: 600), duration: 90, scope: .one)
    let data = try JSONEncoder().encode(b)
    eq(try JSONDecoder().decode(Book.self, from: data), b, "round trip")
    check(String(decoding: data, as: UTF8.self).contains("\"2026-12-24\""), "readable dates")
}

print("\(passed) passed, \(failed) failed")
exit(failed == 0 ? 0 : 1)
