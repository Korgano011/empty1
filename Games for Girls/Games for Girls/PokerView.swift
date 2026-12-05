import SwiftUI

/// A poker card face: the shared card design, with the Woman's portrait on jokers and WILD on wild cards.
struct PkCardView: View {
    var card: PkCard?
    var faceUp = true
    var wild = false
    var dim = false
    var w: CGFloat = 48

    var body: some View {
        Group {
            if let card, faceUp {
                if card.isJoker {
                    joker(card)
                } else {
                    CardView(card: card.face, w: w, highlight: wild, dim: dim)
                }
            } else if card != nil {
                CardView(card: nil, w: w, dim: dim)
            } else {
                RoundedRectangle(cornerRadius: w * 0.12)
                    .strokeBorder(.white.opacity(0.35), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    .frame(width: w, height: w * 1.4)
            }
        }
        .overlay(alignment: .bottom) {
            if wild && faceUp && card != nil {
                Text("WILD")
                    .font(.system(size: max(7, w * 0.18), weight: .black, design: .rounded))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 4)
                    .background(Capsule().fill(Color.yellow))
                    .offset(y: w * 0.12)
            }
        }
    }

    /// Two jokers: the Woman on pink (spades) and on purple (hearts).
    private func joker(_ card: PkCard) -> some View {
        let colors: [Color] = card.suit == 3 ? [Color(red: 1, green: 0.6, blue: 0.8), Palette.pink] : [Color(red: 0.75, green: 0.55, blue: 1), .purple]
        return ZStack {
            LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
            Canvas { ctx, size in drawBust(ctx, size: size, look: Cast.hostess, girl: true, mood: .happy) }
                .padding(.top, w * 0.1).padding(.bottom, w * 0.3)
            VStack {
                HStack {
                    Text("★"); Spacer(); Text("★")
                }
                .font(.system(size: w * 0.2, weight: .black))
                Spacer()
                Text("JOKER").font(.system(size: w * 0.18, weight: .black, design: .rounded)).minimumScaleFactor(0.5).lineLimit(1)
            }
            .foregroundStyle(.white)
            .padding(w * 0.06)
        }
        .frame(width: w, height: w * 1.4)
        .clipShape(RoundedRectangle(cornerRadius: w * 0.12))
        .overlay(RoundedRectangle(cornerRadius: w * 0.12).stroke(.white.opacity(0.8), lineWidth: 1.5))
        .opacity(dim ? 0.45 : 1)
    }
}

/// The poker table: everyone else along the top, the board on the felt, your cards and betting at the bottom.
struct PokerTableView: View {
    let table: PokerTable
    /// "$" for the cruise cash games; tournaments count chips.
    var money: Bool

    @State private var raiseTo = 0.0

    private var me: PokerTable.Player { table.human }
    private var toCall: Int { max(0, table.currentBet - me.bet) }

    var body: some View {
        VStack(spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                ForEach(table.players.dropFirst()) { p in seat(p) }
            }
            .padding(.horizontal, 8)

            felt
            if let banner = table.banner {
                Text(banner)
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Capsule().fill(Color.purple.opacity(0.85)))
                    .transition(.opacity)
                    .id(banner)
            }
            mySeat
            controls
                .padding(.horizontal)
                .padding(.bottom, 8)
        }
        .padding(.top, 6)
        .animation(.easeInOut(duration: 0.2), value: table.banner)
        .onChange(of: table.humanToAct) { _, acting in
            if acting { raiseTo = Double(table.minRaiseTo) }
        }
    }

    private func amount(_ n: Int) -> String { money ? "$\(n)" : "\(n)" }

    // MARK: seats

    private func seat(_ p: PokerTable.Player) -> some View {
        let isTurn = table.turn == p.id
        let winner = table.winners.contains(p.id)
        return VStack(spacing: 3) {
            ZStack(alignment: .topTrailing) {
                bust(p.look, girl: p.girl, size: 46)
                    .overlay(Circle().stroke(isTurn ? Color.yellow : winner ? Palette.green : Palette.pink.opacity(0.5), lineWidth: isTurn || winner ? 3 : 1.5))
                if table.dealer == p.id && !p.out {
                    Text("D").font(.system(size: 10, weight: .black)).foregroundStyle(.black)
                        .frame(width: 18, height: 18).background(Circle().fill(.white)).overlay(Circle().stroke(.black.opacity(0.3)))
                        .offset(x: 6, y: -4)
                }
            }
            Text(p.name).font(.caption.bold()).lineLimit(1).minimumScaleFactor(0.6)
            if p.out {
                Text(table.mode == .tournament ? placeText(p.place) : (p.cashedOut ?? 0) > 0 ? "left with $\(p.cashedOut!)" : "left the table")
                    .font(.caption2).foregroundStyle(.secondary)
            } else {
                Text(amount(p.stack)).font(.caption.monospacedDigit().bold()).foregroundStyle(Palette.pink)
                HStack(spacing: 2) {
                    ForEach(p.hole) { c in
                        PkCardView(card: c, faceUp: p.showCards, wild: table.isWild(c), dim: p.folded, w: p.hole.count > 4 ? 15 : p.hole.count > 2 ? 20 : 26)
                    }
                }
                .frame(minHeight: 24)
                Text(p.note.isEmpty ? " " : p.note)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .padding(.horizontal, 5).padding(.vertical, 1)
                    .background(Capsule().fill(p.note.isEmpty ? Color.clear : Color.white))
                    .lineLimit(1).minimumScaleFactor(0.6)
            }
        }
        .frame(maxWidth: 110)
        .opacity(p.out ? 0.45 : (p.folded ? 0.7 : 1))
    }

    private func placeText(_ place: Int?) -> String {
        guard let place else { return "out" }
        return ["", "1st place!", "2nd place", "3rd place", "4th place"][min(4, place)]
    }

    private func bust(_ look: Look, girl: Bool, size: CGFloat) -> some View {
        Canvas { ctx, sz in drawBust(ctx, size: sz, look: look, girl: girl, mood: .happy) }
            .frame(width: size, height: size)
            .background(Circle().fill(Color.white))
            .clipShape(Circle())
    }

    // MARK: felt

    private var felt: some View {
        VStack(spacing: 8) {
            Text(table.variant.name).font(.caption.bold()).foregroundStyle(.yellow)
            if !table.draw {
                HStack(spacing: 5) {
                    ForEach(0..<5, id: \.self) { i in
                        let c = i < table.board.count ? table.board[i] : nil
                        PkCardView(card: c, wild: c.map(table.isWild) ?? false, w: 44)
                    }
                }
            }
            Text("Pot \(amount(table.pot))").font(.headline.monospacedDigit()).foregroundStyle(.white)
            Text(table.message)
                .font(.caption.weight(.semibold)).foregroundStyle(.white)
                .multilineTextAlignment(.center).lineLimit(3)
                .frame(maxWidth: 420)
            if table.mode == .tournament {
                Text("Blinds \(table.smallBlind)/\(table.bigBlind)").font(.caption2).foregroundStyle(.white.opacity(0.75))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(Capsule().fill(RadialGradient(colors: [Color(red: 0.1, green: 0.55, blue: 0.3), Color(red: 0.04, green: 0.35, blue: 0.2)], center: .center, startRadius: 10, endRadius: 260)))
        .overlay(Capsule().stroke(Color(red: 0.45, green: 0.25, blue: 0.1), lineWidth: 8))
        .padding(.horizontal)
    }

    // MARK: you

    private var mySeat: some View {
        HStack(spacing: 10) {
            bust(me.look, girl: me.girl, size: 52)
                .overlay(Circle().stroke(table.turn == 0 ? Color.yellow : table.winners.contains(0) ? Palette.green : Palette.pink.opacity(0.5), lineWidth: 3))
            VStack(alignment: .leading, spacing: 2) {
                Text(me.name + (table.dealer == 0 ? "  Ⓓ" : "")).font(.headline)
                Text(amount(me.stack)).font(.subheadline.monospacedDigit().bold()).foregroundStyle(Palette.pink)
                if let t = table.humanHandText { Text(t).font(.caption).foregroundStyle(.secondary) }
                if !me.note.isEmpty { Text(me.note).font(.caption2.bold()) }
            }
            Spacer(minLength: 0)
            if !table.humanToDraw {
                HStack(spacing: 4) {
                    ForEach(me.hole) { c in
                        PkCardView(card: c, wild: table.isWild(c), dim: me.folded, w: me.hole.count > 2 ? 44 : 54)
                    }
                }
            }
        }
        .padding(.horizontal)
    }

    // MARK: controls

    @ViewBuilder private var controls: some View {
        if table.finished {
            Text("Game over!").font(.headline).foregroundStyle(Palette.pink).frame(minHeight: 44)
        } else if table.watching {
            Text(table.mode == .tournament ? "You're out of the tournament." : "You're out of chips – watching the rest of the game.")
                .font(.callout).foregroundStyle(.secondary).frame(minHeight: 44)
        } else if table.humanToDraw {
            VStack(spacing: 8) {
                HStack(spacing: 6) {
                    ForEach(me.hole) { card in
                        let out = table.discards.contains(card.id)
                        Button { table.toggleDiscard(card) } label: {
                            PkCardView(card: card, wild: table.isWild(card), w: 56)
                                .opacity(out ? 0.45 : 1)
                                .overlay(alignment: .top) {
                                    if out {
                                        Text("DISCARD").font(.system(size: 9, weight: .heavy, design: .rounded)).foregroundStyle(.white)
                                            .padding(.horizontal, 4).background(Capsule().fill(Palette.pink)).offset(y: -8)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                        .offset(y: out ? -8 : 0)
                    }
                }
                .animation(.easeOut(duration: 0.15), value: table.discards)
                if table.pineapple {
                    Button(table.discards.isEmpty ? "Pick one to throw away" : "Throw it away") { table.confirmDraw() }
                        .buttonStyle(.borderedProminent).tint(Palette.pink).controlSize(.large)
                        .disabled(table.discards.isEmpty)
                } else {
                    Button(table.discards.isEmpty ? "Stand pat" : "Draw \(table.discards.count)") { table.confirmDraw() }
                        .buttonStyle(.borderedProminent).tint(Palette.pink).controlSize(.large)
                }
            }
        } else if table.humanToAct {
            VStack(spacing: 8) {
                let maxTo = table.maxRaiseTo, minTo = table.minRaiseTo
                if maxTo > table.currentBet {
                    HStack {
                        Text("\(table.currentBet == 0 ? "Bet" : "Raise to") \(amount(Int(raiseTo)))")
                            .font(.subheadline.bold().monospacedDigit()).frame(width: 130, alignment: .leading)
                        if minTo < maxTo {
                            Slider(value: $raiseTo, in: Double(minTo)...Double(maxTo), step: 1).tint(Palette.pink)
                        } else {
                            Spacer()
                        }
                    }
                    HStack(spacing: 6) {
                        quick("Min") { raiseTo = Double(minTo) }
                        quick("½ Pot") { raiseTo = Double(clamp(table.currentBet + table.pot / 2)) }
                        quick("Pot") { raiseTo = Double(clamp(table.currentBet + table.pot + toCall)) }
                        quick("All in") { raiseTo = Double(maxTo) }
                    }
                }
                HStack(spacing: 8) {
                    Button("Fold") { table.act(.fold) }.buttonStyle(.bordered).controlSize(.large)
                    if toCall == 0 {
                        Button("Check") { table.act(.check) }.buttonStyle(.borderedProminent).tint(.blue).controlSize(.large)
                    } else {
                        Button(toCall >= me.stack ? "Call all in" : "Call \(amount(toCall))") { table.act(.call) }
                            .buttonStyle(.borderedProminent).tint(.blue).controlSize(.large)
                    }
                    if maxTo > table.currentBet {
                        Button(Int(raiseTo) >= maxTo ? "All in!" : (table.currentBet == 0 ? "Bet" : "Raise")) {
                            table.act(.raise(to: Int(raiseTo)))
                        }
                        .buttonStyle(.borderedProminent).tint(Palette.pink).controlSize(.large)
                    }
                }
            }
            .onAppear { raiseTo = Double(table.minRaiseTo) }
        } else {
            Text(table.turn.map { "\(table.players[$0].name) is thinking…" } ?? " ")
                .font(.callout).foregroundStyle(.secondary).frame(minHeight: 44)
        }
    }

    private func clamp(_ v: Int) -> Int { min(table.maxRaiseTo, max(table.minRaiseTo, v)) }

    private func quick(_ title: String, _ action: @escaping () -> Void) -> some View {
        Button(title, action: action).font(.caption.bold()).buttonStyle(.bordered).frame(maxWidth: .infinity)
    }
}

// MARK: - The cruise money makers

/// A poker game on the cruise: the girls and the passengers each buy in for $50.
struct PokerCruiseView: View {
    let table: PokerTable

    var body: some View {
        PokerTableView(table: table, money: true)
            .task { await table.run() }
    }

    /// Seats from the cruise: you first, then passengers (guests) and the other girls.
    static func makeTable(_ variant: PokerVariant, seats: [Seat], guests: Set<String>) -> PokerTable {
        let players = seats.enumerated().map { i, s in
            PokerTable.Player(id: i, name: s.name, look: s.look, girl: true, isHuman: s.human,
                              isGuest: !s.human && guests.contains(s.name), stack: PokerTable.buyIn)
        }
        return PokerTable(variant: variant, mode: .cashGame, players: players)
    }
}
