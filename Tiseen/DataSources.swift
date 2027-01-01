import Foundation

/// ثلاث مصادر بيانات مع انتقال تلقائي: ESPN ثم TheSportsDB ثم OpenLigaDB.
enum DataService {
    private(set) static var lastSource = "ESPN"

    static func fetchMatches(dayOffset: Int) async -> [MatchItem] {
        let espn = await ESPNService.fetchMatches(dayOffset: dayOffset)
        if !espn.isEmpty { lastSource = "ESPN"; return espn }
        let sportsDB = await SportsDBService.fetchMatches(dayOffset: dayOffset)
        if !sportsDB.isEmpty { lastSource = "TheSportsDB"; return sportsDB }
        let openLiga = await OpenLigaService.fetchMatches(dayOffset: dayOffset)
        if !openLiga.isEmpty { lastSource = "OpenLigaDB"; return openLiga }
        return []
    }

    static func fetchStandings(league: League) async -> [StandingRow] {
        let espn = await ESPNService.fetchStandings(league: league)
        if !espn.isEmpty { lastSource = "ESPN"; return espn }
        let rows = await SportsDBService.fetchStandings(league: league)
        if !rows.isEmpty { lastSource = "TheSportsDB"; return rows }
        return []
    }

    static func baghdadDate(offset: Int, format: String) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Baghdad") ?? .current
        let date = cal.date(byAdding: .day, value: offset, to: Date()) ?? Date()
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = cal.timeZone
        f.dateFormat = format
        return f.string(from: date)
    }
}

// MARK: - المصدر الثاني: TheSportsDB (مفتاح اختبار مجاني)
enum SportsDBService {
    private static let leagueMap: [String: String] = [
        "English Premier League": "eng.1", "Spanish La Liga": "esp.1",
        "Italian Serie A": "ita.1", "German Bundesliga": "ger.1",
        "French Ligue 1": "fra.1", "UEFA Champions League": "uefa.champions",
        "Saudi Pro League": "ksa.1", "Scottish Premiership": "sco.1",
        "Turkish Super Lig": "tur.1", "Dutch Eredivisie": "ned.1",
        "Portuguese Primeira Liga": "por.1"
    ]
    private static let leagueIds: [String: String] = [
        "eng.1": "4328", "esp.1": "4335", "ita.1": "4332", "ger.1": "4331",
        "fra.1": "4334", "ksa.1": "4668", "sco.1": "4330", "tur.1": "4339",
        "ned.1": "4337", "por.1": "4344"
    ]

    static func fetchMatches(dayOffset: Int) async -> [MatchItem] {
        let day = DataService.baghdadDate(offset: dayOffset, format: "yyyy-MM-dd")
        let urlString = "https://www.thesportsdb.com/api/v1/json/123/eventsday.php?d=\(day)&s=Soccer"
        guard let url = URL(string: urlString),
              let (data, _) = try? await URLSession.shared.data(from: url),
              let root = try? JSONDecoder().decode(Root.self, from: data)
        else { return [] }
        return (root.events ?? []).compactMap { e in
            guard let leagueId = leagueMap[e.strLeague ?? ""],
                  let league = League.all.first(where: { $0.id == leagueId })
            else { return nil }
            let status = (e.strStatus ?? "").uppercased()
            let state = ["FT", "AET", "PEN"].contains(status) ? "post"
                : (status.isEmpty || status == "NS" ? "pre" : "in")
            return MatchItem(
                id: "sdb-\(e.idEvent ?? UUID().uuidString)", eventId: e.idEvent ?? "",
                league: league, kickoff: parseTimestamp(e.strTimestamp),
                homeId: "", awayId: "",
                homeName: e.strHomeTeam ?? "", awayName: e.strAwayTeam ?? "",
                homeScore: e.intHomeScore ?? "0", awayScore: e.intAwayScore ?? "0",
                homeLogo: e.strHomeTeamBadge.flatMap(URL.init(string:)),
                awayLogo: e.strAwayTeamBadge.flatMap(URL.init(string:)),
                state: state, statusDetail: e.strStatus ?? "", clock: e.strProgress ?? "",
                venue: e.strVenue ?? "", scorers: [])
        }
    }

    static func fetchStandings(league: League) async -> [StandingRow] {
        guard let lid = leagueIds[league.id] else { return [] }
        let year = Int(DataService.baghdadDate(offset: 0, format: "yyyy")) ?? 2027
        let month = Int(DataService.baghdadDate(offset: 0, format: "MM")) ?? 1
        let season = month >= 7 ? "\(year)-\(year + 1)" : "\(year - 1)-\(year)"
        let urlString = "https://www.thesportsdb.com/api/v1/json/123/lookuptable.php?l=\(lid)&s=\(season)"
        guard let url = URL(string: urlString),
              let (data, _) = try? await URLSession.shared.data(from: url),
              let root = try? JSONDecoder().decode(TableRoot.self, from: data)
        else { return [] }
        return (root.table ?? []).enumerated().map { idx, r in
            StandingRow(id: r.idTeam ?? "sdb\(idx)", rank: Int(r.intRank ?? "") ?? (idx + 1),
                        teamName: r.strTeam ?? "",
                        logo: r.strBadge.flatMap(URL.init(string:)),
                        played: r.intPlayed ?? "—", wins: r.intWin ?? "—",
                        draws: r.intDraw ?? "—", losses: r.intLoss ?? "—",
                        goalDiff: r.intGoalDifference ?? "—", points: r.intPoints ?? "—")
        }
    }

    private static func parseTimestamp(_ s: String?) -> Date? {
        guard let s else { return nil }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return f.date(from: s)
    }

    private struct Root: Decodable { let events: [Event]? }
    private struct Event: Decodable {
        let idEvent: String?; let strLeague: String?; let strHomeTeam: String?
        let strAwayTeam: String?; let intHomeScore: String?; let intAwayScore: String?
        let strStatus: String?; let strProgress: String?; let strTimestamp: String?
        let strVenue: String?; let strHomeTeamBadge: String?; let strAwayTeamBadge: String?
    }
    private struct TableRoot: Decodable { let table: [TableRow]? }
    private struct TableRow: Decodable {
        let idTeam: String?; let intRank: String?; let strTeam: String?; let strBadge: String?
        let intPlayed: String?; let intWin: String?; let intDraw: String?; let intLoss: String?
        let intGoalDifference: String?; let intPoints: String?
    }
}

// MARK: - المصدر الثالث: OpenLigaDB (مجاني، دوريات ألمانية أساساً)
enum OpenLigaService {
    static func fetchMatches(dayOffset: Int) async -> [MatchItem] {
        guard let league = League.all.first(where: { $0.id == "ger.1" }) else { return [] }
        let year = Int(DataService.baghdadDate(offset: 0, format: "yyyy")) ?? 2027
        let month = Int(DataService.baghdadDate(offset: 0, format: "MM")) ?? 1
        let season = month >= 7 ? year : year - 1
        let day = DataService.baghdadDate(offset: dayOffset, format: "yyyy-MM-dd")
        let urlString = "https://api.openligadb.de/getmatchdata/bl1/\(season)"
        guard let url = URL(string: urlString),
              let (data, _) = try? await URLSession.shared.data(from: url),
              let games = try? JSONDecoder().decode([Game].self, from: data)
        else { return [] }
        return games.compactMap { g in
            guard let utc = g.matchDateTimeUTC, utc.hasPrefix(day) || baghdadDay(utc) == day
            else { return nil }
            let final = g.matchResults?.last
            let finished = g.matchIsFinished == true
            let started = (ESPNService.parseDate(utc) ?? .distantFuture) < Date()
            return MatchItem(
                id: "oldb-\(g.matchID ?? 0)", eventId: "\(g.matchID ?? 0)",
                league: league, kickoff: ESPNService.parseDate(utc),
                homeId: "", awayId: "",
                homeName: g.team1?.teamName ?? "", awayName: g.team2?.teamName ?? "",
                homeScore: "\(final?.pointsTeam1 ?? 0)", awayScore: "\(final?.pointsTeam2 ?? 0)",
                homeLogo: g.team1?.teamIconUrl.flatMap(URL.init(string:)),
                awayLogo: g.team2?.teamIconUrl.flatMap(URL.init(string:)),
                state: finished ? "post" : (started ? "in" : "pre"),
                statusDetail: "", clock: "", venue: "", scorers: [])
        }
    }

    private static func baghdadDay(_ utc: String) -> String {
        guard let d = ESPNService.parseDate(utc) else { return "" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "Asia/Baghdad")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: d)
    }

    private struct Game: Decodable {
        let matchID: Int?; let matchDateTimeUTC: String?; let matchIsFinished: Bool?
        let team1: Team?; let team2: Team?; let matchResults: [Result]?
    }
    private struct Team: Decodable { let teamName: String?; let teamIconUrl: String? }
    private struct Result: Decodable { let pointsTeam1: Int?; let pointsTeam2: Int? }
}
