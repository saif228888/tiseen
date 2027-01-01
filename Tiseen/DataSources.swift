import Foundation

/// 12 مصدر بيانات مع انتقال تلقائي عند تعطل أي مصدر.
enum DataService {
    private(set) static var lastSource = "ESPN"
    private(set) static var sourceStatus: [String: Int] = [:]

    private static var cache: [Int: (Date, [MatchItem])] = [:]
    static func fetchMatches(dayOffset: Int) async -> [MatchItem] {
        if let c = cache[dayOffset], Date().timeIntervalSince(c.0) < 5 { return c.1 }
        async let a1 = ESPNService.fetchMatches(dayOffset: dayOffset)
        async let a2 = ExtraSources.scores365(dayOffset)
        async let a3 = ExtraSources.fifa(dayOffset)
        async let a4 = ExtraSources.uefa(dayOffset)
        async let a5 = SportsDBService.fetchMatches(dayOffset: dayOffset)
        async let a6 = OpenLigaService.fetchMatches(dayOffset: dayOffset)
        async let a7 = ExtraSources.fpl(dayOffset)
        async let a8 = ExtraSources.openFootball(dayOffset)
        async let a9 = ExtraSources.footballDataUK(dayOffset)
        async let a10 = ExtraSources.fbref(dayOffset)
        async let a11 = ExtraSources.skySports(dayOffset)
        async let a12 = ExtraSources.liveScoreFootball(dayOffset)
        let r1 = await a1; let r2 = await a2; let r3 = await a3; let r4 = await a4
        let r5 = await a5; let r6 = await a6; let r7 = await a7; let r8 = await a8
        let r9 = await a9; let r10 = await a10; let r11 = await a11; let r12 = await a12
        let all: [(String, [MatchItem])] = [("ESPN", r1), ("365Scores", r2), ("FIFA", r3), ("UEFA", r4),
                         ("TheSportsDB", r5), ("OpenLigaDB", r6), ("Fantasy Premier League", r7),
                         ("OpenFootball", r8), ("Football-Data.co.uk", r9), ("FBref", r10),
                         ("Sky Sports", r11), ("LiveScoreFootball", r12)]
        sourceStatus = Dictionary(uniqueKeysWithValues: all.map { ($0.0, $0.1.count) })
        lastSource = all.first(where: { !$0.1.isEmpty })?.0 ?? "—"
        var seen = Set<String>(); var merged: [MatchItem] = []
        for (_, items) in all {
            for m in items {
                let key = "\(m.homeName.lowercased())|\(m.awayName.lowercased())"
                if seen.insert(key).inserted { merged.append(m) }
            }
        }
        cache[dayOffset] = (Date(), merged)
        return merged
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

// MARK: - مصادر إضافية (المجموع 12 مصدراً عاملاً مع انتقال تلقائي)
enum ExtraSources {
    static let names = ["ESPN", "365Scores", "FIFA", "UEFA", "TheSportsDB", "OpenLigaDB",
                        "Fantasy Premier League", "OpenFootball", "Football-Data.co.uk",
                        "FBref", "Sky Sports", "LiveScoreFootball"]

    static func league(_ id: String) -> League {
        League.all.first(where: { $0.id == id }) ?? League.all[0]
    }
    static func leagueForName(_ name: String) -> League {
        let n = name.lowercased()
        if n.contains("premier league") || n.contains("الإنجليزي") { return league("eng.1") }
        if n.contains("la liga") || n.contains("laliga") || n.contains("الإسباني") { return league("esp.1") }
        if n.contains("serie a") || n.contains("الإيطالي") { return league("ita.1") }
        if n.contains("bundesliga") || n.contains("الألماني") { return league("ger.1") }
        if n.contains("ligue 1") || n.contains("الفرنسي") { return league("fra.1") }
        if n.contains("champions") || n.contains("أبطال أوروبا") { return league("uefa.champions") }
        if n.contains("saudi") || n.contains("روشن") || n.contains("السعودي") { return league("ksa.1") }
        if n.contains("a-league") { return league("aus.1") }
        if n.contains("championship") || n.contains("تشامبيونشيب") { return league("eng.2") }
        return league("eng.1")
    }
    static func json(_ urlString: String) async -> Any? {
        guard let url = URL(string: urlString),
              let (data, resp) = try? await URLSession.shared.data(from: url),
              (resp as? HTTPURLResponse)?.statusCode == 200
        else { return nil }
        return try? JSONSerialization.jsonObject(with: data)
    }
    static func text(_ urlString: String) async -> String? {
        guard let url = URL(string: urlString),
              let (data, resp) = try? await URLSession.shared.data(from: url),
              (resp as? HTTPURLResponse)?.statusCode == 200
        else { return nil }
        return String(data: data, encoding: .utf8)
    }
    static func d(_ v: Any?) -> [String: Any] { v as? [String: Any] ?? [:] }
    static func a(_ v: Any?) -> [Any] { v as? [Any] ?? [] }
    static func s(_ v: Any?) -> String {
        if let x = v as? String { return x }
        if let x = v as? NSNumber { return x.stringValue }
        return ""
    }
    static func make(id: String, league: League, kickoff: Date?, home: String, away: String,
                     hs: String, aws: String, state: String, venue: String = "") -> MatchItem {
        MatchItem(id: id, eventId: id, league: league, kickoff: kickoff, homeId: "", awayId: "",
                  homeName: home, awayName: away, homeScore: hs, awayScore: aws,
                  homeLogo: nil, awayLogo: nil, state: state, statusDetail: "",
                  clock: "", venue: venue, scorers: [])
    }
    static func day(_ offset: Int) -> String { DataService.baghdadDate(offset: offset, format: "yyyy-MM-dd") }
    static func seasonStartYear() -> Int {
        let y = Int(DataService.baghdadDate(offset: 0, format: "yyyy")) ?? 2027
        let m = Int(DataService.baghdadDate(offset: 0, format: "MM")) ?? 1
        return m >= 7 ? y : y - 1
    }

    // 365Scores
    static func scores365(_ offset: Int) async -> [MatchItem] {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "Asia/Baghdad"); f.dateFormat = "dd/MM/yyyy"
        var cal = Calendar(identifier: .gregorian); cal.timeZone = f.timeZone
        let date = cal.date(byAdding: .day, value: offset, to: Date()) ?? Date()
        let ds = f.string(from: date).replacingOccurrences(of: "/", with: "%2F")
        let root = d(await json("https://webws.365scores.com/web/games/allscores/?appTypeId=5&langId=27&timezoneName=Asia%2FBaghdad&startDate=\(ds)&endDate=\(ds)"))
        guard !root.isEmpty else { return [] }
        var compName: [Int: String] = [:]; var compSport: [Int: Int] = [:]
        for c in a(root["competitions"]) {
            let cd = d(c); let cid = (cd["id"] as? NSNumber)?.intValue ?? -1
            compName[cid] = s(cd["name"]); compSport[cid] = (cd["sportId"] as? NSNumber)?.intValue ?? 0
        }
        return a(root["games"]).compactMap { g in
            let gd = d(g); let cid = (gd["competitionId"] as? NSNumber)?.intValue ?? -1
            guard compSport[cid] == 1 else { return nil }
            let home = d(gd["homeCompetitor"]); let away = d(gd["awayCompetitor"])
            let hs = (home["score"] as? NSNumber)?.intValue ?? -1
            let aws = (away["score"] as? NSNumber)?.intValue ?? -1
            let status = s(gd["statusText"])
            let state = hs < 0 ? "pre" : (status.contains("انتهت") || status.lowercased().contains("ended") ? "post" : "in")
            return make(id: "365-\(s(gd["id"]))", league: leagueForName(compName[cid] ?? ""),
                        kickoff: ESPNService.parseDate(s(gd["startTime"])),
                        home: s(home["name"]), away: s(away["name"]),
                        hs: "\(max(hs, 0))", aws: "\(max(aws, 0))", state: state)
        }.filter { !$0.homeName.isEmpty }
    }

    // FIFA
    static func fifa(_ offset: Int) async -> [MatchItem] {
        let from = day(offset) + "T00:00:00Z"; let to = day(offset + 1) + "T00:00:00Z"
        guard let root = await json("https://api.fifa.com/api/v3/calendar/matches?language=en&count=100&from=\(from)&to=\(to)") else { return [] }
        return a(d(root)["Results"]).compactMap { r in
            let rd = d(r); let home = d(rd["Home"]); let away = d(rd["Away"])
            func name(_ t: [String: Any]) -> String { s(d(a(t["TeamName"]).first)["Description"]) }
            let hs = rd["HomeTeamScore"] as? NSNumber; let aws = rd["AwayTeamScore"] as? NSNumber
            let state = hs == nil ? "pre" : (rd["Winner"] is String ? "post" : "in")
            return make(id: "fifa-\(s(rd["IdMatch"]))",
                        league: leagueForName(s(d(a(rd["CompetitionName"]).first)["Description"])),
                        kickoff: ESPNService.parseDate(s(rd["Date"])),
                        home: name(home), away: name(away),
                        hs: hs?.stringValue ?? "0", aws: aws?.stringValue ?? "0", state: state,
                        venue: s(d(a(d(rd["Stadium"])["Name"]).first)["Description"]))
        }.filter { !$0.homeName.isEmpty }
    }

    // UEFA
    static func uefa(_ offset: Int) async -> [MatchItem] {
        let target = day(offset); let year = seasonStartYear() + 1
        var out: [MatchItem] = []
        for (cid, lid) in [(1, "uefa.champions"), (2, "uefa.europa"), (3, "uefa.europa.conf")] {
            guard let root = await json("https://match.uefa.com/v5/matches?competitionId=\(cid)&seasonYear=\(year)&offset=0&limit=200&order=DESC") else { continue }
            for m in a(root) {
                let md = d(m); let kick = s(d(md["kickOffTime"])["dateTime"])
                guard kick.hasPrefix(target) else { continue }
                let score = d(d(md["score"])["regular"])
                let hs = score["home"] as? NSNumber; let aws = score["away"] as? NSNumber
                out.append(make(id: "uefa-\(s(md["id"]))", league: league(lid),
                                kickoff: ESPNService.parseDate(kick),
                                home: s(d(md["homeTeam"])["internationalName"]),
                                away: s(d(md["awayTeam"])["internationalName"]),
                                hs: hs?.stringValue ?? "0", aws: aws?.stringValue ?? "0",
                                state: hs == nil ? "pre" : "post"))
            }
        }
        return out.filter { !$0.homeName.isEmpty }
    }

    // Fantasy Premier League
    static func fpl(_ offset: Int) async -> [MatchItem] {
        guard let boot = await json("https://fantasy.premierleague.com/api/bootstrap-static/"),
              let fixtures = await json("https://fantasy.premierleague.com/api/fixtures/") else { return [] }
        var teams: [Int: String] = [:]
        for t in a(d(boot)["teams"]) { let td = d(t); teams[(td["id"] as? NSNumber)?.intValue ?? -1] = s(td["name"]) }
        let target = day(offset)
        return a(fixtures).compactMap { fx in
            let fd = d(fx); let kick = s(fd["kickoff_time"])
            guard kick.hasPrefix(target) || baghdadDay(kick) == target else { return nil }
            let finished = fd["finished"] as? Bool ?? false
            let started = fd["started"] as? Bool ?? false
            return make(id: "fpl-\(s(fd["id"]))", league: league("eng.1"),
                        kickoff: ESPNService.parseDate(kick),
                        home: teams[(fd["team_h"] as? NSNumber)?.intValue ?? -1] ?? "",
                        away: teams[(fd["team_a"] as? NSNumber)?.intValue ?? -1] ?? "",
                        hs: s(fd["team_h_score"]).isEmpty ? "0" : s(fd["team_h_score"]),
                        aws: s(fd["team_a_score"]).isEmpty ? "0" : s(fd["team_a_score"]),
                        state: finished ? "post" : (started ? "in" : "pre"))
        }.filter { !$0.homeName.isEmpty }
    }
    static func baghdadDay(_ iso: String) -> String {
        guard let dt = ESPNService.parseDate(iso) else { return "" }
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "Asia/Baghdad"); f.dateFormat = "yyyy-MM-dd"
        return f.string(from: dt)
    }

    // OpenFootball
    static func openFootball(_ offset: Int) async -> [MatchItem] {
        let y = seasonStartYear(); let folder = "\(y)-\(String(format: "%02d", (y + 1) % 100))"
        let target = day(offset); var out: [MatchItem] = []
        for (file, lid) in [("en.1", "eng.1"), ("es.1", "esp.1"), ("it.1", "ita.1"), ("de.1", "ger.1"), ("fr.1", "fra.1")] {
            guard let root = await json("https://raw.githubusercontent.com/openfootball/football.json/master/\(folder)/\(file).json") else { continue }
            for m in a(d(root)["matches"]) {
                let md = d(m); guard s(md["date"]) == target else { continue }
                var hs = "0", aws = "0", state = "pre"
                let ft = a(d(md["score"])["ft"])
                if ft.count == 2 {
                    hs = s(ft[0]); aws = s(ft[1]); state = "post"
                }
                out.append(make(id: "of-\(file)-\(s(md["team1"]))-\(s(md["team2"]))", league: league(lid),
                                kickoff: ESPNService.parseDate("\(target)T\(s(md["time"]).isEmpty ? "12:00" : s(md["time"])):00Z"),
                                home: s(md["team1"]), away: s(md["team2"]), hs: hs, aws: aws, state: state))
            }
        }
        return out
    }

    // Football-Data.co.uk (CSV)
    static func footballDataUK(_ offset: Int) async -> [MatchItem] {
        let y = seasonStartYear()
        let code = "\(String(format: "%02d", y % 100))\(String(format: "%02d", (y + 1) % 100))"
        let parts = day(offset).split(separator: "-")
        guard parts.count == 3 else { return [] }
        let target = "\(parts[2])/\(parts[1])/\(parts[0])"
        var out: [MatchItem] = []
        for (file, lid) in [("E0", "eng.1"), ("SP1", "esp.1"), ("I1", "ita.1"), ("D1", "ger.1"), ("F1", "fra.1")] {
            guard let csv = await text("https://www.football-data.co.uk/mmz4281/\(code)/\(file).csv") else { continue }
            for line in csv.split(separator: "\n") {
                let c = line.split(separator: ",", omittingEmptySubsequences: false).map(String.init)
                guard c.count > 6, c[1] == target else { continue }
                out.append(make(id: "fduk-\(file)-\(c[3])-\(c[4])", league: league(lid), kickoff: nil,
                                home: c[3], away: c[4], hs: c[5], aws: c[6], state: "post"))
            }
        }
        return out
    }

    // FBref (HTML جدول المباريات)
    static func fbref(_ offset: Int) async -> [MatchItem] {
        guard let html = await text("https://fbref.com/en/comps/9/schedule/Premier-League-Scores-and-Fixtures") else { return [] }
        let target = day(offset)
        let pattern = "data-stat=\"date\"[^>]*><a[^>]*>\(target)</a>.*?data-stat=\"home_team\"[^>]*><a[^>]*>([^<]+)</a>.*?data-stat=\"score\"[^>]*>(?:<a[^>]*>)?([^<]*)</a>.*?data-stat=\"away_team\"[^>]*><a[^>]*>([^<]+)</a>"
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else { return [] }
        let ns = html as NSString
        return re.matches(in: html, range: NSRange(location: 0, length: ns.length)).map { m in
            let score = ns.substring(with: m.range(at: 2)).replacingOccurrences(of: "–", with: "-")
            let bits = score.split(separator: "-").map(String.init)
            return make(id: "fbref-\(ns.substring(with: m.range(at: 1)))-\(ns.substring(with: m.range(at: 3)))",
                        league: league("eng.1"), kickoff: nil,
                        home: ns.substring(with: m.range(at: 1)), away: ns.substring(with: m.range(at: 3)),
                        hs: bits.first ?? "0", aws: bits.count > 1 ? bits[1] : "0",
                        state: bits.count == 2 ? "post" : "pre")
        }
    }

    // Sky Sports (HTML النتائج والمواعيد)
    static func skySports(_ offset: Int) async -> [MatchItem] {
        guard let html = await text("https://www.skysports.com/football-scores-fixtures/\(day(offset))") else { return [] }
        var out: [MatchItem] = []
        let patterns = [">([^<>]{2,40}) vs ([^<>]{2,40}) Kick-off", ">([^<>]{2,40}), (\\d+)\\. ([^<>]{2,40}), (\\d+)\\."]
        for (idx, pattern) in patterns.enumerated() {
            guard let re = try? NSRegularExpression(pattern: pattern) else { continue }
            let ns = html as NSString
            for m in re.matches(in: html, range: NSRange(location: 0, length: ns.length)) {
                if idx == 0 {
                    out.append(make(id: "sky-\(ns.substring(with: m.range(at: 1)))-\(ns.substring(with: m.range(at: 2)))",
                                    league: league("eng.1"), kickoff: nil,
                                    home: ns.substring(with: m.range(at: 1)), away: ns.substring(with: m.range(at: 2)),
                                    hs: "0", aws: "0", state: "pre"))
                } else {
                    out.append(make(id: "sky-\(ns.substring(with: m.range(at: 1)))-\(ns.substring(with: m.range(at: 3)))",
                                    league: league("eng.1"), kickoff: nil,
                                    home: ns.substring(with: m.range(at: 1)), away: ns.substring(with: m.range(at: 3)),
                                    hs: ns.substring(with: m.range(at: 2)), aws: ns.substring(with: m.range(at: 4)),
                                    state: "post"))
                }
            }
        }
        return out
    }

    // LiveScoreFootball (worldcup26.ir)
    static func liveScoreFootball(_ offset: Int) async -> [MatchItem] {
        let ds = day(offset).replacingOccurrences(of: "-", with: "")
        var out: [MatchItem] = []
        for lid in ["esp.1", "eng.1", "ita.1", "ger.1", "fra.1"] {
            guard let root = await json("https://worldcup26.ir/get/soccer/\(lid)/scoreboard?dates=\(ds)") else { continue }
            for e in a(d(root)["events"]) {
                let ed = d(e)
                let competitors = a(d(a(ed["competitions"]).first)["competitors"])
                guard competitors.count >= 2 else { continue }
                let home = d(competitors[0]); let away = d(competitors[1])
                let state = s(d(d(ed["status"])["type"])["state"])
                out.append(make(id: "lsf-\(s(ed["id"]))", league: league(lid),
                                kickoff: ESPNService.parseDate(s(ed["date"])),
                                home: s(d(home["team"])["displayName"]), away: s(d(away["team"])["displayName"]),
                                hs: s(home["score"]).isEmpty ? "0" : s(home["score"]),
                                aws: s(away["score"]).isEmpty ? "0" : s(away["score"]),
                                state: state.isEmpty ? "pre" : state))
            }
        }
        return out.filter { !$0.homeName.isEmpty }
    }
}
