import SwiftUI

struct StudentsView: View {
    @Environment(AppModel.self) private var model
    @State private var adding = false
    @State private var search = ""
    @State private var path: [UUID] = []

    private func list(archived: Bool) -> [Student] {
        model.book.students
            .filter { $0.archived == archived && (search.isEmpty || $0.name.localizedCaseInsensitiveContains(search)) }
            .sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                ForEach(list(archived: false)) { row($0) }
                let old = list(archived: true)
                if !old.isEmpty {
                    Section("Архів") { ForEach(old) { row($0) } }
                }
            }
            .listStyle(.plain)
            .overlay {
                if model.book.students.isEmpty {
                    ContentUnavailableView {
                        Label("Поки немає учнів", systemImage: "person.2")
                    } description: {
                        Text("Додай першого, а потім постав йому сталий розклад.")
                    } actions: {
                        Button("Додати учня") { adding = true }.buttonStyle(.borderedProminent)
                    }
                }
            }
            .navigationTitle("Учні")
            .navigationDestination(for: UUID.self) { StudentDetail(id: $0) }
            .modifier(SearchWhenLong(text: $search, isOn: model.book.students.count > 7))
            .toolbar {
                Button { adding = true } label: { Image(systemName: "plus") }.accessibilityLabel("Новий учень")
            }
            .sheet(isPresented: $adding) {
                StudentEditor(student: Student(color: model.book.students.count)) { path = [$0.id] }
            }
            #if targetEnvironment(simulator)
            .task { if Demo.screen == .student, let first = model.book.students.first { path = [first.id] } }
            #endif
        }
    }

    private func row(_ student: Student) -> some View {
        let schedule = model.book.scheduleText(student: student.id, today: .today)
        let debt = model.book.debt(student: student.id, now: Date())
        return NavigationLink(value: student.id) {
            HStack(spacing: 14) {
                Avatar(student: student)
                VStack(alignment: .leading, spacing: 3) {
                    Text(student.name).font(.body.weight(.medium))
                    let line = student.archived ? student.grade : schedule.isEmpty ? "Без сталого розкладу" : schedule
                    if !line.isEmpty { Text(line).font(.subheadline).foregroundStyle(.secondary).lineLimit(1) }
                }
                Spacer(minLength: 0)
                if debt > 0 {
                    Text(Format.money(debt, model.book.settings.currency))
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(Theme.debt)
                        .accessibilityLabel("Не оплачено \(Format.money(debt, model.book.settings.currency))")
                }
            }
            .padding(.vertical, 6)
        }
    }
}

private struct SearchWhenLong: ViewModifier {
    @Binding var text: String
    let isOn: Bool

    func body(content: Content) -> some View {
        if isOn { content.searchable(text: $text, prompt: "Пошук") } else { content }
    }
}

struct StudentDetail: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    let id: UUID
    @State private var editing = false
    @State private var adding = false
    @State private var opened: Lesson?

    var body: some View {
        if let student = model.book.student(id) {
            content(student)
        } else {
            ContentUnavailableView("Учня видалено", systemImage: "person.slash")
        }
    }

    private func content(_ student: Student) -> some View {
        Form {
            Section { header(student) }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            if !student.archived { timetable(student) }
            payments(student)
            Section("Нотатки") {
                TextField("Цілі, труднощі, домовленості…", text: note(student), axis: .vertical).lineLimit(3...)
            }
            history(student)
        }
        .navigationTitle(student.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { Button("Змінити") { editing = true } }
        .sheet(isPresented: $editing) { StudentEditor(student: student) { _ in } }
        .sheet(isPresented: $adding) {
            LessonEditor(time: Moment(day: .today + 1, minute: 15 * 60), student: student.id, weekly: true)
        }
        .sheet(item: $opened) { LessonSheet(lesson: $0) }
    }

    private func header(_ student: Student) -> some View {
        VStack(spacing: 12) {
            Avatar(student: student, size: 72)
            if !student.grade.isEmpty { Text(student.grade).foregroundStyle(.secondary) }
            HStack(spacing: 10) {
                if let url = Format.link(student.link) {
                    Button("Відеоурок", systemImage: "video") { openURL(url) }
                }
                if let url = Format.phone(student.phone) {
                    Button("Подзвонити", systemImage: "phone") { openURL(url) }
                }
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    private func timetable(_ student: Student) -> some View {
        Section("Сталий розклад") {
            ForEach(model.book.activeSlots(student: student.id, today: .today)) { slot in
                Button { opened = nextLesson(of: slot) } label: {
                    HStack {
                        Text(Format.weekdayFull[slot.start.weekday]).foregroundStyle(Color.primary)
                        if slot.interval == 2 { Text("раз на 2 тижні").font(.footnote).foregroundStyle(Color.secondary) }
                        Spacer()
                        Text("\(Format.time(slot.minute))–\(Format.time(slot.minute + slot.duration))")
                            .monospacedDigit()
                            .foregroundStyle(Color.secondary)
                    }
                }
                .swipeActions {
                    Button("Прибрати", role: .destructive) { remove(slot) }
                }
            }
            Button("Додати час", systemImage: "plus") { adding = true }
        }
    }

    @ViewBuilder private func payments(_ student: Student) -> some View {
        let unpaid = model.book.unpaid(student: student.id, now: Date())
        if student.price > 0 || !unpaid.isEmpty {
            let currency = model.book.settings.currency
            Section("Оплата") {
                LabeledContent("Ціна уроку", value: Format.money(student.price, currency))
                if unpaid.isEmpty {
                    LabeledContent("Борг", value: "немає")
                } else {
                    LabeledContent("Не оплачено: \(Format.lessons(unpaid.count))") {
                        Text(Format.money(model.book.debt(student: student.id, now: Date()), currency)).foregroundStyle(Theme.debt)
                    }
                    Button("Позначити все оплаченим") {
                        model.change(undo: "Позначено оплаченим") { $0.payAll(student: student.id, now: Date()) }
                    }
                }
            }
        }
    }

    @ViewBuilder private func history(_ student: Student) -> some View {
        let past = model.book.past(student: student.id, now: Date()).prefix(30)
        if !past.isEmpty {
            Section("Минулі уроки") {
                ForEach(Array(past)) { lesson in
                    Button { opened = lesson } label: { HistoryRow(lesson: lesson, owes: owes(lesson)) }
                }
            }
        }
    }

    private func owes(_ lesson: Lesson) -> Bool {
        !lesson.paid && !lesson.cancelled && model.book.price(of: lesson) > 0
    }

    private func note(_ student: Student) -> Binding<String> {
        Binding(get: { student.note }, set: { text in
            var s = student
            s.note = text
            model.change { $0.save(s, now: Date()) }
        })
    }

    /// The nearest date this slot gives, whether or not that lesson was moved or cancelled.
    private func nextLesson(of slot: Slot) -> Lesson? {
        let today = Day.today
        let all = model.book.lessons(in: today...(max(today, slot.start) + 60), student: slot.studentID)
        return all.first { $0.slotID == slot.id && !$0.cancelled && !$0.isOver(at: Date()) }
    }

    private func remove(_ slot: Slot) {
        guard let next = nextLesson(of: slot), let from = next.original else { return }
        model.change(undo: "Прибрано зі сталого розкладу") { $0.endSlot(slot.id, from: from, today: .today) }
    }
}

private struct HistoryRow: View {
    let lesson: Lesson
    let owes: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(Format.short(lesson.day)).foregroundStyle(lesson.cancelled ? Color.secondary : Color.primary)
                    .strikethrough(lesson.cancelled)
                if !lesson.topic.isEmpty { Text(lesson.topic).font(.subheadline).foregroundStyle(.secondary) }
            }
            Spacer()
            Text(lesson.cancelled ? "скасовано" : owes ? "не оплачено" : lesson.paid ? "оплачено" : "")
                .font(.footnote)
                .foregroundStyle(owes ? Theme.debt : Color.secondary)
        }
    }
}
