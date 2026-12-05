import SwiftUI

// The poker games, ported from Princess of Poker's card room: Texas Hold'em, Pineapple Hold'em, Omaha and
// Five Card Draw, each also in a joker version (two wild jokers) and a deuces wild version (every 2 is wild).
// They're played two ways: the four-player tournaments on the Games for Girls app, and as money makers on the cruises.

/// A poker card. rank 2…14 (ace high), 0 = joker; suit 0 ♣, 1 ♦, 2 ♥, 3 ♠.
struct PkCard: Hashable, Identifiable {
    let rank: Int
    let suit: Int

    /// Jokers are 52…55, one per suit.
    var id: Int { rank == 0 ? 52 + suit : (rank - 2) * 4 + suit }
    var isJoker: Bool { rank == 0 }

    var rankText: String {
        switch rank {
        case 14: "A"
        case 13: "K"
        case 12: "Q"
        case 11: "J"
        case 0: "★"
        default: "\(rank)"
        }
    }
    var text: String { isJoker ? "Joker" : rankText + ["♣", "♦", "♥", "♠"][suit] }

    /// The same card for the shared card face (which counts the ace as 1).
    var face: PCard { PCard(rank: rank == 14 ? 1 : rank, suit: suit) }

    /// A shuffled 52-card deck plus up to two jokers (spades and hearts).
    static func deck(jokers: Int) -> [PkCard] {
        var cards = (0..<4).flatMap { s in (2...14).map { PkCard(rank: $0, suit: s) } }
        cards += [3, 2].prefix(max(0, min(2, jokers))).map { PkCard(rank: 0, suit: $0) }
        return cards.shuffled()
    }
}

/// The twelve poker games.
enum PokerVariant: String, CaseIterable, Codable, Identifiable {
    case texas, pineapple, omaha, draw
    case jokerTexas, jokerOmaha, jokerDraw, jokerPineapple
    case deucesTexas, deucesOmaha, deucesDraw, deucesPineapple

    var id: String { rawValue }

    /// The four games on the Games for Girls app's tournaments.
    static let tournamentGames: [PokerVariant] = [.texas, .omaha, .pineapple, .draw]

    var name: String {
        switch self {
        case .texas: "Texas Hold'em"
        case .pineapple: "Pineapple Hold'em"
        case .omaha: "Omaha Hold'em"
        case .draw: "Five Card Draw"
        case .jokerTexas: "Joker Texas Hold'em"
        case .jokerOmaha: "Joker Omaha"
        case .jokerDraw: "Joker Five Card Draw"
        case .jokerPineapple: "Joker Pineapple"
        case .deucesTexas: "Deuces Wild Texas Hold'em"
        case .deucesOmaha: "Deuces Wild Omaha"
        case .deucesDraw: "Deuces Wild Five Card Draw"
        case .deucesPineapple: "Deuces Wild Pineapple"
        }
    }

    var icon: String {
        switch self {
        case .texas: "suit.spade.fill"
        case .pineapple: "3.square.fill"
        case .omaha: "suit.club.fill"
        case .draw: "arrow.triangle.2.circlepath"
        case .jokerTexas: "star.fill"
        case .jokerOmaha: "star.circle.fill"
        case .jokerDraw: "star.square.fill"
        case .jokerPineapple: "star.leadinghalf.filled"
        case .deucesTexas: "2.square.fill"
        case .deucesOmaha: "2.circle"
        case .deucesDraw: "2.circle.fill"
        case .deucesPineapple: "2.square"
        }
    }

    private var basic: String {
        if omaha { return "Four hole cards – use exactly two with three from the board." }
        if pineapple { return "Three hole cards – throw one away before the betting, then play Texas Hold'em." }
        if draw { return "Five cards each, a round of betting, draw up to three, then bet again." }
        return "Two hole cards and five on the board – make the best five-card hand."
    }

    var blurb: String {
        let wild = hasJokers ? " Two wild jokers are in the deck." : deuces ? " Every 2 is wild." : ""
        return basic + wild + " No-limit, $50 buy-in."
    }

    var hasJokers: Bool { self == .jokerTexas || self == .jokerOmaha || self == .jokerDraw || self == .jokerPineapple }
    var deuces: Bool { self == .deucesTexas || self == .deucesOmaha || self == .deucesDraw || self == .deucesPineapple }
    var omaha: Bool { self == .omaha || self == .jokerOmaha || self == .deucesOmaha }
    var pineapple: Bool { self == .pineapple || self == .jokerPineapple || self == .deucesPineapple }
    var draw: Bool { self == .draw || self == .jokerDraw || self == .deucesDraw }
    var jokerCount: Int { hasJokers ? 2 : 0 }
}

// MARK: - Hand evaluation

enum PkEval {
    static let categoryNames = ["High Card", "Pair", "Two Pair", "Three of a Kind", "Straight",
                                "Flush", "Full House", "Four of a Kind", "Straight Flush", "Five of a Kind"]

    /// A comparable score for exactly five cards (bigger wins). Jokers are wild: each becomes whatever card helps most,
    /// and five of a kind beats a straight flush.
    static func score5(_ c: [PkCard]) -> Int {
        if c.contains(where: \.isJoker) { return wildScore5(c) }
        var counts = [Int](repeating: 0, count: 15)
        for card in c { counts[card.rank] += 1 }
        let flush = c.allSatisfy { $0.suit == c[0].suit }
        let order = (2...14).filter { counts[$0] > 0 }.sorted {
            counts[$0] != counts[$1] ? counts[$0] > counts[$1] : $0 > $1
        }
        var straightHigh = 0
        if order.count == 5 {
            let hi = order.max()!, lo = order.min()!
            if hi - lo == 4 { straightHigh = hi }
            if Set(order) == [14, 2, 3, 4, 5] { straightHigh = 5 }
        }
        let category: Int
        var tiebreak = order
        if straightHigh > 0 && flush { category = 8; tiebreak = [straightHigh] }
        else if counts[order[0]] == 4 { category = 7 }
        else if counts[order[0]] == 3 && order.count == 2 { category = 6 }
        else if flush { category = 5 }
        else if straightHigh > 0 { category = 4; tiebreak = [straightHigh] }
        else if counts[order[0]] == 3 { category = 3 }
        else if counts[order[0]] == 2 && order.count == 3 { category = 2 }
        else if counts[order[0]] == 2 { category = 1 }
        else { category = 0 }
        var s = category
        for i in 0..<5 { s = s * 15 + (i < tiebreak.count ? tiebreak[i] : 0) }
        return s
    }

    /// Five cards with at least one wild joker: tries the best way to make sets, a flush and a straight, and keeps the best.
    private static func wildScore5(_ c: [PkCard]) -> Int {
        let nat = c.filter { !$0.isJoker }
        let w = c.count - nat.count
        var counts = [Int](repeating: 0, count: 15)
        for card in nat { counts[card.rank] += 1 }
        let maxCount = counts.max() ?? 0

        if maxCount + w >= 5 {
            let r = nat.first?.rank ?? 14
            return ((((9 * 15 + r) * 15) * 15) * 15) * 15
        }

        var best = 0
        func fill(_ r: Int, _ hand: [PkCard], preferring suit: Int? = nil) -> PkCard {
            let used = Set(hand.filter { $0.rank == r }.map(\.suit))
            if let suit, !used.contains(suit) { return PkCard(rank: r, suit: suit) }
            return PkCard(rank: r, suit: (0..<4).first { !used.contains($0) } ?? 3)
        }

        if let top = (2...14).filter({ counts[$0] == maxCount && maxCount > 0 }).max() {
            var hand = nat
            var left = w
            while left > 0 && hand.filter({ $0.rank == top }).count < 4 {
                hand.append(fill(top, hand)); left -= 1
            }
            var r = 14
            while left > 0 && r >= 2 {
                if hand.filter({ $0.rank == r }).count < 4 && r != top { hand.append(fill(r, hand)); left -= 1 } else { r -= 1 }
            }
            best = max(best, score5(hand))
        }

        let suits = Set(nat.map(\.suit))
        if suits.count <= 1 {
            let suit = suits.first ?? 3
            var hand = nat
            for r in stride(from: 14, through: 2, by: -1) where hand.count < 5 && !hand.contains(where: { $0.rank == r }) {
                hand.append(PkCard(rank: r, suit: suit))
            }
            best = max(best, score5(hand))
        }

        let ranks = nat.map(\.rank)
        if Set(ranks).count == ranks.count {
            let flushSuit = suits.count <= 1 ? (suits.first ?? 3) : nil
            for high in stride(from: 14, through: 5, by: -1) {
                let window = high == 5 ? [14, 2, 3, 4, 5] : Array((high - 4)...high)
                guard ranks.allSatisfy(window.contains) else { continue }
                var hand = nat
                for r in window where !ranks.contains(r) { hand.append(fill(r, hand, preferring: flushSuit)) }
                best = max(best, score5(hand))
                break
            }
        }
        return best
    }

    /// The best five-card score out of up to seven cards.
    static func best(_ cards: [PkCard]) -> Int {
        let n = cards.count
        guard n >= 5 else { return 0 }
        var top = 0
        func pick(_ start: Int, _ chosen: inout [PkCard]) {
            if chosen.count == 5 { top = max(top, score5(chosen)); return }
            guard start < n, n - start >= 5 - chosen.count else { return }
            for i in start..<n {
                chosen.append(cards[i])
                pick(i + 1, &chosen)
                chosen.removeLast()
            }
        }
        var chosen: [PkCard] = []
        pick(0, &chosen)
        return top
    }

    /// Omaha: the best hand using exactly two hole cards and three board cards.
    static func bestOmaha(_ hole: [PkCard], _ board: [PkCard]) -> Int {
        guard hole.count >= 2, board.count >= 3 else { return 0 }
        var top = 0
        for a in 0..<hole.count { for b in (a + 1)..<hole.count {
            for i in 0..<board.count { for j in (i + 1)..<board.count { for k in (j + 1)..<board.count {
                top = max(top, score5([hole[a], hole[b], board[i], board[j], board[k]]))
            } } }
        } }
        return top
    }

    static func name(of score: Int) -> String {
        categoryNames[min(categoryNames.count - 1, score / 759375)]   // 15^5
    }
}

// MARK: - The table

/// A no-limit poker table. In a tournament everyone starts with the same chips, the blinds go up, and you play
/// until you're knocked out or have every chip. In a cash game (the cruises) everyone buys in for $50; a passenger
/// who goes broke or doubles up to $100 leaves, and whatever the passengers lose is the ship's profit.
@Observable final class PokerTable {
    enum Mode { case tournament, cashGame }

    struct Player: Identifiable {
        let id: Int
        var name: String
        var look: Look
        /// Drawn as a girl (everyone but the boys before the ship arrives).
        var girl: Bool
        var isHuman: Bool
        /// A cruise passenger – what she loses is the ship's profit.
        var isGuest = false
        var stack: Int
        var hole: [PkCard] = []
        var folded = false
        var allIn = false
        var bet = 0
        var put = 0
        /// Knocked out of the tournament, or left the cash game.
        var out = false
        var note = ""
        var showCards = false
        /// 0…1: how often she bets and bluffs.
        var aggression = Double.random(in: 0.25...0.8)
        /// Tournament finishing place (1 = first).
        var place: Int? = nil
        /// Cash game: what she walked away with.
        var cashedOut: Int? = nil
    }

    enum Action { case fold, check, call, raise(to: Int) }

    static let buyIn = 50
    static let goal = 100
    static let tournamentStack = 1000
    /// Cash games end after this many hands.
    static let lastHand = 40
    /// Tournament blinds go up every few hands.
    static let blindLevels: [(Int, Int)] = [(10, 20), (20, 40), (30, 60), (50, 100), (75, 150), (100, 200), (150, 300), (250, 500), (400, 800), (600, 1200)]
    static let handsPerLevel = 7

    let variant: PokerVariant
    let mode: Mode
    var players: [Player]
    var board: [PkCard] = []
    var dealer = 0
    var turn: Int?
    var currentBet = 0
    var lastRaise = 2
    var smallBlind = 1
    var bigBlind = 2
    var message = "Shuffle up and deal!"
    var banner: String?
    var handNumber = 0
    var winners: Set<Int> = []
    var finished = false
    /// Draw and Pineapple: the cards you've picked to throw away.
    var discards: Set<Int> = []

    var onFinished: (() -> Void)?

    private var deck: [PkCard] = []
    private var humanCont: CheckedContinuation<Action, Never>?
    private var drawCont: CheckedContinuation<Void, Never>?
    private var stopped = false
    private let looseness = 0.3

    init(variant: PokerVariant, mode: Mode, players: [Player]) {
        self.variant = variant
        self.mode = mode
        self.players = players
        dealer = Int.random(in: 0..<players.count)
        if mode == .tournament {
            smallBlind = Self.blindLevels[0].0
            bigBlind = Self.blindLevels[0].1
        }
        lastRaise = bigBlind
    }

    var pot: Int { players.reduce(0) { $0 + $1.put } }
    var human: Player { players[0] }
    var humanToAct: Bool { turn == 0 && humanCont != nil }
    var humanToDraw: Bool { drawCont != nil }
    var watching: Bool { human.out || (human.stack == 0 && human.hole.isEmpty) }
    var omaha: Bool { variant.omaha }
    var draw: Bool { variant.draw }
    var pineapple: Bool { variant.pineapple }
    var jokers: Bool { variant.hasJokers }
    var deuces: Bool { variant.deuces }

    /// A wild deuce, marked WILD on the board and in your hand.
    func isWild(_ c: PkCard) -> Bool { c.isJoker || (deuces && c.rank == 2) }

    /// What the passengers lost to the house (negative when they won).
    var houseNet: Int {
        players.filter(\.isGuest).reduce(0) { $0 + Self.buyIn - ($1.cashedOut ?? $1.stack) }
    }

    /// Tournament: the human's finishing place once she's out or has won.
    var humanPlace: Int? { human.place }

    /// What you're holding right now, in words ("Pair of 8s", "Flush"…).
    var humanHandText: String? {
        let hole = human.hole
        guard hole.count >= 2 else { return nil }
        if draw { return hole.count == 5 ? PkEval.name(of: PkEval.score5(wildDeuces(hole))) : nil }
        if board.count >= 3 && hole.count <= 4 && !(pineapple && hole.count == 3) { return PkEval.name(of: score(hole, board)) }
        let wilds = hole.filter(isWild)
        if !wilds.isEmpty {
            let rest = hole.filter { !isWild($0) }.sorted { $0.rank > $1.rank }.map(\.rankText)
            let kind = jokers ? "joker" : "deuce"
            return (wilds.count == 1 ? "Wild \(kind)" : "\(wilds.count) wild \(kind)s") + (rest.isEmpty ? "" : " + " + rest.joined(separator: "-"))
        }
        let sorted = hole.sorted { $0.rank > $1.rank }
        if hole.count > 2 {
            let pair = Dictionary(grouping: sorted, by: \.rank).filter { $0.value.count >= 2 }.keys.max()
            return sorted.map(\.rankText).joined(separator: "-")
                + (pair.map { r in " · pair of \(sorted.first { $0.rank == r }!.rankText)s" } ?? "")
        }
        if hole[0].rank == hole[1].rank { return "Pair of \(hole[0].rankText)s" }
        return "\(sorted[0].rankText)-\(sorted[1].rankText)" + (hole[0].suit == hole[1].suit ? " suited" : "")
    }

    /// Deuces wild: each 2 plays as a joker (the evaluator's wild card), keeping its suit so the hand stays distinct.
    private func wildDeuces(_ cards: [PkCard]) -> [PkCard] {
        deuces ? cards.map { $0.rank == 2 ? PkCard(rank: 0, suit: $0.suit) : $0 } : cards
    }

    private func score(_ hole: [PkCard], _ board: [PkCard]) -> Int {
        let h = wildDeuces(hole), b = wildDeuces(board)
        if draw { return PkEval.score5(h) }
        return omaha ? PkEval.bestOmaha(h, b) : PkEval.best(h + b)
    }

    // MARK: Flow

    func run() async {
        try? await Task.sleep(for: .seconds(0.8))
        while !stopped && !Task.isCancelled {
            if isOver() { break }
            if mode == .tournament { raiseBlinds() }
            let before = players.map(\.stack)
            if draw { await playDrawHand() } else { await playHand() }
            if stopped { break }
            await afterHand(stacksBefore: before)
        }
        turn = nil
        finished = true
        try? await Task.sleep(for: .seconds(1.2))
        if !stopped { onFinished?() }
    }

    /// Ends the game early (leaving the table).
    func stop() {
        stopped = true
        if let c = drawCont { drawCont = nil; c.resume() }
        if let c = humanCont { humanCont = nil; c.resume(returning: .fold) }
        if mode == .tournament, human.place == nil {
            players[0].place = players.filter { !$0.out }.count
            players[0].out = true
        }
    }

    private func isOver() -> Bool {
        let live = players.indices.filter { !players[$0].out && players[$0].stack > 0 }
        switch mode {
        case .tournament:
            return human.out || live.count < 2
        case .cashGame:
            if live.count < 2 { return true }
            if handNumber >= Self.lastHand {
                message = "Last hand! The table closes."
                return true
            }
            let anyGuests = players.contains(where: \.isGuest)
            if anyGuests && !players.contains(where: { $0.isGuest && !$0.out }) { return true }
            return false
        }
    }

    private func raiseBlinds() {
        let level = min(Self.blindLevels.count - 1, handNumber / Self.handsPerLevel)
        let (sb, bb) = Self.blindLevels[level]
        if bb != bigBlind {
            smallBlind = sb
            bigBlind = bb
            banner = "Blinds go up to \(sb)/\(bb)!"
        }
    }

    /// Speeds the whole table up (1 = normal).
    var pace = 1.0

    private func wait(_ s: Double) async {
        let speed = (watching ? 3.0 : 1.0) * pace
        try? await Task.sleep(for: .seconds(s / speed))
    }

    private func next(after i: Int, where ok: (Player) -> Bool) -> Int {
        var j = i
        for _ in 0..<players.count {
            j = (j + 1) % players.count
            if ok(players[j]) { return j }
        }
        return i
    }

    private var inHand: [Int] { players.indices.filter { !players[$0].folded } }
    private var canAct: [Int] { players.indices.filter { !players[$0].folded && !players[$0].allIn } }

    private func resetForHand() {
        handNumber += 1
        board = []
        winners = []
        discards = []
        deck = PkCard.deck(jokers: variant.jokerCount)
        for i in players.indices {
            players[i].hole = []
            players[i].folded = players[i].out || players[i].stack <= 0
            players[i].allIn = false
            players[i].bet = 0
            players[i].put = 0
            players[i].note = ""
            players[i].showCards = false
        }
    }

    /// Button and blinds; returns the big blind's seat.
    private func postBlinds() -> Int {
        let live: (Player) -> Bool = { !$0.folded }
        dealer = next(after: dealer, where: live)
        let headsUp = inHand.count == 2
        let sb = headsUp ? dealer : next(after: dealer, where: live)
        let bb = next(after: sb, where: live)
        post(sb, smallBlind, "Small blind")
        post(bb, bigBlind, "Big blind")
        currentBet = bigBlind
        lastRaise = bigBlind
        return bb
    }

    private func deal(_ count: Int, pause: Double) async {
        for _ in 0..<count {
            for i in inHand {
                players[i].hole.append(deck.removeFirst())
                Sound.shared.play(.flip)
                await wait(pause)
            }
        }
    }

    private func playHand() async {
        resetForHand()
        let live: (Player) -> Bool = { !$0.folded }
        let bb = postBlinds()
        message = "Hand \(handNumber). \(players[dealer].name) has the button."
        await deal(omaha ? 4 : pineapple ? 3 : 2, pause: 0.1)
        if pineapple { await pineappleDiscards() }
        if stopped { return }
        await bettingRound(first: next(after: bb, where: live))

        for (street, count) in [("Flop", 3), ("Turn", 1), ("River", 1)] {
            if inHand.count <= 1 || stopped { break }
            for i in players.indices { players[i].bet = 0 }
            currentBet = 0
            lastRaise = bigBlind
            await wait(0.7)
            board += deck.prefix(count)
            deck.removeFirst(count)
            Sound.shared.play(.flip)
            message = "The \(street.lowercased()): " + board.suffix(count).map(\.text).joined(separator: " ")
            if canAct.count >= 2 {
                for i in players.indices where !players[i].folded && !players[i].allIn { players[i].note = "" }
                await bettingRound(first: next(after: dealer, where: live))
            } else {
                for i in inHand { players[i].showCards = true }
                await wait(1.2)
            }
        }
        await showdown()
    }

    private func post(_ i: Int, _ amount: Int, _ label: String) {
        let a = min(amount, players[i].stack)
        players[i].stack -= a
        players[i].bet += a
        players[i].put += a
        players[i].note = label
        if players[i].stack == 0 { players[i].allIn = true }
    }

    private func bettingRound(first: Int) async {
        var needs = Set(canAct)
        var i = first
        while !needs.isEmpty && inHand.count > 1 && !stopped {
            if !needs.contains(i) {
                i = (i + 1) % players.count
                continue
            }
            if canAct.count == 1 && players[i].bet >= currentBet { break }
            turn = i
            let action: Action
            if players[i].isHuman {
                message = players[i].bet < currentBet ? "Your turn – \(currentBet - players[i].bet) to call." : "Your turn."
                action = await withCheckedContinuation { humanCont = $0 }
            } else {
                await wait(0.8)
                action = decide(i)
            }
            if stopped { break }
            if apply(action, i) {
                needs = Set(canAct.filter { $0 != i })
            } else {
                needs.remove(i)
            }
            i = (i + 1) % players.count
        }
        turn = nil
    }

    /// Applies an action; returns true when it was a raise that reopens the betting.
    @discardableResult
    private func apply(_ action: Action, _ i: Int) -> Bool {
        let toCall = currentBet - players[i].bet
        switch action {
        case .fold:
            players[i].folded = true
            players[i].note = "Fold"
            return false
        case .check where toCall <= 0:
            players[i].note = "Check"
            Sound.shared.play(.click)
            return false
        case .check, .call:
            let a = min(toCall, players[i].stack)
            move(i, a)
            players[i].note = players[i].allIn ? "All in \(players[i].bet)" : (a == 0 ? "Check" : "Call \(a)")
            if a > 0 { Sound.shared.play(.chip) }
            return false
        case .raise(let to):
            let cap = players[i].bet + players[i].stack
            let target = min(cap, max(to, currentBet + lastRaise))
            if target <= currentBet { return apply(.call, i) }
            move(i, target - players[i].bet)
            if target - currentBet >= lastRaise { lastRaise = target - currentBet }
            let wasOpen = currentBet == 0
            currentBet = target
            players[i].note = players[i].allIn ? "All in \(target)" : (wasOpen ? "Bet \(target)" : "Raise to \(target)")
            Sound.shared.play(.chip)
            return true
        }
    }

    private func move(_ i: Int, _ a: Int) {
        players[i].stack -= a
        players[i].bet += a
        players[i].put += a
        if players[i].stack == 0 { players[i].allIn = true }
    }

    func act(_ action: Action) {
        guard let c = humanCont else { return }
        humanCont = nil
        c.resume(returning: action)
    }

    /// The smallest legal raise for you, and the most you can bet.
    var minRaiseTo: Int { min(human.bet + human.stack, currentBet + max(lastRaise, bigBlind)) }
    var maxRaiseTo: Int { human.bet + human.stack }

    // MARK: Draws and discards

    func toggleDiscard(_ card: PkCard) {
        guard humanToDraw else { return }
        if pineapple {
            discards = discards.contains(card.id) ? [] : [card.id]
            return
        }
        if discards.contains(card.id) {
            discards.remove(card.id)
        } else if discards.count < 3 {
            discards.insert(card.id)
        } else if discards.count == 3, let kept = human.hole.first(where: { !discards.contains($0.id) && $0.id != card.id }),
                  kept.rank == 14 || isWild(kept) {
            // A fourth card only when the one you keep is an ace (or wild).
            discards.insert(card.id)
        }
    }

    func confirmDraw() {
        guard let c = drawCont, !pineapple || discards.count == 1 else { return }
        drawCont = nil
        c.resume()
    }

    /// Pineapple: everyone still in throws away one of her three hole cards, starting left of the button.
    private func pineappleDiscards() async {
        discards = []
        var i = dealer
        for _ in players.indices {
            i = (i + 1) % players.count
            guard !players[i].folded, players[i].hole.count == 3 else { continue }
            turn = i
            let toss: Int
            if players[i].isHuman {
                discards = []
                message = "Pineapple! Tap one card to throw away."
                await withCheckedContinuation { drawCont = $0 }
                let natural = players[i].hole.filter { !isWild($0) }
                toss = discards.first ?? (natural.isEmpty ? players[i].hole : natural).min { $0.rank < $1.rank }!.id
                discards = []
            } else {
                await wait(0.4)
                toss = pineappleToss(players[i].hole)
            }
            players[i].hole.removeAll { $0.id == toss }
            players[i].note = "Throws one away"
            Sound.shared.play(.flip)
        }
        turn = nil
        message = "Hand \(handNumber). Two cards each – let's bet!"
    }

    /// Keep whichever two of the three cards play best heads-up.
    private func pineappleToss(_ hole: [PkCard]) -> Int {
        hole.max { a, b in
            equity(hole.filter { $0.id != a.id }, [], opponents: 1, trials: 70)
                < equity(hole.filter { $0.id != b.id }, [], opponents: 1, trials: 70)
        }!.id
    }

    private func playDrawHand() async {
        resetForHand()
        let live: (Player) -> Bool = { !$0.folded }
        let bb = postBlinds()
        message = "Hand \(handNumber). \(players[dealer].name) has the button. Five cards each."
        await deal(5, pause: 0.07)
        await bettingRound(first: next(after: bb, where: live))

        if inHand.count > 1 && !stopped {
            for i in players.indices { players[i].bet = 0 }
            currentBet = 0
            lastRaise = bigBlind
            await wait(0.6)
            var i = dealer
            for _ in players.indices {
                i = (i + 1) % players.count
                guard !players[i].folded, !stopped else { continue }
                turn = i
                let toss: Set<Int>
                if players[i].isHuman {
                    discards = []
                    let extra = jokers ? " or a joker" : deuces ? " or a wild deuce" : ""
                    message = "The draw! Tap up to three cards to throw away (four if you keep an ace\(extra))."
                    await withCheckedContinuation { drawCont = $0 }
                    toss = discards
                    discards = []
                } else {
                    message = "\(players[i].name) is drawing…"
                    await wait(0.7)
                    // Deuces wild: treat each 2 as a joker, then toss the real cards that match.
                    let picked = Self.drawChoice(wildDeuces(players[i].hole))
                    toss = Set(picked.map { (deuces && $0.isJoker ? PkCard(rank: 2, suit: $0.suit) : $0).id })
                }
                for k in players[i].hole.indices where toss.contains(players[i].hole[k].id) {
                    players[i].hole[k] = deck.removeFirst()
                }
                players[i].note = toss.isEmpty ? "Stands pat" : "Draws \(toss.count)"
                message = "\(players[i].name) \(toss.isEmpty ? "stands pat" : "draws \(toss.count)")."
                Sound.shared.play(.flip)
                await wait(0.5)
            }
            turn = nil
            if canAct.count >= 2 {
                for k in players.indices where !players[k].folded && !players[k].allIn { players[k].note = "" }
                await bettingRound(first: next(after: dealer, where: live))
            } else {
                await wait(0.8)
            }
        }
        await showdown()
    }

    /// Computer players keep anything made, four to a flush or straight, or their two highest cards.
    static func drawChoice(_ hole: [PkCard]) -> [PkCard] {
        if hole.contains(where: \.isJoker) {
            let category = PkEval.score5(hole) / 759375
            if category >= 4 { return [] }
            let nat = hole.filter { !$0.isJoker }
            let counts = Dictionary(grouping: nat, by: \.rank).mapValues(\.count)
            if counts.values.contains(where: { $0 >= 2 }) { return nat.filter { counts[$0.rank] == 1 } }
            return Array(nat.sorted { $0.rank > $1.rank }.dropFirst())
        }
        let category = PkEval.score5(hole) / 759375
        if category >= 4 { return [] }
        let counts = Dictionary(grouping: hole, by: \.rank).mapValues(\.count)
        if category >= 1 { return hole.filter { counts[$0.rank] == 1 } }
        if let four = Dictionary(grouping: hole, by: \.suit).values.first(where: { $0.count == 4 }) {
            return hole.filter { c in !four.contains(c) }
        }
        let ranks = hole.map(\.rank).sorted()
        for skip in ranks.indices {
            var rest = ranks
            rest.remove(at: skip)
            if rest.last! - rest.first! == 3 { return [hole.first { $0.rank == ranks[skip] }!] }
        }
        return Array(hole.sorted { $0.rank > $1.rank }.suffix(3))
    }

    // MARK: Showdown

    private func showdown() async {
        turn = nil
        guard !stopped else { return }
        let contenders = inHand
        if contenders.count == 1 {
            let w = contenders[0]
            let amount = pot
            players[w].stack += amount
            winners = [w]
            message = "\(players[w].name) wins \(amount)."
            Sound.shared.play(.coin)
        } else {
            for i in contenders { players[i].showCards = true }
            var score: [Int: Int] = [:]
            for i in contenders { score[i] = self.score(players[i].hole, board) }
            let levels = Array(Set(contenders.map { players[$0].put })).sorted()
            var prev = 0
            var paid = 0
            var lines: [String] = []
            var lastWinners: [Int] = []
            for level in levels {
                let part = players.reduce(0) { $0 + min($1.put, level) - min($1.put, prev) }
                let eligible = contenders.filter { players[$0].put >= level }
                let best = eligible.map { score[$0]! }.max()!
                let w = eligible.filter { score[$0] == best }
                distribute(part, to: w)
                paid += part
                lastWinners = w
                if part > 0 {
                    lines.append(w.map { players[$0].name }.joined(separator: " & ") + " win\(w.count == 1 ? "s" : "") \(part) with \(PkEval.name(of: best))")
                }
                prev = level
            }
            let leftover = pot - paid
            if leftover > 0 { distribute(leftover, to: lastWinners) }
            winners = Set(lastWinners)
            message = lines.joined(separator: " · ")
            Sound.shared.play(.coin)
        }
        await wait(contenders.count == 1 ? 1.6 : 3.4)
        for i in players.indices { players[i].put = 0 }
    }

    private func distribute(_ amount: Int, to w: [Int]) {
        guard !w.isEmpty else { return }
        let share = amount / w.count
        for i in w { players[i].stack += share }
        players[w[0]].stack += amount - share * w.count
    }

    /// Knock-outs (tournament) or departures (cash game) after each hand.
    private func afterHand(stacksBefore: [Int]) async {
        switch mode {
        case .tournament:
            let busted = players.indices.filter { !players[$0].out && players[$0].stack == 0 }
            guard !busted.isEmpty else { return }
            let alive = players.filter { !$0.out && $0.stack > 0 }.count
            // Whoever started the hand with fewer chips finishes lower.
            for (k, i) in busted.sorted(by: { stacksBefore[$0] < stacksBefore[$1] }).enumerated() {
                players[i].out = true
                players[i].place = alive + busted.count - k
                players[i].hole = []
            }
            let names = busted.map { players[$0].isHuman ? "You're" : "\(players[$0].name) is" }
            banner = names.joined(separator: " and ") + " out of the tournament!"
            if alive == 1, let w = players.indices.first(where: { !players[$0].out }) {
                players[w].place = 1
                banner = players[w].isHuman ? "You won the tournament!" : "\(players[w].name) wins the tournament!"
            }
            Sound.shared.play(human.place == 1 ? .win : .click)
            await wait(2)
        case .cashGame:
            for i in players.indices where players[i].isGuest && !players[i].out {
                if players[i].stack == 0 {
                    leave(i, "is out of money and leaves the table")
                } else if players[i].stack >= Self.goal {
                    leave(i, "doubled her money and cashes out")
                }
            }
            if human.stack == 0 && !human.hole.isEmpty {
                players[0].hole = []
                banner = "You're out of chips – sit back and watch the rest of the game."
                await wait(2)
            }
        }
    }

    private func leave(_ i: Int, _ reason: String) {
        players[i].out = true
        players[i].folded = true
        players[i].cashedOut = players[i].stack
        banner = "\(players[i].name) \(reason)" + (players[i].stack > 0 ? " with $\(players[i].stack)." : ".")
    }

    // MARK: Computer players

    private func decide(_ i: Int) -> Action {
        let s = players[i]
        let toCall = currentBet - s.bet
        let opponents = max(1, inHand.count - 1)
        let eq = equity(s.hole, board, opponents: opponents)
        let potNow = pot
        let odds = toCall > 0 ? Double(toCall) / Double(potNow + toCall) : 0
        let r = Double.random(in: 0..<1)
        let aggro = s.aggression

        if eq > 0.82 - 0.1 * aggro && r < 0.35 + 0.3 * aggro {
            // Shoving is rarer in tournaments, so they last more than a few hands.
            if r < (mode == .tournament ? 0.04 : 0.12) { return .raise(to: s.bet + s.stack) }
            let size = Double(max(potNow, bigBlind * 2)) * Double.random(in: 0.5...1.0)
            return .raise(to: currentBet + max(lastRaise, Int(size)))
        }
        if eq > 0.6 - 0.1 * aggro && r < 0.25 + 0.35 * aggro {
            let size = Double(max(potNow, bigBlind * 2)) * Double.random(in: 0.4...0.75)
            return .raise(to: currentBet + max(lastRaise, Int(size)))
        }
        if toCall == 0 {
            if r < 0.08 + 0.12 * aggro {
                return .raise(to: max(bigBlind, Int(Double(potNow) * 0.5)))
            }
            return .check
        }
        if eq + 0.04 + looseness * 0.08 >= odds { return .call }
        if toCall <= bigBlind * 2 && r < 0.35 + looseness * 0.3 { return .call }
        return .fold
    }

    /// Monte Carlo chance of winning against `opponents` random hands.
    private func equity(_ hole: [PkCard], _ board: [PkCard], opponents: Int, trials: Int = 200) -> Double {
        let trials = omaha ? trials / 2 : trials
        let n = hole.count
        let known = Set(hole.map(\.id) + board.map(\.id))
        let rest = PkCard.deck(jokers: variant.jokerCount).filter { !known.contains($0.id) }
        var won = 0.0
        for _ in 0..<trials {
            var pool = rest.shuffled()
            var b = board
            if !draw { while b.count < 5 { b.append(pool.removeLast()) } }
            let mine = score(hole, b)
            var beaten = false
            var ties = 1
            for _ in 0..<opponents {
                let theirs = score((0..<n).map { _ in pool.removeLast() }, b)
                if theirs > mine { beaten = true; break }
                if theirs == mine { ties += 1 }
            }
            if !beaten { won += 1 / Double(ties) }
        }
        return won / Double(trials)
    }
}
