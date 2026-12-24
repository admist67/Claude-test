import SwiftUI

enum Theme {
    /// Student colours: calm tones that read on both light and dark backgrounds.
    static let palette: [Color] = [
        pair(0x2F7D68, 0x6FC3A9), pair(0x3B6FB6, 0x7FB0EE), pair(0x7A5BB5, 0xB39AE8), pair(0xB4537E, 0xEB93B8),
        pair(0xC0583A, 0xF09A7E), pair(0xB07A1E, 0xE5B860), pair(0x5E7F2B, 0xA6C86C), pair(0x5C6B7A, 0xA3B2C2),
    ]

    static func color(_ index: Int) -> Color { palette[((index % palette.count) + palette.count) % palette.count] }

    static let debt = pair(0xB4551D, 0xF0A070)

    private static func pair(_ light: Int, _ dark: Int) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? uiColor(dark) : uiColor(light) })
    }

    private static func uiColor(_ hex: Int) -> UIColor {
        UIColor(red: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

struct Avatar: View {
    let student: Student
    var size: CGFloat = 40

    var body: some View {
        let color = Theme.color(student.color)
        Text(student.name.prefix(1).uppercased())
            .font(.system(size: size * 0.42, weight: .semibold, design: .rounded))
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .background(color.opacity(0.16), in: Circle())
            .accessibilityHidden(true)
    }
}

/// Small rounded choice used for weekdays and free times.
struct Chip: View {
    let title: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium).monospacedDigit())
                .foregroundStyle(isOn ? Color(.systemBackground) : Color.primary)
                .padding(.horizontal, 12)
                .frame(minWidth: 40, minHeight: 36)
                .background(isOn ? Color.accentColor : Color(.tertiarySystemFill), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Orange line that names the lesson the chosen time clashes with.
struct ConflictRow: View {
    @Environment(AppModel.self) private var model
    let lesson: Lesson

    var body: some View {
        let name = model.book.student(lesson.studentID)?.name ?? ""
        Label("Накладається: \(name), \(Format.short(lesson.day)), \(Format.span(lesson))",
              systemImage: "exclamationmark.triangle")
            .font(.subheadline)
            .foregroundStyle(Theme.debt)
    }
}

/// One-tap start times that fit into the day.
struct FreeTimes: View {
    @Environment(AppModel.self) private var model
    @Binding var date: Date
    let duration: Int
    var ignoring: Lesson?

    var body: some View {
        let chosen = Moment(date)
        let free = model.book.freeStarts(on: chosen.day, duration: duration, ignoring: ignoring, now: Date())
        VStack(alignment: .leading, spacing: 8) {
            Text(free.isEmpty ? "Вільного часу цього дня немає" : "Вільний час")
                .font(.footnote)
                .foregroundStyle(.secondary)
            if !free.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(free, id: \.self) { minute in
                            Chip(title: Format.time(minute), isOn: minute == chosen.minute) {
                                date = chosen.day.date(minute: minute)
                            }
                        }
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct DurationPicker: View {
    @Binding var duration: Int

    private var options: [Int] {
        let usual = [30, 45, 60, 75, 90, 105, 120, 150, 180]
        return usual.contains(duration) ? usual : (usual + [duration]).sorted()
    }

    var body: some View {
        Picker("Тривалість", selection: $duration) {
            ForEach(options, id: \.self) { Text(Format.duration($0)).tag($0) }
        }
    }
}
