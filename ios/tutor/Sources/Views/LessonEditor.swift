import SwiftUI

/// Adds a single lesson or a place in the weekly timetable.
struct LessonEditor: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    @State private var studentID: UUID?
    @State private var date: Date
    @State private var duration = 60
    @State private var weekly: Bool
    @State private var weekdays: Set<Int>
    @State private var interval = 1
    @State private var reminds = true
    @State private var addingStudent = false

    init(time: Moment, student: UUID? = nil, weekly: Bool = false) {
        _date = State(initialValue: time.date)
        _studentID = State(initialValue: student)
        _weekly = State(initialValue: weekly)
        _weekdays = State(initialValue: [time.day.weekday])
    }

    private var students: [Student] { model.book.students.filter { !$0.archived }.sorted { $0.name < $1.name } }

    private var conflict: Lesson? {
        let time = Moment(date)
        guard weekly else { return model.book.conflicts(at: time, duration: duration).first }
        return weekdays.sorted().lazy.compactMap { weekday in
            let first = Moment(day: time.day + (weekday - time.day.weekday + 7) % 7, minute: time.minute)
            return model.book.weeklyConflict(from: first, duration: duration, interval: interval)
        }.first
    }

    var body: some View {
        NavigationStack {
            Form {
                Section { studentRow }
                Section {
                    Picker("Повторення", selection: $weekly) {
                        Text("Один раз").tag(false)
                        Text("Щотижня").tag(true)
                    }
                    .pickerStyle(.segmented)
                    DatePicker(weekly ? "Починаючи з" : "Дата", selection: $date, displayedComponents: .date)
                    if weekly { weekdayRow }
                    DatePicker("Початок", selection: $date, displayedComponents: .hourAndMinute)
                    DurationPicker(duration: $duration)
                    FreeTimes(date: $date, duration: duration)
                    if weekly {
                        Picker("Як часто", selection: $interval) {
                            Text("Щотижня").tag(1)
                            Text("Раз на 2 тижні").tag(2)
                        }
                    }
                }
                if let conflict { ConflictRow(lesson: conflict) }
                Section { Toggle("Нагадувати", isOn: $reminds) }
            }
            .navigationTitle("Новий урок")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Закрити") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Додати") { save() }.disabled(studentID == nil || (weekly && weekdays.isEmpty))
                }
            }
            .sheet(isPresented: $addingStudent) {
                StudentEditor(student: Student(color: model.book.students.count)) { studentID = $0.id }
            }
            .onAppear {
                if studentID == nil, students.count == 1 { studentID = students[0].id }
                useStudentDuration()
            }
            .onChange(of: studentID) { useStudentDuration() }
            .onChange(of: Day(date)) { old, new in
                // Follow the date until the tutor picks several weekdays by hand.
                if weekdays == [old.weekday] { weekdays = [new.weekday] }
            }
        }
    }

    @ViewBuilder private var studentRow: some View {
        if students.isEmpty {
            Button("Додати учня", systemImage: "person.badge.plus") { addingStudent = true }
        } else {
            Picker("Учень", selection: $studentID) {
                Text("Вибрати").tag(UUID?.none)
                ForEach(students) { Text($0.name).tag(UUID?.some($0.id)) }
            }
            Button("Новий учень", systemImage: "person.badge.plus") { addingStudent = true }
        }
    }

    private var weekdayRow: some View {
        HStack(spacing: 4) {
            ForEach(0..<7, id: \.self) { i in
                let isOn = weekdays.contains(i)
                Button {
                    if isOn { weekdays.remove(i) } else { weekdays.insert(i) }
                } label: {
                    Text(Format.weekdayShort[i])
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(isOn ? Color(.systemBackground) : Color.primary)
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .background(isOn ? Color.accentColor : Color(.tertiarySystemFill),
                                    in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(Format.weekdayFull[i])
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
    }

    private func useStudentDuration() {
        if let id = studentID, let student = model.book.student(id) { duration = student.duration }
    }

    private func save() {
        guard let studentID else { return }
        let time = Moment(date)
        model.change(undo: weekly ? "Додано до сталого розкладу" : "Урок додано") { book in
            if weekly {
                book.addWeekly(student: studentID, from: time, weekdays: weekdays, duration: duration,
                               interval: interval, reminds: reminds)
            } else {
                book.addOnce(student: studentID, at: time, duration: duration, reminds: reminds)
            }
        }
        // Show what has just been added.
        model.day = weekly ? weekdays.map { time.day + ($0 - time.day.weekday + 7) % 7 }.min() ?? time.day : time.day
        if reminds { model.askForNotifications() }
        dismiss()
    }
}
