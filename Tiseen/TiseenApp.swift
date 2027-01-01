import SwiftUI


@main
struct TiseenApp: App {
    @AppStorage("tiseen.darkMode") private var darkMode = true
    @AppStorage("tiseen.language") private var language = "ar"
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.layoutDirection, (AppLanguage(rawValue: language)?.isRTL ?? true) ? .rightToLeft : .leftToRight)
                .preferredColorScheme(darkMode ? .dark : .light)
        }
    }
}
