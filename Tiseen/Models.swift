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
        League(id: "fifa.world", nameAr: "كأس العالم", broadcasterAr: "beIN SPORTS"),
        League(id: "eng.2", nameAr: "تشامبيونشيب إنجلترا", broadcasterAr: "—"),
        League(id: "esp.2", nameAr: "لا ليغا 2", broadcasterAr: "—"),
        League(id: "ita.2", nameAr: "سيري بي", broadcasterAr: "—"),
        League(id: "ger.2", nameAr: "بوندسليغا 2", broadcasterAr: "—"),
        League(id: "fra.2", nameAr: "ليغ 2 فرنسا", broadcasterAr: "—"),
        League(id: "uefa.europa", nameAr: "الدوري الأوروبي", broadcasterAr: "—"),
        League(id: "uefa.europa.conf", nameAr: "دوري المؤتمر الأوروبي", broadcasterAr: "—"),
        League(id: "uefa.nations", nameAr: "دوري الأمم الأوروبية", broadcasterAr: "—"),
        League(id: "afc.champions", nameAr: "دوري أبطال آسيا للنخبة", broadcasterAr: "—"),
        League(id: "afc.cup", nameAr: "دوري أبطال آسيا 2", broadcasterAr: "—"),
        League(id: "caf.champions", nameAr: "دوري أبطال أفريقيا", broadcasterAr: "—"),
        League(id: "caf.confed", nameAr: "كأس الكونفدرالية الأفريقية", broadcasterAr: "—"),
        League(id: "concacaf.champions", nameAr: "كأس أبطال الكونكاكاف", broadcasterAr: "—"),
        League(id: "conmebol.libertadores", nameAr: "ليبرتادوريس", broadcasterAr: "—"),
        League(id: "conmebol.sudamericana", nameAr: "سودأمريكانا", broadcasterAr: "—"),
        League(id: "usa.1", nameAr: "الدوري الأمريكي MLS", broadcasterAr: "—"),
        League(id: "mex.1", nameAr: "الدوري المكسيكي", broadcasterAr: "—"),
        League(id: "bra.1", nameAr: "الدوري البرازيلي", broadcasterAr: "—"),
        League(id: "arg.1", nameAr: "الدوري الأرجنتيني", broadcasterAr: "—"),
        League(id: "col.1", nameAr: "الدوري الكولومبي", broadcasterAr: "—"),
        League(id: "chi.1", nameAr: "الدوري التشيلي", broadcasterAr: "—"),
        League(id: "uru.1", nameAr: "الدوري الأوروغواياني", broadcasterAr: "—"),
        League(id: "per.1", nameAr: "الدوري البيروفي", broadcasterAr: "—"),
        League(id: "ecu.1", nameAr: "الدوري الإكوادوري", broadcasterAr: "—"),
        League(id: "par.1", nameAr: "الدوري الباراغواياني", broadcasterAr: "—"),
        League(id: "jpn.1", nameAr: "الدوري الياباني", broadcasterAr: "—"),
        League(id: "chn.1", nameAr: "الدوري الصيني", broadcasterAr: "—"),
        League(id: "aus.1", nameAr: "الدوري الأسترالي", broadcasterAr: "—"),
        League(id: "ind.1", nameAr: "الدوري الهندي", broadcasterAr: "—"),
        League(id: "tha.1", nameAr: "الدوري التايلاندي", broadcasterAr: "—"),
        League(id: "idn.1", nameAr: "الدوري الإندونيسي", broadcasterAr: "—"),
        League(id: "sgp.1", nameAr: "الدوري السنغافوري", broadcasterAr: "—"),
        League(id: "rsa.1", nameAr: "الدوري الجنوب أفريقي", broadcasterAr: "—"),
        League(id: "nga.1", nameAr: "الدوري النيجيري", broadcasterAr: "—"),
        League(id: "gha.1", nameAr: "الدوري الغاني", broadcasterAr: "—"),
        League(id: "rus.1", nameAr: "الدوري الروسي", broadcasterAr: "—"),
        League(id: "cze.1", nameAr: "الدوري التشيكي", broadcasterAr: "—"),
        League(id: "rou.1", nameAr: "الدوري الروماني", broadcasterAr: "—"),
        League(id: "aut.1", nameAr: "الدوري النمساوي", broadcasterAr: "—"),
        League(id: "sui.1", nameAr: "الدوري السويسري", broadcasterAr: "—"),
        League(id: "bel.1", nameAr: "الدوري البلجيكي", broadcasterAr: "—"),
        League(id: "den.1", nameAr: "الدوري الدنماركي", broadcasterAr: "—"),
        League(id: "nor.1", nameAr: "الدوري النرويجي", broadcasterAr: "—"),
        League(id: "swe.1", nameAr: "الدوري السويدي", broadcasterAr: "—"),
        League(id: "fin.1", nameAr: "الدوري الفنلندي", broadcasterAr: "—"),
        League(id: "irl.1", nameAr: "الدوري الأيرلندي", broadcasterAr: "—"),
        League(id: "wal.1", nameAr: "الدوري الويلزي", broadcasterAr: "—"),
        League(id: "gre.1", nameAr: "الدوري اليوناني", broadcasterAr: "—"),
        League(id: "cyp.1", nameAr: "الدوري القبرصي", broadcasterAr: "—"),
        League(id: "isr.1", nameAr: "الدوري الإسرائيلي", broadcasterAr: "—"),
        League(id: "fifa.worldq.uefa", nameAr: "تصفيات كأس العالم أوروبا", broadcasterAr: "—"),
        League(id: "fifa.worldq.afc", nameAr: "تصفيات كأس العالم آسيا", broadcasterAr: "—"),
        League(id: "fifa.worldq.caf", nameAr: "تصفيات كأس العالم أفريقيا", broadcasterAr: "—"),
        League(id: "fifa.worldq.concacaf", nameAr: "تصفيات كأس العالم كونكاكاف", broadcasterAr: "—"),
        League(id: "fifa.worldq.conmebol", nameAr: "تصفيات كأس العالم أمريكا الجنوبية", broadcasterAr: "—")
    ]
}

enum TeamNames {
    private static let map: [String: String] = [mapA, mapB, mapC, mapD, mapE, mapF].reduce(into: [:]) { $0.merge($1) { _, new in new } }
private static let mapA: [String: String] = [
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
        "Abha": "أبها", "Al Hazem": "الحزم", "Al-Hazem": "الحزم", "Al Najma": "النجمة",
        "Al-Najma": "النجمة", "Neom": "نيوم", "Al Kholood FC": "الخلود",
        "Al-Fateh": "الفتح", "Al-Riyadh": "الرياض", "Al-Khaleej": "الخليج",
        "Al Khaleej": "الخليج", "Al-Akhdoud": "الأخدود", "Al-Okhdood": "الأخدود",
        "Al-Wehda": "الوحدة", "Al-Raed": "الرائد", "Al-Orubah": "العروبة",
        "Al-Jabalain": "الجبلين", "Al-Tai": "الطائي", "Al-Adalah": "العدالة",
        "Al-Batin": "الباطن", "Al-Faisaly": "الفيصلي", "Al-Qadsiah": "القادسية",
        "Al-Shabab": "الشباب", "Al-Taawoun": "التعاون", "Al-Ettifaq FC": "الاتفاق",
        "FC Bayern München": "بايرن ميونخ",
        "1. FC Köln": "كولن",
        "Elche": "إلتشي", "Levante": "ليفانتي", "Real Oviedo": "ريال أوفييدو",
        "Sunderland AFC": "سندرلاند", "Pisa": "بيزا", "Cremonese": "كريمونيزي",
        "Sassuolo": "ساسولو", "Paris FC": "باريس إف سي", "Lorient": "لوريان",
        "Metz": "ميتز", "Hamburger SV": "هامبورغ", "1. FC Heidenheim": "هايدنهايم",
        "TSG 1899 Hoffenheim": "هوفنهايم",
        "1. FC Union Berlin": "يونيون برلين",
        "ADO Den Haag": "أدو دن هاغ",
        "AEK Athens": "آيك أثينا",
        "AFC Bournemouth": "بورنموث",
        "AJ Auxerre": "أوكسير",
        "AS Monaco": "موناكو",
        "AS Roma": "روما",
        "Ajax Amsterdam": "أياكس",
        "Al Ahli": "الأهلي",
        "Al Diriyah": "الدرعية",
        "Al Faisaly": "الفيصلي",
        "Al Hilal": "الهلال",
        "Al Ittihad": "الاتحاد",
        "Alanyaspor": "ألانيا سبور",
]
private static let mapB: [String: String] = [
        "Alverca": "ألفيركا",
        "Amed SFK": "آمد",
        "Arouca": "أروكا",
        "Australia": "أستراليا",
        "Austria": "النمسا",
        "Bodo/Glimt": "بودو غليمت",
        "Bosnia-Herzegovina": "البوسنة والهرسك",
        "Braga": "براغا",
        "C.D. Nacional": "ناسيونال ماديرا",
        "Canada": "كندا",
        "Cape Verde": "الرأس الأخضر",
        "Casa Pia": "كازا بيا",
        "Caykur Rizespor": "ريزه سبور",
        "Club Brugge": "كلوب بروج",
        "Congo DR": "الكونغو الديمقراطية",
        "Coventry City": "كوفنتري سيتي",
        "Curaçao": "كوراساو",
        "Czechia": "التشيك",
        "Deportivo": "ديبورتيفو لاكورونيا",
        "Dundee": "دندي",
        "Dundee United": "دندي يونايتد",
        "Ecuador": "الإكوادور",
        "Estoril": "إشتوريل",
        "Estrela": "إستريلا أمادورا",
        "Excelsior": "إكسلسيور",
        "Eyupspor": "أيوب سبور",
        "FC Cologne": "كولن",
        "FC Famalicao": "فاماليكاو",
        "FC Groningen": "خرونينغن",
        "FC Twente": "تفينتي",
        "FC Utrecht": "أوترخت",
        "Falkirk": "فالكيرك",
        "Fenerbahce": "فنربخشة",
        "Feyenoord Rotterdam": "فينورد",
        "Fortuna Sittard": "فورتونا سيتارد",
        "Frosinone": "فروزينوني",
        "Gaziantep FK": "غازي عنتاب",
        "Genclerbirligi": "غنتشلر بيرليغي",
        "Gil Vicente": "جيل فيسنتي",
        "Go Ahead Eagles": "غو أهيد إيغلز",
        "Goztepe": "غوزتبه",
        "Haiti": "هايتي",
        "Hamburg SV": "هامبورغ",
        "Heart of Midlothian": "هارتس",
        "Heerenveen": "هيرنفين",
        "Hull City": "هال سيتي",
        "Internazionale": "إنتر ميلان",
        "Iran": "إيران",
        "Istanbul Basaksehir": "إسطنبول باشاك شهير",
        "Ivory Coast": "ساحل العاج",
        "Japan": "اليابان",
        "Kasimpasa": "قاسم باشا",
        "Kilmarnock": "كيلمارنوك",
        "Kocaelispor": "كوجالي سبور",
        "Konyaspor": "قونيا سبور",
        "LASK Linz": "لاسك لينتس",
        "Le Havre AC": "لوهافر",
        "Le Mans": "لو مان",
        "Maritimo": "ماريتيمو",
        "Mexico": "المكسيك",
        "Moreirense": "موريرينسي",
        "Motherwell": "ماذرويل",
        "Málaga": "ملقا",
        "NEC Nijmegen": "نايميخن",
        "Neom SC": "نيوم",
        "New Zealand": "نيوزيلندا",
        "Norway": "النرويج",
        "PEC Zwolle": "بي إي سي زفوله",
        "Panama": "بنما",
        "Paraguay": "باراغواي",
]
private static let mapC: [String: String] = [
        "Racing Santander": "راسينغ سانتاندير",
        "Rio Ave": "ريو آفي",
        "SC Cambuur": "كامبور",
        "SC Paderborn 07": "بادربورن",
        "SV Elversberg": "إلفرسبيرغ",
        "Sabah FK": "صباح",
        "Samsunspor": "سامسون سبور",
        "Santa Clara": "سانتا كلارا",
        "Scotland": "اسكتلندا",
        "Senegal": "السنغال",
        "Shakhtar Donetsk": "شاختار دونيتسك",
        "Slavia Prague": "سلافيا براغ",
        "Slovan Bratislava": "سلوفان براتيسلافا",
        "South Africa": "جنوب أفريقيا",
        "South Korea": "كوريا الجنوبية",
        "Sparta Rotterdam": "سبارتا روتردام",
        "St Johnstone": "سانت جونستون",
        "St Mirren": "سانت ميرين",
        "Stade Rennais": "رين",
        "Sweden": "السويد",
        "Switzerland": "سويسرا",
        "Telstar": "تلستار",
        "Troyes": "تروا",
        "Türkiye": "تركيا",
        "United States": "أمريكا",
        "Uzbekistan": "أوزبكستان",
        "Viking FK": "فايكينغ",
        "Vitória de Guimaraes": "فيتوريا غيمارايش",
        "Willem II": "فيليم الثاني",
        "Çorum FK": "تشوروم",
        "Académico de Viseu": "أكاديميكو فيسيو",
        "Erzurum BB": "أرضروم",
        "Iraq": "العراق", "Saudi Arabia": "السعودية", "Qatar": "قطر", "Jordan": "الأردن",
        "United Arab Emirates": "الإمارات", "Kuwait": "الكويت", "Oman": "عُمان", "Bahrain": "البحرين",
        "Palestine": "فلسطين", "Syria": "سوريا", "Lebanon": "لبنان", "Egypt": "مصر",
        "Morocco": "المغرب", "Algeria": "الجزائر", "Tunisia": "تونس", "Argentina": "الأرجنتين",
        "Brazil": "البرازيل", "France": "فرنسا", "Germany": "ألمانيا", "Spain": "إسبانيا",
        "England": "إنجلترا", "Portugal": "البرتغال", "Italy": "إيطاليا", "Netherlands": "هولندا",
        "Belgium": "بلجيكا", "Croatia": "كرواتيا", "Uruguay": "أوروغواي", "Colombia": "كولومبيا"
    ]
private static let mapD: [String: String] = [:]
private static let mapE: [String: String] = [:]
private static let mapF: [String: String] = [:]
static func arabic(_ english: String) -> String {
        if let v = map[english] { return v }
        var t = english
        for p in ["FC ", "CF ", "SC ", "AC ", "AS ", "CD ", "RC ", "UD ", "SD "] where t.hasPrefix(p) { t = String(t.dropFirst(p.count)) }
        for suf in [" FC", " CF", " SC", " AFC"] where t.hasSuffix(suf) { t = String(t.dropLast(suf.count)) }
        return map[t] ?? t
    }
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
    /// ترتيب النتيجة بصرياً: بالعربي المضيف يميناً فيجب أن يكون رقمه يميناً
    var scoreText: String {
        AppLanguage.current.isRTL ? "\(awayScore) - \(homeScore)" : "\(homeScore) - \(awayScore)"
    }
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
    var photo: URL? = nil
    var rating: String = ""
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
    var homeRecord: String = "—"
    var awayRecord: String = "—"
    var homePoints: Int = 0
    var awayPoints: Int = 0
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
