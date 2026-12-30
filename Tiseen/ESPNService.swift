import Foundation

/// يجلب مباريات اليوم من ESPN public scoreboard API (بيانات عامة، بدون مفتاح).
enum ESPNService {

    static func fetchToday() async -> [MatchItem] {
        var all: [MatchItem] = []
        await withTaskGroup(of: [MatchItem].self) { group in
            for league in League.all {
                group.addTask { await fetch(league: league) }
            }
            for await items in group { all.append(contentsOf: items) }
        }
        return all.sorted { a, b in
            if a.isLive != b.isLive { return a.isLive }
            return (a.kickoff ?? .distantFuture) < (b.kickoff ?? .distantFuture)
        }
    }

    private static func fetch(league: League) async -> [MatchItem] {
        guard let url = URL(string: "https://site.api.espn.com/apis/site/v2/sports/soccer/\(league.id)/scoreboard") else {
            return []
        }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let decoded = try JSONDecoder().decode(Scoreboard.self, from: data)
            return decoded.events.compactMap { event in
                guard let comp = event.competitions.first,
                      let home = comp.competitors.first(where: { $0.homeAway == "home" }),
                      let away = comp.competitors.first(where: { $0.homeAway == "away" })
                else { return nil }
                return MatchItem(
                    id: "\(league.id)-\(event.id)",
                    league: league,
                    kickoff: Self.parseDate(event.date),
                    homeName: home.team.displayName,
                    awayName: away.team.displayName,
                    homeScore: home.score ?? "0",
                    awayScore: away.score ?? "0",
                    homeLogo: home.team.logo.flatMap(URL.init(string:)),
                    awayLogo: away.team.logo.flatMap(URL.init(string:)),
                    state: event.status.type.state,
                    statusDetail: event.status.type.shortDetail ?? event.status.type.detail ?? "",
                    clock: event.status.displayClock ?? "",
                    venue: comp.venue?.fullName ?? ""
                )
            }
        } catch {
            return []
        }
    }

    private static func parseDate(_ s: String) -> Date? {
        let f1 = ISO8601DateFormatter()
        f1.formatOptions = [.withInternetDateTime]
        if let d = f1.date(from: s) { return d }
        let f2 = DateFormatter()
        f2.locale = Locale(identifier: "en_US_POSIX")
        f2.dateFormat = "yyyy-MM-dd'T'HH:mm'Z'"
        f2.timeZone = TimeZone(identifier: "UTC")
        return f2.date(from: s)
    }

    // MARK: - ESPN JSON
    private struct Scoreboard: Decodable { let events: [Event] }
    private struct Event: Decodable {
        let id: String
        let date: String
        let status: Status
        let competitions: [Competition]
    }
    private struct Status: Decodable {
        let displayClock: String?
        let type: StatusType
    }
    private struct StatusType: Decodable {
        let state: String
        let detail: String?
        let shortDetail: String?
    }
    private struct Competition: Decodable {
        let venue: Venue?
        let competitors: [Competitor]
    }
    private struct Venue: Decodable { let fullName: String? }
    private struct Competitor: Decodable {
        let homeAway: String
        let score: String?
        let team: Team
    }
    private struct Team: Decodable {
        let displayName: String
        let logo: String?
    }
}
