import Foundation
import Observation
import SwiftUI

@MainActor @Observable
final class AppModel {
    static let shared = AppModel()

    enum Tab { case schedule, students, summary, settings }

    struct Undo {
        let id = UUID()
        let text: String
        let book: Book
    }

    private(set) var book = Book()
    var tab = Tab.schedule
    /// The day shown in the timetable.
    var day = Day.today
    var undo: Undo?
    var loadFailed = false
    /// nil until iOS has been asked.
    private(set) var notificationsAllowed: Bool?

    @ObservationIgnored private var lastActive = Day.today
    @ObservationIgnored private let notifier = Notifier()
    @ObservationIgnored private let isDemo: Bool

    static let folder = URL.applicationSupportDirectory
    static let file = folder.appending(path: "tutor-book.json")

    private init() {
        #if targetEnvironment(simulator)
        if let demo = Demo.screen {
            isDemo = true
            book = Demo.book(now: Date())
            tab = demo.tab
            return
        }
        #endif
        isDemo = false
        load()
    }

    // MARK: Changes

    /// Every change goes through here: it is saved at once and the reminders are planned anew.
    /// With `undo` text the user gets a chance to take it back.
    func change(undo text: String? = nil, _ edit: (inout Book) -> Void) {
        let before = book
        edit(&book)
        guard book != before else { return }
        withAnimation(.snappy) { undo = text.map { Undo(text: $0, book: before) } }
        persist()
    }

    func performUndo() {
        guard let undo else { return }
        book = undo.book
        self.undo = nil
        persist()
    }

    func open(_ day: Day) {
        self.day = day
        tab = .schedule
    }

    // MARK: Storage

    private func load() {
        guard let data = try? Data(contentsOf: Self.file) else { return }
        do {
            book = try JSONDecoder().decode(Book.self, from: data)
        } catch {
            // Never write over data we could not read.
            let copy = Self.folder.appending(path: "tutor-book-broken-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.copyItem(at: Self.file, to: copy)
            loadFailed = true
        }
    }

    private func persist() {
        guard !isDemo else { return }
        try? FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
        try? JSONEncoder().encode(book).write(to: Self.file, options: .atomic)
        plan()
    }

    /// Writes a copy with a readable name for the share sheet.
    func backupFile() -> URL? {
        let d = Day.today
        let name = String(format: "Розклад %04d-%02d-%02d.json", d.year, d.month, d.dayOfMonth)
        let url = URL.temporaryDirectory.appending(path: name)
        guard let data = try? JSONEncoder().encode(book), (try? data.write(to: url, options: .atomic)) != nil else { return nil }
        return url
    }

    func readBackup(_ url: URL) throws -> Book {
        let open = url.startAccessingSecurityScopedResource()
        defer { if open { url.stopAccessingSecurityScopedResource() } }
        return try JSONDecoder().decode(Book.self, from: Data(contentsOf: url))
    }

    // MARK: Reminders

    func becameActive() {
        guard !isDemo else { return }
        // Opened on a new day: start from today, not from where it was left yesterday.
        if lastActive != .today { day = .today }
        lastActive = .today
        Task {
            notificationsAllowed = await notifier.allowed()
            plan()
        }
    }

    /// Asks for permission the first time there is something to remind about.
    func askForNotifications() {
        guard !isDemo, book.settings.remindersOn, notificationsAllowed == nil else { return }
        Task {
            notificationsAllowed = await notifier.ask()
            plan()
        }
    }

    func plannedReminders() async -> Int? {
        guard !isDemo, book.settings.remindersOn, notificationsAllowed == true else { return nil }
        return await notifier.pendingCount()
    }

    private func plan() {
        guard !isDemo else { return }
        notifier.plan(notificationsAllowed == true ? book.reminders(now: Date()) : [])
    }
}
