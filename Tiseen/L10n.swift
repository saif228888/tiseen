import SwiftUI

/// 8 لغات للواجهة: عربي، إنجليزي، إسباني، فرنسي، ألماني، تركي، فارسي، كردي سوراني
enum AppLanguage: String, CaseIterable, Identifiable {
    case ar, en, es, fr, de, tr, fa, ckb
    var id: String { rawValue }
    var name: String {
        switch self {
        case .ar: return "العربية"; case .en: return "English"; case .es: return "Español"
        case .fr: return "Français"; case .de: return "Deutsch"; case .tr: return "Türkçe"
        case .fa: return "فارسی"; case .ckb: return "کوردی (سۆرانی)"
        }
    }
    var isRTL: Bool { self == .ar || self == .fa || self == .ckb }
    static var current: AppLanguage {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: "tiseen.language") ?? "ar") ?? .ar
    }
}

enum L {
    // المفاتيح: matches, live, standings, favorites, settings, yesterday, today, tomorrow,
    // all, upcoming, finished, search, noMatches, noLive, language, notifications,
    // favoriteTeam, defaultLeague, darkMode, sources, goal, remove, yourTeams, theirMatches
    private static let table: [String: [AppLanguage: String]] = [
        "matches": [.ar:"المباريات",.en:"Matches",.es:"Partidos",.fr:"Matchs",.de:"Spiele",.tr:"Maçlar",.fa:"مسابقات",.ckb:"یارییەکان"],
        "live": [.ar:"مباشرة",.en:"Live",.es:"En vivo",.fr:"En direct",.de:"Live",.tr:"Canlı",.fa:"زنده",.ckb:"ڕاستەوخۆ"],
        "standings": [.ar:"الترتيب",.en:"Standings",.es:"Clasificación",.fr:"Classement",.de:"Tabelle",.tr:"Puan Durumu",.fa:"جدول",.ckb:"ڕیزبەندی"],
        "favorites": [.ar:"المفضلة",.en:"Favorites",.es:"Favoritos",.fr:"Favoris",.de:"Favoriten",.tr:"Favoriler",.fa:"علاقه‌مندی‌ها",.ckb:"دڵخوازەکان"],
        "settings": [.ar:"الضبط",.en:"Settings",.es:"Ajustes",.fr:"Réglages",.de:"Einstellungen",.tr:"Ayarlar",.fa:"تنظیمات",.ckb:"ڕێکخستنەکان"],
        "yesterday": [.ar:"أمس",.en:"Yesterday",.es:"Ayer",.fr:"Hier",.de:"Gestern",.tr:"Dün",.fa:"دیروز",.ckb:"دوێنێ"],
        "today": [.ar:"اليوم",.en:"Today",.es:"Hoy",.fr:"Aujourd'hui",.de:"Heute",.tr:"Bugün",.fa:"امروز",.ckb:"ئەمڕۆ"],
        "tomorrow": [.ar:"باجر",.en:"Tomorrow",.es:"Mañana",.fr:"Demain",.de:"Morgen",.tr:"Yarın",.fa:"فردا",.ckb:"سبەی"],
        "all": [.ar:"الكل",.en:"All",.es:"Todos",.fr:"Tous",.de:"Alle",.tr:"Tümü",.fa:"همه",.ckb:"هەموو"],
        "upcoming": [.ar:"القادمة — بتوقيت بغداد",.en:"Upcoming — Baghdad time",.es:"Próximos — hora de Bagdad",.fr:"À venir — heure de Bagdad",.de:"Anstehend — Bagdad-Zeit",.tr:"Yaklaşan — Bağdat saati",.fa:"پیش رو — ساعت بغداد",.ckb:"داهاتوو — کاتی بەغدا"],
        "finished": [.ar:"انتهت",.en:"Finished",.es:"Finalizados",.fr:"Terminés",.de:"Beendet",.tr:"Bitti",.fa:"تمام شده",.ckb:"تەواو بووە"],
        "search": [.ar:"ابحث عن فريق",.en:"Search a team",.es:"Buscar equipo",.fr:"Chercher une équipe",.de:"Team suchen",.tr:"Takım ara",.fa:"جستجوی تیم",.ckb:"گەڕان بۆ تیم"],
        "noMatches": [.ar:"لا مباريات",.en:"No matches",.es:"Sin partidos",.fr:"Aucun match",.de:"Keine Spiele",.tr:"Maç yok",.fa:"مسابقه‌ای نیست",.ckb:"هیچ یارییەک نییە"],
        "noLive": [.ar:"لا مباريات مباشرة الآن",.en:"No live matches now",.es:"Sin partidos en vivo",.fr:"Aucun match en direct",.de:"Keine Live-Spiele",.tr:"Canlı maç yok",.fa:"مسابقه زنده‌ای نیست",.ckb:"هیچ یارییەکی ڕاستەوخۆ نییە"],
        "language": [.ar:"اللغة",.en:"Language",.es:"Idioma",.fr:"Langue",.de:"Sprache",.tr:"Dil",.fa:"زبان",.ckb:"زمان"],
        "notifications": [.ar:"إشعارات الأهداف",.en:"Goal notifications",.es:"Notificaciones de gol",.fr:"Notifications de but",.de:"Tor-Benachrichtigungen",.tr:"Gol bildirimleri",.fa:"اعلان گل",.ckb:"ئاگاداریی گۆڵ"],
        "favoriteTeam": [.ar:"الفريق المفضل",.en:"Favorite team",.es:"Equipo favorito",.fr:"Équipe favorite",.de:"Lieblingsteam",.tr:"Favori takım",.fa:"تیم محبوب",.ckb:"تیمی دڵخواز"],
        "defaultLeague": [.ar:"الدوري الافتراضي",.en:"Default league",.es:"Liga predeterminada",.fr:"Ligue par défaut",.de:"Standardliga",.tr:"Varsayılan lig",.fa:"لیگ پیش‌فرض",.ckb:"خولی بنەڕەتی"],
        "darkMode": [.ar:"الوضع الليلي",.en:"Dark mode",.es:"Modo oscuro",.fr:"Mode sombre",.de:"Dunkelmodus",.tr:"Karanlık mod",.fa:"حالت تیره",.ckb:"دۆخی تاریک"],
        "sources": [.ar:"مصادر البيانات",.en:"Data sources",.es:"Fuentes de datos",.fr:"Sources de données",.de:"Datenquellen",.tr:"Veri kaynakları",.fa:"منابع داده",.ckb:"سەرچاوەکانی داتا"],
        "remove": [.ar:"إزالة",.en:"Remove",.es:"Quitar",.fr:"Retirer",.de:"Entfernen",.tr:"Kaldır",.fa:"حذف",.ckb:"لابردن"],
        "yourTeams": [.ar:"فرقك",.en:"Your teams",.es:"Tus equipos",.fr:"Vos équipes",.de:"Deine Teams",.tr:"Takımların",.fa:"تیم‌های شما",.ckb:"تیمەکانت"],
        "theirMatches": [.ar:"مبارياتهم",.en:"Their matches",.es:"Sus partidos",.fr:"Leurs matchs",.de:"Ihre Spiele",.tr:"Maçları",.fa:"مسابقات آن‌ها",.ckb:"یارییەکانیان"],
        "loading": [.ar:"جارٍ جلب المباريات…",.en:"Loading matches…",.es:"Cargando partidos…",.fr:"Chargement…",.de:"Spiele laden…",.tr:"Maçlar yükleniyor…",.fa:"در حال بارگذاری…",.ckb:"بارکردنی یارییەکان…"],
        "pitch": [.ar:"ملعب",.en:"Pitch",.es:"Campo",.fr:"Terrain",.de:"Platz",.tr:"Saha",.fa:"زمین",.ckb:"یاریگا"],
        "events": [.ar:"أحداث",.en:"Events",.es:"Eventos",.fr:"Événements",.de:"Ereignisse",.tr:"Olaylar",.fa:"رویدادها",.ckb:"ڕووداوەکان"],
        "lineups": [.ar:"تشكيلات",.en:"Lineups",.es:"Alineaciones",.fr:"Compositions",.de:"Aufstellungen",.tr:"Kadrolar",.fa:"ترکیب‌ها",.ckb:"پێکهاتەکان"],
        "stats": [.ar:"إحصائيات",.en:"Stats",.es:"Estadísticas",.fr:"Statistiques",.de:"Statistiken",.tr:"İstatistikler",.fa:"آمار",.ckb:"ئامارەکان"],
        "h2h": [.ar:"مواجهات",.en:"Head to head",.es:"Historial",.fr:"Face à face",.de:"Direktvergleich",.tr:"Karşılaşmalar",.fa:"رویارویی",.ckb:"ڕووبەڕووبوونەوە"],
    ]
    static func t(_ key: String) -> String {
        table[key]?[AppLanguage.current] ?? table[key]?[.ar] ?? key
    }
    static func k(_ key: String) -> LocalizedStringKey { LocalizedStringKey(t(key)) }
}
