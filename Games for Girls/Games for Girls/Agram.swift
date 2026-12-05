import SwiftUI

/// Agram – a trick-taking game from Niger where only the LAST trick counts. 2 to 5 players.
/// 35 cards: A, 10, 9, 8, 7, 6, 5, 4, 2 of each suit, without the Ace of Spades (the "Chief").
/// Six cards each, dealt in two sets of three. The player left of the dealer leads; follow suit if you can,
/// otherwise play anything (an off-suit card has no value). The highest card of the suit led wins the trick,
/// and the winner leads the next one. Whoever wins the sixth and final trick wins the round.
/// Rounds keep going until someone has won `target` of them.
struct AgramView: View {
    let seats: [Seat]
    let onFinish: (GameOutcome) -> Void

    static let target = 3
    static let ranks = [1, 10, 9, 8, 7, 6, 5, 4, 2]
    static func power(_ c: PCard) -> Int { c.rank == 1 ? 14 : c.rank }

    enum Step { case playing, roundOver, gameOver }

    @State private var hands: [[PCard]] = []
    @State private var roundsWon: [Int] = []
    @State private var dealer = 0
    @State private var turn = 0
    @State private var trickNo = 1
    @State private var trick: [(Int, PCard)] = []
    @State private var step: Step = .playing
    @State private var resolving = false
    @State private var log: [String] = []
    @State private var summary: [String] = []
    @State private var started = false

    private var n: Int { seats.count }
    private var me: Int { 0 }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                if !hands.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(0..<n, id: \.self) { p in
                                PlayerChip(seat: seats[p], detail: "Rounds won: \(roundsWon[p])", active: step == .playing && turn == p)
                            }
                        }
                    }
                    Text("Trick \(min(trickNo, 6)) of 6\(trickNo == 6 ? " – THE ONE THAT COUNTS!" : "")  •  First to win \(Self.target) rounds")
                        .font(.caption.bold())
                        .foregroundStyle(trickNo == 6 ? Palette.pink : .primary)
                    trickArea
                    Text(prompt).font(.subheadline.bold()).foregroundStyle(Palette.pink).multilineTextAlignment(.center)
                    HStack(spacing: -8) {
                        ForEach(sorted(hands[me])) { c in
                            Button { tap(c) } label: {
                                CardView(card: c, w: 50, dim: step == .playing && turn == me && !legal(c, for: me))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 12)
                    if step != .playing { summaryView }
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(Array(log.suffix(4).enumerated()), id: \.offset) { _, l in
                            Text(l).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Text("Only the last trick counts! Follow suit if you can – a card of another suit can't win. The highest card of the suit led takes the trick and leads next. Win the 6th trick to win the round. (No Ace of Spades – that's the Chief.)")
                        .font(.caption2).foregroundStyle(.secondary)
                }
            }
            .padding()
        }
        .onAppear {
            guard !started else { return }
            started = true
            roundsWon = Array(repeating: 0, count: n)
            dealer = Int.random(in: 0..<n)
            deal()
        }
    }

    private var trickArea: some View {
        HStack(spacing: n > 4 ? 6 : 12) {
            ForEach(0..<n, id: \.self) { k in
                VStack(spacing: 4) {
                    if k < trick.count {
                        CardView(card: trick[k].1, w: n > 4 ? 46 : 54, dim: k > 0 && trick[k].1.suit != trick[0].1.suit)
                        Text(seats[trick[k].0].name).font(.caption2.bold()).foregroundStyle(.white).lineLimit(1)
                    } else {
                        RoundedRectangle(cornerRadius: 7).stroke(.white.opacity(0.4), style: StrokeStyle(lineWidth: 1, dash: [4]))
                            .frame(width: n > 4 ? 46 : 54, height: (n > 4 ? 46 : 54) * 1.4)
                        Text(" ").font(.caption2)
                    }
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(red: 0.55, green: 0.3, blue: 0.12)))
    }

    private var summaryView: some View {
        VStack(spacing: 6) {
            Text(step == .gameOver ? "Game Over" : "Round Over").font(.headline)
            ForEach(summary, id: \.self) { Text($0).font(.caption) }
            if step == .roundOver {
                Button { dealer = (dealer + 1) % n; deal() } label: { Label("Next Round", systemImage: "arrow.right").frame(maxWidth: 220) }
                    .buttonStyle(.borderedProminent).tint(Palette.pink)
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 14).fill(Palette.pink.opacity(0.12)))
    }

    private var prompt: String {
        switch step {
        case .roundOver, .gameOver: return " "
        case .playing:
            if resolving { return " " }
            if turn == me {
                if trick.isEmpty { return trickNo == 6 ? "Your lead on the last trick – make it count!" : "Your lead." }
                return "Your play – follow suit if you can."
            }
            return "\(seats[turn].name) is thinking…"
        }
    }

    private func sorted(_ h: [PCard]) -> [PCard] {
        h.sorted { ($0.suit, Self.power($0)) < ($1.suit, Self.power($1)) }
    }

    // MARK: flow

    private func deal() {
        var deck = (0..<4).flatMap { s in Self.ranks.map { PCard(rank: $0, suit: s) } }
            .filter { !($0.rank == 1 && $0.suit == 3) }   // the Chief stays out
            .shuffled()
        hands = Array(repeating: [], count: n)
        // Two sets of three, starting left of the dealer.
        for _ in 0..<2 {
            for k in 1...n {
                let p = (dealer + k) % n
                hands[p] += deck.prefix(3)
                deck.removeFirst(3)
            }
        }
        trick = []
        trickNo = 1
        summary = []
        step = .playing
        turn = (dealer + 1) % n
        log.append("\(seats[dealer].name) deals six cards each, three at a time. \(seats[turn].name) leads.")
        Sound.shared.play(.flip)
        nextTurn()
    }

    private func tap(_ c: PCard) {
        guard step == .playing, turn == me, !resolving, legal(c, for: me) else { return }
        play(me, c)
    }

    private func legal(_ c: PCard, for p: Int) -> Bool {
        guard let led = trick.first?.1 else { return true }
        return c.suit == led.suit || !hands[p].contains { $0.suit == led.suit }
    }

    private func nextTurn() {
        if !seats[turn].human {
            let p = turn
            later(0.9) { aiPlay(p) }
        }
    }

    private func play(_ p: Int, _ c: PCard) {
        hands[p].removeAll { $0 == c }
        trick.append((p, c))
        Sound.shared.play(.flip)
        if trick.count == n {
            resolve()
        } else {
            turn = (turn + 1) % n
            nextTurn()
        }
    }

    /// The highest card of the suit led wins; anything off-suit has no value.
    private func winnerOf(_ t: [(Int, PCard)]) -> Int {
        let led = t[0].1.suit
        return t.filter { $0.1.suit == led }.max { Self.power($0.1) < Self.power($1.1) }!.0
    }

    private func resolve() {
        resolving = true
        let w = winnerOf(trick)
        let card = trick.first { $0.0 == w }!.1
        let last = trickNo == 6
        log.append("\(seats[w].name) wins trick \(trickNo) with \(card.name)\(last ? " – the last trick!" : ".")")
        Sound.shared.play(last ? .coin : .chip)
        later(last ? 1.8 : 1.3) {
            trick = []
            resolving = false
            if last { endRound(w, card); return }
            trickNo += 1
            turn = w
            nextTurn()
        }
    }

    private func endRound(_ w: Int, _ card: PCard) {
        roundsWon[w] += 1
        var lines = ["\(seats[w].name) takes the last trick with \(card.name) and wins the round!"]
        lines += (0..<n).sorted { roundsWon[$0] > roundsWon[$1] }.map { "\(seats[$0].name): \(roundsWon[$0]) round\(roundsWon[$0] == 1 ? "" : "s")" }
        Sound.shared.play(seats[w].human ? .win : .lose)
        if roundsWon[w] >= Self.target {
            step = .gameOver
            lines.append("\(seats[w].name) wins \(Self.target) rounds and the game!")
            later(2.5) { onFinish(GameOutcome(winner: seats[w].name, humanWon: seats[w].human)) }
        } else {
            step = .roundOver
        }
        summary = lines
    }

    // MARK: AI – save the best card for the last trick, and try to win trick 5 so she leads the last one.

    private func aiPlay(_ p: Int) {
        guard step == .playing, turn == p, !resolving else { return }
        let options = hands[p].filter { legal($0, for: p) }
        let best = hands[p].max { Self.power($0) < Self.power($1) }!
        let choice: PCard
        if trickNo == 6 {
            choice = options[0]
        } else if trick.isEmpty {
            // Lead low, keeping the best card back.
            let pool = options.count > 1 ? options.filter { $0 != best } : options
            choice = trickNo == 5 ? pool.max { Self.power($0) < Self.power($1) }! : pool.min { Self.power($0) < Self.power($1) }!
        } else {
            let winners = options.filter { winnerOf(trick + [(p, $0)]) == p }
            if trickNo == 5, let c = winners.filter({ $0 != best || winners.count == 1 }).min(by: { Self.power($0) < Self.power($1) }) {
                // Winning trick 5 means leading the last trick.
                choice = c
            } else {
                let pool = options.count > 1 ? options.filter { $0 != best } : options
                choice = pool.min { Self.power($0) < Self.power($1) }!
            }
        }
        play(p, choice)
    }
}
