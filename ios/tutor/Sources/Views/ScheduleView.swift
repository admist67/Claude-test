import SwiftUI

struct ScheduleView: View {
    enum Sheet: Identifiable {
        case lesson(Lesson), new(Moment), settings, jump

        var id: String {
            switch self {
            case .lesson(let l): return l.id
            case .new: return "new"
            case .settings: return "settings"
            case .jump: return "jump"
            }
        }
    }

    @Environment(AppModel.self) private var model
    @AppStorage("weekMode") private var weekMode = false
    @State private var sheet: Sheet?
    @State private var confirmDayOff = false

    private var days: [Day] { weekMode ? model.day.week : [model.day] }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                WeekStrip(day: model.day, weekMode: weekMode) { tapped in
                    withAnimation(.snappy) {
                        model.day = tapped
                        weekMode = false
                    }
                }
                .contentShape(Rectangle())
                .simultaneousGesture(swipe(step: 7))
                if !weekMode { dayHeader }
                Divider()
                TimeGrid(days: days, onOpen: { sheet = .lesson($0) }, onAdd: { sheet = .new($0) })
                    .id("\(weekMode)-\(days[0].n)")
                    .transition(.opacity)
                    .simultaneousGesture(swipe(step: weekMode ? 7 : 1))
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .sheet(item: $sheet) { sheet in
                switch sheet {
                case .lesson(let lesson): LessonSheet(lesson: lesson)
                case .new(let time): LessonEditor(time: time)
                case .settings: SettingsView()
                case .jump: JumpSheet()
                }
            }
            #if targetEnvironment(simulator)
            .task { showDemo() }
            #endif
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button { sheet = .settings } label: { Image(systemName: "gearshape") }
                .accessibilityLabel("Налаштування")
        }
        ToolbarItem(placement: .principal) {
            Button { sheet = .jump } label: {
                HStack(spacing: 4) {
                    Text(Format.month(model.day)).font(.headline)
                    Image(systemName: "chevron.down").font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                }
            }
            .buttonStyle(.plain)
            .accessibilityHint("Вибрати дату")
        }
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button { withAnimation(.snappy) { weekMode.toggle() } } label: {
                Image(systemName: weekMode ? "rectangle.grid.1x2" : "calendar.day.timeline.left")
            }
            .accessibilityLabel(weekMode ? "Показати день" : "Показати тиждень")
            Button { sheet = .new(suggestedTime) } label: { Image(systemName: "plus") }
                .accessibilityLabel("Новий урок")
        }
    }

    private var dayHeader: some View {
        let lessons = model.book.lessons(on: model.day).filter { !$0.cancelled }
        return HStack(spacing: 8) {
            Text(Format.full(model.day)).font(.subheadline.weight(.semibold))
            Text(lessons.isEmpty ? "вільний день" : Format.lessons(lessons.count))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            if model.day != .today {
                Button("Сьогодні") { withAnimation(.snappy) { model.day = .today } }.font(.subheadline)
            }
            if lessons.contains(where: { !$0.isOver(at: Date()) }) {
                Menu {
                    Button("Скасувати всі уроки дня", systemImage: "moon.zzz", role: .destructive) { confirmDayOff = true }
                } label: {
                    Image(systemName: "ellipsis").frame(width: 32, height: 32).contentShape(Rectangle())
                }
                .accessibilityLabel("Дії з днем")
                .confirmationDialog("Скасувати всі уроки, що лишилися цього дня?", isPresented: $confirmDayOff, titleVisibility: .visible) {
                    Button("Скасувати уроки", role: .destructive) {
                        model.change(undo: "День звільнено") { $0.cancelDay(model.day, now: Date()) }
                    }
                    Button("Не скасовувати", role: .cancel) {}
                }
            }
        }
        .frame(minHeight: 32)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    /// First free time of the shown day, so the editor opens on something that fits.
    private var suggestedTime: Moment {
        let free = model.book.freeStarts(on: model.day, duration: 60, now: Date())
        return Moment(day: model.day, minute: free.first ?? model.book.settings.dayStart * 60)
    }

    private func swipe(step: Int) -> some Gesture {
        DragGesture(minimumDistance: 30).onEnded { drag in
            let (dx, dy) = (drag.translation.width, drag.translation.height)
            guard abs(dx) > 60, abs(dx) > abs(dy) * 2 else { return }
            withAnimation(.snappy) { model.day = model.day + (dx < 0 ? step : -step) }
        }
    }

    #if targetEnvironment(simulator)
    private func showDemo() {
        weekMode = Demo.screen == .week
        switch Demo.screen {
        case .lesson, .move: sheet = Demo.lesson().map { Sheet.lesson($0) }
        case .editor: sheet = .new(suggestedTime)
        case .settings: sheet = .settings
        default: break
        }
    }
    #endif
}

/// Seven days with the number of lessons shown as dots.
private struct WeekStrip: View {
    @Environment(AppModel.self) private var model
    let day: Day
    let weekMode: Bool
    let onTap: (Day) -> Void

    var body: some View {
        let week = day.week
        let counts = Dictionary(grouping: model.book.lessons(in: week[0]...week[6]).filter { !$0.cancelled }, by: \.day)
            .mapValues(\.count)
        HStack(spacing: 0) {
            ForEach(week) { d in
                Button { onTap(d) } label: { cell(d, count: counts[d] ?? 0) }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity)
                    .accessibilityLabel("\(Format.full(d)), \(Format.lessons(counts[d] ?? 0))")
                    .accessibilityAddTraits(!weekMode && d == day ? .isSelected : [])
            }
        }
        .padding(.leading, weekMode ? TimeGrid.gutter : 8)
        .padding(.trailing, weekMode ? 0 : 8)
        .padding(.vertical, 8)
    }

    private func cell(_ d: Day, count: Int) -> some View {
        let selected = !weekMode && d == day
        let today = d == .today
        return VStack(spacing: 4) {
            Text(Format.weekdayShort[d.weekday])
                .font(.caption2.weight(.medium))
                .foregroundStyle(d.weekday > 4 ? .tertiary : .secondary)
            Text("\(d.dayOfMonth)")
                .font(.system(size: 17, weight: selected || today ? .semibold : .regular, design: .rounded))
                .foregroundStyle(selected ? Color(.systemBackground) : today ? Color.accentColor : Color.primary)
                .frame(width: 36, height: 36)
                .background(selected ? Color.accentColor : .clear, in: Circle())
            HStack(spacing: 3) {
                ForEach(0..<min(count, 4), id: \.self) { _ in
                    Circle().fill(Color.accentColor.opacity(0.55)).frame(width: 4, height: 4)
                }
            }
            .frame(height: 4)
        }
        .contentShape(Rectangle())
    }
}

private struct JumpSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack {
            DatePicker("Дата", selection: Binding(
                get: { model.day.date(minute: 720) },
                set: { model.day = Day($0); dismiss() }), displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
            Button("Сьогодні") {
                model.day = .today
                dismiss()
            }
        }
        .padding()
        .presentationDetents([.medium, .large])
    }
}
