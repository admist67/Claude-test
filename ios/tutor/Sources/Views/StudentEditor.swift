import SwiftUI

struct StudentEditor: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State var student: Student
    let onSave: (Student) -> Void
    @State private var confirmDelete = false
    @FocusState private var nameFocused: Bool

    private var isNew: Bool { model.book.student(student.id) == nil }
    private var name: String { student.name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Імʼя", text: $student.name).focused($nameFocused)
                    TextField("Клас або мета, наприклад НМТ", text: $student.grade)
                    colors
                }
                Section {
                    DurationPicker(duration: $student.duration)
                    LabeledContent("Ціна уроку, \(model.book.settings.currency)") {
                        TextField("0", text: price).keyboardType(.numberPad).multilineTextAlignment(.trailing)
                    }
                } footer: {
                    Text("Без ціни оплати для цього учня не рахуються.")
                }
                Section {
                    TextField("Посилання на відеоурок", text: $student.link)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Телефон", text: $student.phone).keyboardType(.phonePad)
                } footer: {
                    if !student.link.isEmpty && Format.link(student.link) == nil {
                        Text("Це не схоже на посилання. Підійде адреса Zoom чи Meet або @нік у Telegram.")
                    }
                }
                if !isNew { removal }
            }
            .navigationTitle(isNew ? "Новий учень" : "Учень")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Закрити") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Зберегти") { save() }.disabled(name.isEmpty) }
            }
            .onAppear { if isNew { nameFocused = true } }
        }
    }

    private var colors: some View {
        HStack(spacing: 0) {
            ForEach(Theme.palette.indices, id: \.self) { i in
                let isOn = student.color % Theme.palette.count == i
                Button { student.color = i } label: {
                    Circle().fill(Theme.palette[i]).frame(width: 26, height: 26)
                        .padding(4)
                        .overlay(Circle().strokeBorder(isOn ? Theme.palette[i] : .clear, lineWidth: 2))
                }
                .buttonStyle(.borderless)
                .frame(maxWidth: .infinity)
                .accessibilityLabel("Колір \(i + 1)")
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
    }

    private var price: Binding<String> {
        Binding(get: { student.price == 0 ? "" : String(student.price) },
                set: { student.price = Int($0.filter(\.isNumber).prefix(6)) ?? 0 })
    }

    private var removal: some View {
        Section {
            if student.archived {
                Button("Повернути з архіву") {
                    student.archived = false
                    save()
                }
            } else {
                Button("В архів") {
                    model.change(undo: "Учня перенесено в архів") { $0.archive(student.id, today: .today) }
                    dismiss()
                }
            }
            Button("Видалити назавжди", role: .destructive) { confirmDelete = true }
                .confirmationDialog("Видалити учня разом з усіма уроками й нотатками?", isPresented: $confirmDelete, titleVisibility: .visible) {
                    Button("Видалити", role: .destructive) {
                        model.change(undo: "Учня видалено") { $0.deleteStudent(student.id) }
                        dismiss()
                    }
                    Button("Не видаляти", role: .cancel) {}
                }
        } footer: {
            if !student.archived { Text("Архів прибирає майбутні уроки, а історію й оплати зберігає.") }
        }
    }

    private func save() {
        student.name = name
        model.change { $0.save(student, now: Date()) }
        dismiss()
        onSave(student)
    }
}
