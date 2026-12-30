import Foundation

struct League: Identifiable, Hashable {
    let id: String          // ESPN code, e.g. "eng.1"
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

struct MatchItem: Identifiable, Hashable {
    let id: String
    let league: League
    let kickoff: Date?
    let homeName: String
    let awayName: String
    let homeScore: String
    let awayScore: String
    let homeLogo: URL?
    let awayLogo: URL?
    let state: String        // "pre" | "in" | "post"
    let statusDetail: String
    let clock: String
    let venue: String

    var isLive: Bool { state == "in" }
    var isFinished: Bool { state == "post" }

    var kickoffBaghdad: String {
        guard let kickoff else { return "—" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "ar_IQ")
        f.timeZone = TimeZone(identifier: "Asia/Baghdad")
        f.dateFormat = "HH:mm"
        return f.string(from: kickoff)
    }
}
