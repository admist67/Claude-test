import SwiftUI

/// Everything about one lesson: join, move, cancel, pay, write down.
struct LessonSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State var lesson: Lesson
    @State private var moving = false
    @State private var confirmCancel = false

    private var student: Student? { model.book.student(lesson.studentID) }

    var body: some View {
        NavigationStack {
            Form {
                Section { header }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                if let last = model.book.previous(to: lesson) { previous(last) }
                Section("Цей урок") {
                    TextField("Тема", text: $lesson.topic, axis: .vertical)
                    TextField("Домашнє завдання", text: $lesson.homework, axis: .vertical)
                    TextField("Нотатки", text: $lesson.note, axis: .vertical).lineLimit(2...)
                }
                if !lesson.cancelled {
                    Section {
                        Toggle(lesson.isWeekly ? "Нагадувати про ці уроки" : "Нагадати про урок", isOn: Binding(
                            get: { lesson.reminds },
                            set: { on in
                                lesson.reminds = on
                                model.change { $0.setReminds(lesson, on) }
                                if on { model.askForNotifications() }
                            }))
                    } footer: {
                        if lesson.reminds && !model.book.settings.remindersOn {
                            Text("Нагадування вимкнено в налаштуваннях.")
                        }
                    }
                }
            }
            .navigationTitle(student?.name ?? "Урок")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Готово") { dismiss() } }
            }
            .onChange(of: [lesson.topic, lesson.homework, lesson.note]) {
                model.change { $0.save(lesson) }
            }
            .sheet(isPresented: $moving) {
                MoveSheet(lesson: lesson) { dismiss() }
            }
            #if targetEnvironment(simulator)
            .task { if Demo.screen == .move { moving = true } }
            #endif
        }
        .presentationDetents([.large])
    }

    private var header: some View {
        VStack(spacing: 18) {
            VStack(spacing: 6) {
                Text(Format.span(lesson))
                    .font(.system(size: 34, weight: .semibold, design: .rounded).monospacedDigit())
                    .strikethrough(lesson.cancelled)
                Text(Format.full(lesson.day)).foregroundStyle(.secondary)
                if let status { Text(status).font(.footnote).foregroundStyle(.secondary) }
            }
            if !lesson.cancelled, let url = Format.link(student?.link ?? "") {
                Button { openURL(url) } label: {
                    // Not a Label: inside a Form its icon takes the tint and vanishes on the tinted button.
                    HStack(spacing: 8) {
                        Image(systemName: "video.fill")
                        Text("Почати урок").fontWeight(.semibold)
                    }
                    .foregroundStyle(Color(.systemBackground))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
            }
            HStack(spacing: 10) {
                action("Перенести", "arrow.uturn.right") { moving = true }
                if lesson.cancelled {
                    action("Повернути", "arrow.counterclockwise") {
                        model.change { $0.restore(lesson) }
                        dismiss()
                    }
                } else {
                    action("Скасувати", "xmark") { confirmCancel = true }
                        .confirmationDialog(cancelQuestion, isPresented: $confirmCancel, titleVisibility: .visible) { cancelButtons }
                }
                if !lesson.cancelled && model.book.price(of: lesson) > 0 {
                    action(lesson.paid ? "Оплачено" : "Оплата", lesson.paid ? "checkmark.circle.fill" : "circle") { togglePaid() }
                        .accessibilityValue(lesson.paid ? "оплачено" : "не оплачено")
                }
            }
        }
        .padding(.vertical, 8)
    }

    private var status: String? {
        if lesson.cancelled { return "Скасовано" }
        if let from = lesson.movedFrom { return "Перенесено з: \(Format.short(from.day)), \(Format.time(from.minute))" }
        return lesson.isWeekly ? "За сталим розкладом" : nil
    }

    private func action(_ title: String, _ icon: String, run: @escaping () -> Void) -> some View {
        Button(action: run) {
            VStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 18, weight: .medium)).frame(height: 22)
                Text(title).font(.caption.weight(.medium)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        // Several buttons in one Form row need an explicit style, or a tap triggers all of them.
        .buttonStyle(.borderless)
    }

    private func previous(_ last: Lesson) -> some View {
        Section("Минулого разу, \(Format.date(last.day))") {
            if !last.topic.isEmpty { LabeledContent("Тема", value: last.topic) }
            if !last.homework.isEmpty { LabeledContent("ДЗ", value: last.homework) }
        }
    }

    private var cancelQuestion: String {
        lesson.isWeekly ? "Скасувати лише цей урок чи прибрати його зі сталого розкладу?" : "Скасувати урок?"
    }

    @ViewBuilder private var cancelButtons: some View {
        if lesson.isWeekly {
            Button("Лише цей урок", role: .destructive) { cancel(.one) }
            Button("Цей і всі наступні", role: .destructive) { cancel(.following) }
        } else {
            Button("Скасувати урок", role: .destructive) { cancel(.one) }
            Button("Видалити з розкладу", role: .destructive) {
                model.change(undo: "Урок видалено") { $0.delete(lesson) }
                dismiss()
            }
        }
        Button("Не скасовувати", role: .cancel) {}
    }

    private func cancel(_ scope: Book.Scope) {
        model.change(undo: scope == .one ? "Урок скасовано" : "Прибрано зі сталого розкладу") {
            $0.cancel(lesson, scope: scope, today: .today)
        }
        dismiss()
    }

    private func togglePaid() {
        let paid = !lesson.paid
        model.change { $0.setPaid(lesson, paid) }
        lesson.price = model.book.price(of: lesson)
        lesson.paid = paid
    }
}

struct MoveSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let lesson: Lesson
    let onMoved: () -> Void

    @State private var date: Date
    @State private var duration: Int
    @State private var scope = Book.Scope.one

    init(lesson: Lesson, onMoved: @escaping () -> Void) {
        self.lesson = lesson
        self.onMoved = onMoved
        _date = State(initialValue: lesson.start.date)
        _duration = State(initialValue: lesson.duration)
    }

    private var conflict: Lesson? {
        if scope == .following {
            let interval = model.book.slots.first { $0.id == lesson.slotID }?.interval ?? 1
            return model.book.weeklyConflict(from: Moment(date), duration: duration, interval: interval, ignoring: lesson)
        }
        return model.book.conflicts(at: Moment(date), duration: duration, ignoring: lesson).first
    }

    var body: some View {
        NavigationStack {
            Form {
                if lesson.isWeekly {
                    Picker("Що перенести", selection: $scope) {
                        Text("Лише цей").tag(Book.Scope.one)
                        Text("Цей і наступні").tag(Book.Scope.following)
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }
                Section {
                    DatePicker("Дата", selection: $date, displayedComponents: .date)
                    DatePicker("Початок", selection: $date, displayedComponents: .hourAndMinute)
                    DurationPicker(duration: $duration)
                    FreeTimes(date: $date, duration: duration, ignoring: lesson)
                } footer: {
                    if scope == .following {
                        Text("Далі урок буде щотижня: \(Format.weekdayFull[Day(date).weekday].lowercased()), \(Format.time(Moment(date).minute)).")
                    }
                }
                if let conflict { ConflictRow(lesson: conflict) }
            }
            .navigationTitle("Перенесення")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Закрити") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Зберегти") { move() }
                        .disabled(Moment(date) == lesson.start && duration == lesson.duration && !lesson.cancelled)
                }
            }
        }
        .presentationDetents([.large])
    }

    private func move() {
        let time = Moment(date)
        model.change(undo: scope == .one ? "Урок перенесено" : "Сталий розклад змінено") {
            $0.move(lesson, to: time, duration: duration, scope: scope)
        }
        dismiss()
        onMoved()
    }
}
