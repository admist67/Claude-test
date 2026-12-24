import Foundation

/// Everything the tutor has entered, and all the rules of the timetable. No UI here, so it is tested on its own.
struct Book: Codable, Equatable {
    var students: [Student] = []
    var slots: [Slot] = []
    var lessons: [Lesson] = []
    var settings = Settings()

    enum Scope { case one, following }

    // MARK: Reading

    func student(_ id: UUID) -> Student? { students.first { $0.id == id } }

    func lessons(in days: ClosedRange<Day>, student: UUID? = nil) -> [Lesson] {
        func fits(_ id: UUID) -> Bool { student == nil || student == id }
        var result = lessons.filter { days.contains($0.day) && fits($0.studentID) }
        let stored = Set(lessons.lazy.filter(\.isWeekly).map(\.id))
        for slot in slots where fits(slot.studentID) {
            let step = 7 * slot.interval
            var day = slot.start
            if day < days.lowerBound {
                day = day + (days.lowerBound - day + step - 1) / step * step
            }
            let last = min(slot.end ?? days.upperBound, days.upperBound)
            while day <= last {
                let lesson = Lesson(studentID: slot.studentID, slotID: slot.id, original: day, day: day,
                                    minute: slot.minute, duration: slot.duration, reminds: slot.reminds)
                if !stored.contains(lesson.id) { result.append(lesson) }
                day = day + step
            }
        }
        return result.sorted { ($0.start, $0.id) < ($1.start, $1.id) }
    }

    func lessons(on day: Day) -> [Lesson] { lessons(in: day...day) }

    /// Finished lessons, newest first.
    func past(student: UUID? = nil, now: Date) -> [Lesson] {
        let today = Day(now)
        let first = (slots.filter { student == nil || $0.studentID == student }.map(\.start)
            + lessons.filter { student == nil || $0.studentID == student }.map(\.day)).min() ?? today
        guard first <= today else { return [] }
        return lessons(in: first...today, student: student).filter { $0.isOver(at: now) }.reversed()
    }

    func upcoming(student: UUID, now: Date, limit: Int) -> [Lesson] {
        let today = Day(now)
        return Array(lessons(in: today...(today + 90), student: student)
            .filter { !$0.isOver(at: now) && !$0.cancelled }.prefix(limit))
    }

    /// The student's latest earlier lesson that has a topic or homework written down.
    func previous(to lesson: Lesson) -> Lesson? {
        lessons.filter {
            $0.studentID == lesson.studentID && !$0.cancelled && $0.start < lesson.start
                && !($0.topic.isEmpty && $0.homework.isEmpty)
        }.max { $0.start < $1.start }
    }

    func activeSlots(student: UUID, today: Day) -> [Slot] {
        slots.filter { $0.studentID == student && $0.isActive(on: today) }
            .sorted { ($0.start.weekday, $0.minute) < ($1.start.weekday, $1.minute) }
    }

    /// "Пн, Чт 15:00 · Сб 10:00"
    func scheduleText(student: UUID, today: Day) -> String {
        var groups: [(minute: Int, days: [Int])] = []
        for slot in activeSlots(student: student, today: today) {
            if let i = groups.firstIndex(where: { $0.minute == slot.minute }) {
                if !groups[i].days.contains(slot.start.weekday) { groups[i].days.append(slot.start.weekday) }
            } else {
                groups.append((slot.minute, [slot.start.weekday]))
            }
        }
        return groups.map { g in
            g.days.map { Format.weekdayShort[$0] }.joined(separator: ", ") + " " + Format.time(g.minute)
        }.joined(separator: " · ")
    }

    // MARK: Free time

    /// Lessons that overlap the given time. `ignoring` is the lesson being moved,
    /// `wholeSlot` also ignores the rest of its weekly slot.
    func conflicts(at time: Moment, duration: Int, ignoring: Lesson? = nil, wholeSlot: Bool = false) -> [Lesson] {
        lessons(on: time.day).filter { other in
            if other.cancelled || other.id == ignoring?.id { return false }
            if wholeSlot, let slot = ignoring?.slotID, other.slotID == slot { return false }
            return other.overlaps(minute: time.minute, duration: duration)
        }
    }

    /// First clash of a weekly lesson within the next eight times it takes place.
    func weeklyConflict(from time: Moment, duration: Int, interval: Int, ignoring: Lesson? = nil) -> Lesson? {
        for i in 0..<8 {
            let at = Moment(day: time.day + i * 7 * interval, minute: time.minute)
            if let hit = conflicts(at: at, duration: duration, ignoring: ignoring, wholeSlot: true).first { return hit }
        }
        return nil
    }

    /// Start times at which a lesson fits into the working hours: every half hour and right after other lessons.
    func freeStarts(on day: Day, duration: Int, ignoring: Lesson? = nil, now: Date) -> [Int] {
        let (open, close) = (settings.dayStart * 60, settings.dayEnd * 60)
        guard close - duration >= open else { return [] }
        let busy = lessons(on: day).filter { !$0.cancelled && $0.id != ignoring?.id }
        let candidates = Set(Array(stride(from: open, through: close - duration, by: 30)) + busy.map(\.endMinute))
        return candidates.filter { m in
            m >= open && m + duration <= close && day.date(minute: m) > now
                && !busy.contains { $0.overlaps(minute: m, duration: duration) }
        }.sorted()
    }

    // MARK: Changing lessons

    mutating func save(_ lesson: Lesson) {
        if let i = lessons.firstIndex(where: { $0.id == lesson.id }) {
            lessons[i] = lesson
        } else {
            lessons.append(lesson)
        }
    }

    mutating func addOnce(student: UUID, at time: Moment, duration: Int, reminds: Bool) {
        lessons.append(Lesson(studentID: student, day: time.day, minute: time.minute, duration: duration, reminds: reminds))
    }

    /// One weekly slot per chosen weekday, each starting on its first date from `time.day` on.
    mutating func addWeekly(student: UUID, from time: Moment, weekdays: Set<Int>, duration: Int, interval: Int, reminds: Bool) {
        for weekday in weekdays.sorted() {
            slots.append(Slot(studentID: student, start: time.day + (weekday - time.day.weekday + 7) % 7,
                              minute: time.minute, duration: duration, interval: interval, reminds: reminds))
        }
    }

    mutating func move(_ lesson: Lesson, to time: Moment, duration: Int, scope: Scope) {
        if scope == .following, let slotID = lesson.slotID, let original = lesson.original,
           let i = slots.firstIndex(where: { $0.id == slotID }) {
            moveFollowing(lesson, original: original, slotAt: i, to: time, duration: duration)
            return
        }
        var moved = lesson
        let from = lesson.movedFrom ?? lesson.start
        moved.day = time.day
        moved.minute = time.minute
        moved.duration = duration
        moved.movedFrom = from == time ? nil : from
        moved.cancelled = false
        save(moved)
    }

    /// Ends the old slot before this lesson and continues it as a new one, so past lessons keep their real time.
    private mutating func moveFollowing(_ lesson: Lesson, original: Day, slotAt i: Int, to time: Moment, duration: Int) {
        let old = slots[i]
        let shift = time.day - original
        var new = old
        new.id = UUID()
        new.start = time.day
        new.end = old.end.map { $0 + shift }
        new.minute = time.minute
        new.duration = duration
        for k in lessons.indices where lessons[k].slotID == old.id && lessons[k].original! >= original {
            let isThis = lessons[k].id == lesson.id
            let day = lessons[k].original! + shift
            lessons[k].slotID = new.id
            lessons[k].original = day
            if isThis { lessons[k].cancelled = false }
            // Lessons the tutor already moved by hand stay where they were put.
            if isThis || lessons[k].movedFrom == nil {
                lessons[k].day = day
                lessons[k].minute = time.minute
                lessons[k].duration = duration
                lessons[k].movedFrom = nil
            }
        }
        closeSlot(at: i, before: original)
        slots.append(new)
    }

    private mutating func closeSlot(at i: Int, before day: Day) {
        slots[i].end = min(slots[i].end ?? day, day - 1)
        if slots[i].end! < slots[i].start { slots.remove(at: i) }
    }

    mutating func cancel(_ lesson: Lesson, scope: Scope, today: Day) {
        if scope == .following, let slotID = lesson.slotID, let original = lesson.original {
            endSlot(slotID, from: original, today: today)
        } else {
            var l = lesson
            l.cancelled = true
            save(l)
        }
    }

    mutating func restore(_ lesson: Lesson) {
        var l = lesson
        l.cancelled = false
        save(l)
    }

    /// Takes a lesson out for good. A weekly one can only be cancelled: the timetable would bring it back.
    mutating func delete(_ lesson: Lesson) {
        guard !lesson.isWeekly else { return }
        lessons.removeAll { $0.id == lesson.id }
    }

    /// Stops a weekly slot from the given date. Lessons already held or paid for stay as single ones.
    mutating func endSlot(_ id: UUID, from day: Day, today: Day) {
        guard let i = slots.firstIndex(where: { $0.id == id }) else { return }
        lessons = lessons.compactMap { l in
            guard l.slotID == id, l.original! >= day else { return l }
            guard l.paid || l.day < today else { return nil }
            var kept = l
            kept.slotID = nil
            kept.original = nil
            if kept.day >= today { kept.cancelled = true }
            return kept
        }
        closeSlot(at: i, before: day)
    }

    /// Cancels what is still ahead on that day.
    mutating func cancelDay(_ day: Day, now: Date) {
        for lesson in lessons(on: day) where !lesson.cancelled && !lesson.isOver(at: now) {
            cancel(lesson, scope: .one, today: day)
        }
    }

    /// For a weekly lesson the choice applies to the whole slot.
    mutating func setReminds(_ lesson: Lesson, _ on: Bool) {
        guard let slotID = lesson.slotID, let i = slots.firstIndex(where: { $0.id == slotID }) else {
            var l = lesson
            l.reminds = on
            return save(l)
        }
        slots[i].reminds = on
        for k in lessons.indices where lessons[k].slotID == slotID { lessons[k].reminds = on }
    }

    // MARK: Students

    mutating func save(_ student: Student, now: Date) {
        guard let i = students.firstIndex(where: { $0.id == student.id }) else {
            students.append(student)
            return
        }
        let oldPrice = students[i].price
        if oldPrice != student.price && oldPrice > 0 {
            // A new price must not change what past lessons cost.
            for var lesson in past(student: student.id, now: now) where lesson.price == nil {
                lesson.price = oldPrice
                save(lesson)
            }
        }
        students[i] = student
    }

    /// Keeps the history, clears the timetable from tomorrow on.
    mutating func archive(_ id: UUID, today: Day) {
        guard let i = students.firstIndex(where: { $0.id == id }) else { return }
        students[i].archived = true
        for slot in slots where slot.studentID == id { endSlot(slot.id, from: today + 1, today: today) }
        lessons.removeAll { $0.studentID == id && $0.slotID == nil && $0.day > today && !$0.paid }
    }

    mutating func deleteStudent(_ id: UUID) {
        students.removeAll { $0.id == id }
        slots.removeAll { $0.studentID == id }
        lessons.removeAll { $0.studentID == id }
    }

    // MARK: Payments

    func price(of lesson: Lesson) -> Int { lesson.price ?? student(lesson.studentID)?.price ?? 0 }

    func unpaid(student: UUID, now: Date) -> [Lesson] {
        past(student: student, now: now).filter { !$0.cancelled && !$0.paid && price(of: $0) > 0 }
    }

    func debt(student: UUID, now: Date) -> Int { unpaid(student: student, now: now).reduce(0) { $0 + price(of: $1) } }

    mutating func setPaid(_ lesson: Lesson, _ paid: Bool) {
        var l = lesson
        l.price = price(of: lesson)
        l.paid = paid
        save(l)
    }

    mutating func payAll(student: UUID, now: Date) {
        for lesson in unpaid(student: student, now: now) { setPaid(lesson, true) }
    }

    struct Summary: Equatable {
        var held = 0
        var minutes = 0
        var earned = 0
        var paid = 0
        var cancelled = 0
        var ahead = 0
    }

    func summary(month: Day, now: Date) -> Summary {
        var s = Summary()
        for lesson in lessons(in: month.firstOfMonth...(month.nextMonth - 1)) {
            if lesson.cancelled {
                s.cancelled += 1
                continue
            }
            // Money for a lesson still ahead counts as received once it is paid.
            if lesson.paid { s.paid += price(of: lesson) }
            guard lesson.isOver(at: now) else {
                s.ahead += 1
                continue
            }
            s.held += 1
            s.minutes += lesson.duration
            s.earned += price(of: lesson)
        }
        return s
    }
}
