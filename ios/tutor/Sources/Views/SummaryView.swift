import SwiftUI

struct SummaryView: View {
    @Environment(AppModel.self) private var model
    @State private var month = Day.today.firstOfMonth

    var body: some View {
        let now = Date()
        let sum = model.book.summary(month: month, now: now)
        let currency = model.book.settings.currency
        NavigationStack {
            List {
                Section { monthHeader(sum, currency) }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                Section {
                    LabeledContent("Проведено", value: Format.lessons(sum.held))
                    LabeledContent("Часу", value: Format.duration(sum.minutes))
                    if sum.ahead > 0 { LabeledContent("Ще попереду", value: Format.lessons(sum.ahead)) }
                    if sum.cancelled > 0 { LabeledContent("Скасовано", value: Format.lessons(sum.cancelled)) }
                }
                debts(now, currency)
            }
            .navigationTitle("Підсумки")
        }
    }

    private func monthHeader(_ sum: Book.Summary, _ currency: String) -> some View {
        VStack(spacing: 10) {
            HStack {
                arrow("chevron.left", "Попередній місяць") { month = month.previousMonth }
                Spacer()
                Text(Format.month(month)).font(.headline)
                Spacer()
                arrow("chevron.right", "Наступний місяць") { month = month.nextMonth }
            }
            Text(Format.money(sum.earned, currency))
                .font(.system(size: 44, weight: .semibold, design: .rounded).monospacedDigit())
                .contentTransition(.numericText())
            Text("зароблено · отримано \(Format.money(sum.paid, currency))")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    private func arrow(_ icon: String, _ label: String, run: @escaping () -> Void) -> some View {
        Button { withAnimation(.snappy) { run() } } label: {
            Image(systemName: icon).font(.body.weight(.semibold)).frame(width: 44, height: 44)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(label)
    }

    @ViewBuilder private func debts(_ now: Date, _ currency: String) -> some View {
        let owing = model.book.students
            .map { (student: $0, debt: model.book.debt(student: $0.id, now: now)) }
            .filter { $0.debt > 0 }
            .sorted { $0.debt > $1.debt }
        if !owing.isEmpty {
            Section {
                ForEach(owing, id: \.student.id) { item in
                    HStack(spacing: 12) {
                        Avatar(student: item.student, size: 34)
                        Text(item.student.name)
                        Spacer()
                        Text(Format.money(item.debt, currency)).monospacedDigit().foregroundStyle(Theme.debt)
                        Button {
                            model.change(undo: "\(item.student.name): оплачено") { $0.payAll(student: item.student.id, now: now) }
                        } label: {
                            Image(systemName: "checkmark.circle").font(.title3).frame(width: 36, height: 36)
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Позначити оплаченим")
                    }
                }
            } header: {
                Text("Чекають оплати")
            } footer: {
                Text("За весь час, не лише за цей місяць.")
            }
        }
    }
}
