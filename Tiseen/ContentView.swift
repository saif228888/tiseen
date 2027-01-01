import SwiftUI

let tiseenBG = Color(red: 0.03, green: 0.07, blue: 0.05)

// بديل ContentUnavailableView (iOS 17) حتى يشتغل التطبيق من iOS 15
struct EmptyStateView: View {
    let title: String; let systemImage: String; let desc: String
    init(_ title: String, systemImage: String, desc: String) {
        self.title = title; self.systemImage = systemImage; self.desc = desc
    }
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: systemImage).font(.largeTitle).foregroundColor(.green)
            Text(title).font(.headline)
            Text(desc).font(.subheadline).foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }.padding()
    }
}

struct ContentView: View {
    @State private var matches: [MatchItem] = []
    @State private var loading = true
    @State private var dayOffset = 0
    @State private var favoriteVersion = 0

    var body: some View {
        TabView {
            MatchesTab(matches: matches, loading: loading, dayOffset: $dayOffset,
                       favoriteVersion: $favoriteVersion) { await load() }
                .tabItem { Label(L.k("matches"), systemImage: "sportscourt.fill") }
            LiveTab(matches: matches.filter(\.isLive), loading: loading)
                .tabItem { Label(L.k("live"), systemImage: "dot.radiowaves.left.and.right") }
                .badge(matches.filter(\.isLive).count)
            StandingsTab()
                .tabItem { Label(L.k("standings"), systemImage: "list.number") }
            FavoritesTab(matches: matches, favoriteVersion: $favoriteVersion)
                .tabItem { Label(L.k("favorites"), systemImage: "star.fill") }
            SettingsTab()
                .tabItem { Label(L.k("settings"), systemImage: "gearshape.fill") }
        }
        .tint(.green)
        .task {
            await load()
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 30_000_000_000)
                await load(silent: true)
            }
        }
        .onChange(of: dayOffset) { _ in Task { await load() } }
    }

    private func load(silent: Bool = false) async {
        if !silent { loading = true }
        matches = await DataService.fetchMatches(dayOffset: dayOffset)
        GoalNotifier.check(matches: matches)
        loading = false
    }
}

// MARK: - تبويب المباريات

struct MatchesTab: View {
    let matches: [MatchItem]
    let loading: Bool
    @Binding var dayOffset: Int
    @Binding var favoriteVersion: Int
    let reload: () async -> Void
    @State private var selectedLeague: League? = nil
    @State private var search = ""

    private var filtered: [MatchItem] {
        _ = favoriteVersion
        return matches.filter { m in
            (selectedLeague == nil || m.league == selectedLeague) &&
            (search.isEmpty || m.homeAr.contains(search) || m.awayAr.contains(search)
             || m.homeName.localizedCaseInsensitiveContains(search)
             || m.awayName.localizedCaseInsensitiveContains(search))
        }
    }
    private var live: [MatchItem] { filtered.filter(\.isLive) }
    private var upcoming: [MatchItem] { filtered.filter { $0.state == "pre" } }
    private var finished: [MatchItem] { filtered.filter(\.isFinished) }

    var body: some View {
        NavigationView {
            ZStack {
                tiseenBG.ignoresSafeArea()
                if loading && matches.isEmpty {
                    ProgressView(L.k("loading")).tint(.green)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            dayPicker
                            leagueChips
                            if filtered.isEmpty {
                                EmptyStateView(L.t("noMatches"), systemImage: "sportscourt.fill",
                                    desc: "جرّب يوماً آخر أو اسحب للتحديث")
                                    .padding(.top, 40)
                            }
                            if !live.isEmpty {
                                sectionTitle("🔴 مباشرة الآن")
                                ForEach(live) { MatchCard(match: $0, favoriteVersion: $favoriteVersion) }
                            }
                            if !upcoming.isEmpty {
                                sectionTitle(L.t("upcoming"))
                                ForEach(upcoming) { MatchCard(match: $0, favoriteVersion: $favoriteVersion) }
                            }
                            if !finished.isEmpty {
                                sectionTitle(L.t("finished"))
                                ForEach(finished) { MatchCard(match: $0, favoriteVersion: $favoriteVersion) }
                            }
                        }
                        .padding()
                    }
                    .refreshable { await reload() }
                }
            }
            .navigationTitle("تسعين ⚽")
            .searchable(text: $search, prompt: L.k("search"))
            .toolbar {
                Button { Task { await reload() } } label: { Image(systemName: "arrow.clockwise") }
            }
        }
    }

    private var dayPicker: some View {
        Picker("اليوم", selection: $dayOffset) {
            Text(L.t("yesterday")).tag(-1)
            Text(L.t("today")).tag(0)
            Text(L.t("tomorrow")).tag(1)
        }
        .pickerStyle(.segmented)
    }

    private var leagueChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(L.t("all"), selectedLeague == nil) { selectedLeague = nil }
                ForEach(League.all) { league in
                    chip(league.nameAr, selectedLeague == league) { selectedLeague = league }
                }
            }
        }
    }

    private func chip(_ title: String, _ selected: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.subheadline.bold())
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(selected ? Color.green : Color.white.opacity(0.08), in: Capsule())
                .foregroundColor(selected ? .black : .white)
        }
    }

    private func sectionTitle(_ t: String) -> some View {
        Text(t).font(.headline).foregroundColor(.green)
    }
}

// MARK: - تبويب مباشرة

struct LiveTab: View {
    let matches: [MatchItem]
    let loading: Bool
    @State private var favoriteVersion = 0
    var body: some View {
        NavigationView {
            ZStack {
                tiseenBG.ignoresSafeArea()
                if matches.isEmpty {
                    EmptyStateView(L.t("noLive"),
                        systemImage: "dot.radiowaves.left.and.right",
                        desc: "تظهر هنا المباريات الجارية وتتحدث كل 30 ثانية")
                } else {
                    ScrollView {
                        VStack(spacing: 14) {
                            ForEach(matches) { MatchCard(match: $0, favoriteVersion: $favoriteVersion) }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("مباشرة 🔴")
        }
    }
}

// MARK: - تبويب الترتيب

struct StandingsTab: View {
    @State private var league: League = League.all.first { $0.id == AppSettings.defaultLeagueId } ?? League.all[1]
    @State private var rows: [StandingRow] = []
    @State private var loading = true

    var body: some View {
        NavigationView {
            ZStack {
                tiseenBG.ignoresSafeArea()
                VStack(spacing: 12) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(League.all) { item in
                                Button { league = item } label: { Text(item.nameAr) }
                                    .font(.subheadline.bold())
                                    .padding(.horizontal, 14).padding(.vertical, 8)
                                    .background(league == item ? Color.green : Color.white.opacity(0.08),
                                                in: Capsule())
                                    .foregroundColor(league == item ? .black : .white)
                            }
                        }
                        .padding(.horizontal)
                    }
                    if loading {
                        ProgressView("جارٍ جلب الترتيب…").tint(.green)
                        Spacer()
                    } else if rows.isEmpty {
                        EmptyStateView("الترتيب غير متاح", systemImage: "list.number",
                            desc: "قد لا يكون لهذه البطولة جدول ترتيب")
                        Spacer()
                    } else {
                        ScrollView {
                            VStack(spacing: 0) {
                                headerRow
                                ForEach(rows) { row in standingRow(row) }
                            }
                            .padding(.horizontal)
                        }
                        .refreshable { await load() }
                    }
                }
                .padding(.top)
            }
            .navigationTitle(L.k("standings"))
        }
        .task { await load() }
        .onChange(of: league) { _ in Task { await load() } }
    }

    private func load() async {
        loading = true
        rows = await DataService.fetchStandings(league: league)
        loading = false
    }

    private var headerRow: some View {
        HStack(spacing: 4) {
            Text("#").frame(width: 26)
            Text("الفريق").frame(maxWidth: .infinity, alignment: .leading)
            Text("لعب").frame(width: 36)
            Text("ف").frame(width: 26)
            Text("ت").frame(width: 26)
            Text("خ").frame(width: 26)
            Text("±").frame(width: 36)
            Text("نقاط").frame(width: 42)
        }
        .font(.caption.bold()).foregroundColor(.secondary)
        .padding(.vertical, 8)
    }

    private func standingRow(_ row: StandingRow) -> some View {
        HStack(spacing: 4) {
            Text("\(row.rank)").frame(width: 26)
                .bold().foregroundColor(row.rank <= 4 ? .green : .primary)
            AsyncImage(url: row.logo) { $0.resizable().scaledToFit() } placeholder: {
                Image(systemName: "shield.fill").foregroundColor(.green)
            }
            .frame(width: 24, height: 24)
            Text(row.teamAr).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
            Text(row.played).frame(width: 36)
            Text(row.wins).frame(width: 26)
            Text(row.draws).frame(width: 26)
            Text(row.losses).frame(width: 26)
            Text(row.goalDiff).frame(width: 36)
            Text(row.points).bold().frame(width: 42).foregroundColor(.green)
        }
        .font(.subheadline.monospacedDigit())
        .padding(.vertical, 7)
        .background(row.rank % 2 == 0 ? Color.white.opacity(0.04) : Color.clear,
                    in: RoundedRectangle(cornerRadius: 8))
    }
}

// MARK: - تبويب المفضلة

struct FavoritesTab: View {
    let matches: [MatchItem]
    @Binding var favoriteVersion: Int
    private var favoriteMatches: [MatchItem] {
        _ = favoriteVersion
        return matches.filter { Favorites.isFavorite($0) }
    }
    private var teams: [String] {
        _ = favoriteVersion
        return Favorites.teamNames.sorted()
    }

    var body: some View {
        NavigationView {
            ZStack {
                tiseenBG.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        if teams.isEmpty {
                            EmptyStateView("لا فرق مفضلة بعد", systemImage: "star",
                                desc: "اضغط النجمة على أي مباراة لإضافة فريقك")
                                .padding(.top, 40)
                        } else {
                            Text(L.t("yourTeams")).font(.headline).foregroundColor(.green)
                            ForEach(teams, id: \.self) { team in
                                HStack {
                                    Image(systemName: "star.fill").foregroundColor(.yellow)
                                    Text(TeamNames.arabic(team)).bold()
                                    Spacer()
                                    Button(L.k("remove")) {
                                        Favorites.toggle(team: team)
                                        favoriteVersion += 1
                                    }
                                    .font(.caption).foregroundColor(.red)
                                }
                                .padding()
                                .background(Color.white.opacity(0.06),
                                            in: RoundedRectangle(cornerRadius: 14))
                            }
                            Text(L.t("theirMatches")).font(.headline).foregroundColor(.green)
                            if favoriteMatches.isEmpty {
                                Text("لا مباريات لفرقك في هذا اليوم")
                                    .foregroundColor(.secondary)
                            }
                            ForEach(favoriteMatches) {
                                MatchCard(match: $0, favoriteVersion: $favoriteVersion)
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("المفضلة ⭐")
        }
    }
}

// MARK: - بطاقة مباراة

struct MatchCard: View {
    let match: MatchItem
    @Binding var favoriteVersion: Int

    var body: some View {
        NavigationLink { MatchDetailView(match: match) } label: {
            VStack(spacing: 10) {
                HStack {
                    Text(match.league.nameAr).font(.caption).foregroundColor(.secondary)
                    Spacer()
                    if match.isLive {
                        Text("🔴 \(match.clock)").font(.caption.bold()).foregroundColor(.red)
                    } else if match.isFinished {
                        Text(L.t("finished")).font(.caption).foregroundColor(.secondary)
                    } else {
                        Text(match.kickoffBaghdad).font(.caption.bold()).foregroundColor(.green)
                    }
                    favoriteButton
                }
                HStack {
                    teamView(name: match.homeAr, logo: match.homeLogo)
                    Spacer()
                    Text(match.state == "pre" ? "ضد" : "\(match.homeScore) - \(match.awayScore)")
                        .font(.title2.bold().monospacedDigit())
                    Spacer()
                    teamView(name: match.awayAr, logo: match.awayLogo)
                }
                if !match.scorers.isEmpty {
                    Text("⚽ " + match.scorers.joined(separator: "، "))
                        .font(.caption).foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .padding()
            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18)
                .stroke(match.isLive ? Color.red.opacity(0.6) : Color.white.opacity(0.08)))
        }
        .buttonStyle(.plain)
    }

    private var favoriteButton: some View {
        let isFav = { _ = favoriteVersion; return Favorites.isFavorite(match) }()
        return Button {
            // النجمة تفضّل الفريقين معاً إن لم يكونا مفضلين، وإلا تزيلهما
            if isFav {
                if Favorites.teamNames.contains(match.homeName) { Favorites.toggle(team: match.homeName) }
                if Favorites.teamNames.contains(match.awayName) { Favorites.toggle(team: match.awayName) }
            } else {
                Favorites.toggle(team: match.homeName)
                Favorites.toggle(team: match.awayName)
            }
            favoriteVersion += 1
        } label: {
            Image(systemName: isFav ? "star.fill" : "star")
                .foregroundColor(isFav ? .yellow : .secondary)
        }
        .buttonStyle(.plain)
    }

    private func teamView(name: String, logo: URL?) -> some View {
        VStack(spacing: 6) {
            AsyncImage(url: logo) { $0.resizable().scaledToFit() } placeholder: {
                Image(systemName: "shield.fill").foregroundColor(.green)
            }
            .frame(width: 44, height: 44)
            Text(name).font(.subheadline.bold()).multilineTextAlignment(.center)
                .lineLimit(2).frame(width: 110)
        }
    }
}
