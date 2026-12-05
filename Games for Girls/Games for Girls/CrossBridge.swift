import SwiftUI

/// Cross Over the Bridge (1970) – 2 to 4 players pop the die and race four marbles each across the bridges to the
/// center island. The first player to get all four marbles onto the island wins.
///
/// The board: an outer track of 32 spaces and an inner track of 16, both travelled clockwise.
/// • Marbles enter the outer track at their owner's start space.
/// • Land exactly on a green bridge on the outer track and the marble crosses to the inner track.
/// • On the inner track, green bridges cross onto the center island; red bridges send the marble back out.
/// • No marble may land on a space another marble is on (and nobody is ever sent back to start).
/// • You must move a marble whenever a legal move exists – even if it takes you past a green bridge or
///   across a red one. If every move is blocked, you lose your turn.
struct CrossBridgeView: View {
    let seats: [Seat]
    let onFinish: (GameOutcome) -> Void

    enum Spot: Equatable { case home, outer(Int), inner(Int), island }
    enum Stage { case needPop, popping, choosing, moving, over }

    static let outerCount = 32
    static let innerCount = 16
    /// Outer-track green bridges: outer space i crosses to inner space i / 2.
    static let outerGreen: Set<Int> = [6, 14, 22, 30]
    /// Inner-track green bridges onto the center island.
    static let innerGreen: Set<Int> = [1, 5, 9, 13]
    /// Inner-track red bridges: inner space i sends the marble back to outer space i * 2.
    static let innerRed: Set<Int> = [4, 12]
    static let colors: [Color] = [Palette.pink, Palette.green, Color(red: 0.55, green: 0.4, blue: 0.95), Color(red: 1, green: 0.62, blue: 0.12)]
    static let colorNames = ["Pink", "Green", "Purple", "Orange"]

    @State private var marbles: [[Spot]]
    @State private var turn = 0
    @State private var stage: Stage = .needPop
    @State private var die = 1
    @State private var popped = false
    @State private var message = "Pop the die and move a marble clockwise. Get all four onto the center island to win!"
    @State private var log: [String] = []

    init(seats: [Seat], onFinish: @escaping (GameOutcome) -> Void) {
        self.seats = seats
        self.onFinish = onFinish
        _marbles = State(initialValue: Array(repeating: Array(repeating: Spot.home, count: 4), count: seats.count))
    }

    private var n: Int { seats.count }

    /// Each player's start space, spread evenly around the outer track.
    private func start(_ p: Int) -> Int { p * Self.outerCount / max(n, 1) }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                playerCards
                board
                    .aspectRatio(1, contentMode: .fit)
                    .frame(maxWidth: 430)
                    .padding(.horizontal)
                controls
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(Array(log.suffix(4).enumerated()), id: \.offset) { _, l in
                        Text(l).font(.caption).foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal)
            }
            .padding(.vertical, 6)
        }
        .onAppear {
            if !seats[turn].human { later(1.0) { pop() } }
        }
    }

    // MARK: Views

    private var playerCards: some View {
        HStack(spacing: 6) {
            ForEach(0..<n, id: \.self) { p in
                VStack(spacing: 2) {
                    Avatar(look: seats[p].look, size: 30)
                    Text(seats[p].name).font(.caption.bold()).lineLimit(1).minimumScaleFactor(0.7)
                    HStack(spacing: 2) {
                        ForEach(0..<4, id: \.self) { m in
                            Circle()
                                .fill(marbles[p][m] == .island ? Self.colors[p] : Self.colors[p].opacity(0.2))
                                .frame(width: 8, height: 8)
                        }
                    }
                    Text("\(marbles[p].filter { $0 == .island }.count)/4 on the island").font(.system(size: 9))
                }
                .padding(6)
                .frame(maxWidth: .infinity)
                .background(RoundedRectangle(cornerRadius: 10).fill(turn == p ? Self.colors[p].opacity(0.25) : .clear))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Self.colors[p].opacity(0.6), lineWidth: 1.5))
            }
        }
        .padding(.horizontal)
    }

    private var board: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let c = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let g = Geo(c: c, size: size)
            let movable = stage == .choosing && seats[turn].human ? legal(turn) : [:]
            ZStack {
                Canvas { ctx, _ in drawBoard(ctx, g) }
                ForEach(0..<n, id: \.self) { p in
                    ForEach(0..<4, id: \.self) { m in
                        let canMove = p == turn && movable[m] != nil
                        marble(Self.colors[p], size: g.marble, glow: canMove)
                            .position(point(marbles[p][m], p, m, g))
                            .onTapGesture {
                                if canMove, let path = movable[m] { move(turn, m, path) }
                            }
                    }
                }
            }
        }
    }

    private func marble(_ color: Color, size: CGFloat, glow: Bool) -> some View {
        Circle()
            .fill(RadialGradient(colors: [.white, color, color.opacity(0.85)], center: UnitPoint(x: 0.35, y: 0.3),
                                 startRadius: 0, endRadius: size * 0.7))
            .overlay(Circle().stroke(.black.opacity(0.3), lineWidth: 1))
            .overlay(Circle().stroke(Color.yellow, lineWidth: glow ? 3 : 0).padding(-3))
            .frame(width: size, height: size)
            .shadow(color: .black.opacity(0.3), radius: 1.5, y: 1)
            .contentShape(Circle().inset(by: -8))
    }

    @ViewBuilder private var controls: some View {
        VStack(spacing: 8) {
            Text(message).font(.callout).multilineTextAlignment(.center).padding(.horizontal)
            HStack(spacing: 18) {
                popOMatic
                    .onTapGesture { if seats[turn].human { pop() } }
                if stage == .needPop && seats[turn].human {
                    Button("Pop!") { pop() }
                        .buttonStyle(.borderedProminent).tint(Self.colors[turn]).controlSize(.large)
                } else if stage == .choosing && seats[turn].human {
                    Text("Tap a glowing marble").font(.headline).foregroundStyle(Self.colors[turn])
                } else if stage != .over {
                    Text("\(seats[turn].name)'s turn…").font(.callout).foregroundStyle(.secondary)
                }
            }
            Text("Green bridge: cross inward  •  Red bridge: back out  •  Exact landings only  •  No landing on a marble")
                .font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(.horizontal)
        }
    }

    /// The Pop-O-Matic bubble: the die rattles around under a clear dome.
    private var popOMatic: some View {
        ZStack {
            Circle().fill(Self.colors[turn].opacity(0.85)).frame(width: 82, height: 82)
            Circle()
                .fill(RadialGradient(colors: [.white.opacity(0.75), .white.opacity(0.15)], center: UnitPoint(x: 0.35, y: 0.3),
                                     startRadius: 0, endRadius: 40))
                .overlay(Circle().stroke(.white.opacity(0.9), lineWidth: 2))
                .frame(width: 66, height: 66)
            DieView(value: die, face: .white, pip: .black, size: 32)
                .rotationEffect(.degrees(popped ? 14 : -10))
                .offset(y: popped ? -6 : 2)
                .animation(.spring(response: 0.12, dampingFraction: 0.4), value: popped)
        }
    }

    // MARK: Board geometry and drawing

    private struct Geo {
        let c: CGPoint
        let size: CGFloat
        var outerR: CGFloat { size * 0.37 }
        var innerR: CGFloat { size * 0.235 }
        var islandR: CGFloat { size * 0.11 }
        var homeR: CGFloat { size * 0.465 }
        var space: CGFloat { size * 0.052 }
        var marble: CGFloat { size * 0.044 }
        func polar(_ r: CGFloat, _ a: Double) -> CGPoint { CGPoint(x: c.x + r * CGFloat(cos(a)), y: c.y + r * CGFloat(sin(a))) }
    }

    private static func outerAngle(_ i: Int) -> Double { Double(i) / Double(outerCount) * 2 * .pi - .pi / 2 }
    private static func innerAngle(_ i: Int) -> Double { Double(i) / Double(innerCount) * 2 * .pi - .pi / 2 }

    private func point(_ s: Spot, _ p: Int, _ m: Int, _ g: Geo) -> CGPoint {
        let startA = Self.outerAngle(start(p))
        switch s {
        case .home: return g.polar(g.homeR, startA - 0.1 - Double(m) * 0.115)
        case .outer(let i): return g.polar(g.outerR, Self.outerAngle(i))
        case .inner(let i): return g.polar(g.innerR, Self.innerAngle(i))
        case .island: return g.polar(g.islandR * 0.55, startA + (Double(m) - 1.5) * 0.42)
        }
    }

    private func drawBoard(_ ctx: GraphicsContext, _ g: Geo) {
        let full = CGRect(x: g.c.x - g.size / 2, y: g.c.y - g.size / 2, width: g.size, height: g.size)
        // Water
        ctx.fill(Path(roundedRect: full, cornerRadius: g.size * 0.05),
                 with: .linearGradient(Gradient(colors: [Color(red: 0.3, green: 0.65, blue: 0.95), Color(red: 0.1, green: 0.4, blue: 0.75)]),
                                       startPoint: CGPoint(x: full.minX, y: full.minY), endPoint: CGPoint(x: full.maxX, y: full.maxY)))
        // Little waves
        for k in 0..<40 {
            let x = full.minX + CGFloat((k * 73) % 97) / 97 * g.size
            let y = full.minY + CGFloat((k * 151) % 89) / 89 * g.size
            var w = Path()
            w.move(to: CGPoint(x: x, y: y))
            w.addQuadCurve(to: CGPoint(x: x + g.size * 0.03, y: y), control: CGPoint(x: x + g.size * 0.015, y: y - g.size * 0.01))
            ctx.stroke(w, with: .color(.white.opacity(0.35)), lineWidth: 1)
        }
        // The two tracks: sandy rings
        for r in [g.outerR, g.innerR] {
            ctx.stroke(Path(ellipseIn: CGRect(x: g.c.x - r, y: g.c.y - r, width: r * 2, height: r * 2)),
                       with: .color(Color(red: 0.93, green: 0.84, blue: 0.62)), lineWidth: g.space * 1.35)
        }
        // Bridges (drawn under the spaces)
        func bridge(_ a: CGPoint, _ b: CGPoint, _ color: Color) {
            var p = Path(); p.move(to: a); p.addLine(to: b)
            ctx.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: g.space * 0.75, lineCap: .round))
            ctx.stroke(p, with: .color(.black.opacity(0.35)), style: StrokeStyle(lineWidth: g.space * 0.55, dash: [2, 4]))
            ctx.stroke(p, with: .color(.white.opacity(0.5)), style: StrokeStyle(lineWidth: 1))
        }
        let green = Color(red: 0.15, green: 0.7, blue: 0.3), red = Color(red: 0.9, green: 0.15, blue: 0.15)
        for i in Self.outerGreen { bridge(g.polar(g.outerR, Self.outerAngle(i)), g.polar(g.innerR, Self.innerAngle(i / 2)), green) }
        for i in Self.innerGreen { bridge(g.polar(g.innerR, Self.innerAngle(i)), g.polar(g.islandR * 0.85, Self.innerAngle(i)), green) }
        for i in Self.innerRed { bridge(g.polar(g.innerR, Self.innerAngle(i)), g.polar(g.outerR, Self.outerAngle(i * 2)), red) }
        // Center island
        let isl = CGRect(x: g.c.x - g.islandR, y: g.c.y - g.islandR, width: g.islandR * 2, height: g.islandR * 2)
        ctx.fill(Path(ellipseIn: isl.insetBy(dx: -3, dy: -3)), with: .color(Color(red: 0.97, green: 0.9, blue: 0.68)))
        ctx.fill(Path(ellipseIn: isl.insetBy(dx: g.islandR * 0.18, dy: g.islandR * 0.18)), with: .color(Color(red: 0.35, green: 0.7, blue: 0.35)))
        ctx.draw(Text("🌴").font(.system(size: g.islandR * 0.55)), at: g.c)
        // Spaces
        func space(_ pt: CGPoint, fill: Color, rim: Color, rimWidth: CGFloat = 1.5) {
            let r = CGRect(x: pt.x - g.space / 2, y: pt.y - g.space / 2, width: g.space, height: g.space)
            ctx.fill(Path(ellipseIn: r), with: .color(fill))
            ctx.stroke(Path(ellipseIn: r), with: .color(rim), lineWidth: rimWidth)
        }
        let starts = Dictionary(uniqueKeysWithValues: (0..<n).map { (start($0), $0) })
        for i in 0..<Self.outerCount {
            let pt = g.polar(g.outerR, Self.outerAngle(i))
            if Self.outerGreen.contains(i) { space(pt, fill: green.opacity(0.85), rim: .white, rimWidth: 2) }
            else if let p = starts[i] {
                // A start space: white with a thick ring and a dot in the player's color (so green never looks like a bridge).
                space(pt, fill: .white, rim: Self.colors[p], rimWidth: 3.5)
                let d = g.space * 0.3
                ctx.fill(Path(ellipseIn: CGRect(x: pt.x - d / 2, y: pt.y - d / 2, width: d, height: d)), with: .color(Self.colors[p]))
            }
            else { space(pt, fill: .white.opacity(0.9), rim: .black.opacity(0.25)) }
        }
        for i in 0..<Self.innerCount {
            let pt = g.polar(g.innerR, Self.innerAngle(i))
            if Self.innerGreen.contains(i) { space(pt, fill: green.opacity(0.85), rim: .white, rimWidth: 2) }
            else if Self.innerRed.contains(i) { space(pt, fill: red.opacity(0.85), rim: .white, rimWidth: 2) }
            else { space(pt, fill: .white.opacity(0.9), rim: .black.opacity(0.25)) }
        }
        // Each player's four starting pockets
        for p in 0..<n {
            for m in 0..<4 {
                let pt = point(.home, p, m, g)
                let r = CGRect(x: pt.x - g.marble * 0.65, y: pt.y - g.marble * 0.65, width: g.marble * 1.3, height: g.marble * 1.3)
                ctx.fill(Path(ellipseIn: r), with: .color(Self.colors[p].opacity(0.3)))
                ctx.stroke(Path(ellipseIn: r), with: .color(Self.colors[p]), lineWidth: 1.5)
            }
        }
    }

    // MARK: Rules

    private func occupied(_ s: Spot, except: (Int, Int)) -> Bool {
        if s == .home || s == .island { return false }
        for p in marbles.indices {
            for m in 0..<4 where !(p == except.0 && m == except.1) && marbles[p][m] == s { return true }
        }
        return false
    }

    /// The spaces marble `m` of player `p` hops through with this roll, then any bridge it crosses. Nil if the move is blocked.
    private func plan(_ p: Int, _ m: Int, roll: Int) -> [Spot]? {
        var path: [Spot]
        switch marbles[p][m] {
        case .island: return nil
        case .home:
            let s = start(p)
            path = (0..<roll).map { .outer((s + $0) % Self.outerCount) }
        case .outer(let i): path = (1...roll).map { .outer((i + $0) % Self.outerCount) }
        case .inner(let i): path = (1...roll).map { .inner((i + $0) % Self.innerCount) }
        }
        let land = path[path.count - 1]
        if occupied(land, except: (p, m)) { return nil }
        switch land {
        case .outer(let i) where Self.outerGreen.contains(i):
            if !occupied(.inner(i / 2), except: (p, m)) { path.append(.inner(i / 2)) }
        case .inner(let i) where Self.innerGreen.contains(i):
            path.append(.island)
        case .inner(let i) where Self.innerRed.contains(i):
            if !occupied(.outer(i * 2), except: (p, m)) { path.append(.outer(i * 2)) }
        default: break
        }
        return path
    }

    /// Every legal move for player `p` with the current die, by marble. Marbles waiting at home are all alike, so only one is offered.
    private func legal(_ p: Int) -> [Int: [Spot]] {
        var moves: [Int: [Spot]] = [:]
        var homeOffered = false
        for m in 0..<4 {
            if marbles[p][m] == .home {
                if homeOffered { continue }
                homeOffered = true
            }
            if let path = plan(p, m, roll: die) { moves[m] = path }
        }
        return moves
    }

    // MARK: Play

    private func pop() {
        guard stage == .needPop else { return }
        stage = .popping
        Sound.shared.play(.dice)
        var k = 0
        func rattle() {
            die = .random(in: 1...6)
            popped.toggle()
            k += 1
            if k < 7 { later(0.08) { rattle() } } else { later(0.2) { afterPop() } }
        }
        rattle()
    }

    private func afterPop() {
        let p = turn
        let who = seats[p].name
        let moves = legal(p)
        if moves.isEmpty {
            stage = .moving
            message = "\(who) popped a \(die) – every move is blocked. Turn lost!"
            log.append(message)
            later(1.6) { nextTurn() }
            return
        }
        if seats[p].human {
            if moves.count == 1, let only = moves.first {
                stage = .moving
                message = "You popped a \(die) – only one marble can move, so it must."
                later(1.1) { move(p, only.key, only.value) }
            } else {
                stage = .choosing
                message = "You popped a \(die)! Tap a glowing marble to move it."
            }
        } else {
            stage = .moving
            message = "\(who) popped a \(die)."
            let m = cpuPick(p, moves)
            later(0.8) { move(p, m, moves[m]!) }
        }
    }

    /// The computer heads for the island, crosses green bridges when it can, and steers clear of red ones when it has a choice.
    private func cpuPick(_ p: Int, _ moves: [Int: [Spot]]) -> Int {
        func score(_ m: Int, _ path: [Spot]) -> Double {
            let from = marbles[p][m]
            var s = 0.0
            switch path[path.count - 1] {
            case .island: s = 100
            case .inner(let i):
                s = 50 + Double(i) * 0.1
                if case .outer = from { s += 20 }
            case .outer(let i):
                s = 10 + Double(i) * 0.05
                if case .inner = from { s -= 60 }
                if from == .home { s += 8 }
            case .home: break
            }
            return s + Double.random(in: 0..<3)
        }
        return moves.max { score($0.key, $0.value) < score($1.key, $1.value) }!.key
    }

    private func move(_ p: Int, _ m: Int, _ path: [Spot]) {
        guard stage == .choosing || stage == .moving else { return }
        stage = .moving
        let from = marbles[p][m]
        let roll = die
        func hop(_ k: Int) {
            guard k < path.count else { landed(p, m, from: from, path: path, roll: roll); return }
            let crossing = k == roll
            withAnimation(.easeInOut(duration: crossing ? 0.45 : 0.15)) { marbles[p][m] = path[k] }
            Sound.shared.play(crossing ? .sparkle : .click)
            later(crossing ? 0.6 : 0.2) { hop(k + 1) }
        }
        hop(0)
    }

    private func landed(_ p: Int, _ m: Int, from: Spot, path: [Spot], roll: Int) {
        let who = seats[p].name
        let crossed = path.count > roll
        let end = path[path.count - 1]
        if crossed {
            switch end {
            case .inner: message = "\(who) crosses a green bridge to the inner track!"
            case .island:
                message = "\(who) crosses a green bridge onto the center island! 🏝️"
                Sound.shared.play(.coin)
            case .outer:
                message = "Oh no! \(who) has to cross a red bridge – back out to the outer track."
                Sound.shared.play(.lose)
            case .home: break
            }
        } else if case .outer(let i) = end, Self.outerGreen.contains(i) {
            message = "\(who) reaches a green bridge, but a marble is blocking the far side."
        } else if case .inner(let i) = end, Self.innerRed.contains(i) {
            message = "\(who) lands on a red bridge, but the far side is blocked – she stays put!"
        } else if from == .home {
            message = "\(who) puts a new marble on the track."
        } else {
            message = "\(who) moves a marble \(roll) \(roll == 1 ? "space" : "spaces")."
        }
        log.append(message)
        if marbles[p].allSatisfy({ $0 == .island }) { win(p); return }
        later(crossed ? 1.3 : 0.8) { nextTurn() }
    }

    private func nextTurn() {
        guard stage != .over else { return }
        turn = (turn + 1) % n
        stage = .needPop
        if !seats[turn].human { later(0.8) { pop() } }
    }

    private func win(_ p: Int) {
        stage = .over
        message = "\(seats[p].name) gets all four marbles onto the center island and wins!"
        log.append(message)
        Sound.shared.play(.win)
        later(2.2) { onFinish(GameOutcome(winner: seats[p].name, humanWon: seats[p].human)) }
    }
}
