import SwiftUI

@main
struct HelloSwiftApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    // Survives app restarts, so an update over the old version can be checked too.
    @AppStorage("taps") private var taps = 0

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "iphone")
                .font(.system(size: 80))
                .foregroundStyle(.orange)
            Text("Swift працює на iPhone")
                .font(.title.bold())
                .multilineTextAlignment(.center)
            Button("Натиснуто: \(taps)") { taps += 1 }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(.orange)
                .sensoryFeedback(.impact, trigger: taps)
        }
        .padding()
    }
}
