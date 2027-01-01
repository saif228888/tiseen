import SwiftUI

struct MatchDetailView: View {
    let match: MatchItem
    @State private var summary: MatchSummary? = nil
    @State private var loading = true
    @State private var tab = 0

    private var homeScore: String {
        if let s = summary, !s.homeScore.isEmpty { return s.homeScore }
        return match.homeScore
    }
    private var awayScore: String {
        if let s = summary, !s.awayScore.isEmpty { return s.awayScore }
        return match.awayScore
    }
    private var clock: String {
        if let s = summary, !s.clock.isEmpty { return s.clock }
        return match.clock
    }
    private var isLive: Bool {
        if let s = summary, !s.state.isEmpty { return s.state == "in" }
        return match.isLive
    }

    var body: some View {
        ZStack {
            tiseenBG.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    header
                    Picker("القسم", selection: $tab) {
                        Text("الملعب").tag(0)
                        Text("أحداث").tag(1)
                        Text("تشكيلات").tag(2)
                        Text("إحصائيات").tag(3)
                        Text("مواجهات").tag(4)
                    }
                    .pickerStyle(.segmented)
                    if loading && summary == nil {
                        ProgressView("جارٍ جلب التفاصيل…").tint(.green).padding(.top, 30)
                    } else {
                        switch tab {
                        case 0: pitchTab
                        case 1: eventsTab
                        case 2: lineupsTab
                        case 3: statsTab
                        default: h2hTab
                        }
                    }
                    infoSection
                    Text("النتائج والمواعيد من بيانات ESPN العامة وتتحدث كل 30 ثانية. المشاهدة عبر القنوات والمنصات الرسمية فقط.")
                        .font(.footnote).foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            }
            .refreshable { await load() }
        }
        .navigationTitle("تفاصيل المباراة")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await load()
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 30_000_000_000)
                await load()
            }
        }
    }

    private func load() async {
        summary = await ESPNService.fetchSummary(match: match)
        loading = false
    }

    // MARK: رأس المباراة
    private var header: some View {
        VStack(spacing: 10) {
            Text(match.league.nameAr).font(.headline).foregroundColor(.green)
            HStack(alignment: .top) {
                team(match.homeAr, match.homeLogo)
                VStack(spacing: 6) {
                    Text(match.state == "pre" && summary == nil ? "ضد" : "\(homeScore) - \(awayScore)")
                        .font(.system(size: 44, weight: .heavy).monospacedDigit())
                    if isLive {
                        Text("🔴 مباشرة \(clock)").font(.subheadline.bold()).foregroundColor(.red)
                    } else if match.isFinished {
                        Text("انتهت").font(.subheadline).foregroundColor(.secondary)
                    } else {
                        Text("\(match.dateBaghdad)\n\(match.kickoffBaghdad) بغداد")
                            .font(.subheadline).foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                team(match.awayAr, match.awayLogo)
            }
            if !match.scorers.isEmpty {
                Text("⚽ " + match.scorers.joined(separator: "، "))
                    .font(.caption).foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding()
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 20))
    }

    private func team(_ name: String, _ logo: URL?) -> some View {
        VStack(spacing: 8) {
            AsyncImage(url: logo) { $0.resizable().scaledToFit() } placeholder: {
                Image(systemName: "shield.fill").font(.largeTitle).foregroundColor(.green)
            }
            .frame(width: 72, height: 72)
            Text(name).font(.headline).multilineTextAlignment(.center).frame(width: 120)
        }
    }

    // MARK: الملعب المباشر
    private var pitchTab: some View {
        VStack(spacing: 12) {
            if let last = summary?.events.last(where: { !$0.detail.isEmpty }) {
                HStack(spacing: 8) {
                    Text(eventIcon(last))
                    Text("\(last.minute) \(last.typeText)\(last.player.isEmpty ? "" : " — \(last.player)")")
                        .font(.subheadline.bold()).multilineTextAlignment(.leading)
                    Spacer()
                }
                .padding()
                .background(Color.green.opacity(0.15), in: RoundedRectangle(cornerRadius: 14))
            }
            pitch
            Text("مواقع اللاعبين والكرة محاكاة من التشكيلة وآخر حدث، ليست تتبعاً مباشراً من الملعب.")
                .font(.caption).foregroundColor(.secondary).multilineTextAlignment(.center)
            if let lines = summary?.commentary, !lines.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("سجل اللعب").font(.headline).foregroundColor(.green)
                    ForEach(Array(lines.suffix(15).reversed().enumerated()), id: \.offset) { _, line in
                        Text(line).font(.caption).foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding()
                .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    private var pitch: some View {
        LivePitchView(players: pitchPlayers(), isLive: isLive,
                      homeName: match.homeAr, awayName: match.awayAr)
            .frame(height: 480)
    }

    private struct PitchDot: Identifiable {
        let id: String
        let point: CGPoint          // نسبي 0...1
        let jersey: String
        let shortName: String
        let isHome: Bool
    }

    private func pitchPlayers() -> [PitchDot] {
        var dots: [PitchDot] = []
        if let lineups = summary?.lineups, lineups.count >= 2 {
            for lineup in lineups {
                let isHome = lineup.homeAway == "home" || lineup.id == match.homeId
                let starters = Array(lineup.starters.prefix(11))
                for (idx, player) in starters.enumerated() {
                    let slot = formationSlot(index: idx, total: starters.count)
                    let y = isHome ? (0.96 - slot.y * 0.44) : (0.04 + slot.y * 0.44)
                    let x = 0.08 + slot.x * 0.84
                    dots.append(PitchDot(id: "\(lineup.id)-\(player.id)",
                                         point: CGPoint(x: x, y: y),
                                         jersey: player.jersey,
                                         shortName: player.name.split(separator: " ").last.map(String.init) ?? player.name,
                                         isHome: isHome))
                }
            }
        }
        if dots.count < 22 {   // قبل إعلان التشكيلة: 11×11 بأرقام فقط
            dots = []
            for isHome in [true, false] {
                for idx in 0..<11 {
                    let slot = formationSlot(index: idx, total: 11)
                    let y = isHome ? (0.96 - slot.y * 0.44) : (0.04 + slot.y * 0.44)
                    dots.append(PitchDot(id: "\(isHome ? "h" : "a")-\(idx)",
                                         point: CGPoint(x: 0.08 + slot.x * 0.84, y: y),
                                         jersey: "\(idx + 1)", shortName: "", isHome: isHome))
                }
            }
        }
        return dots
    }

    /// توزيع تقريبي 4-4-2: حارس، دفاع، وسط، هجوم
    private func formationSlot(index: Int, total: Int) -> (x: CGFloat, y: CGFloat) {
        switch index {
        case 0: return (0.5, 0.02)
        case 1: return (0.12, 0.22)
        case 2: return (0.38, 0.16)
        case 3: return (0.62, 0.16)
        case 4: return (0.88, 0.22)
        case 5: return (0.12, 0.55)
        case 6: return (0.38, 0.48)
        case 7: return (0.62, 0.48)
        case 8: return (0.88, 0.55)
        case 9: return (0.35, 0.85)
        default: return (0.65, 0.85)
        }
    }

    // MARK: ملعب حي — الكرة تنتقل من لاعب للاعب
    private struct LivePitchView: View {
        let players: [PitchDot]
        let isLive: Bool
        let homeName: String
        let awayName: String
        @State private var sequence: [Int] = []   // سلسلة المستلمين
        @State private var startDate = Date()

        private let passTime = 1.15   // زمن انتقال الكرة
        private let holdTime = 0.85   // بقاؤها عند اللاعب قبل التمرير

        var body: some View {
            GeometryReader { geo in
                let w = geo.size.width, h = geo.size.height
                TimelineView(.animation) { timeline in
                    let state = ballState(at: timeline.date)
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(LinearGradient(colors: [Color(red: 0.05, green: 0.35, blue: 0.15),
                                                          Color(red: 0.03, green: 0.25, blue: 0.10)],
                                                 startPoint: .top, endPoint: .bottom))
                        Path { p in
                            p.addRect(CGRect(x: 10, y: 10, width: w - 20, height: h - 20))
                            p.move(to: CGPoint(x: 10, y: h / 2))
                            p.addLine(to: CGPoint(x: w - 10, y: h / 2))
                            p.addEllipse(in: CGRect(x: w / 2 - 45, y: h / 2 - 45, width: 90, height: 90))
                            p.addRect(CGRect(x: w / 2 - 70, y: 10, width: 140, height: 55))
                            p.addRect(CGRect(x: w / 2 - 70, y: h - 65, width: 140, height: 55))
                        }
                        .stroke(Color.white.opacity(0.5), lineWidth: 1.5)

                        // خط التمرير من الممرر إلى المستلم
                        if isLive, let from = state.from, let to = state.to {
                            Path { p in
                                p.move(to: scaled(from.point, w, h))
                                p.addLine(to: scaled(to.point, w, h))
                            }
                            .stroke(Color.yellow.opacity(state.passing ? 0.95 : 0.45),
                                    style: StrokeStyle(lineWidth: 2.5, dash: [7, 5]))
                        }

                        ForEach(players) { dot in
                            let isReceiver = isLive && state.to?.id == dot.id
                            let isHolder = isLive && !state.passing && state.from?.id == dot.id
                            VStack(spacing: 1) {
                                ZStack {
                                    if isReceiver || isHolder {
                                        Circle().stroke(Color.yellow, lineWidth: 3)
                                            .frame(width: 32, height: 32)
                                    }
                                    Circle().fill(dot.isHome ? Color.green : Color.orange)
                                        .frame(width: 22, height: 22)
                                        .overlay(Circle().stroke(Color.white, lineWidth: 1))
                                    Text(dot.jersey).font(.caption2.bold()).foregroundColor(.black)
                                }
                                if !dot.shortName.isEmpty {
                                    Text(dot.shortName)
                                        .font(.system(size: isReceiver ? 10 : 8,
                                                      weight: isReceiver ? .bold : .regular))
                                        .foregroundColor(isReceiver ? .yellow : .white)
                                        .lineLimit(1).frame(width: 64)
                                        .padding(.horizontal, isReceiver ? 4 : 0)
                                        .background(isReceiver ? Color.black.opacity(0.55) : Color.clear,
                                                    in: Capsule())
                                }
                            }
                            .position(sway(dot, at: timeline.date, w, h))
                        }

                        // الكرة تسافر فعلياً بين اللاعبين
                        Text("⚽").font(.title3)
                            .shadow(color: .black.opacity(0.5), radius: 3, x: 0, y: 2)
                            .position(scaled(state.ball, w, h))

                        // شريط: من يمرر لمن
                        if isLive, let from = state.from, let to = state.to {
                            VStack {
                                HStack(spacing: 6) {
                                    Text("⚽").font(.caption)
                                    Text(passLabel(from: from, to: to, passing: state.passing))
                                        .font(.caption.bold()).foregroundColor(.white).lineLimit(1)
                                }
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(Color.black.opacity(0.6), in: Capsule())
                                Spacer()
                            }
                            .padding(.top, 14)
                        }
                    }
                }
            }
            .onAppear { buildSequence(); startDate = Date() }
            .onChange(of: players.map(\.id)) { _ in buildSequence(); startDate = Date() }
        }

        private func passLabel(from: PitchDot, to: PitchDot, passing: Bool) -> String {
            let f = from.shortName.isEmpty ? (from.isHome ? homeName : awayName) : from.shortName
            let t = to.shortName.isEmpty ? (to.isHome ? homeName : awayName) : to.shortName
            if from.isHome != to.isHome { return passing ? "قطعها \(t)!" : "الكرة عند \(f)" }
            return passing ? "\(f) يمرر إلى \(t)" : "الكرة عند \(f)"
        }

        private func scaled(_ p: CGPoint, _ w: CGFloat, _ h: CGFloat) -> CGPoint {
            CGPoint(x: p.x * w, y: p.y * h)
        }

        /// اهتزاز خفيف للاعبين حتى يبدو الملعب حياً
        private func sway(_ dot: PitchDot, at date: Date, _ w: CGFloat, _ h: CGFloat) -> CGPoint {
            guard isLive else { return scaled(dot.point, w, h) }
            let seed = Double(abs(dot.id.hashValue % 628)) / 100.0
            let t = date.timeIntervalSince(startDate)
            return CGPoint(x: dot.point.x * w + CGFloat(sin(t * 0.9 + seed)) * 3,
                           y: dot.point.y * h + CGFloat(cos(t * 0.7 + seed)) * 3)
        }

        private struct BallState {
            var ball: CGPoint
            var from: PitchDot?
            var to: PitchDot?
            var passing: Bool
        }

        private func ballState(at date: Date) -> BallState {
            guard isLive, sequence.count > 2, players.count == 22 else {
                return BallState(ball: CGPoint(x: 0.5, y: 0.5), from: nil, to: nil, passing: false)
            }
            let cycle = passTime + holdTime
            let elapsed = max(0, date.timeIntervalSince(startDate))
            let step = Int(elapsed / cycle) % (sequence.count - 1)
            let phase = elapsed.truncatingRemainder(dividingBy: cycle)
            let from = players[sequence[step]]
            let to = players[sequence[step + 1]]
            if phase < holdTime {   // عند الممرر، يتحرك قليلاً بالكرة
                let dribble = CGFloat(sin(phase / holdTime * .pi)) * 0.012
                return BallState(ball: CGPoint(x: from.point.x + dribble, y: from.point.y - 0.018),
                                 from: from, to: to, passing: false)
            }
            // التمريرة: انتقال سلس مع قوس خفيف
            let raw = (phase - holdTime) / passTime
            let t = CGFloat(raw * raw * (3 - 2 * raw))          // smoothstep
            let dx = to.point.x - from.point.x, dy = to.point.y - from.point.y
            let len = max(sqrt(dx * dx + dy * dy), 0.001)
            let arc = sin(t * .pi) * 0.02
            let ball = CGPoint(x: from.point.x + dx * t + (-dy / len) * arc,
                               y: from.point.y + dy * t + (dx / len) * arc - 0.018)
            return BallState(ball: ball, from: from, to: to, passing: true)
        }

        /// سلسلة تمريرات واقعية: غالباً لزملاء قريبين للأمام، وأحياناً قطع للخصم
        private func buildSequence() {
            guard players.count == 22 else { sequence = []; return }
            var rng = SystemRandomNumberGenerator()
            var seq: [Int] = []
            var current = Int.random(in: 5...10, using: &rng)   // وسط المضيف
            seq.append(current)
            var sameTeamRun = 0
            for _ in 0..<240 {
                let holder = players[current]
                let steal = sameTeamRun >= 5 && Int.random(in: 0..<4, using: &rng) == 0
                let pool = players.indices.filter {
                    $0 != current && (steal ? players[$0].isHome != holder.isHome
                                            : players[$0].isHome == holder.isHome)
                }
                // ترجيح: الأقرب + المتقدم نحو مرمى الخصم
                let scored = pool.map { i -> (Int, Double) in
                    let d = hypot(Double(players[i].point.x - holder.point.x),
                                  Double(players[i].point.y - holder.point.y))
                    let forward = holder.isHome ? Double(holder.point.y - players[i].point.y)
                                                : Double(players[i].point.y - holder.point.y)
                    let score = 1.0 / (0.08 + d) + max(forward, 0) * 2.2
                                + Double.random(in: 0...1.6, using: &rng)
                    return (i, score)
                }
                let next = scored.max(by: { $0.1 < $1.1 })?.0 ?? current
                sameTeamRun = players[next].isHome == holder.isHome ? sameTeamRun + 1 : 0
                seq.append(next)
                current = next
            }
            sequence = seq
        }
    }

    // MARK: الأحداث
    private var eventsTab: some View {
        VStack(spacing: 10) {
            let events = summary?.events ?? []
            if events.isEmpty {
                emptyText("لا أحداث مسجلة بعد. تظهر الأهداف والبطاقات والتبديلات هنا أولاً بأول.")
            } else {
                ForEach(events.reversed()) { event in
                    HStack(alignment: .top, spacing: 10) {
                        Text(event.minute).font(.subheadline.bold().monospacedDigit())
                            .foregroundColor(.green).frame(width: 52)
                        Text(eventIcon(event))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(event.typeText).bold()
                            if !event.player.isEmpty { Text(event.player).font(.subheadline) }
                            if !event.detail.isEmpty {
                                Text(event.detail).font(.caption).foregroundColor(.secondary)
                            }
                        }
                        Spacer()
                        Text(event.teamId == match.homeId ? match.homeAr : match.awayAr)
                            .font(.caption).foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14))
                }
            }
        }
    }

    private func eventIcon(_ e: MatchEvent) -> String {
        if e.isGoal { return "⚽" }
        if e.isCard { return e.typeText.contains("حمراء") ? "🟥" : "🟨" }
        if e.isSub { return "🔄" }
        return "•"
    }

    // MARK: التشكيلات
    private var lineupsTab: some View {
        VStack(spacing: 16) {
            let lineups = summary?.lineups ?? []
            if lineups.isEmpty || lineups.allSatisfy({ $0.players.isEmpty }) {
                emptyText("التشكيلات لم تُعلن بعد. تظهر عادة قبل ساعة من انطلاق المباراة.")
            } else {
                ForEach(lineups) { lineup in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(lineup.homeAway == "home" || lineup.id == match.homeId
                                 ? match.homeAr : match.awayAr)
                                .font(.headline).foregroundColor(.green)
                            Spacer()
                            if !lineup.formation.isEmpty {
                                Text(lineup.formation).font(.subheadline.bold())
                                    .padding(.horizontal, 10).padding(.vertical, 4)
                                    .background(Color.green.opacity(0.2), in: Capsule())
                            }
                        }
                        Text("التشكيلة الأساسية").font(.subheadline.bold()).foregroundColor(.secondary)
                        ForEach(lineup.starters) { playerRow($0) }
                        if !lineup.bench.isEmpty {
                            Text("الاحتياط").font(.subheadline.bold()).foregroundColor(.secondary)
                            ForEach(lineup.bench) { playerRow($0) }
                        }
                    }
                    .padding()
                    .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16))
                }
            }
        }
    }

    private func playerRow(_ p: PlayerLine) -> some View {
        HStack(spacing: 10) {
            Text(p.jersey.isEmpty ? "—" : p.jersey)
                .font(.subheadline.bold().monospacedDigit())
                .frame(width: 32, height: 32)
                .background(Color.green.opacity(0.18), in: Circle())
            Text(p.name).font(.subheadline)
            Spacer()
            Text(positionAr(p.position)).font(.caption).foregroundColor(.secondary)
        }
    }

    private func positionAr(_ pos: String) -> String {
        switch pos.uppercased() {
        case "G", "GK": return "حارس"
        case "D", "CB", "LB", "RB", "LWB", "RWB": return "دفاع"
        case "M", "CM", "CDM", "CAM", "LM", "RM": return "وسط"
        case "F", "ST", "CF", "LW", "RW": return "هجوم"
        default: return pos
        }
    }

    // MARK: الإحصائيات
    private var statsTab: some View {
        VStack(spacing: 14) {
            let stats = summary?.stats ?? []
            if stats.isEmpty {
                emptyText("الإحصائيات تظهر بعد انطلاق المباراة: الاستحواذ والتسديدات والركنيات وغيرها.")
            } else {
                HStack {
                    Text(match.homeAr).bold().foregroundColor(.green)
                    Spacer()
                    Text(match.awayAr).bold().foregroundColor(.orange)
                }
                ForEach(stats) { stat in
                    VStack(spacing: 4) {
                        HStack {
                            Text(stat.homeValue).font(.body.bold().monospacedDigit())
                            Spacer()
                            Text(stat.labelAr).font(.subheadline).foregroundColor(.secondary)
                            Spacer()
                            Text(stat.awayValue).font(.body.bold().monospacedDigit())
                        }
                        GeometryReader { geo in
                            let total = max(stat.homeNumber + stat.awayNumber, 0.001)
                            HStack(spacing: 2) {
                                Capsule().fill(Color.green)
                                    .frame(width: geo.size.width * CGFloat(stat.homeNumber / total))
                                Capsule().fill(Color.orange)
                            }
                        }
                        .frame(height: 7)
                    }
                }
            }
        }
        .padding()
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: المواجهات
    private var h2hTab: some View {
        VStack(spacing: 10) {
            let games = summary?.h2h ?? []
            if games.isEmpty {
                emptyText("لا مواجهات سابقة مسجلة بين الفريقين في بيانات ESPN.")
            } else {
                Text("آخر المواجهات").font(.headline).foregroundColor(.green)
                    .frame(maxWidth: .infinity, alignment: .leading)
                ForEach(games) { game in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(game.homeName) × \(game.awayName)").font(.subheadline.bold())
                            Text(game.dateText).font(.caption).foregroundColor(.secondary)
                        }
                        Spacer()
                        Text(game.scoreText).font(.headline.monospacedDigit())
                    }
                    .padding()
                    .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14))
                }
            }
        }
    }

    // MARK: معلومات
    private var infoSection: some View {
        VStack(spacing: 10) {
            infoRow(icon: "clock.fill", title: "الموعد بتوقيت بغداد",
                    value: "\(match.dateBaghdad) — \(match.kickoffBaghdad)")
            let venue = summary?.venue ?? match.venue
            if !venue.isEmpty {
                infoRow(icon: "mappin.and.ellipse", title: "الملعب", value: venue)
            }
            if let att = summary?.attendance, !att.isEmpty {
                infoRow(icon: "person.3.fill", title: "الحضور", value: att)
            }
            infoRow(icon: "tv.fill", title: "القناة الرسمية الناقلة",
                    value: match.league.broadcasterAr)
        }
    }

    private func infoRow(icon: String, title: String, value: String) -> some View {
        HStack {
            Image(systemName: icon).foregroundColor(.green)
            Text(title).foregroundColor(.secondary)
            Spacer()
            Text(value).bold().multilineTextAlignment(.trailing)
        }
        .padding()
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
    }

    private func emptyText(_ text: String) -> some View {
        Text(text).foregroundColor(.secondary).multilineTextAlignment(.center)
            .padding(.vertical, 30)
    }
}
