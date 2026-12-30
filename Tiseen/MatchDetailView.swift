import SwiftUI

struct MatchDetailView: View {
    let match: MatchItem

    var body: some View {
        ZStack {
            Color(red: 0.03, green: 0.07, blue: 0.05).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {
                    Text(match.league.nameAr)
                        .font(.headline).foregroundStyle(.green)

                    HStack(alignment: .top) {
                        team(match.homeName, match.homeLogo)
                        VStack(spacing: 6) {
                            Text(match.state == "pre" ? "ضد"
                                 : "\(match.homeScore) - \(match.awayScore)")
                                .font(.system(size: 44, weight: .heavy).monospacedDigit())
                            if match.isLive {
                                Text("🔴 مباشرة \(match.clock)")
                                    .font(.subheadline.bold()).foregroundStyle(.red)
                            } else {
                                Text(match.statusDetail)
                                    .font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                        team(match.awayName, match.awayLogo)
                    }
                    .padding()
                    .background(Color.white.opacity(0.06),
                                in: RoundedRectangle(cornerRadius: 20))

                    infoRow(icon: "clock.fill", title: "الموعد بتوقيت بغداد",
                            value: match.kickoffBaghdad)
                    if !match.venue.isEmpty {
                        infoRow(icon: "mappin.and.ellipse", title: "الملعب",
                                value: match.venue)
                    }
                    infoRow(icon: "tv.fill", title: "القناة الرسمية الناقلة",
                            value: match.league.broadcasterAr)

                    Text("النتائج والمواعيد من بيانات ESPN العامة. المشاهدة عبر القنوات والمنصات الرسمية فقط.")
                        .font(.footnote).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            }
        }
        .navigationTitle("تفاصيل المباراة")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func team(_ name: String, _ logo: URL?) -> some View {
        VStack(spacing: 8) {
            AsyncImage(url: logo) { $0.resizable().scaledToFit() } placeholder: {
                Image(systemName: "shield.fill").font(.largeTitle).foregroundStyle(.green)
            }
            .frame(width: 72, height: 72)
            Text(name).font(.headline).multilineTextAlignment(.center).frame(width: 120)
        }
    }

    private func infoRow(icon: String, title: String, value: String) -> some View {
        HStack {
            Image(systemName: icon).foregroundStyle(.green)
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value).bold()
        }
        .padding()
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
    }
}
