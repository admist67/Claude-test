import XCTest

/// Walks through the tutor's everyday actions the way a finger would.
final class TutorUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() { continueAfterFailure = false }

    private func see(_ element: XCUIElement, _ what: String, line: UInt = #line) {
        if !element.waitForExistence(timeout: 10) {
            print("SCREEN AT FAILURE\n\(app.debugDescription)")
            XCTFail("Not on screen: \(what)", line: line)
        }
    }

    private func tap(_ name: String, line: UInt = #line) {
        let button = app.buttons[name].firstMatch
        see(button, name, line: line)
        button.tap()
    }

    /// A lesson in the grid, found by the beginning and a part of its spoken label.
    private func lesson(_ part: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS %@", "Марко", part)).firstMatch
    }

    private func nextDay() {
        let grid = app.scrollViews.firstMatch
        grid.swipeLeft()
        sleep(1)
    }

    func testLessonFromFirstStudentToMove() {
        app.launch()

        // Tomorrow, so the whole day is free whatever the time now.
        see(app.buttons["Новий урок"], "schedule")
        nextDay()
        tap("Новий урок")

        tap("Додати учня")
        let name = app.textFields["Імʼя"]
        see(name, "name field")
        name.tap()
        name.typeText("Марко")
        app.textFields["0"].tap()
        app.textFields["0"].typeText("450")
        tap("Зберегти")

        tap("Щотижня")
        tap("Додати")
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons["Allow"]
        see(allow, "permission for notifications")
        allow.tap()

        see(lesson("8:00–9:00"), "new weekly lesson at 8:00")

        // Cancel one, take it back.
        lesson("8:00–9:00").tap()
        let topic = app.descendants(matching: .any)["Тема"].firstMatch
        see(topic, "topic field")
        topic.tap()
        topic.typeText("Дроби")
        tap("Скасувати")
        tap("Лише цей урок")
        see(lesson("скасовано"), "cancelled lesson")
        tap("Повернути")
        XCTAssertTrue(lesson("скасовано").waitForNonExistence(timeout: 5), "undo brings the lesson back")

        // Move it together with all the following ones.
        lesson("8:00–9:00").tap()
        tap("Перенести")
        tap("Цей і наступні")
        tap("9:30")
        tap("Зберегти")
        see(lesson("9:30–10:30"), "moved lesson")

        // The same weekday next week follows the new time.
        for _ in 0..<7 { nextDay() }
        see(lesson("9:30–10:30"), "next week")

        // An empty place in the grid offers a new lesson.
        app.scrollViews.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.5)).tap()
        see(app.navigationBars["Новий урок"], "editor from the grid")
        tap("Закрити")

        // Everything is still there after a restart.
        app.terminate()
        app.launch()
        app.tabBars.buttons["Учні"].tap()
        see(app.staticTexts["Марко"], "student after restart")
        app.staticTexts["Марко"].tap()
        see(app.staticTexts["9:30–10:30"], "timetable after restart")

        // iOS has really accepted the reminders.
        app.tabBars.buttons["Налаштування"].tap()
        let planned = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Заплановано нагадувань: ")).firstMatch
        see(planned, "number of planned reminders")
        XCTAssertFalse(planned.label.hasPrefix("Заплановано нагадувань: 0"), "no reminders planned")
        print("REMINDERS \(planned.label)")
    }
}
