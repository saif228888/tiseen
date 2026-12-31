import Foundation

struct League: Identifiable, Hashable {
    let id: String
    let nameAr: String
    let broadcasterAr: String
    static let all: [League] = [
        League(id: "eng.1", nameAr: "الدوري الإنجليزي", broadcasterAr: "beIN SPORTS"),
        League(id: "esp.1", nameAr: "الدوري الإسباني", broadcasterAr: "beIN SPORTS"),
        League(id: "ita.1", nameAr: "الدوري الإيطالي", broadcasterAr: "STARZPLAY / أبوظبي الرياضية"),
        League(id: "ger.1", nameAr: "الدوري الألماني", broadcasterAr: "beIN SPORTS"),
        League(id: "fra.1", nameAr: "الدوري الفرنسي", broadcasterAr: "beIN SPORTS"),
        League(id: "uefa.champions", nameAr: "دوري أبطال أوروبا", broadcasterAr: "beIN SPORTS"),
        League(id: "ksa.1", nameAr: "دوري روشن السعودي", broadcasterAr: "ثمانية"),
        League(id: "sco.1", nameAr: "الدوري الاسكتلندي", broadcasterAr: "—"),
        League(id: "tur.1", nameAr: "الدوري التركي", broadcasterAr: "beIN SPORTS"),
        League(id: "ned.1", nameAr: "الدوري الهولندي", broadcasterAr: "—"),
        League(id: "por.1", nameAr: "الدوري البرتغالي", broadcasterAr: "—"),
        League(id: "fifa.world", nameAr: "كأس العالم", broadcasterAr: "beIN SPORTS")
    ]
}

enum TeamNames {
    private static let map: [String: String] = [
        "Barcelona": "برشلونة", "Real Madrid": "ريال مدريد", "Atlético Madrid": "أتلتيكو مدريد",
        "Atletico Madrid": "أتلتيكو مدريد", "Sevilla": "إشبيلية", "Real Sociedad": "ريال سوسيداد",
        "Villarreal": "فياريال", "Real Betis": "ريال بيتيس", "Athletic Club": "أتلتيك بلباو",
        "Valencia": "فالنسيا", "Girona": "جيرونا", "Getafe": "خيتافي", "Osasuna": "أوساسونا",
        "Celta Vigo": "سيلتا فيغو", "Mallorca": "مايوركا", "Rayo Vallecano": "رايو فايكانو",
        "Las Palmas": "لاس بالماس", "Alavés": "ألافيس", "Espanyol": "إسبانيول",
        "Leganés": "ليغانيس", "Real Valladolid": "بلد الوليد",
        "Arsenal": "أرسنال", "Manchester City": "مانشستر سيتي", "Liverpool": "ليفربول",
        "Chelsea": "تشيلسي", "Manchester United": "مانشستر يونايتد", "Tottenham Hotspur": "توتنهام",
        "Newcastle United": "نيوكاسل", "Aston Villa": "أستون فيلا", "West Ham United": "وست هام",
        "Brighton & Hove Albion": "برايتون", "Everton": "إيفرتون", "Fulham": "فولهام",
        "Brentford": "برينتفورد", "Crystal Palace": "كريستال بالاس", "Wolverhampton Wanderers": "وولفرهامبتون",
        "Nottingham Forest": "نوتنغهام فورست", "Bournemouth": "بورنموث", "Leicester City": "ليستر سيتي",
        "Ipswich Town": "إيبسويتش", "Southampton": "ساوثهامبتون", "Leeds United": "ليدز يونايتد",
        "Sunderland": "سندرلاند", "Burnley": "بيرنلي",
        "Inter Milan": "إنتر ميلان", "AC Milan": "ميلان", "Juventus": "يوفنتوس", "Napoli": "نابولي",
        "Roma": "روما", "Lazio": "لاتسيو", "Atalanta": "أتالانتا", "Bologna": "بولونيا",
        "Fiorentina": "فيورنتينا", "Torino": "تورينو", "Udinese": "أودينيزي", "Genoa": "جنوى",
        "Como": "كومو", "Cagliari": "كالياري", "Parma": "بارما", "Lecce": "ليتشي",
        "Empoli": "إمبولي", "Verona": "فيرونا", "Venezia": "فينيزيا", "Monza": "مونزا",
        "Bayern Munich": "بايرن ميونخ", "Borussia Dortmund": "بوروسيا دورتموند",
        "Bayer Leverkusen": "باير ليفركوزن", "RB Leipzig": "لايبزيغ", "VfB Stuttgart": "شتوتغارت",
        "Eintracht Frankfurt": "آينتراخت فرانكفورت", "Borussia Mönchengladbach": "بوروسيا مونشنغلادباخ",
        "VfL Wolfsburg": "فولفسبورغ", "SC Freiburg": "فرايبورغ", "Werder Bremen": "فيردر بريمن",
        "Union Berlin": "يونيون برلين", "TSG Hoffenheim": "هوفنهايم", "Mainz": "ماينتس",
        "FC Augsburg": "أوغسبورغ", "VfL Bochum": "بوخوم", "FC St. Pauli": "سانت باولي",
        "Paris Saint-Germain": "باريس سان جيرمان", "Marseille": "مارسيليا", "Monaco": "موناكو",
        "Lille": "ليل", "Lyon": "ليون", "Nice": "نيس", "Lens": "لانس", "Rennes": "رين",
        "Toulouse": "تولوز", "Brest": "بريست", "Strasbourg": "ستراسبورغ", "Nantes": "نانت",
        "Reims": "ريمس", "Auxerre": "أوكسير", "Angers": "أنجيه", "Le Havre": "لوهافر",
        "Montpellier": "مونبلييه", "Saint-Étienne": "سانت إتيان",
        "Al-Hilal": "الهلال", "Al Nassr": "النصر", "Al-Ittihad": "الاتحاد", "Al-Ahli": "الأهلي",
        "Al Qadsiah": "القادسية", "Al Shabab": "الشباب", "Al-Ettifaq": "الاتفاق", "Al Ettifaq": "الاتفاق",
        "Al Taawoun": "التعاون", "Al-Fayha": "الفيحاء", "Al Fayha": "الفيحاء", "Al Fateh": "الفتح",
        "Al Riyadh": "الرياض", "Al Kholood": "الخلود", "Al Okhdood": "الأخدود", "Al Raed": "الرائد",
        "Al Wehda": "الوحدة", "Al Orubah": "العروبة", "Damac": "ضمك",
        "Celtic": "سلتيك", "Rangers": "رينجرز", "Aberdeen": "أبردين", "Hearts": "هارتس",
        "Hibernian": "هيبرنيان", "Galatasaray": "غلطة سراي", "Fenerbahçe": "فنربخشة",
        "Besiktas": "بشكتاش", "Trabzonspor": "طرابزون سبور", "Ajax": "أياكس", "PSV Eindhoven": "آيندهوفن",
        "Feyenoord": "فينورد", "AZ Alkmaar": "ألكمار", "Benfica": "بنفيكا", "FC Porto": "بورتو",
        "Sporting CP": "سبورتينغ لشبونة", "SC Braga": "براغا",
        "Iraq": "العراق", "Saudi Arabia": "السعودية", "Qatar": "قطر", "Jordan": "الأردن",
        "United Arab Emirates": "الإمارات", "Kuwait": "الكويت", "Oman": "عُمان", "Bahrain": "البحرين",
        "Palestine": "فلسطين", "Syria": "سوريا", "Lebanon": "لبنان", "Egypt": "مصر",
        "Morocco": "المغرب", "Algeria": "الجزائر", "Tunisia": "تونس", "Argentina": "الأرجنتين",
        "Brazil": "البرازيل", "France": "فرنسا", "Germany": "ألمانيا", "Spain": "إسبانيا",
        "England": "إنجلترا", "Portugal": "البرتغال", "Italy": "إيطاليا", "Netherlands": "هولندا",
        "Belgium": "بلجيكا", "Croatia": "كرواتيا", "Uruguay": "أوروغواي", "Colombia": "كولومبيا"
    ]
    static func arabic(_ english: String) -> String { map[english] ?? english }
}

struct MatchItem: Identifiable, Hashable {
    let id: String
    let eventId: String
    let league: League
    let kickoff: Date?
    let homeId: String
    let awayId: String
    let homeName: String
    let awayName: String
    let homeScore: String
    let awayScore: String
    let homeLogo: URL?
    let awayLogo: URL?
    let state: String
    let statusDetail: String
    let clock: String
    let venue: String
    let scorers: [String]
    var isLive: Bool { state == "in" }
    var isFinished: Bool { state == "post" }
    var homeAr: String { TeamNames.arabic(homeName) }
    var awayAr: String { TeamNames.arabic(awayName) }
    var kickoffBaghdad: String {
        guard let kickoff else { return "—" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "ar_IQ")
        f.timeZone = TimeZone(identifier: "Asia/Baghdad")
        f.dateFormat = "HH:mm"
        return f.string(from: kickoff)
    }
    var dateBaghdad: String {
        guard let kickoff else { return "—" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "ar_IQ")
        f.timeZone = TimeZone(identifier: "Asia/Baghdad")
        f.dateFormat = "EEEE d/M/yyyy"
        return f.string(from: kickoff)
    }
}

struct MatchEvent: Identifiable, Hashable {
    let id: String
    let minute: String
    let typeText: String
    let teamId: String
    let player: String
    let detail: String
    let isGoal: Bool
    let isCard: Bool
    let isSub: Bool
}

struct PlayerLine: Identifiable, Hashable {
    let id: String
    let name: String
    let jersey: String
    let position: String
    let starter: Bool
    let formationPlace: Int
}

struct TeamLineup: Identifiable, Hashable {
    let id: String
    let homeAway: String
    let formation: String
    let players: [PlayerLine]
    var starters: [PlayerLine] { players.filter(\.starter) }
    var bench: [PlayerLine] { players.filter { !$0.starter } }
}

struct StatLine: Identifiable, Hashable {
    let id: String
    let labelAr: String
    let homeValue: String
    let awayValue: String
    let homeNumber: Double
    let awayNumber: Double
}

struct H2HGame: Identifiable, Hashable {
    let id: String
    let dateText: String
    let homeName: String
    let awayName: String
    let scoreText: String
}

struct MatchSummary {
    var homeScore: String = ""
    var awayScore: String = ""
    var clock: String = ""
    var state: String = ""
    var venue: String = ""
    var attendance: String = ""
    var events: [MatchEvent] = []
    var lineups: [TeamLineup] = []
    var stats: [StatLine] = []
    var h2h: [H2HGame] = []
    var commentary: [String] = []
}

struct StandingRow: Identifiable, Hashable {
    let id: String
    let rank: Int
    let teamName: String
    let logo: URL?
    let played: String
    let wins: String
    let draws: String
    let losses: String
    let goalDiff: String
    let points: String
    var teamAr: String { TeamNames.arabic(teamName) }
}

enum Favorites {
    private static let key = "tiseen.favoriteTeams"
    static var teamNames: Set<String> {
        get { Set(UserDefaults.standard.stringArray(forKey: key) ?? []) }
        set { UserDefaults.standard.set(Array(newValue), forKey: key) }
    }
    static func isFavorite(_ match: MatchItem) -> Bool {
        teamNames.contains(match.homeName) || teamNames.contains(match.awayName)
    }
    static func toggle(team: String) {
        var set = teamNames
        if set.contains(team) { set.remove(team) } else { set.insert(team) }
        teamNames = set
    }
}
