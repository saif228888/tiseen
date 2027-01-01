import SwiftUI
import UserNotifications

enum AppSettings {
    static var notificationsOn: Bool { UserDefaults.standard.object(forKey: "tiseen.notifications") as? Bool ?? true }
    static var favoriteTeam: String { UserDefaults.standard.string(forKey: "tiseen.favoriteTeam") ?? "Barcelona" }
    static var defaultLeagueId: String { UserDefaults.standard.string(forKey: "tiseen.defaultLeague") ?? "esp.1" }
    static var darkMode: Bool { UserDefaults.standard.object(forKey: "tiseen.darkMode") as? Bool ?? true }
}

enum GoalNotifier {
    private static var lastScores: [String: String] = [:]
    private static let watched = ["Barcelona", "Real Madrid", "Iraq"]

    static func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    static func check(matches: [MatchItem]) {
        guard AppSettings.notificationsOn else { return }
        for m in matches {
            let key = m.id
            let score = "\(m.homeScore)-\(m.awayScore)"
            let interested = Favorites.isFavorite(m)
                || watched.contains(m.homeName) || watched.contains(m.awayName)
                || m.homeName == AppSettings.favoriteTeam || m.awayName == AppSettings.favoriteTeam
            if interested, let old = lastScores[key], old != score, m.isLive || m.isFinished {
                let content = UNMutableNotificationContent()
                content.title = "⚽ هدف! \(m.homeAr) \(m.homeScore) - \(m.awayScore) \(m.awayAr)"
                content.body = "\(m.league.nameAr) — \(m.clock.isEmpty ? m.statusDetail : m.clock)"
                content.sound = .default
                let req = UNNotificationRequest(identifier: "goal-\(key)-\(score)", content: content, trigger: nil)
                UNUserNotificationCenter.current().add(req)
            }
            lastScores[key] = score
        }
    }
}

struct SettingsTab: View {
    @AppStorage("tiseen.notifications") private var notifications = true
    @AppStorage("tiseen.favoriteTeam") private var favoriteTeam = "Barcelona"
    @AppStorage("tiseen.defaultLeague") private var defaultLeague = "esp.1"
    @AppStorage("tiseen.darkMode") private var darkMode = true
    @AppStorage("tiseen.language") private var language = "ar"
    @State private var sourceName = DataService.lastSource

    private let teams = ["Barcelona", "Real Madrid", "Iraq", "Arsenal", "Liverpool",
                         "Manchester City", "Bayern Munich", "Paris Saint-Germain",
                         "Al-Hilal", "Al Nassr"]

    var body: some View {
        NavigationStack {
            Form {
                Section(L.t("language")) {
                    Picker(L.t("language"), selection: $language) {
                        ForEach(AppLanguage.allCases) { Text($0.name).tag($0.rawValue) }
                    }
                }
                Section(L.t("notifications")) {
                    Toggle(L.t("notifications"), isOn: $notifications)
                        .onChange(of: notifications) { _, on in
                            if on { GoalNotifier.requestPermission() }
                        }
                    Text("تنبيه عند هدف لفرقك المفضلة وبرشلونة وريال مدريد والعراق أثناء فتح التطبيق وتحديثه.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section("فريقي") {
                    Picker(L.t("favoriteTeam"), selection: $favoriteTeam) {
                        ForEach(teams, id: \.self) { Text(TeamNames.arabic($0)).tag($0) }
                    }
                    Picker(L.t("defaultLeague"), selection: $defaultLeague) {
                        ForEach(League.all) { Text($0.nameAr).tag($0.id) }
                    }
                }
                Section("المظهر") {
                    Toggle(L.t("darkMode"), isOn: $darkMode)
                }
                Section(L.t("sources")) {
                    Label("ESPN — المصدر الأساسي", systemImage: "1.circle.fill")
                    Label("TheSportsDB — احتياطي أول", systemImage: "2.circle.fill")
                    Label("OpenLigaDB — احتياطي ثانٍ", systemImage: "3.circle.fill")
                    Text("إذا تعطل مصدر ينتقل التطبيق تلقائياً للتالي. آخر مصدر مستخدم: \(sourceName)")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section {
                    Text("تسعين — مباريات بتوقيت بغداد").font(.caption).foregroundStyle(.secondary)
                }
            }
            .navigationTitle(L.t("settings") + " ⚙️")
            .onAppear { sourceName = DataService.lastSource }
        }
    }
}
