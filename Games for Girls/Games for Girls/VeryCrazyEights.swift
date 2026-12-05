import SwiftUI

/// Very Crazy Eights – Crazy Eights with action cards, 2 to 5 players, rounds played to 100 points.
/// • Match the top card by suit or rank; eights are wild and name the suit.
/// • 2: the next player must play a 2 or draw 2 and lose her turn. 2s stack (2, 4, 6, up to 8 cards).
/// • Jack: skips the next player.   • King: reverses the direction of play.
/// • Queen of Spades: the next player draws 5 and loses her turn.
/// • The starter card has no action (an eight starter is buried and another card turned).
/// • First to empty her hand wins the round and scores the average point value of the cards left in the
///   other hands (8 = 50, K/Q/J = 10, A = 1, others face value). A stalemate scores nothing. First to 100 wins.
struct VeryCrazyEightsView: View {
    let seats: [Seat]
    let onFinish: (GameOutcome) -> Void

    static let target = 100

    @State private var hands: [[PCard]] = []
    @State private var stock: [PCard] = []
    @State private var pile: [PCard] = []
    @State private var suit = 0              // suit to match (an eight may have changed it)
    @State private var turn = 0
    @State private var direction = 1         // 1 = clockwise, -1 = reversed
    @State private var pendingTwos = 0       // cards owed by the next player from stacked 2s
    @State private var dealer = 0
    @State private var scores: [Int] = []
    @State private var choosingSuit: PCard?
    @State private var roundOver = false
    @State private var gameOver = false
    @State private var lastDrawn: PCard?
    @State private var log: [String] = []
    @State private var summary: [String] = []
    @State private var started = false
    @State private var passes = 0

    private var n: Int { seats.count }
    private var me: Int { 0 }
    private var top: PCard? { pile.last }
    private var over: Bool { roundOver || gameOver }
    private var myTurn: Bool { !over && turn == me && choosingSuit == nil }
    private let suitNames = ["♣ Clubs", "♦ Diamonds", "♥ Hearts", "♠ Spades"]

    static func points(_ c: PCard) -> Int {
        switch c.rank {
        case 8: 50
        case 11, 12, 13: 10
        case 1: 1
        default: c.rank
        }
    }
    static func isQueenOfSpades(_ c: PCard) -> Bool { c.rank == 12 && c.suit == 3 }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                if !hands.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(0..<n, id: \.self) { p in
                                PlayerChip(seat: seats[p], detail: "\(hands[p].count) cards • \(scores[p]) pts", active: turn == p && !over)
                            }
                        }
                    }
                    table
                    Text(prompt).font(.subheadline.bold()).foregroundStyle(Palette.pink).multilineTextAlignment(.center)
                    if let eight = choosingSuit { suitPicker(eight) }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: -10) {
                            ForEach(hands[me].sorted { ($0.suit, $0.rank) < ($1.suit, $1.rank) }) { c in
                                Button { humanPlay(c) } label: {
                                    CardView(card: c, w: 48, highlight: c == lastDrawn, dim: myTurn && !playable(c))
                                }
                                .buttonStyle(.plain)
                                .disabled(!myTurn)
                            }
                        }
                        .padding(.top, 8).padding(.horizontal, 4)
                    }
                    HStack {
                        if pendingTwos > 0 {
                            Button("Draw \(pendingTwos)") { takePenalty(me) }
                                .disabled(!myTurn)
                        } else {
                            Button("Draw a Card") { humanDraw() }
                                .disabled(!myTurn || stock.isEmpty)
                            if myTurn && stock.isEmpty && !hands[me].contains(where: playable) {
                                Button("Pass") { pass(me) }
                            }
                        }
                    }
                    .buttonStyle(.borderedProminent).tint(Palette.pink)
                    if over { summaryView }
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(Array(log.suffix(4).enumerated()), id: \.offset) { _, l in
                            Text(l).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Text("Match the suit or number. Eights are wild. 2 = next player draws 2 (stack your own 2 to pass it on) • Jack = skip • King = reverse • Q♠ = next player draws 5. Win a round to score the average of what's left in the other hands – first to \(Self.target)!")
                        .font(.caption2).foregroundStyle(.secondary)
                }
            }
            .padding()
        }
        .onAppear {
            guard !started else { return }
            started = true
            scores = Array(repeating: 0, count: n)
            dealer = Int.random(in: 0..<n)
            deal()
        }
    }

    private var table: some View {
        HStack(spacing: 20) {
            VStack(spacing: 4) {
                if stock.isEmpty {
                    RoundedRectangle(cornerRadius: 6).stroke(.white.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [4])).frame(width: 56, height: 78)
                } else {
                    CardView(card: nil, w: 56)
                }
                Text("Stock \(stock.count)").font(.caption2).foregroundStyle(.white)
            }
            VStack(spacing: 4) {
                if let top { CardView(card: top, w: 64) }
                Text("Play on \(suitNames[suit])").font(.caption2.bold()).foregroundStyle(.white)
            }
            VStack(spacing: 6) {
                Image(systemName: direction == 1 ? "arrow.clockwise" : "arrow.counterclockwise")
                    .font(.title2.bold()).foregroundStyle(.white)
                Text(direction == 1 ? "Clockwise" : "Reversed").font(.caption2).foregroundStyle(.white)
                if pendingTwos > 0 {
                    Text("+\(pendingTwos)").font(.title3.weight(.heavy)).foregroundStyle(.yellow)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(red: 0.1, green: 0.45, blue: 0.3)))
    }

    private func suitPicker(_ eight: PCard) -> some View {
        HStack(spacing: 8) {
            ForEach(0..<4, id: \.self) { s in
                Button(suitNames[s]) { finishEight(me, eight, suit: s) }
                    .buttonStyle(.bordered)
                    .tint(s == 1 || s == 2 ? .red : .primary)
            }
        }
    }

    private var summaryView: some View {
        VStack(spacing: 6) {
            Text(gameOver ? "Game Over" : "Round Over").font(.headline)
            ForEach(summary, id: \.self) { Text($0).font(.caption) }
            if !gameOver {
                Button { dealer = (dealer + 1) % n; deal() } label: { Label("Next Round", systemImage: "arrow.right").frame(maxWidth: 220) }
                    .buttonStyle(.borderedProminent).tint(Palette.pink)
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 14).fill(Palette.pink.opacity(0.12)))
    }

    private var prompt: String {
        if gameOver { return "Game over!" }
        if roundOver { return "Round over!" }
        if choosingSuit != nil { return "Crazy eight! Pick the new suit:" }
        if turn == me {
            if pendingTwos > 0 { return "Play a 2 to pass it on – or draw \(pendingTwos) and lose your turn." }
            return "Your turn – play a matching card or an eight, or draw."
        }
        return "\(seats[turn].name) is thinking…"
    }

    // MARK: flow

    private func deal() {
        var deck = PCard.fullDeck().shuffled()
        let size = n == 2 ? 7 : 5
        hands = (0..<n).map { _ in let h = Array(deck.prefix(size)); deck.removeFirst(size); return h }
        // An eight can't start the pile: bury it in the stock and turn another.
        while deck.last?.rank == 8 {
            let eight = deck.removeLast()
            deck.insert(eight, at: Int.random(in: 0..<deck.count / 2))
        }
        pile = [deck.removeLast()]
        suit = pile[0].suit
        stock = deck
        direction = 1
        pendingTwos = 0
        passes = 0
        roundOver = false
        summary = []
        choosingSuit = nil
        turn = (dealer + 1) % n
        log.append("\(seats[dealer].name) deals. The starter is \(pile[0].name) – no action. \(seats[turn].name) goes first.")
        Sound.shared.play(.flip)
        startTurn()
    }

    private func playable(_ c: PCard) -> Bool {
        if pendingTwos > 0 { return c.rank == 2 }
        guard let top else { return true }
        return c.rank == 8 || c.suit == suit || c.rank == top.rank
    }

    private func next(_ p: Int, steps: Int = 1) -> Int {
        ((p + direction * steps) % n + n) % n
    }

    private func startTurn() {
        lastDrawn = nil
        if !seats[turn].human {
            let p = turn
            later(1.0) { aiTurn(p) }
        }
    }

    private func humanPlay(_ c: PCard) {
        guard myTurn, playable(c) else { return }
        if c.rank == 8 {
            hands[me].removeAll { $0 == c }
            pile.append(c)
            Sound.shared.play(.flip)
            if hands[me].isEmpty { finishEight(me, c, suit: c.suit); return }
            choosingSuit = c
        } else {
            place(me, c)
        }
    }

    private func humanDraw() {
        guard myTurn, pendingTwos == 0, !stock.isEmpty else { return }
        let c = stock.removeLast()
        hands[me].append(c)
        lastDrawn = c
        Sound.shared.play(.flip)
    }

    /// Draws up to `count` cards (as many as the stock still has).
    private func draw(_ p: Int, _ count: Int) -> Int {
        let k = min(count, stock.count)
        for _ in 0..<k { hands[p].append(stock.removeLast()) }
        if k > 0 { Sound.shared.play(.flip) }
        return k
    }

    /// No 2 to answer with: draw what the stacked 2s add up to, and lose the turn.
    private func takePenalty(_ p: Int) {
        guard !over, turn == p, pendingTwos > 0 else { return }
        let owed = pendingTwos
        let got = draw(p, owed)
        pendingTwos = 0
        log.append("\(seats[p].name) draws \(got)\(got < owed ? " (all that's left)" : "") and loses her turn.")
        passes = 0
        turn = next(p)
        startTurn()
    }

    private func place(_ p: Int, _ c: PCard) {
        hands[p].removeAll { $0 == c }
        pile.append(c)
        suit = c.suit
        Sound.shared.play(.flip)
        afterPlay(p, c)
    }

    private func finishEight(_ p: Int, _ c: PCard, suit s: Int) {
        choosingSuit = nil
        suit = s
        Sound.shared.play(.sparkle)
        afterPlay(p, c, eightSuit: s)
    }

    private func pass(_ p: Int) {
        log.append("\(seats[p].name) can't play and passes.")
        passes += 1
        if passes >= n {
            // Stalemate: nobody can play and the stock is gone – no points this round.
            log.append("Nobody can play – it's a stalemate. No points this round.")
            summary = ["Stalemate! No one scores."] + standings()
            roundOver = true
            return
        }
        turn = next(p)
        startTurn()
    }

    private func afterPlay(_ p: Int, _ c: PCard, eightSuit: Int? = nil) {
        passes = 0
        let who = seats[p].name
        if hands[p].isEmpty {
            if let s = eightSuit { log.append("\(who) plays a crazy \(c.name) (\(suitNames[s])).") } else { log.append("\(who) plays \(c.name).") }
            endRound(winner: p)
            return
        }
        var skip = false
        switch c.rank {
        case 8:
            log.append("\(who) plays a crazy \(c.name) – the suit is now \(suitNames[eightSuit ?? c.suit])!")
        case 2:
            pendingTwos += 2
            log.append("\(who) plays \(c.name)! Next player: play a 2 or draw \(pendingTwos).")
            Sound.shared.play(.chip)
        case 11:
            skip = true
            log.append("\(who) plays \(c.name) – \(seats[next(p)].name) is skipped!")
            Sound.shared.play(.chip)
        case 13:
            direction = -direction
            log.append("\(who) plays \(c.name) – play reverses!")
            Sound.shared.play(.sparkle)
        default:
            if Self.isQueenOfSpades(c) {
                let victim = next(p)
                let got = draw(victim, 5)
                log.append("\(who) plays the Queen of Spades! \(seats[victim].name) draws \(got) and loses her turn.")
                Sound.shared.play(.crash)
                skip = true
            } else {
                log.append("\(who) plays \(c.name).")
            }
        }
        if hands[p].count == 1 { log.append("\(who): \"Last card!\"") }
        turn = next(p, steps: skip ? 2 : 1)
        startTurn()
    }

    private func standings() -> [String] {
        (0..<n).sorted { scores[$0] > scores[$1] }.map { "\(seats[$0].name): \(scores[$0])" }
    }

    private func endRound(winner w: Int) {
        let others = (0..<n).filter { $0 != w }
        let total = others.reduce(0) { sum, p in sum + hands[p].reduce(0) { $0 + Self.points($1) } }
        let gain = Int((Double(total) / Double(max(others.count, 1))).rounded())
        scores[w] += gain
        log.append("\(seats[w].name) is out of cards and wins the round!")
        var lines = ["\(seats[w].name) goes out and scores \(gain) (the average of \(total) points left in the other hands)."]
        lines += standings()
        Sound.shared.play(seats[w].human ? .win : .lose)
        if scores[w] >= Self.target {
            gameOver = true
            lines.append("\(seats[w].name) reaches \(scores[w]) and wins the game!")
            later(2.5) { onFinish(GameOutcome(winner: seats[w].name, humanWon: seats[w].human)) }
        } else {
            roundOver = true
        }
        summary = lines
    }

    // MARK: AI

    private func aiTurn(_ p: Int) {
        guard !over, turn == p else { return }
        if pendingTwos > 0 {
            if let two = hands[p].first(where: { $0.rank == 2 }) { place(p, two) } else { takePenalty(p) }
            return
        }
        let options = hands[p].filter(playable)
        let plain = options.filter { $0.rank != 8 }
        func count(_ s: Int) -> Int { hands[p].filter { $0.suit == s && $0.rank != 8 }.count }
        // Attack whoever is next if she's close to going out; otherwise shed the suit she holds most of.
        let threat = hands[next(p)].count <= 2
        func value(_ c: PCard) -> Double {
            var v = Double(count(c.suit)) + Double(Self.points(c)) * 0.05
            if Self.isQueenOfSpades(c) { v += threat ? 8 : 2 }
            if c.rank == 2 { v += threat ? 6 : 1 }
            if c.rank == 11 { v += threat ? 5 : 1 }
            return v
        }
        if let c = plain.max(by: { value($0) < value($1) }) {
            place(p, c)
        } else if let eight = options.first {
            hands[p].removeAll { $0 == eight }
            pile.append(eight)
            let best = (0..<4).max { count($0) < count($1) }!
            finishEight(p, eight, suit: hands[p].isEmpty ? eight.suit : best)
        } else if !stock.isEmpty {
            hands[p].append(stock.removeLast())
            Sound.shared.play(.flip)
            later(0.5) { aiTurn(p) }
        } else {
            pass(p)
        }
    }
}
