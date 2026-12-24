import SwiftUI

/// Hours down, days across. One day or a whole week, the same view.
struct TimeGrid: View {
    static let gutter: CGFloat = 48

    @Environment(AppModel.self) private var model
    let days: [Day]
    let onOpen: (Lesson) -> Void
    let onAdd: (Moment) -> Void

    private var hourHeight: CGFloat { days.count == 1 ? 68 : 56 }

    var body: some View {
        let lessons = model.book.lessons(in: days[0]...days[days.count - 1])
        let byDay = Dictionary(grouping: lessons, by: \.day)
        let hours = visibleHours(lessons)
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(hours, id: \.self) { hourRow($0).id($0) }
                }
                .overlay(alignment: .topLeading) {
                    HStack(spacing: 0) {
                        ForEach(days) { day in
                            DayColumn(day: day, lessons: byDay[day] ?? [], hours: hours, hourHeight: hourHeight,
                                      compact: days.count > 1, onOpen: onOpen, onAdd: onAdd)
                        }
                    }
                    .padding(.leading, Self.gutter)
                    .padding(.trailing, days.count == 1 ? 16 : 0)
                }
                .padding(.bottom, 24)
            }
            // A margin, not padding: scrolling to an hour then leaves its label fully visible.
            .contentMargins(.top, 12, for: .scrollContent)
            .onAppear { proxy.scrollTo(firstHour(lessons, hours), anchor: .top) }
        }
    }

    private func hourRow(_ hour: Int) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("\(hour):00")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: Self.gutter - 8, alignment: .trailing)
                .offset(y: -7)
                .accessibilityHidden(true)
            Rectangle().fill(Color(.separator).opacity(0.5)).frame(height: 0.5)
        }
        .frame(height: hourHeight, alignment: .top)
    }

    /// Working hours, stretched when a lesson falls outside them.
    private func visibleHours(_ lessons: [Lesson]) -> Range<Int> {
        let s = model.book.settings
        let from = min(s.dayStart, (lessons.map(\.minute).min() ?? 1440) / 60)
        let to = max(s.dayEnd, ((lessons.map(\.endMinute).max() ?? 0) + 59) / 60)
        return from..<max(to, from + 1)
    }

    private func firstHour(_ lessons: [Lesson], _ hours: Range<Int>) -> Int {
        var hour = (lessons.map(\.minute).min() ?? hours.lowerBound * 60) / 60
        if days == [.today] { hour = min(hour, Moment(Date()).minute / 60 - 1) }
        return min(max(hour, hours.lowerBound), hours.upperBound - 1)
    }
}

private struct DayColumn: View {
    @Environment(AppModel.self) private var model
    let day: Day
    let lessons: [Lesson]
    let hours: Range<Int>
    let hourHeight: CGFloat
    let compact: Bool
    let onOpen: (Lesson) -> Void
    let onAdd: (Moment) -> Void

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture(coordinateSpace: .local) { point in
                        // Snap to the half hour the finger landed in.
                        let half = Int(point.y / hourHeight * 2)
                        onAdd(Moment(day: day, minute: hours.lowerBound * 60 + half * 30))
                    }
                    .accessibilityHidden(true)
                if compact {
                    Rectangle().fill(Color(.separator).opacity(0.35)).frame(width: 0.5)
                        .allowsHitTesting(false)
                }
                ForEach(Placed.layout(lessons)) { placed in
                    block(placed, width: geo.size.width)
                }
                if day == .today { NowLine(hours: hours, hourHeight: hourHeight, compact: compact) }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func block(_ placed: Placed, width: CGFloat) -> some View {
        let lesson = placed.lesson
        let column = width / CGFloat(placed.columns)
        let height = max(CGFloat(lesson.duration) / 60 * hourHeight - 2, 22)
        return LessonBlock(lesson: lesson, student: model.book.student(lesson.studentID), height: height,
                           compact: compact || placed.columns > 2)
            .frame(width: max(column - 2, 8), height: height)
            .contentShape(Rectangle())
            .onTapGesture { onOpen(lesson) }
            .offset(x: CGFloat(placed.column) * column + 1, y: y(lesson.minute) + 1)
    }

    private func y(_ minute: Int) -> CGFloat { CGFloat(minute - hours.lowerBound * 60) / 60 * hourHeight }
}

private struct LessonBlock: View {
    let lesson: Lesson
    let student: Student?
    let height: CGFloat
    let compact: Bool

    var body: some View {
        let color = lesson.cancelled ? Color.secondary : Theme.color(student?.color ?? 0)
        HStack(spacing: 0) {
            Rectangle().fill(color).frame(width: 3)
            texts
                .padding(.horizontal, compact ? 3 : 10)
                .padding(.vertical, compact ? 3 : 6)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .background(color.opacity(lesson.cancelled ? 0.07 : 0.15))
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: compact ? 5 : 9, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder private var texts: some View {
        let name = student?.name ?? "Учень"
        if compact {
            VStack(alignment: .leading, spacing: 1) {
                Text(name).font(.system(size: 11, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.75)
                if height > 36 {
                    Text(Format.time(lesson.minute)).font(.system(size: 10).monospacedDigit()).foregroundStyle(.secondary)
                }
            }
            .strikethrough(lesson.cancelled)
            .foregroundStyle(lesson.cancelled ? .secondary : .primary)
        } else {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(name).font(.subheadline.weight(.semibold)).strikethrough(lesson.cancelled).lineLimit(1)
                    if lesson.movedFrom != nil { Image(systemName: "arrow.uturn.right").font(.caption2) }
                    Spacer(minLength: 0)
                    if lesson.paid && !lesson.cancelled { Image(systemName: "checkmark.circle").font(.caption) }
                }
                if height > 40 {
                    Text(detail).font(.caption.monospacedDigit()).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            .foregroundStyle(lesson.cancelled ? .secondary : .primary)
        }
    }

    private var detail: String {
        if lesson.cancelled { return "\(Format.span(lesson)) · скасовано" }
        let extra = lesson.topic.isEmpty ? student?.grade ?? "" : lesson.topic
        return extra.isEmpty ? Format.span(lesson) : "\(Format.span(lesson)) · \(extra)"
    }

    private var spoken: String {
        "\(student?.name ?? "Учень"), \(Format.short(lesson.day)), \(Format.span(lesson))"
            + (lesson.cancelled ? ", скасовано" : lesson.movedFrom != nil ? ", перенесено" : "")
    }
}

private struct NowLine: View {
    let hours: Range<Int>
    let hourHeight: CGFloat
    let compact: Bool

    var body: some View {
        TimelineView(.everyMinute) { context in
            let minute = Moment(context.date).minute
            if minute >= hours.lowerBound * 60 && minute <= hours.upperBound * 60 {
                HStack(spacing: 0) {
                    Circle().frame(width: 7, height: 7)
                    Rectangle().frame(height: 1.5)
                }
                .foregroundStyle(.red)
                .offset(x: -3.5, y: CGFloat(minute - hours.lowerBound * 60) / 60 * hourHeight - 3.5)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
