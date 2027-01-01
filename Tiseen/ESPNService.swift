import Foundation

/// بيانات ESPN العامة: مباريات، تفاصيل مباراة، ترتيب. بدون مفتاح.
enum ESPNService {

    // MARK: مباريات يوم (offset: -1 أمس، 0 اليوم، 1 باجر) بتوقيت بغداد
    static func fetchMatches(dayOffset: Int) async -> [MatchItem] {
        let dateParam = baghdadDateParam(offset: dayOffset)
        var all: [MatchItem] = []
        // دفعات صغيرة: جلب 67 دورياً دفعة واحدة يثقل الإقلاع وقد يقتل التطبيق
        for chunkStart in stride(from: 0, to: League.all.count, by: 8) {
            let chunk = Array(League.all[chunkStart..<min(chunkStart + 8, League.all.count)])
            await withTaskGroup(of: [MatchItem].self) { group in
                for league in chunk {
                    group.addTask { await fetchScoreboard(league: league, dateParam: dateParam) }
                }
                for await items in group { all.append(contentsOf: items) }
            }
        }
        // إزالة أي تكرار بالمعرّف حتى لا تتكرر البطاقات
        var seen = Set<String>()
        all = all.filter { seen.insert($0.id).inserted }
        return all.sorted { a, b in
            if a.isLive != b.isLive { return a.isLive }
            if Favorites.isFavorite(a) != Favorites.isFavorite(b) { return Favorites.isFavorite(a) }
            return (a.kickoff ?? .distantFuture) < (b.kickoff ?? .distantFuture)
        }
    }

    private static func baghdadDateParam(offset: Int) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Baghdad") ?? .current
        let date = cal.date(byAdding: .day, value: offset, to: Date()) ?? Date()
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = cal.timeZone
        f.dateFormat = "yyyyMMdd"
        return f.string(from: date)
    }

    private static func fetchScoreboard(league: League, dateParam: String) async -> [MatchItem] {
        let urlString = "https://site.api.espn.com/apis/site/v2/sports/soccer/\(league.id)/scoreboard?dates=\(dateParam)&limit=100"
        guard let url = URL(string: urlString),
              let (data, _) = try? await URLSession.shared.data(from: url),
              let decoded = try? JSONDecoder().decode(Scoreboard.self, from: data)
        else { return [] }
        return decoded.events.compactMap { event in
            guard let comp = event.competitions.first,
                  let home = comp.competitors.first(where: { $0.homeAway == "home" }),
                  let away = comp.competitors.first(where: { $0.homeAway == "away" })
            else { return nil }
            let scorers: [String] = (comp.details ?? []).compactMap { d in
                guard d.scoringPlay == true,
                      let name = d.athletesInvolved?.first?.displayName else { return nil }
                let clock = d.clock?.displayValue ?? ""
                return clock.isEmpty ? name : "\(name) \(clock)"
            }
            return MatchItem(
                id: "\(league.id)-\(event.id)", eventId: event.id, league: league,
                kickoff: parseDate(event.date),
                homeId: home.team.id ?? "", awayId: away.team.id ?? "",
                homeName: home.team.displayName ?? "", awayName: away.team.displayName ?? "",
                homeScore: home.score ?? "0", awayScore: away.score ?? "0",
                homeLogo: home.team.logo.flatMap(URL.init(string:)),
                awayLogo: away.team.logo.flatMap(URL.init(string:)),
                state: event.status.type.state,
                statusDetail: event.status.type.shortDetail ?? event.status.type.detail ?? "",
                clock: event.status.displayClock ?? "",
                venue: comp.venue?.fullName ?? "", scorers: scorers)
        }
    }

    // MARK: تفاصيل مباراة
    static func fetchSummary(match: MatchItem) async -> MatchSummary? {
        if let direct = await fetchSummary(leagueId: match.league.id, eventId: match.eventId, match: match),
           !direct.events.isEmpty || !direct.lineups.isEmpty || !direct.stats.isEmpty {
            return direct
        }
        // مباراة من مصدر آخر (365 وغيره): ابحث عنها عند ESPN بالفريقين والتاريخ
        if let found = await resolveESPNEvent(match: match) {
            return await fetchSummary(leagueId: found.0, eventId: found.1, match: match)
        }
        return await fetchSummary(leagueId: match.league.id, eventId: match.eventId, match: match)
    }

    private static func resolveESPNEvent(match: MatchItem) async -> (String, String)? {
        func norm(_ x: String) -> String {
            x.lowercased().replacingOccurrences(of: "al ", with: "")
                .replacingOccurrences(of: "-", with: " ")
                .trimmingCharacters(in: .whitespaces)
        }
        let home = norm(match.homeName), away = norm(match.awayName)
        guard !home.isEmpty, !away.isEmpty else { return nil }
        let baseDate = match.kickoff ?? Date()
        for dayDelta in [0, -1, 1] {
            let date = Calendar.current.date(byAdding: .day, value: dayDelta, to: baseDate) ?? baseDate
            let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX")
            f.timeZone = TimeZone(identifier: "Asia/Baghdad"); f.dateFormat = "yyyyMMdd"
            let param = f.string(from: date)
            // دوري المباراة أولاً ثم بقية الدوريات بدفعات
            let leagues = [match.league] + League.all.filter { $0.id != match.league.id }
            for chunkStart in stride(from: 0, to: leagues.count, by: 8) {
                let chunk = Array(leagues[chunkStart..<min(chunkStart + 8, leagues.count)])
                let found: (String, String)? = await withTaskGroup(of: (String, String)?.self) { group in
                    for league in chunk {
                        group.addTask {
                            let items = await fetchScoreboard(league: league, dateParam: param)
                            for item in items {
                                let h = norm(item.homeName), a = norm(item.awayName)
                                if (h.contains(home) || home.contains(h)) &&
                                   (a.contains(away) || away.contains(a)) {
                                    return (league.id, item.eventId)
                                }
                            }
                            return nil
                        }
                    }
                    for await r in group { if let r { return r } }
                    return nil
                }
                if let found { return found }
            }
        }
        return nil
    }

    private static func fetchSummary(leagueId: String, eventId: String, match: MatchItem) async -> MatchSummary? {
        let urlString = "https://site.api.espn.com/apis/site/v2/sports/soccer/\(leagueId)/summary?event=\(eventId)"
        guard let url = URL(string: urlString),
              let (data, _) = try? await URLSession.shared.data(from: url),
              let root = try? JSONDecoder().decode(SummaryRoot.self, from: data)
        else { return nil }
        var s = MatchSummary()
        if let comp = root.header?.competitions?.first {
            s.state = comp.status?.type.state ?? ""
            s.clock = comp.status?.displayClock ?? ""
            for c in comp.competitors ?? [] {
                if c.homeAway == "home" { s.homeScore = c.score ?? "" }
                if c.homeAway == "away" { s.awayScore = c.score ?? "" }
            }
        }
        s.venue = root.gameInfo?.venue?.fullName ?? match.venue
        if let att = root.gameInfo?.attendance, att > 0 { s.attendance = "\(att)" }
        s.events = (root.keyEvents ?? []).enumerated().map { idx, e in
            let typeText = e.type?.text ?? ""
            let lower = typeText.lowercased()
            return MatchEvent(
                id: e.id ?? "ev\(idx)", minute: e.clock?.displayValue ?? "",
                typeText: arabicEventType(typeText), teamId: e.team?.id ?? "",
                player: e.participants?.first?.athlete?.displayName ?? "",
                detail: e.text ?? "",
                isGoal: e.scoringPlay == true || lower.contains("goal"),
                isCard: lower.contains("card"),
                isSub: lower.contains("substitution"))
        }
        s.lineups = (root.rosters ?? []).map { r in
            TeamLineup(id: r.team?.id ?? UUID().uuidString, homeAway: r.homeAway ?? "",
                       formation: r.formation ?? "",
                       players: (r.roster ?? []).enumerated().map { idx, p in
                           PlayerLine(id: p.athlete?.id ?? "p\(idx)-\(r.team?.id ?? "")",
                                      name: p.athlete?.displayName ?? "",
                                      jersey: p.jersey?.value ?? p.athlete?.jersey?.value ?? "",
                                      position: p.position?.abbreviation ?? p.position?.name ?? "",
                                      starter: p.starter ?? false,
                                      formationPlace: Int(p.formationPlace?.value ?? "") ?? (idx + 1),
                                      photo: p.athlete?.headshot?.href.flatMap(URL.init(string:)),
                                      rating: p.stats?.first(where: { ($0.name ?? "").lowercased().contains("rating") })?.displayValue ?? "")
                       })
        }
        s.stats = buildStats(root.boxscore?.teams ?? [], match: match)
        s.h2h = (root.seasonseries ?? []).filter { ($0.type ?? "") == "head-to-head" }.flatMap { series in
            (series.events ?? []).enumerated().map { idx, g in
                let home = g.competitors?.first(where: { $0.homeAway == "home" })
                let away = g.competitors?.first(where: { $0.homeAway == "away" })
                return H2HGame(id: g.id ?? "ss\(idx)", dateText: shortDate(g.date ?? ""),
                        homeName: TeamNames.arabic(home?.team.displayName ?? ""),
                        awayName: TeamNames.arabic(away?.team.displayName ?? ""),
                        scoreText: "\(home?.score ?? "-") - \(away?.score ?? "-")")
            }
        }
        if s.h2h.isEmpty {
        s.h2h = (root.headToHeadGames ?? []).flatMap { group in
            (group.events ?? []).enumerated().map { idx, g in
                H2HGame(id: g.id ?? "h\(idx)", dateText: shortDate(g.date ?? ""),
                        homeName: TeamNames.arabic(g.homeTeam?.displayName ?? ""),
                        awayName: TeamNames.arabic(g.awayTeam?.displayName ?? ""),
                        scoreText: g.score ?? "\(g.homeTeamScore ?? "-") - \(g.awayTeamScore ?? "-")")
            }
        }
        }
        if s.events.isEmpty {
            s.events = (root.commentary ?? []).enumerated().compactMap { idx, c in
                guard let text = c.text, !text.isEmpty else { return nil }
                return MatchEvent(id: "cm\(idx)", minute: c.time?.displayValue ?? "",
                                  typeText: "حدث", teamId: "", player: "", detail: text,
                                  isGoal: text.lowercased().contains("goal"),
                                  isCard: text.lowercased().contains("card"), isSub: false)
            }
        }
        s.commentary = (root.commentary ?? []).compactMap { c in
            guard let text = c.text, !text.isEmpty else { return nil }
            let time = c.time?.displayValue ?? ""
            return time.isEmpty ? text : "\(time) \(text)"
        }
        return s
    }

    private static func buildStats(_ teams: [BoxTeam], match: MatchItem) -> [StatLine] {
        guard teams.count >= 2 else { return [] }
        let home = teams.first(where: { $0.team?.id == match.homeId }) ?? teams[0]
        let away = teams.first(where: { $0.team?.id == match.awayId }) ?? teams[1]
        let labels: [(String, String)] = [
            ("possessionPct", "الاستحواذ ٪"), ("totalShots", "التسديدات"),
            ("shotsOnTarget", "تسديدات على المرمى"), ("wonCorners", "الركنيات"),
            ("foulsCommitted", "الأخطاء"), ("offsides", "التسلل"),
            ("yellowCards", "بطاقات صفراء"), ("redCards", "بطاقات حمراء"),
            ("saves", "تصديات الحارس"), ("accuratePasses", "تمريرات صحيحة"),
            ("totalPasses", "مجموع التمريرات"), ("passPct", "دقة التمرير ٪")
        ]
        return labels.compactMap { key, label in
            let h = home.statistics?.first(where: { $0.name == key })?.displayValue ?? "0"
            let a = away.statistics?.first(where: { $0.name == key })?.displayValue ?? "0"
            if home.statistics?.first(where: { $0.name == key }) == nil &&
               away.statistics?.first(where: { $0.name == key }) == nil { return nil }
            return StatLine(id: key, labelAr: label, homeValue: h, awayValue: a,
                            homeNumber: Double(h.replacingOccurrences(of: "%", with: "")) ?? 0,
                            awayNumber: Double(a.replacingOccurrences(of: "%", with: "")) ?? 0)
        }
    }

    static func arabicEventType(_ text: String) -> String {
        let t = text.lowercased()
        if t.contains("goal") && t.contains("penalty") { return "هدف من ركلة جزاء" }
        if t.contains("own goal") { return "هدف عكسي" }
        if t.contains("goal") { return "هدف" }
        if t.contains("yellow") && t.contains("red") { return "بطاقة حمراء (ثانية)" }
        if t.contains("yellow") { return "بطاقة صفراء" }
        if t.contains("red") { return "بطاقة حمراء" }
        if t.contains("substitution") { return "تبديل" }
        if t.contains("penalty") && t.contains("miss") { return "ركلة جزاء ضائعة" }
        if t.contains("penalty") { return "ركلة جزاء" }
        if t.contains("kickoff") || t.contains("kick-off") { return "انطلاق المباراة" }
        if t.contains("halftime") || t.contains("half") { return "نهاية الشوط" }
        if t.contains("full") || t.contains("end") { return "نهاية المباراة" }
        if t.contains("corner") { return "ركنية" }
        if t.contains("free kick") || t.contains("freekick") { return "ركلة حرة" }
        if t.contains("offside") { return "تسلل" }
        if t.contains("shot") { return "تسديدة" }
        if t.contains("var") { return "حكم الفيديو VAR" }
        return text
    }

    // MARK: الترتيب
    static func fetchStandings(league: League) async -> [StandingRow] {
        let urlString = "https://site.api.espn.com/apis/v2/sports/soccer/\(league.id)/standings"
        guard let url = URL(string: urlString),
              let (data, _) = try? await URLSession.shared.data(from: url),
              let root = try? JSONDecoder().decode(StandingsRoot.self, from: data)
        else { return [] }
        let entries = root.children?.first?.standings?.entries ?? root.standings?.entries ?? []
        return entries.enumerated().map { idx, e in
            func stat(_ names: [String]) -> String {
                for n in names {
                    if let v = e.stats?.first(where: { $0.name == n })?.displayValue { return v }
                }
                return "—"
            }
            return StandingRow(
                id: e.team?.id ?? "row\(idx)", rank: idx + 1,
                teamName: e.team?.displayName ?? "",
                logo: e.team?.logos?.first?.href.flatMap(URL.init(string:)),
                played: stat(["gamesPlayed"]), wins: stat(["wins"]),
                draws: stat(["ties", "draws"]), losses: stat(["losses"]),
                goalDiff: stat(["pointDifferential", "goalDifferential"]),
                points: stat(["points"]),
                homeRecord: "\(stat(["homeWins"]))-\(stat(["homeTies", "homeDraws"]))-\(stat(["homeLosses"]))",
                awayRecord: "\(stat(["awayWins"]))-\(stat(["awayTies", "awayDraws"]))-\(stat(["awayLosses"]))",
                homePoints: (Int(stat(["homeWins"])) ?? 0) * 3 + (Int(stat(["homeTies", "homeDraws"])) ?? 0),
                awayPoints: (Int(stat(["awayWins"])) ?? 0) * 3 + (Int(stat(["awayTies", "awayDraws"])) ?? 0))
        }
    }

    // MARK: أدوات
    static func parseDate(_ s: String) -> Date? {
        let f1 = ISO8601DateFormatter()
        f1.formatOptions = [.withInternetDateTime]
        if let d = f1.date(from: s) { return d }
        let f2 = DateFormatter()
        f2.locale = Locale(identifier: "en_US_POSIX")
        f2.dateFormat = "yyyy-MM-dd'T'HH:mm'Z'"
        f2.timeZone = TimeZone(identifier: "UTC")
        return f2.date(from: s)
    }

    private static func shortDate(_ s: String) -> String {
        guard let d = parseDate(s) else { return s }
        let f = DateFormatter()
        f.locale = Locale(identifier: "ar_IQ")
        f.timeZone = TimeZone(identifier: "Asia/Baghdad")
        f.dateFormat = "d/M/yyyy"
        return f.string(from: d)
    }

    // MARK: - ESPN JSON (كلها اختيارية حتى لا ينكسر التطبيق عند تغير البيانات)
    private struct Scoreboard: Decodable { let events: [Event] }
    private struct Event: Decodable {
        let id: String; let date: String; let status: Status; let competitions: [Competition]
    }
    private struct Status: Decodable { let displayClock: String?; let type: StatusType }
    private struct StatusType: Decodable { let state: String; let detail: String?; let shortDetail: String? }
    private struct Competition: Decodable {
        let venue: Venue?; let competitors: [Competitor]; let details: [Detail]?
    }
    private struct Venue: Decodable { let fullName: String? }
    private struct Competitor: Decodable { let homeAway: String; let score: String?; let team: TeamRef }
    private struct TeamRef: Decodable { let id: String?; let displayName: String?; let logo: String? }
    private struct Detail: Decodable {
        let scoringPlay: Bool?; let clock: Clock?; let athletesInvolved: [AthleteRef]?
    }
    private struct Clock: Decodable { let displayValue: String? }
    private struct AthleteRef: Decodable { let id: String?; let displayName: String?; let jersey: FlexibleString?; let headshot: LogoRef? }

    private struct SummaryRoot: Decodable {
        let header: Header?; let gameInfo: GameInfo?; let keyEvents: [KeyEvent]?
        let rosters: [RosterGroup]?; let boxscore: Boxscore?
        let headToHeadGames: [H2HGroup]?; let commentary: [CommentaryLine]?; let seasonseries: [SeasonSeries]?
    }
    private struct Header: Decodable { let competitions: [HeaderComp]? }
    private struct HeaderComp: Decodable { let status: Status?; let competitors: [Competitor]? }
    private struct GameInfo: Decodable { let venue: Venue?; let attendance: Int? }
    private struct KeyEvent: Decodable {
        let id: String?; let type: TypeRef?; let clock: Clock?; let team: TeamRef?
        let participants: [Participant]?; let text: String?; let scoringPlay: Bool?
    }
    private struct TypeRef: Decodable { let text: String? }
    private struct Participant: Decodable { let athlete: AthleteRef? }
    private struct RosterGroup: Decodable {
        let homeAway: String?; let formation: String?; let team: TeamRef?; let roster: [RosterPlayer]?
    }
    private struct RosterPlayer: Decodable {
        let athlete: AthleteRef?; let position: PositionRef?; let starter: Bool?; let stats: [StatEntry]?
        let jersey: FlexibleString?; let formationPlace: FlexibleString?
    }
    private struct PositionRef: Decodable { let name: String?; let abbreviation: String? }
    private struct Boxscore: Decodable { let teams: [BoxTeam]? }
    private struct BoxTeam: Decodable { let team: TeamRef?; let statistics: [StatEntry]? }
    private struct StatEntry: Decodable {
        let name: String?; let displayValue: String?
        enum CodingKeys: String, CodingKey { case name, displayValue }
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            name = try c.decodeIfPresent(String.self, forKey: .name)
            if let v = try? c.decodeIfPresent(String.self, forKey: .displayValue) { displayValue = v }
            else if let v = try? c.decodeIfPresent(Double.self, forKey: .displayValue) {
                displayValue = v == v.rounded() ? String(Int(v)) : String(v)
            } else { displayValue = nil }
        }
    }
    private struct H2HGroup: Decodable { let events: [H2HEvent]? }
    private struct H2HEvent: Decodable {
        let id: String?; let date: String?; let score: String?
        let homeTeam: TeamRef?; let awayTeam: TeamRef?
        let homeTeamScore: String?; let awayTeamScore: String?
    }
    private struct CommentaryLine: Decodable { let time: Clock?; let text: String? }
    private struct SeasonSeries: Decodable {
        let type: String?; let events: [SeasonSeriesEvent]?
    }
    private struct SeasonSeriesEvent: Decodable {
        let id: String?; let date: String?; let competitors: [Competitor]?
    }

    private struct StandingsRoot: Decodable {
        let children: [StandingsChild]?; let standings: StandingsBlock?
    }
    private struct StandingsChild: Decodable { let standings: StandingsBlock? }
    private struct StandingsBlock: Decodable { let entries: [StandingEntry]? }
    private struct StandingEntry: Decodable { let team: StandingTeam?; let stats: [StatEntry]? }
    private struct StandingTeam: Decodable {
        let id: String?; let displayName: String?; let logos: [LogoRef]?
    }
    private struct LogoRef: Decodable { let href: String? }
}

    /// يقبل النص أو الرقم (ESPN يرسل بعض الحقول بأشكال مختلفة)
    private struct FlexibleString: Decodable {
        let value: String
        init(from decoder: Decoder) throws {
            let c = try decoder.singleValueContainer()
            if let s = try? c.decode(String.self) { value = s }
            else if let i = try? c.decode(Int.self) { value = String(i) }
            else if let d = try? c.decode(Double.self) { value = String(Int(d)) }
            else { value = "" }
        }
    }
