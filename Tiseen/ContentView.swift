import SwiftUI

struct ContentView: View {
    @State private var matches: [MatchItem] = []
    @State private var loading = true
    @State private var selectedLeague: League? = nil
    @State private var search = ""

    private var filtered: [MatchItem] {
        matches.filter { m in
            (selectedLeague == nil || m.league == selectedLeague) &&
            (search.isEmpty || m.homeName.localizedCaseInsensitiveContains(search)
                             || m.awayName.localizedCaseInsensitiveContains(search))
        }
    }
    private var live: [MatchItem] { filtered.filter(\.isLive) }
    private var rest: [MatchItem] { filtered.filter { !$0.isLive } }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.03, green: 0.07, blue: 0.05).ignoresSafeArea()
                if loading {
                    ProgressView("جارٍ جلب المباريات…").tint(.green)
                } else if filtered.isEmpty {
                    ContentUnavailableView("لا مباريات اليوم",
                        systemImage: "soccerball",
                        description: Text("اسحب للأسفل للتحديث"))
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            leagueChips
                            if !live.isEmpty {
                                sectionTitle("🔴 مباشرة الآن")
                                ForEach(live) { matchCard($0) }
                            }
                            sectionTitle("مباريات اليوم — بتوقيت بغداد")
                            ForEach(rest) { matchCard($0) }
                        }
                        .padding()
                    }
                    .refreshable { await load() }
                }
            }
            .navigationTitle("تسعين ⚽")
            .searchable(text: $search, prompt: "ابحث عن فريق")
            .toolbar {
                Button { Task { await load() } } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
        .task {
            await load()
            // تحديث تلقائي كل 30 ثانية للنتائج المباشرة
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(30))
                await load(silent: true)
            }
        }
    }

    private func load(silent: Bool = false) async {
        if !silent { loading = true }
        matches = await ESPNService.fetchToday()
        loading = false
    }

    private var leagueChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(title: "الكل", selected: selectedLeague == nil) { selectedLeague = nil }
                ForEach(League.all) { league in
                    chip(title: league.nameAr, selected: selectedLeague == league) {
                        selectedLeague = league
                    }
                }
            }
        }
    }

    private func chip(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.bold())
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(selected ? Color.green : Color.white.opacity(0.08), in: Capsule())
                .foregroundStyle(selected ? .black : .white)
        }
    }

    private func sectionTitle(_ t: String) -> some View {
        Text(t).font(.headline).foregroundStyle(.green)
    }

    private func matchCard(_ m: MatchItem) -> some View {
        NavigationLink { MatchDetailView(match: m) } label: {
            VStack(spacing: 10) {
                HStack {
                    Text(m.league.nameAr).font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    if m.isLive {
                        Text("🔴 \(m.clock)").font(.caption.bold()).foregroundStyle(.red)
                    } else if m.isFinished {
                        Text("انتهت").font(.caption).foregroundStyle(.secondary)
                    } else {
                        Text(m.kickoffBaghdad).font(.caption.bold()).foregroundStyle(.green)
                    }
                }
                HStack {
                    teamView(name: m.homeName, logo: m.homeLogo)
                    Spacer()
                    Text(m.state == "pre" ? "ضد" : "\(m.homeScore) - \(m.awayScore)")
                        .font(.title2.bold().monospacedDigit())
                    Spacer()
                    teamView(name: m.awayName, logo: m.awayLogo)
                }
            }
            .padding()
            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18)
                .stroke(m.isLive ? Color.red.opacity(0.6) : Color.white.opacity(0.08)))
        }
        .buttonStyle(.plain)
    }

    private func teamView(name: String, logo: URL?) -> some View {
        VStack(spacing: 6) {
            AsyncImage(url: logo) { image in
                image.resizable().scaledToFit()
            } placeholder: {
                Image(systemName: "shield.fill").foregroundStyle(.green)
            }
            .frame(width: 44, height: 44)
            Text(name).font(.subheadline.bold()).multilineTextAlignment(.center)
                .lineLimit(2).frame(width: 110)
        }
    }
}
