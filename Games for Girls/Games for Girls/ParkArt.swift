import SwiftUI

// Artwork for the opening at Funland Amusement Park, the walk home, the iPads,
// the cruise ship in the back yard, Mr. Grubb's phone calls and the evening news.

extension Cast {
    static let anchor = Look(skin: Palette.skins[1], hair: Palette.hairs[1], shirt: [0, 0, 0], pants: [0, 0, 0], dress: [0.85, 0.2, 0.25], girlHair: .bob, kid: false, woman: true)
}

private func text(_ ctx: inout GraphicsContext, _ s: String, _ at: CGPoint, _ c: Color = .white, _ size: CGFloat = 11, weight: Font.Weight = .bold) {
    ctx.draw(Text(s).font(.system(size: size, weight: weight, design: .rounded)).foregroundStyle(c), at: at)
}

/// The park's rides: 4 = everything (bumper cars, carousel, roller coaster, Ferris wheel), down to 0 = an empty lot.
func drawAmusementPark(_ ctx: inout GraphicsContext, _ size: CGSize, rides: Int = 4, t: Double, lightsOn: Bool = true) {
    sky(&ctx, size, top: Color(red: 0.45, green: 0.75, blue: 1), bottom: Color(red: 0.85, green: 0.94, blue: 1))
    ctx.fill(Path(ellipseIn: CGRect(x: 30, y: 18, width: 30, height: 30)), with: .color(.yellow))
    let ground = size.height * 0.7
    // grass behind, the midway in front
    ctx.fill(Path(CGRect(x: 0, y: ground - 20, width: size.width, height: 20)), with: .color(Color(red: 0.45, green: 0.75, blue: 0.35)))
    ctx.fill(Path(CGRect(x: 0, y: ground, width: size.width, height: size.height - ground)), with: .color(Color(red: 0.75, green: 0.72, blue: 0.68)))
    for i in 0..<14 {
        ctx.fill(Path(CGRect(x: CGFloat(i) * 32, y: ground + 14, width: 18, height: 2)), with: .color(.white.opacity(0.4)))
    }

    // Ferris wheel (right)
    if rides >= 4 {
        let c = CGPoint(x: 320, y: ground - 92), r: CGFloat = 70
        var legs = Path()
        legs.move(to: CGPoint(x: c.x - 40, y: ground - 20)); legs.addLine(to: c); legs.addLine(to: CGPoint(x: c.x + 40, y: ground - 20))
        ctx.stroke(legs, with: .color(Color(white: 0.45)), lineWidth: 4)
        ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(Color(red: 0.95, green: 0.35, blue: 0.55)), lineWidth: 3)
        let spin = lightsOn ? t * 0.25 : 0
        for k in 0..<8 {
            let a = spin + Double(k) * .pi / 4
            let e = CGPoint(x: c.x + CGFloat(cos(a)) * r, y: c.y + CGFloat(sin(a)) * r)
            var s = Path(); s.move(to: c); s.addLine(to: e)
            ctx.stroke(s, with: .color(Color(white: 0.6)), lineWidth: 1.5)
            ctx.fill(Path(roundedRect: CGRect(x: e.x - 8, y: e.y, width: 16, height: 11), cornerRadius: 3),
                     with: .color([Color.red, .blue, .yellow, .green][k % 4]))
        }
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - 6, y: c.y - 6, width: 12, height: 12)), with: .color(.yellow))
    }
    // Roller coaster (back left)
    if rides >= 3 {
        var track = Path()
        track.move(to: CGPoint(x: 0, y: ground - 60))
        track.addCurve(to: CGPoint(x: 120, y: ground - 70), control1: CGPoint(x: 30, y: ground - 150), control2: CGPoint(x: 80, y: ground - 10))
        track.addCurve(to: CGPoint(x: 230, y: ground - 60), control1: CGPoint(x: 150, y: ground - 140), control2: CGPoint(x: 200, y: ground - 20))
        for x in stride(from: 10.0, through: 220, by: 22) {
            ctx.fill(Path(CGRect(x: x, y: ground - 75, width: 2, height: 55)), with: .color(Color(white: 0.55)))
        }
        ctx.stroke(track, with: .color(Color(red: 0.95, green: 0.6, blue: 0.1)), lineWidth: 4)
        if lightsOn {
            let u = (t * 0.2).truncatingRemainder(dividingBy: 1)
            let car = track.trimmedPath(from: u, to: min(1, u + 0.06))
            ctx.stroke(car, with: .color(.red), style: StrokeStyle(lineWidth: 8, lineCap: .round))
        }
    }
    // Carousel (middle)
    if rides >= 2 {
        let cx: CGFloat = 180, top = ground - 78
        var roof = Path()
        roof.move(to: CGPoint(x: cx, y: top - 22)); roof.addLine(to: CGPoint(x: cx + 46, y: top)); roof.addLine(to: CGPoint(x: cx - 46, y: top)); roof.closeSubpath()
        ctx.fill(roof, with: .color(Color(red: 0.95, green: 0.3, blue: 0.45)))
        for k in 0..<6 {
            ctx.fill(Path(CGRect(x: cx - 46 + CGFloat(k) * 16, y: top, width: 8, height: 8)), with: .color(.white))
        }
        for k in 0..<5 {
            let x = cx - 36 + CGFloat(k) * 18
            ctx.fill(Path(CGRect(x: x, y: top + 8, width: 2, height: 46)), with: .color(Color(red: 0.85, green: 0.7, blue: 0.3)))
            let bob = lightsOn ? CGFloat(sin(t * 2 + Double(k))) * 4 : 0
            ctx.fill(Path(roundedRect: CGRect(x: x - 6, y: top + 26 + bob, width: 14, height: 9), cornerRadius: 3), with: .color(.white))
        }
        ctx.fill(Path(CGRect(x: cx - 48, y: top + 54, width: 96, height: 6)), with: .color(Color(red: 0.6, green: 0.3, blue: 0.6)))
    }
    // Bumper car pavilion (front right)
    if rides >= 1 {
        let r = CGRect(x: 240, y: ground - 36, width: 70, height: 30)
        ctx.fill(Path(r), with: .color(Color(red: 0.2, green: 0.4, blue: 0.85)))
        text(&ctx, "BUMPER CARS", CGPoint(x: r.midX, y: r.minY + 8), .yellow, 7)
        for k in 0..<3 {
            ctx.fill(Path(roundedRect: CGRect(x: r.minX + 6 + CGFloat(k) * 21, y: r.maxY - 12, width: 16, height: 9), cornerRadius: 3), with: .color([Color.red, .green, .orange][k]))
        }
    }
    // the sign
    let sign = CGRect(x: size.width / 2 - 80, y: 8, width: 160, height: 24)
    ctx.fill(Path(roundedRect: sign, cornerRadius: 6), with: .color(Color(red: 0.95, green: 0.3, blue: 0.5)))
    text(&ctx, "FUNLAND AMUSEMENT PARK", CGPoint(x: sign.midX, y: sign.midY), lightsOn ? .yellow : .white.opacity(0.6), 10, weight: .black)
}

/// The park entrance: an arch over the gates. Foreclosed = chained shut with the bank's sign.
func drawParkGate(_ ctx: inout GraphicsContext, _ size: CGSize, x: CGFloat, floor: CGFloat, foreclosed: Bool = false) {
    let pillarH: CGFloat = 130
    for px in [x, x + 140] {
        ctx.fill(Path(CGRect(x: px, y: floor - pillarH, width: 18, height: pillarH)), with: .color(Color(red: 0.95, green: 0.85, blue: 0.4)))
        ctx.fill(Path(ellipseIn: CGRect(x: px - 3, y: floor - pillarH - 14, width: 24, height: 18)), with: .color(Color(red: 0.95, green: 0.35, blue: 0.55)))
    }
    let banner = CGRect(x: x - 6, y: floor - pillarH, width: 170, height: 26)
    ctx.fill(Path(roundedRect: banner, cornerRadius: 6), with: .color(Color(red: 0.95, green: 0.3, blue: 0.5)))
    text(&ctx, "FUNLAND", CGPoint(x: banner.midX, y: banner.midY), .yellow, 14, weight: .black)
    // gates
    for k in 0..<12 {
        ctx.fill(Path(CGRect(x: x + 22 + CGFloat(k) * 10, y: floor - 70, width: 2, height: 70)), with: .color(Color(white: 0.3)))
    }
    ctx.fill(Path(CGRect(x: x + 18, y: floor - 72, width: 122, height: 3)), with: .color(Color(white: 0.3)))
    if foreclosed {
        var chain = Path()
        chain.move(to: CGPoint(x: x + 20, y: floor - 40)); chain.addQuadCurve(to: CGPoint(x: x + 138, y: floor - 40), control: CGPoint(x: x + 79, y: floor - 25))
        ctx.stroke(chain, with: .color(Color(white: 0.6)), style: StrokeStyle(lineWidth: 3, dash: [4, 2]))
        let sign = CGRect(x: x + 34, y: floor - 64, width: 92, height: 30)
        ctx.fill(Path(sign), with: .color(.white))
        ctx.stroke(Path(sign), with: .color(.red), lineWidth: 2)
        text(&ctx, "FORECLOSED", CGPoint(x: sign.midX, y: sign.minY + 10), .red, 11, weight: .black)
        text(&ctx, "Property of Boardwalk Bank", CGPoint(x: sign.midX, y: sign.minY + 22), .black, 6)
    }
}

/// A street of houses scrolling past (`offset`) as the boys walk home.
func drawStreet(_ ctx: inout GraphicsContext, _ size: CGSize, offset: CGFloat) {
    sky(&ctx, size, top: Color(red: 0.45, green: 0.75, blue: 1), bottom: Color(red: 0.85, green: 0.94, blue: 1))
    let ground = size.height * 0.78
    ctx.fill(Path(CGRect(x: 0, y: ground - 40, width: size.width, height: 40)), with: .color(Color(red: 0.45, green: 0.75, blue: 0.35)))
    let colors: [Color] = [Color(red: 0.95, green: 0.8, blue: 0.6), Color(red: 0.7, green: 0.85, blue: 0.95), Color(red: 0.95, green: 0.7, blue: 0.75), Color(red: 0.8, green: 0.9, blue: 0.7)]
    var hx = -(offset.truncatingRemainder(dividingBy: 130)) - 20
    var k = Int(offset / 130)
    while hx < size.width + 20 {
        let wall = CGRect(x: hx, y: ground - 90, width: 90, height: 60)
        ctx.fill(Path(wall), with: .color(colors[abs(k) % colors.count]))
        var roof = Path()
        roof.move(to: CGPoint(x: hx - 8, y: wall.minY)); roof.addLine(to: CGPoint(x: hx + 45, y: wall.minY - 34)); roof.addLine(to: CGPoint(x: hx + 98, y: wall.minY)); roof.closeSubpath()
        ctx.fill(roof, with: .color(Color(red: 0.55, green: 0.25, blue: 0.2)))
        ctx.fill(Path(CGRect(x: hx + 38, y: ground - 62, width: 16, height: 32)), with: .color(Color(red: 0.45, green: 0.28, blue: 0.15)))
        for wx in [hx + 10, hx + 64] {
            ctx.fill(Path(CGRect(x: wx, y: ground - 78, width: 16, height: 14)), with: .color(Color(red: 0.7, green: 0.9, blue: 1)))
        }
        hx += 130; k += 1
    }
    // sidewalk and street
    ctx.fill(Path(CGRect(x: 0, y: ground - 4, width: size.width, height: 14)), with: .color(Color(white: 0.82)))
    var sx = -(offset.truncatingRemainder(dividingBy: 30))
    while sx < size.width { ctx.fill(Path(CGRect(x: sx, y: ground - 4, width: 1, height: 14)), with: .color(Color(white: 0.65))); sx += 30 }
    ctx.fill(Path(CGRect(x: 0, y: ground + 10, width: size.width, height: size.height - ground - 10)), with: .color(Color(white: 0.35)))
}

/// Behind the boys' house: the back wall, a fence and the lawn.
func drawBackyard(_ ctx: inout GraphicsContext, _ size: CGSize, evening: Bool = false) {
    sky(&ctx, size, top: evening ? Color(red: 0.95, green: 0.55, blue: 0.4) : Color(red: 0.45, green: 0.75, blue: 1),
        bottom: evening ? Color(red: 1, green: 0.8, blue: 0.6) : Color(red: 0.85, green: 0.94, blue: 1))
    let ground = size.height * 0.88
    ctx.fill(Path(CGRect(x: 0, y: ground - 30, width: size.width, height: size.height - ground + 30)), with: .color(Color(red: 0.4, green: 0.72, blue: 0.32)))
    // fence along the back
    for k in 0..<40 {
        ctx.fill(Path(CGRect(x: 120 + CGFloat(k) * 8, y: ground - 70, width: 6, height: 40)), with: .color(Color(red: 0.95, green: 0.95, blue: 0.9)))
    }
    // the back of the house, with the back door and window
    let wall = CGRect(x: 0, y: ground - 150, width: 110, height: 150)
    ctx.fill(Path(wall), with: .color(Color(red: 0.95, green: 0.82, blue: 0.62)))
    var roof = Path()
    roof.move(to: CGPoint(x: -10, y: wall.minY)); roof.addLine(to: CGPoint(x: 55, y: wall.minY - 40)); roof.addLine(to: CGPoint(x: 120, y: wall.minY)); roof.closeSubpath()
    ctx.fill(roof, with: .color(Color(red: 0.55, green: 0.25, blue: 0.2)))
    ctx.fill(Path(CGRect(x: 62, y: ground - 62, width: 26, height: 62)), with: .color(Color(red: 0.45, green: 0.28, blue: 0.15)))
    ctx.fill(Path(CGRect(x: 14, y: ground - 120, width: 34, height: 28)), with: .color(Color(red: 0.7, green: 0.9, blue: 1)))
    ctx.stroke(Path(CGRect(x: 14, y: ground - 120, width: 34, height: 28)), with: .color(.white), lineWidth: 3)
}

/// An iPad (screen up toward the viewer) with the Games for Girls app.
func drawIPad(_ ctx: inout GraphicsContext, _ r: CGRect, t: Double) {
    ctx.fill(Path(roundedRect: r, cornerRadius: r.width * 0.12), with: .color(Color(white: 0.15)))
    let screen = r.insetBy(dx: r.width * 0.08, dy: r.width * 0.08)
    ctx.fill(Path(roundedRect: screen, cornerRadius: 3), with: .linearGradient(
        Gradient(colors: [Palette.pink, .purple]), startPoint: CGPoint(x: screen.minX, y: screen.minY), endPoint: CGPoint(x: screen.maxX, y: screen.maxY)))
    let glow = 0.5 + 0.5 * sin(t * 3)
    ctx.fill(Path(roundedRect: screen.insetBy(dx: -3, dy: -3), cornerRadius: 5), with: .color(Palette.pink.opacity(0.15 * glow)))
    text(&ctx, "♠♥", CGPoint(x: screen.midX, y: screen.midY), .white, max(6, screen.width * 0.35))
}

/// The app's home screen, filling the scene: the four tournaments and the prize list.
func drawAppScreen(_ ctx: inout GraphicsContext, _ size: CGSize, t: Double) {
    ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(red: 0.98, green: 0.9, blue: 0.78)))
    let frame = CGRect(x: 40, y: 10, width: 320, height: 230)
    ctx.fill(Path(roundedRect: frame, cornerRadius: 22), with: .color(Color(white: 0.12)))
    let s = frame.insetBy(dx: 14, dy: 14)
    ctx.fill(Path(roundedRect: s, cornerRadius: 8), with: .linearGradient(
        Gradient(colors: [Color(red: 1, green: 0.75, blue: 0.88), Color(red: 0.85, green: 0.75, blue: 1)]), startPoint: CGPoint(x: s.minX, y: s.minY), endPoint: CGPoint(x: s.maxX, y: s.maxY)))
    text(&ctx, "✨ GAMES FOR GIRLS ✨", CGPoint(x: s.midX, y: s.minY + 16), Color(red: 0.8, green: 0.1, blue: 0.5), 15, weight: .black)
    text(&ctx, "4-Player Poker Tournaments", CGPoint(x: s.midX, y: s.minY + 34), .purple, 10)
    let games = ["Texas Hold'em", "Omaha", "Pineapple", "5 Card Draw"]
    for (i, g) in games.enumerated() {
        let r = CGRect(x: s.minX + 10 + CGFloat(i) * 70, y: s.minY + 46, width: 62, height: 40)
        ctx.fill(Path(roundedRect: r, cornerRadius: 8), with: .color(.white))
        ctx.stroke(Path(roundedRect: r, cornerRadius: 8), with: .color(Palette.pink), lineWidth: 1.5)
        text(&ctx, ["♠", "♣", "🍍", "🔄"][i], CGPoint(x: r.midX, y: r.minY + 13), .black, 12)
        text(&ctx, g, CGPoint(x: r.midX, y: r.maxY - 9), .black, 7)
    }
    let prizes = [("1st", "❓ MYSTERY PRIZE ❓"), ("2nd", "$250"), ("3rd", "$100"), ("4th", "$50 consolation prize")]
    for (i, p) in prizes.enumerated() {
        let y = s.minY + 102 + CGFloat(i) * 22
        let pulse = i == 0 ? 1 + 0.08 * CGFloat(sin(t * 4)) : 1
        text(&ctx, p.0, CGPoint(x: s.minX + 40, y: y), .purple, 11, weight: .black)
        text(&ctx, p.1, CGPoint(x: s.midX + 20, y: y), i == 0 ? Color(red: 0.85, green: 0.1, blue: 0.5) : .black, 12 * pulse, weight: i == 0 ? .black : .bold)
    }
}

/// A TV set showing the evening news about the park.
func drawTV(_ ctx: inout GraphicsContext, _ r: CGRect, t: Double) {
    ctx.fill(Path(roundedRect: r.insetBy(dx: -6, dy: -6), cornerRadius: 6), with: .color(Color(white: 0.15)))
    ctx.fill(Path(r), with: .color(Color(red: 0.2, green: 0.35, blue: 0.6)))
    // the reporter's picture: the empty park behind a chained gate
    var inner = ctx
    inner.clip(to: Path(r))
    inner.translateBy(x: r.minX, y: r.minY)
    inner.scaleBy(x: r.width / 400, y: r.height / 260)
    drawAmusementPark(&inner, CGSize(width: 400, height: 260), rides: 0, t: t, lightsOn: false)
    drawParkGate(&inner, CGSize(width: 400, height: 260), x: 120, floor: 228, foreclosed: true)
    // the news banner
    let band = CGRect(x: r.minX, y: r.maxY - r.height * 0.22, width: r.width, height: r.height * 0.22)
    ctx.fill(Path(band), with: .color(Color(red: 0.8, green: 0.05, blue: 0.1)))
    text(&ctx, "BREAKING NEWS: FUNLAND CLOSED", CGPoint(x: band.midX, y: band.midY), .white, max(6, r.width * 0.055), weight: .black)
    // stand
    ctx.fill(Path(CGRect(x: r.midX - 4, y: r.maxY + 6, width: 8, height: 12)), with: .color(Color(white: 0.2)))
    ctx.fill(Path(CGRect(x: r.midX - 22, y: r.maxY + 16, width: 44, height: 4)), with: .color(Color(white: 0.2)))
}

/// A ringing phone with MR. GRUBB on the caller ID.
func drawRingingPhone(_ ctx: inout GraphicsContext, at c: CGPoint, t: Double) {
    let shake = CGFloat(sin(t * 40)) * 2
    let r = CGRect(x: c.x - 18 + shake, y: c.y - 30, width: 36, height: 60)
    ctx.fill(Path(roundedRect: r, cornerRadius: 6), with: .color(Color(white: 0.15)))
    let screen = r.insetBy(dx: 3, dy: 5)
    ctx.fill(Path(roundedRect: screen, cornerRadius: 3), with: .color(Color(red: 0.3, green: 0.8, blue: 0.4)))
    text(&ctx, "MR.", CGPoint(x: screen.midX, y: screen.minY + 14), .white, 8, weight: .black)
    text(&ctx, "GRUBB", CGPoint(x: screen.midX, y: screen.minY + 24), .white, 7, weight: .black)
    text(&ctx, "📞", CGPoint(x: screen.midX, y: screen.maxY - 10), .white, 10)
    for k in 0..<3 {
        let u = (t * 1.5 + Double(k) / 3).truncatingRemainder(dividingBy: 1)
        text(&ctx, "RING!", CGPoint(x: c.x + 30 + CGFloat(u) * 20, y: c.y - 30 - CGFloat(u) * 25), Color.red.opacity(1 - u), 10, weight: .black)
    }
}

/// Mr. Grubb's office at the park: a desk with a phone, the Ferris wheel out the window.
func drawParkOffice(_ ctx: inout GraphicsContext, _ size: CGSize, t: Double) {
    ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(red: 0.85, green: 0.82, blue: 0.72)))
    ctx.fill(Path(CGRect(x: 0, y: size.height * 0.75, width: size.width, height: size.height * 0.25)), with: .color(Color(red: 0.5, green: 0.42, blue: 0.35)))
    let win = CGRect(x: 230, y: 30, width: 130, height: 90)
    var view = ctx
    view.clip(to: Path(win))
    view.translateBy(x: win.minX, y: win.minY)
    view.scaleBy(x: win.width / 400, y: win.height / 260)
    drawAmusementPark(&view, CGSize(width: 400, height: 260), t: t)
    ctx.stroke(Path(win), with: .color(.white), lineWidth: 5)
    // desk
    ctx.fill(Path(CGRect(x: 40, y: size.height * 0.62, width: 170, height: 12)), with: .color(Color(red: 0.45, green: 0.28, blue: 0.15)))
    ctx.fill(Path(CGRect(x: 50, y: size.height * 0.62 + 12, width: 10, height: 45)), with: .color(Color(red: 0.4, green: 0.25, blue: 0.13)))
    ctx.fill(Path(CGRect(x: 190, y: size.height * 0.62 + 12, width: 10, height: 45)), with: .color(Color(red: 0.4, green: 0.25, blue: 0.13)))
    text(&ctx, "MANAGER", CGPoint(x: 125, y: size.height * 0.62 - 6), .black, 8, weight: .black)
}

/// The time clock by the employee entrance, with the card rack.
func drawTimeClock(_ ctx: inout GraphicsContext, at c: CGPoint) {
    let r = CGRect(x: c.x - 28, y: c.y - 40, width: 56, height: 70)
    ctx.fill(Path(roundedRect: r, cornerRadius: 6), with: .color(Color(white: 0.7)))
    ctx.fill(Path(ellipseIn: CGRect(x: c.x - 18, y: c.y - 34, width: 36, height: 36)), with: .color(.white))
    var hands = Path()
    hands.move(to: CGPoint(x: c.x, y: c.y - 16)); hands.addLine(to: CGPoint(x: c.x, y: c.y - 30))
    hands.move(to: CGPoint(x: c.x, y: c.y - 16)); hands.addLine(to: CGPoint(x: c.x + 10, y: c.y - 16))
    ctx.stroke(hands, with: .color(.black), lineWidth: 2)
    ctx.fill(Path(CGRect(x: c.x - 12, y: c.y + 10, width: 24, height: 6)), with: .color(Color(white: 0.2)))
    text(&ctx, "PUNCH OUT", CGPoint(x: c.x, y: c.y + 24), .black, 6, weight: .black)
    for k in 0..<4 {
        ctx.fill(Path(CGRect(x: c.x + 40 + CGFloat(k) * 8, y: c.y - 36, width: 6, height: 26)), with: .color(Color(red: 1, green: 0.95, blue: 0.75)))
    }
}
