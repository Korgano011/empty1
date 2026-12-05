import SwiftUI

/// Nines (Le Neuf) – 3 players, played here without the extra hand.
/// The face cards and the Ace of Spades come out, leaving 39 cards: 13 each (Ace high, then 10 down to 2).
/// Trumps rotate every deal: ♥, ♦, ♣, ♠, then no trump. Follow suit if you can; highest trump wins,
/// otherwise the highest card of the suit led. The trick winner leads next.
/// Everyone starts at 9 with a quota of 4 tricks: each trick over 4 takes 1 point off, each trick short adds 1.
/// The first to reach 0 or less wins (the lowest score wins if more than one gets there together).
struct NinesView: View {
    let seats: [Seat]
    let onFinish: (GameOutcome) -> Void

    static let startScore = 9
    static let quota = 4
    /// Trumps for each deal in turn: ♥, ♦, ♣, ♠, no trump.
    static let trumpCycle: [Int?] = [2, 1, 0, 3, nil]
    static func power(_ c: PCard) -> Int { c.rank == 1 ? 14 : c.rank }

    enum Step { case playing, handOver, gameOver }

    @State private var hands: [[PCard]] = [[], [], []]
    @State private var tricks = [0, 0, 0]
    @State private var scores = [startScore, startScore, startScore]
    @State private var deals = 0
    @State private var dealer = 0
    @State private var turn = 0
    @State private var trick: [(Int, PCard)] = []
    /// Every card played so far this hand (the computer players remember them).
    @State private var played: Set<PCard> = []
    @State private var step: Step = .playing
    @State private var resolving = false
    @State private var log: [String] = []
    @State private var summary: [String] = []
    @State private var started = false

    private var me: Int { 0 }
    private var trump: Int? { Self.trumpCycle[deals % Self.trumpCycle.count] }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                HStack {
                    ForEach(0..<3, id: \.self) { p in
                        PlayerChip(seat: seats[p], detail: "Score \(scores[p]) • \(tricks[p])/4", active: step == .playing && turn == p)
                    }
                }
                Text("Trumps: \(trumpName)  •  Quota 4 tricks  •  First to 0 wins").font(.caption.bold())
                trickArea
                Text(prompt).font(.subheadline.bold()).foregroundStyle(Palette.pink).multilineTextAlignment(.center)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: -14) {
                        ForEach(sorted(hands[me])) { c in
                            Button { tap(c) } label: {
                                CardView(card: c, w: 46, dim: step == .playing && turn == me && !legal(c, for: me))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 16).padding(.horizontal, 4)
                }
                if step != .playing { summaryView }
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(Array(log.suffix(4).enumerated()), id: \.offset) { _, l in
                        Text(l).font(.caption).foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text("39 cards – no face cards and no Ace of Spades – 13 each. Everyone starts at 9. Take more than 4 tricks and your score goes down 1 for each extra; take fewer and it goes up 1 for each one short. First to 0 wins!")
                    .font(.caption2).foregroundStyle(.secondary)
            }
            .padding()
        }
        .onAppear {
            guard !started else { return }
            started = true
            dealer = Int.random(in: 0..<3)
            deal()
        }
    }

    private var trumpName: String { trump.map { ["♣ Clubs", "♦ Diamonds", "♥ Hearts", "♠ Spades"][$0] } ?? "No trump" }

    private var trickArea: some View {
        HStack(spacing: 14) {
            ForEach(0..<3, id: \.self) { k in
                VStack(spacing: 4) {
                    if k < trick.count {
                        CardView(card: trick[k].1, w: 56)
                        Text(seats[trick[k].0].name).font(.caption2.bold()).foregroundStyle(.white).lineLimit(1)
                    } else {
                        RoundedRectangle(cornerRadius: 7).stroke(.white.opacity(0.4), style: StrokeStyle(lineWidth: 1, dash: [4])).frame(width: 56, height: 78)
                        Text(" ").font(.caption2)
                    }
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(red: 0.1, green: 0.45, blue: 0.3)))
    }

    private var summaryView: some View {
        VStack(spacing: 6) {
            Text(step == .gameOver ? "Game Over" : "Hand Over").font(.headline)
            ForEach(summary, id: \.self) { Text($0).font(.caption) }
            if step == .handOver {
                Button { dealer = (dealer + 1) % 3; deals += 1; deal() } label: { Label("Next Hand", systemImage: "arrow.right").frame(maxWidth: 220) }
                    .buttonStyle(.borderedProminent).tint(Palette.pink)
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 14).fill(Palette.pink.opacity(0.12)))
    }

    private var prompt: String {
        switch step {
        case .handOver, .gameOver: return " "
        case .playing:
            if resolving { return " " }
            if turn == me { return trick.isEmpty ? "Your lead. You've taken \(tricks[me]) of your 4." : "Your play – follow suit if you can." }
            return "\(seats[turn].name) is thinking…"
        }
    }

    private func sorted(_ h: [PCard]) -> [PCard] {
        h.sorted { ($0.suit, Self.power($0)) < ($1.suit, Self.power($1)) }
    }

    // MARK: flow

    private func deal() {
        // No face cards, no Ace of Spades: 39 cards, 13 each.
        var deck = (0..<4).flatMap { s in (1...10).map { PCard(rank: $0, suit: s) } }
            .filter { !($0.rank == 1 && $0.suit == 3) }
            .shuffled()
        hands = (0..<3).map { _ in let h = Array(deck.prefix(13)); deck.removeFirst(13); return h }
        tricks = [0, 0, 0]
        trick = []
        played = []
        summary = []
        step = .playing
        turn = (dealer + 1) % 3
        log.append("\(seats[dealer].name) deals. Trumps: \(trumpName). \(seats[turn].name) leads.")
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
        played.insert(c)
        trick.append((p, c))
        Sound.shared.play(.flip)
        if trick.count == 3 {
            resolve()
        } else {
            turn = (turn + 1) % 3
            nextTurn()
        }
    }

    private func key(_ c: PCard, _ led: Int) -> Int {
        if let trump, c.suit == trump { return 200 + Self.power(c) }
        return c.suit == led ? 100 + Self.power(c) : 0
    }

    private func winnerOf(_ t: [(Int, PCard)]) -> Int {
        let led = t[0].1.suit
        return t.max { key($0.1, led) < key($1.1, led) }!.0
    }

    private func resolve() {
        resolving = true
        let w = winnerOf(trick)
        tricks[w] += 1
        log.append("\(seats[w].name) wins the trick with \(trick.first { $0.0 == w }!.1.name).")
        Sound.shared.play(.chip)
        later(1.4) {
            trick = []
            resolving = false
            if hands.allSatisfy({ $0.isEmpty }) { endHand(); return }
            turn = w
            nextTurn()
        }
    }

    private func endHand() {
        var lines: [String] = []
        for p in 0..<3 {
            let change = Self.quota - tricks[p]   // over quota lowers the score, short of it raises it
            scores[p] += change
            let note = change < 0 ? "\(change)" : change > 0 ? "+\(change)" : "no change"
            lines.append("\(seats[p].name): \(tricks[p]) tricks (\(note)) → \(scores[p])")
        }
        Sound.shared.play(tricks[me] > Self.quota ? .win : tricks[me] < Self.quota ? .lose : .chip)
        let low = scores.min()!
        if low <= 0 {
            step = .gameOver
            let winners = (0..<3).filter { scores[$0] == low }
            let w = winners.first { seats[$0].human } ?? winners[0]
            lines.append(winners.count > 1
                         ? "\(winners.map { seats[$0].name }.joined(separator: " and ")) reach \(low) together – joint winners!"
                         : "\(seats[w].name) reaches \(low) and wins!")
            summary = lines
            later(2.5) { onFinish(GameOutcome(winner: seats[w].name, humanWon: seats[w].human)) }
        } else {
            lines.append("Next hand's trumps: \(Self.trumpCycle[(deals + 1) % Self.trumpCycle.count].map { ["♣ Clubs", "♦ Diamonds", "♥ Hearts", "♠ Spades"][$0] } ?? "No trump")")
            summary = lines
            step = .handOver
        }
    }

    // MARK: AI – every trick counts, so the computer simply tries to win as many as it can, cheaply.

    private func aiPlay(_ p: Int) {
        guard step == .playing, turn == p, !resolving else { return }
        let options = hands[p].filter { legal($0, for: p) }
        func strength(_ c: PCard) -> Int { (trump == c.suit ? 100 : 0) + Self.power(c) }
        let choice: PCard
        if trick.isEmpty {
            // Lead a sure winner (the top card left in its suit) if she has one; otherwise a low card.
            // Only what she can know: the cards already played and her own hand.
            func isTop(_ c: PCard) -> Bool {
                let higher = (1...10).map { PCard(rank: $0, suit: c.suit) }
                    .filter { Self.power($0) > Self.power(c) && !($0.rank == 1 && $0.suit == 3) }
                return higher.allSatisfy { played.contains($0) || hands[p].contains($0) }
            }
            if let c = options.filter({ $0.suit != trump && isTop($0) }).max(by: { strength($0) < strength($1) }) {
                choice = c
            } else {
                choice = options.min { strength($0) < strength($1) }!
            }
        } else {
            let winners = options.filter { winnerOf(trick + [(p, $0)]) == p }
            // Win as cheaply as possible; if she can't win, throw her weakest card.
            choice = winners.min { strength($0) < strength($1) } ?? options.min { strength($0) < strength($1) }!
        }
        play(p, choice)
    }
}
