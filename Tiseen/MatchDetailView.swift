import SwiftUI

struct MatchDetailView: View {
    let match: MatchItem
    @State private var summary: MatchSummary? = nil
    @State private var loading = true
    @State private var tab = 0
    @State private var standings: [StandingRow] = []
    @State private var stripIndex = 0
    @State private var standingsMode = 0   // 0 الكل 1 داخل الأرض 2 خارج الأرض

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
        if standings.isEmpty { standings = await ESPNService.fetchStandings(league: match.league) }
        loading = false
    }

    // MARK: رأس المباراة
    private var header: some View {
        VStack(spacing: 10) {
            Text(match.league.nameAr).font(.headline).foregroundColor(.green)
            HStack(alignment: .top) {
                team(match.homeAr, match.homeLogo)
                VStack(spacing: 6) {
                    Text(match.state == "pre" && summary == nil ? "ضد" : (AppLanguage.current.isRTL ? "\(awayScore) - \(homeScore)" : "\(homeScore) - \(awayScore)"))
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
            ZStack(alignment: .top) {
                pitch
                if let card = eventCard { card.padding(.top, 44).padding(.horizontal, 12) }
            }
            rotatingStrip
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
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 5_000_000_000)
                withAnimation { stripIndex = (stripIndex + 1) % 3 }
            }
        }
    }

    /// بطاقة الحدث فوق الملعب: ركنية/ركلة حرة/هدف… مع إحصائية مرتبطة
    private var eventCard: AnyView? {
        guard let last = summary?.events.last(where: { !$0.typeText.isEmpty }) else { return nil }
        let teamName = last.teamId == match.homeId ? match.homeAr : match.awayAr
        let statText: String = {
            let stats = summary?.stats ?? []
            func pair(_ id: String) -> String? {
                guard let st = stats.first(where: { $0.id == id }) else { return nil }
                return "\(st.labelAr): \(st.homeValue) - \(st.awayValue)"
            }
            if last.typeText.contains("ركنية") { return pair("wonCorners") ?? "" }
            if last.typeText.contains("حرة") || last.typeText.contains("جزاء") { return pair("foulsCommitted") ?? "" }
            if last.isGoal { return pair("totalShots") ?? "" }
            return pair("possessionPct") ?? ""
        }()
        return AnyView(
            HStack(spacing: 10) {
                Text(eventIcon(last)).font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(last.minute) \(last.typeText) — \(teamName)")
                        .font(.subheadline.bold()).foregroundColor(.white)
                    if !last.player.isEmpty {
                        Text(last.player).font(.caption).foregroundColor(.white.opacity(0.85))
                    }
                    if !statText.isEmpty {
                        Text(statText).font(.caption.bold()).foregroundColor(.yellow)
                    }
                }
                Spacer()
            }
            .padding(10)
            .background(Color.black.opacity(0.72), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.yellow.opacity(0.7), lineWidth: 1))
        )
    }

    /// الشريط السفلي المتبدل: هجوم خطير / آخر المواجهات / ترتيب مباشر
    private var rotatingStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { i in
                    Circle().fill(i == stripIndex ? Color.green : Color.white.opacity(0.3))
                        .frame(width: 7, height: 7)
                }
                Spacer()
            }
            switch stripIndex {
            case 0: momentumStrip
            case 1: lastFiveStrip
            default: liveStandingsStrip
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14))
        .onTapGesture { withAnimation { stripIndex = (stripIndex + 1) % 3 } }
    }

    private var momentumStrip: some View {
        let stats = summary?.stats ?? []
        let shots = stats.first(where: { $0.id == "totalShots" })
        let poss = stats.first(where: { $0.id == "possessionPct" })
        let dangerHome = (shots?.homeNumber ?? 0) + (poss?.homeNumber ?? 50) / 10
        let dangerAway = (shots?.awayNumber ?? 0) + (poss?.awayNumber ?? 50) / 10
        let total = max(dangerHome + dangerAway, 0.001)
        return VStack(alignment: .leading, spacing: 6) {
            Text(isLive ? "🔥 الهجوم الخطير" : "قوة الهجوم").font(.headline).foregroundColor(.green)
            HStack {
                Text(match.homeAr).font(.caption.bold())
                Spacer()
                Text(match.awayAr).font(.caption.bold())
            }
            GeometryReader { geo in
                HStack(spacing: 2) {
                    Capsule().fill(Color.green)
                        .frame(width: geo.size.width * CGFloat(dangerHome / total))
                    Capsule().fill(Color.orange)
                }
            }
            .frame(height: 10)
            if let shots {
                Text("التسديدات \(shots.homeValue) - \(shots.awayValue)")
                    .font(.caption).foregroundColor(.secondary)
            }
        }
    }

    private var lastFiveStrip: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("آخر المواجهات").font(.headline).foregroundColor(.green)
            let games = Array((summary?.h2h ?? []).prefix(5))
            if games.isEmpty {
                Text("لا مواجهات سابقة مسجلة.").font(.caption).foregroundColor(.secondary)
            } else {
                ForEach(games) { g in
                    HStack {
                        Text("\(g.homeName) × \(g.awayName)").font(.caption).lineLimit(1)
                        Spacer()
                        Text(g.scoreText).font(.caption.bold().monospacedDigit())
                    }
                }
            }
        }
    }

    private var liveStandingsStrip: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("الترتيب المباشر").font(.headline).foregroundColor(.green)
            let rows = standings.filter { $0.teamAr == match.homeAr || $0.teamAr == match.awayAr }
            if rows.isEmpty {
                Text("الترتيب غير متوفر لهذه البطولة.").font(.caption).foregroundColor(.secondary)
            } else {
                ForEach(rows) { r in
                    HStack {
                        Text("\(r.rank). \(r.teamAr)").font(.caption.bold())
                        Spacer()
                        Text("\(r.points) نقطة").font(.caption.monospacedDigit())
                    }
                }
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
                let starters = Array(lineup.starters.sorted { $0.formationPlace < $1.formationPlace }.prefix(11))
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
                            .fill(Color(red: 0.02, green: 0.16, blue: 0.07))
                        // عشب مخطط بمنظور ثلاثي الأبعاد
                        ForEach(0..<8, id: \.self) { i in
                            Path { p in
                                let y0 = CGFloat(i) / 8, y1 = CGFloat(i + 1) / 8
                                p.move(to: scaled(CGPoint(x: 0.02, y: y0), w, h))
                                p.addLine(to: scaled(CGPoint(x: 0.98, y: y0), w, h))
                                p.addLine(to: scaled(CGPoint(x: 0.98, y: y1), w, h))
                                p.addLine(to: scaled(CGPoint(x: 0.02, y: y1), w, h))
                                p.closeSubpath()
                            }
                            .fill(i % 2 == 0 ? Color(red: 0.06, green: 0.38, blue: 0.16)
                                             : Color(red: 0.04, green: 0.30, blue: 0.12))
                        }
                        Path { p in
                            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { scaled(CGPoint(x: x, y: y), w, h) }
                            p.move(to: pt(0.03, 0.02)); p.addLine(to: pt(0.97, 0.02))
                            p.addLine(to: pt(0.97, 0.98)); p.addLine(to: pt(0.03, 0.98)); p.closeSubpath()
                            p.move(to: pt(0.03, 0.5)); p.addLine(to: pt(0.97, 0.5))
                            // منطقة الجزاء العليا والسفلى
                            p.move(to: pt(0.28, 0.02)); p.addLine(to: pt(0.28, 0.14))
                            p.addLine(to: pt(0.72, 0.14)); p.addLine(to: pt(0.72, 0.02))
                            p.move(to: pt(0.28, 0.98)); p.addLine(to: pt(0.28, 0.86))
                            p.addLine(to: pt(0.72, 0.86)); p.addLine(to: pt(0.72, 0.98))
                        }
                        .stroke(Color.white.opacity(0.55), lineWidth: 1.5)
                        Ellipse().stroke(Color.white.opacity(0.55), lineWidth: 1.5)
                            .frame(width: w * 0.34, height: h * 0.13)
                            .position(scaled(CGPoint(x: 0.5, y: 0.5), w, h))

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

        /// منظور ثلاثي الأبعاد: أعلى الملعب أضيق وأبعد، أسفله أوسع وأقرب
        private func scaled(_ p: CGPoint, _ w: CGFloat, _ h: CGFloat) -> CGPoint {
            let depth = 0.62 + 0.38 * p.y            // 0.62 بالأعلى ← 1 بالأسفل
            let x = w / 2 + (p.x - 0.5) * w * depth
            let y = h * (0.04 + 0.92 * pow(p.y, 1.12))
            return CGPoint(x: x, y: y)
        }

        /// حركة مستمرة واقعية: كل لاعب يجول حول مركزه بإيقاع مختلف،
        /// والفريق كله ينزاح قليلاً باتجاه جهة الكرة
        private func sway(_ dot: PitchDot, at date: Date, _ w: CGFloat, _ h: CGFloat) -> CGPoint {
            guard isLive else { return scaled(dot.point, w, h) }
            let seed = Double(abs(dot.id.hashValue % 628)) / 100.0
            let t = date.timeIntervalSince(startDate)
            let base = scaled(dot.point, w, h)
            let isGK = dot.point.y < 0.08 || dot.point.y > 0.92
            let amp: CGFloat = isGK ? 5 : 13
            let wanderX = CGFloat(sin(t * 0.55 + seed) + 0.6 * sin(t * 1.35 + seed * 2.1)) / 1.6 * amp
            let wanderY = CGFloat(cos(t * 0.42 + seed * 1.7) + 0.6 * cos(t * 1.05 + seed)) / 1.6 * amp * 0.8
            let ball = ballState(at: date).ball
            let shiftX = (ball.x - 0.5) * w * 0.05
            let shiftY = (ball.y - dot.point.y) * h * 0.045
            return CGPoint(x: base.x + wanderX + shiftX,
                           y: base.y + wanderY + shiftY)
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
                let dribble = CGFloat(sin(phase / holdTime * .pi)) * 0.03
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
                // تمريرات منطقية: لزملاء قريبين، لا للحارس، ولا تمريرات طويلة عبثية
                let candidates = pool.filter { i in
                    let p = players[i]
                    let isGK = p.point.y < 0.08 || p.point.y > 0.92
                    if isGK && !steal { return false }
                    let d = hypot(Double(p.point.x - holder.point.x),
                                  Double(p.point.y - holder.point.y))
                    return d <= (steal ? 0.24 : 0.40)
                }
                let scored = (candidates.isEmpty ? pool : candidates).map { i -> (Int, Double) in
                    let d = hypot(Double(players[i].point.x - holder.point.x),
                                  Double(players[i].point.y - holder.point.y))
                    let forward = holder.isHome ? Double(holder.point.y - players[i].point.y)
                                                : Double(players[i].point.y - holder.point.y)
                    var score = 2.2 / (0.10 + d) + forward * 3.0
                    if forward < -0.12 { score -= 2.5 }          // الرجوع للخلف آخر خيار
                    if d > 0.32 { score -= 1.5 }                  // لا كرات طويلة عشوائية
                    if seq.count >= 2 && seq[seq.count - 2] == i { score -= 1.2 }  // لا رد فوري متكرر
                    score += Double.random(in: 0...0.7, using: &rng)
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
                        lineupPitch(lineup)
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
            AsyncImage(url: p.photo) { $0.resizable().scaledToFill() } placeholder: {
                Image(systemName: "person.crop.circle.fill").foregroundColor(.green)
            }
            .frame(width: 36, height: 36).clipShape(Circle())
            Text(p.jersey.isEmpty ? "—" : p.jersey)
                .font(.subheadline.bold().monospacedDigit())
                .frame(width: 32, height: 32)
                .background(Color.green.opacity(0.18), in: Circle())
            Text(p.name).font(.subheadline)
            Spacer()
            if !p.rating.isEmpty {
                Text(p.rating).font(.caption.bold().monospacedDigit())
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(Color.green.opacity(0.25), in: Capsule())
            }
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


    /// تشكيلة على ملعب بصور اللاعبين (وتقييمهم إن توفر من المصدر)
    private func lineupPitch(_ lineup: TeamLineup) -> some View {
        let starters = Array(lineup.starters.sorted { $0.formationPlace < $1.formationPlace }.prefix(11))
        return GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(LinearGradient(colors: [Color(red: 0.06, green: 0.38, blue: 0.16),
                                                  Color(red: 0.03, green: 0.24, blue: 0.10)],
                                         startPoint: .top, endPoint: .bottom))
                Path { p in
                    p.addRect(CGRect(x: 8, y: 8, width: w - 16, height: h - 16))
                    p.addEllipse(in: CGRect(x: w / 2 - 38, y: h - 46, width: 76, height: 76))
                    p.addRect(CGRect(x: w / 2 - 62, y: 8, width: 124, height: 44))
                }.stroke(Color.white.opacity(0.5), lineWidth: 1.2)
                ForEach(Array(starters.enumerated()), id: \.offset) { idx, player in
                    let slot = formationSlot(index: idx, total: starters.count)
                    VStack(spacing: 1) {
                        ZStack(alignment: .topTrailing) {
                            AsyncImage(url: player.photo) { $0.resizable().scaledToFill() } placeholder: {
                                ZStack {
                                    Circle().fill(Color.white.opacity(0.9))
                                    Text(player.jersey).font(.caption.bold()).foregroundColor(.black)
                                }
                            }
                            .frame(width: 34, height: 34).clipShape(Circle())
                            .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                            if !player.rating.isEmpty {
                                Text(player.rating).font(.system(size: 8, weight: .bold))
                                    .padding(.horizontal, 4).padding(.vertical, 1)
                                    .background(Color.yellow, in: Capsule())
                                    .foregroundColor(.black)
                                    .offset(x: 8, y: -4)
                            }
                        }
                        Text(player.name.split(separator: " ").last.map(String.init) ?? player.name)
                            .font(.system(size: 8, weight: .semibold)).foregroundColor(.white)
                            .lineLimit(1).frame(width: 58)
                    }
                    .position(x: w * (0.08 + slot.x * 0.84), y: h * (0.93 - slot.y * 0.84))
                }
            }
        }
        .frame(height: 340)
    }

    /// خريطة التسديد: نقاط التسديدات (على المرمى ممتلئة) — مواقع تقريبية
    private var shotMap: some View {
        let stats = summary?.stats ?? []
        let total = stats.first(where: { $0.id == "totalShots" })
        let onT = stats.first(where: { $0.id == "shotsOnTarget" })
        return VStack(alignment: .leading, spacing: 8) {
            Text("خريطة التسديد").font(.headline).foregroundColor(.green)
            GeometryReader { geo in
                let w = geo.size.width, h = geo.size.height
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color(red: 0.04, green: 0.30, blue: 0.12))
                    Path { p in
                        p.move(to: CGPoint(x: w / 2, y: 8)); p.addLine(to: CGPoint(x: w / 2, y: h - 8))
                        p.addRect(CGRect(x: 8, y: h / 2 - 52, width: 58, height: 104))
                        p.addRect(CGRect(x: w - 66, y: h / 2 - 52, width: 58, height: 104))
                    }.stroke(Color.white.opacity(0.5), lineWidth: 1.2)
                    ForEach(shotDots(total: Int(total?.homeNumber ?? 0),
                                     onTarget: Int(onT?.homeNumber ?? 0), home: true)) { d in
                        Circle().fill(d.onTarget ? Color.green : Color.green.opacity(0.35))
                            .frame(width: d.onTarget ? 13 : 10, height: d.onTarget ? 13 : 10)
                            .overlay(Circle().stroke(Color.white, lineWidth: 1))
                            .position(x: w * d.x, y: h * d.y)
                    }
                    ForEach(shotDots(total: Int(total?.awayNumber ?? 0),
                                     onTarget: Int(onT?.awayNumber ?? 0), home: false)) { d in
                        Circle().fill(d.onTarget ? Color.orange : Color.orange.opacity(0.35))
                            .frame(width: d.onTarget ? 13 : 10, height: d.onTarget ? 13 : 10)
                            .overlay(Circle().stroke(Color.white, lineWidth: 1))
                            .position(x: w * d.x, y: h * d.y)
                    }
                }
            }
            .frame(height: 200)
            HStack {
                Text("● \(match.homeAr)").font(.caption).foregroundColor(.green)
                Spacer()
                Text("النقطة الممتلئة = على المرمى").font(.caption2).foregroundColor(.secondary)
                Spacer()
                Text("\(match.awayAr) ●").font(.caption).foregroundColor(.orange)
            }
        }
        .padding()
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16))
    }

    private struct ShotDot: Identifiable { let id: Int; let x: CGFloat; let y: CGFloat; let onTarget: Bool }
    private func shotDots(total: Int, onTarget: Int, home: Bool) -> [ShotDot] {
        // توزيع ثابت قابل للتكرار داخل الثلث الهجومي لكل فريق
        (0..<min(total, 30)).map { i in
            let seed = Double((i + 1) * (home ? 37 : 53) % 97) / 97.0
            let seed2 = Double((i + 1) * (home ? 61 : 29) % 89) / 89.0
            let x = home ? CGFloat(0.56 + seed * 0.40) : CGFloat(0.04 + seed * 0.40)
            return ShotDot(id: i, x: x, y: CGFloat(0.14 + seed2 * 0.72), onTarget: i < onTarget)
        }
    }

    /// الترتيب: الكل / داخل الأرض / خارج الأرض
    private var standingsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("ترتيب الدوري").font(.headline).foregroundColor(.green)
            Picker("الترتيب", selection: $standingsMode) {
                Text("الكل").tag(0); Text("داخل الأرض").tag(1); Text("خارج الأرض").tag(2)
            }.pickerStyle(.segmented)
            let sorted = standings.sorted {
                switch standingsMode {
                case 1: return $0.homePoints > $1.homePoints
                case 2: return $0.awayPoints > $1.awayPoints
                default: return $0.rank < $1.rank
                }
            }
            if sorted.isEmpty {
                Text("الترتيب غير متوفر لهذه البطولة.").font(.caption).foregroundColor(.secondary)
            } else {
                ForEach(Array(sorted.prefix(20).enumerated()), id: \.offset) { idx, r in
                    HStack(spacing: 8) {
                        Text("\(idx + 1)").font(.caption.bold().monospacedDigit()).frame(width: 26)
                        AsyncImage(url: r.logo) { $0.resizable().scaledToFit() } placeholder: {
                            Image(systemName: "shield.fill").foregroundColor(.green)
                        }.frame(width: 22, height: 22)
                        Text(r.teamAr).font(.subheadline)
                            .fontWeight(r.teamAr == match.homeAr || r.teamAr == match.awayAr ? .bold : .regular)
                        Spacer()
                        Text(standingsMode == 1 ? r.homeRecord : standingsMode == 2 ? r.awayRecord
                             : "\(r.wins)-\(r.draws)-\(r.losses)")
                            .font(.caption.monospacedDigit()).foregroundColor(.secondary)
                        Text("\(standingsMode == 1 ? r.homePoints : standingsMode == 2 ? r.awayPoints : (Int(r.points) ?? 0))")
                            .font(.subheadline.bold().monospacedDigit()).frame(width: 34)
                    }
                    .padding(.vertical, 3)
                    .background((r.teamAr == match.homeAr || r.teamAr == match.awayAr)
                                ? Color.green.opacity(0.14) : Color.clear,
                                in: RoundedRectangle(cornerRadius: 8))
                }
                Text("فوز-تعادل-خسارة، والنقاط بجانبها.").font(.caption2).foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: الإحصائيات
    private var statsTab: some View {
        VStack(spacing: 14) {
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
          shotMap
          standingsSection
        }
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
