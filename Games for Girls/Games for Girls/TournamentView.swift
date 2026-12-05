import SwiftUI

/// The Games for Girls app on the boys' iPads: pick who plays next and which four-player tournament.
/// Each boy plays one tournament a day. Prize money goes into Mom's bank account; first place wins the mystery prize.
struct TournamentLobbyView: View {
    let model: AppModel
    @State private var kid: Int?

    private var nextUp: Int? { (0..<3).first { model.playedToday[$0] == nil } }

    var body: some View {
        let chosen = kid.flatMap { model.playedToday[$0] == nil ? $0 : nil } ?? nextUp
        ScrollView {
            VStack(spacing: 14) {
                Text("✨ Games for Girls ✨")
                    .font(.system(size: 32, weight: .black, design: .rounded))
                    .foregroundStyle(LinearGradient(colors: [Palette.pink, .purple], startPoint: .leading, endPoint: .trailing))
                    .padding(.top, 50)
                Text("Four-Player Poker Tournaments · Day \(model.day)").font(.headline).foregroundStyle(.secondary)

                prizes

                Text("Mom's bank account: $\(model.momBank) from Games for Girls")
                    .font(.subheadline.bold()).foregroundStyle(Palette.green)

                Text("Who plays next?").font(.title3.bold()).padding(.top, 4)
                HStack(spacing: 12) {
                    ForEach(0..<3) { i in boyCard(i, selected: chosen == i) }
                }
                .padding(.horizontal)

                if let chosen {
                    Text("\(boyNames[chosen]), pick your tournament").font(.title3.bold()).padding(.top, 4)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 12)], spacing: 12) {
                        ForEach(PokerVariant.tournamentGames) { g in
                            Button { Sound.shared.play(.click); model.startTournament(kid: chosen, game: g) } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    Image(systemName: g.icon).font(.title).foregroundStyle(Palette.pink)
                                    Text(g.name).font(.headline)
                                    Text(tournamentBlurb(g)).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.leading)
                                    Spacer(minLength: 0)
                                }
                                .frame(maxWidth: .infinity, minHeight: 110, alignment: .topLeading)
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 14).fill(.background))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Palette.pink.opacity(0.4)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }
                Button("Save & Quit to Title") { model.quitToTitle() }.font(.footnote).padding(.vertical)
            }
        }
    }

    private func tournamentBlurb(_ g: PokerVariant) -> String {
        switch g {
        case .omaha: "Four hole cards – use exactly two."
        case .pineapple: "Three hole cards – throw one away before the betting."
        case .draw: "Five cards, one draw of up to three."
        default: "Two hole cards and five on the board."
        }
    }

    private var prizes: some View {
        VStack(spacing: 6) {
            prizeRow("1st", "❓ Mystery Prize ❓", highlight: true)
            prizeRow("2nd", "$250")
            prizeRow("3rd", "$100")
            prizeRow("4th", "$50 consolation prize")
        }
        .padding(14)
        .frame(maxWidth: 360)
        .background(RoundedRectangle(cornerRadius: 16).fill(.background))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.pink.opacity(0.5), lineWidth: 1.5))
    }

    private func prizeRow(_ place: String, _ prize: String, highlight: Bool = false) -> some View {
        HStack {
            Text(place).font(.headline).foregroundStyle(.purple).frame(width: 44, alignment: .leading)
            Text(prize).font(highlight ? .headline.weight(.black) : .headline).foregroundStyle(highlight ? Palette.pink : .primary)
            Spacer()
        }
    }

    private func boyCard(_ i: Int, selected: Bool) -> some View {
        let result = model.playedToday[i]
        return Button {
            guard result == nil else { return }
            Sound.shared.play(.click)
            kid = i
        } label: {
            VStack(spacing: 4) {
                Canvas { ctx, size in drawBust(ctx, size: size, look: Cast.kids[i], girl: false, mood: result == nil ? .happy : .neutral) }
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(Color.white))
                    .clipShape(Circle())
                Text(boyNames[i]).font(.headline)
                if let result {
                    Text("\(result.placeText) place").font(.caption.bold()).foregroundStyle(.purple)
                    Text(result.place == 4 ? "$50 consolation" : "$\(result.prize)").font(.caption2).foregroundStyle(.secondary)
                } else {
                    Text("Ready to play").font(.caption).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 130)
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 14).fill(selected ? Palette.pink.opacity(0.2) : Color.gray.opacity(0.08)))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(selected ? Palette.pink : .clear, lineWidth: 2))
            .opacity(result == nil ? 1 : 0.6)
        }
        .buttonStyle(.plain)
    }
}

/// One boy's four-player tournament against three other Games for Girls players.
struct TournamentPlayView: View {
    let model: AppModel
    @State private var table: PokerTable?
    @State private var leaving = false

    static let opponentNames = ["PinkPearl", "SparkleSam", "LuckyLily", "CherryBomb", "QueenOfHearts", "RubySlipper",
                                "MissAceHigh", "GlitterGal", "DiamondDaisy", "CuppyCake", "VelvetVicki", "StarlightSue"]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { leaving = true } label: { Label("Leave", systemImage: "xmark") }
                    .buttonStyle(.bordered)
                Spacer()
                Text("\(boyNames[model.tournamentKid])'s Tournament").font(.headline)
                Spacer()
            }
            .padding(.horizontal).padding(.top, 6).padding(.trailing, 50)
            if let table {
                PokerTableView(table: table, money: false)
                    .task { await table.run() }
            }
        }
        .onAppear { if table == nil { table = makeTable() } }
        .confirmationDialog("Leave the tournament? You'll finish in the place you're in now.", isPresented: $leaving, titleVisibility: .visible) {
            Button("Leave the tournament", role: .destructive) {
                guard let table else { return }
                table.stop()
                model.finishTournament(place: table.humanPlace ?? 4)
            }
            Button("Keep playing", role: .cancel) {}
        }
    }

    private func makeTable() -> PokerTable {
        let kid = model.tournamentKid
        var players = [PokerTable.Player(id: 0, name: boyNames[kid], look: Cast.kids[kid], girl: false, isHuman: true, stack: PokerTable.tournamentStack)]
        for (i, name) in Self.opponentNames.shuffled().prefix(3).enumerated() {
            players.append(PokerTable.Player(id: i + 1, name: name, look: Passenger.random().look, girl: true, isHuman: false, stack: PokerTable.tournamentStack))
        }
        let t = PokerTable(variant: model.tournamentGame, mode: .tournament, players: players)
        t.onFinished = { [weak t] in
            guard let t else { return }
            model.finishTournament(place: t.humanPlace ?? 4)
        }
        return t
    }
}
