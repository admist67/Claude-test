import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @State private var backup: URL?
    @State private var importing = false
    @State private var restored: Book?
    @State private var badFile = false
    @State private var planned: Int?

    private static let leads: [(Int, String)] = [
        (0, "На початку уроку"), (5, "За 5 хвилин"), (10, "За 10 хвилин"), (15, "За 15 хвилин"), (30, "За 30 хвилин"),
        (60, "За годину"), (120, "За 2 години"), (1440, "За день"),
    ]

    private var settings: Settings { model.book.settings }

    private func bind<T>(_ key: WritableKeyPath<Settings, T>) -> Binding<T> {
        Binding(get: { model.book.settings[keyPath: key] },
                set: { value in model.change { $0.settings[keyPath: key] = value } })
    }

    var body: some View {
        NavigationStack {
            Form {
                reminders
                Section("Розклад") {
                    Picker("Початок дня", selection: bind(\.dayStart)) {
                        ForEach(5..<settings.dayEnd, id: \.self) { Text("\($0):00").tag($0) }
                    }
                    Picker("Кінець дня", selection: bind(\.dayEnd)) {
                        ForEach((settings.dayStart + 1)..<25, id: \.self) { Text("\($0):00").tag($0) }
                    }
                    Picker("Валюта", selection: bind(\.currency)) {
                        ForEach(["₴", "€", "$", "zł"], id: \.self) { Text($0).tag($0) }
                    }
                }
                Section {
                    if let backup {
                        ShareLink(item: backup) { Label("Зберегти копію", systemImage: "square.and.arrow.up") }
                    }
                    Button("Відновити з копії", systemImage: "square.and.arrow.down") { importing = true }
                } header: {
                    Text("Резервна копія")
                } footer: {
                    Text("Усі дані лежать лише на цьому iPhone. Копію можна зберегти у Файли або надіслати собі.")
                }
            }
            .navigationTitle("Налаштування")
            .onChange(of: model.book, initial: true) { backup = model.backupFile() }
            .task(id: model.book) { planned = await model.plannedReminders() }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
                guard case .success(let url) = result else { return }
                do { restored = try model.readBackup(url) } catch { badFile = true }
            }
            .alert("Замінити поточний розклад?", isPresented: Binding(get: { restored != nil }, set: { if !$0 { restored = nil } }),
                   presenting: restored) { book in
                Button("Замінити", role: .destructive) { model.change(undo: "Розклад відновлено") { $0 = book } }
                Button("Не замінювати", role: .cancel) {}
            } message: { book in
                Text("У копії: \(Format.plural(book.students.count, "учень", "учні", "учнів")). Те, що зараз у програмі, буде замінено.")
            }
            .alert("Це не резервна копія розкладу", isPresented: $badFile) { Button("Гаразд") {} }
        }
    }

    private var reminders: some View {
        Section {
            Toggle("Нагадувати про уроки", isOn: Binding(get: { settings.remindersOn }, set: { on in
                model.change { $0.settings.remindersOn = on }
                if on { model.askForNotifications() }
            }))
            if settings.remindersOn {
                if model.notificationsAllowed == false {
                    Button("Дозволити сповіщення в iOS", systemImage: "bell.slash") {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                    }
                }
                NavigationLink {
                    leadList
                } label: {
                    LabeledContent("Коли", value: leadSummary)
                }
                Toggle("Увечері про завтрашні уроки", isOn: bind(\.evening))
                if settings.evening {
                    DatePicker("О котрій", selection: Binding(
                        get: { Day.today.date(minute: settings.eveningMinute) },
                        set: { date in model.change { $0.settings.eveningMinute = Moment(date).minute } }),
                        displayedComponents: .hourAndMinute)
                }
            }
        } header: {
            Text("Нагадування")
        } footer: {
            if settings.remindersOn && model.notificationsAllowed == false {
                Text("Зараз iOS не показує сповіщення цієї програми.")
            } else if let planned {
                Text("Заплановано нагадувань: \(planned). Щоб додавалися наступні, відкривай програму хоча б раз на тиждень.")
            }
        }
    }

    private var leadSummary: String {
        let chosen = Self.leads.filter { settings.leads.contains($0.0) }.map { $0.1.lowercased() }
        return chosen.isEmpty ? "не вибрано" : chosen.joined(separator: ", ")
    }

    private var leadList: some View {
        List(Self.leads, id: \.0) { lead in
            let isOn = settings.leads.contains(lead.0)
            Button {
                model.change { book in
                    if isOn { book.settings.leads.removeAll { $0 == lead.0 } } else { book.settings.leads.append(lead.0) }
                }
            } label: {
                HStack {
                    Text(lead.1).foregroundStyle(Color.primary)
                    Spacer()
                    if isOn { Image(systemName: "checkmark").fontWeight(.semibold) }
                }
            }
            .accessibilityAddTraits(isOn ? .isSelected : [])
        }
        .navigationTitle("Коли нагадувати")
        .navigationBarTitleDisplayMode(.inline)
    }
}
