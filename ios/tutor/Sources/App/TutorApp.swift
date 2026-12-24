import SwiftUI
import UserNotifications

@main
struct TutorApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var model = AppModel.shared
    @Environment(\.scenePhase) private var phase

    init() { UIDatePicker.appearance().minuteInterval = 5 }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .environment(\.locale, Locale(identifier: "uk_UA"))
                .environment(\.calendar, .tutor)
                .tint(.accentColor)
        }
        .onChange(of: phase) { _, new in
            if new == .active { model.becameActive() }
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void) {
        done([.banner, .sound, .list])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler done: @escaping () -> Void) {
        let day = response.notification.request.content.userInfo["day"] as? Int
        DispatchQueue.main.async {
            if let day { AppModel.shared.open(Day(n: day)) }
            done()
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        TabView(selection: $model.tab) {
            ScheduleView()
                .tabItem { Label("Розклад", systemImage: "calendar") }.tag(AppModel.Tab.schedule)
            StudentsView()
                .tabItem { Label("Учні", systemImage: "person.2") }.tag(AppModel.Tab.students)
            SummaryView()
                .tabItem { Label("Підсумки", systemImage: "chart.bar") }.tag(AppModel.Tab.summary)
            SettingsView()
                .tabItem { Label("Налаштування", systemImage: "gearshape") }.tag(AppModel.Tab.settings)
        }
        .overlay(alignment: .bottom) { UndoBar() }
        .alert("Не вдалося прочитати дані", isPresented: $model.loadFailed) {
            Button("Гаразд") {}
        } message: {
            Text("Файл розкладу пошкоджено. Його копію збережено на телефоні, а розклад почато з чистого аркуша. Відновити дані можна з резервної копії в налаштуваннях.")
        }
    }
}

/// "Урок скасовано · Повернути", shown for a few seconds after a change.
private struct UndoBar: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let undo = model.undo {
            HStack(spacing: 16) {
                Text(undo.text).font(.subheadline)
                Button("Повернути") { withAnimation(.snappy) { model.performUndo() } }
                    .font(.subheadline.weight(.semibold))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(.regularMaterial, in: Capsule())
            .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
            .padding(.bottom, 72)
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .task(id: undo.id) {
                try? await Task.sleep(for: .seconds(5))
                if !Task.isCancelled { withAnimation(.snappy) { model.undo = nil } }
            }
        }
    }
}
