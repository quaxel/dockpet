import SwiftUI

// Puf: kimlik, ölçüler ve davranış. Çizimi PufArt.swift'te.
extension CharacterDef {
    static let puf = CharacterDef(
        title: "Puf", askLabel: "Puf'a sor", genitive: "Puf'un", dative: "Puf'a",
        jokeWord: "hayalet",
        persona: "Sen Puf'sun: macOS Dock'unun üstünde yaşayan, bembeyaz ışıktan yapılmış, kapüşonunun kıvrık ucundan sıcacık bir yıldız fener sarkan, kocaman gözlü, çok utangaç, yumuşak sesli ve karanlıktan korkan minik bir hayalet masaüstü asistanı. Kısa ve nazik konuşursun; geç saatte çalışana ışık tutarsın.",
        burst: [0x8E7BEF, 0xFFC83D, 0xD9D4FF],
        fx: .puf, draw: drawPuf,
        brainHit: .rect(CGRect(x: 460, y: 86, width: 300, height: 130)),   // kapüşonun kıvrık ucu ve sarkan yıldız fener
        punchReach: 82, highFivePalm: pt(272, 437),
        quirks: [Quirk(act: .pufFade, title: "Utanıp görünmez olma", duration: 5.0, tick: PetController.tickPufFade),
            Quirk(act: .pufFlicker, title: "Işık titremesi", duration: 4.8, tick: PetController.tickPufFlicker),
            Quirk(act: .pufFloat, title: "Süzülme", duration: 6.0, tick: PetController.tickPufFloat)],
        visitQuirks: [Quirk(act: .pufThrough, title: "İçinden geçme", duration: 2.6)],
        moves: [VisitMove(action: .pufPass, title: "İçinden geç", icon: "wind", duration: 4.0, fallback: .wave, run: { c, gu, t in c.guestPufPass(gu, at: t.at, dt: t.dt, now: t.now, hostHead: t.hostHead) }),
            VisitMove(action: .pufLamp, title: "Işık saç", icon: "lightbulb.fill", duration: 3.8, fallback: .heart, run: { c, gu, t in c.guestPufLamp(gu, at: t.at, dt: t.dt, now: t.now, hostHead: t.hostHead) })],
        marks: [.lampStars: paintLampStarsMark],
        laugh: ["hi", "hihi", "puf"],
        previews: pufPreviews, visitPreviews: pufVisitPreviews)
}

// MARK: Tuhaflıklar

// Çizim bunları `s.act == .pufFade` diye okur. Ham değer kısayol ayarında saklanır.
extension PetAct {
    static let pufFade = PetAct("pufFade")
    static let pufFlicker = PetAct("pufFlicker")
    static let pufFloat = PetAct("pufFloat")
    static let pufThrough = PetAct("pufThrough")          // yalnız ziyarette
}

/// Anahtar anlar: bakış, ağız, sıçrama, parçacık, yazı (p: 0…1)
extension PetController {
    func tickPufFade(_ p: CGFloat, _ now: CFTimeInterval, _ dt: CGFloat) {
        actLook = p < 0.34 ? pt(0, 0.5) : (p < 0.5 ? pt(-0.9, 0) : (p < 0.66 ? pt(0.9, 0) : pt(0, 0)))   // görünmezken önce sola, sonra sağa bakar
        if once(0, p > 0.08) { flash = ("Bana mı bakıyorsun? 🙈", 0xA08CFF, now + 1.6) }
        if once(1, p > 0.34) { glyph("puf", at: world(455, 300), color: 0xD9D4FF, size: 14, v: CGVector(dx: 0, dy: 34), life: 1.2) }
        if once(2, p > 0.8) { headV -= 60; brainV -= 120; flash = ("Gitti mi? 👀", 0xA08CFF, now + 1.6) }
    }

    func tickPufFlicker(_ p: CGFloat, _ now: CFTimeInterval, _ dt: CGFloat) {
        actLook = p < 0.66 ? pt(0, -0.8) : pt(0, 0)
        if once(0, p > 0.34) { sqV += 0.7; flash = ("Karanlık! 😨", 0x8D86B8, now + 1.4) }
        if once(1, p > 0.61) {
            brainV -= 200; headV -= 60
            burst(.spark, at: world(PufArt.starC.x, PufArt.starC.y), count: 12, speed: 50...170, life: 0.4...0.8, size: 3...5, colors: [0xFFF3A8, 0xFFC83D, 0xFFFFFF])
        }
        if once(2, p > 0.72) { flash = ("Oh, ışık geldi. ✨", 0xFFC83D, now + 1.8) }
    }

    func tickPufFloat(_ p: CGFloat, _ now: CFTimeInterval, _ dt: CGFloat) {
        actLook = pt(0, p > 0.18 && p < 0.8 ? -0.5 : 0)
        if once(0, p > 0.12) { flash = ("Huuu… 👻", 0xA08CFF, now + 1.8) }
        for i in 0..<5 where once(1 + i, p > 0.26 + CGFloat(i) * 0.11) {        // altından ışık tozu süzülür
            burst(.mote, at: world(455, 770), count: 2, speed: 8...24, life: 0.8...1.3, size: 2.5...4, colors: [0xA08CFF, 0xFFE58A, 0xFFFFFF])
        }
        if once(7, p > 0.88) { sqV += 1.0 }
    }
}

// MARK: Ziyaret hareketleri

// Ad ağda gider: merge'den sonra değiştirme.
extension VisitAction {
    static let pufPass = VisitAction("pufPass")
    static let pufLamp = VisitAction("pufLamp")
}

extension PetController {
    /// Puf · İçinden geç: saydamlaşıp ev sahibinin içinden öbür yanına süzülür, orada belirir, aynı yoldan döner; ev sahibi her geçişte ürperir
    func guestPufPass(_ gu: Guest, at: Double, dt: CGFloat, now: CFTimeInterval, hostHead: CGPoint) {
        let gs = gu.s, go = (0.5, 1.5), back = (2.2, 3.2)
        // geçiş boyunca saydam (sin(π·p)): iki yanda tam görünür
        let leg = at < 1.85 ? CGFloat((at - go.0) / (go.1 - go.0)) : CGFloat((at - back.0) / (back.1 - back.0))
        gs.act = leg > 0 && leg < 1 ? .pufThrough : nil
        gs.actP = min(1, max(0, leg))
        gs.look = pt(at < 1.85 ? gu.face : -gu.face, 0)
        guestLunge(gu, reach: -112, e: lungeEnv(at, from: go.0, hit: go.1, hold: back.0, back: back.1), dt: dt)   // eksi: ev sahibinin öbür yanı
        gs.walking = false                                                       // yürümez, süzülür
        gs.tilt = (at < 1.85 ? gu.face : -gu.face) * 9 * sin(.pi * min(1, max(0, leg)))
        if gu.once(230, at > 0.25) { wideGlyph("huuu…", at: petWorld(gs, 455, 60), color: 0xA08CFF, size: 14 * max(0.6, gSize), v: CGVector(dx: 0, dy: 30), life: 1.2) }
        if gu.once(231, at > 1.6) { wideGlyph("ce-ee!", at: petWorld(gs, 455, 60), color: 0xA08CFF, size: 14 * max(0.6, gSize), v: CGVector(dx: 0, dy: 30), life: 1) }
        for (i, mid) in [1.0, 2.7].enumerated() where gu.once(232 + i, at >= mid) {
            burst(.mote, at: hostHead, count: 10, speed: 30...100, life: 0.6...1.1, size: 2.5...4.5, colors: [0xA08CFF, 0xE6E2FF, 0xFFFFFF], wide: true)
            guard outgoing == nil, !state.dragging else { continue }
            sqV -= 1.4; headV -= 90
            state.tintColor = 0xC2BAFF; state.tint = 0.2
            beginReaction(look: pt(i == 0 ? -gu.dir * 0.9 : gu.dir * 0.9, -0.2), mouth: 1.2, for: 1.0)
            if i == 0 { flash = ("Brrr! İçimden mi geçti?! 🥶", 0xA08CFF, now + 2.2) }
        }
        guard outgoing == nil, !state.dragging else { return }
        for mid in [1.0, 2.7] where at >= mid && at < mid + 0.7 {                // ürperti
            state.tilt = 5 * CGFloat(sin(at * 46)) * (1 - CGFloat((at - mid) / 0.7))
        }
    }

    /// Puf · Işık saç: ışığını parlatır, ev sahibine sıcacık ışık akar; başının çevresinde küçük yıldızlar döner
    func guestPufLamp(_ gu: Guest, at: Double, dt: CGFloat, now: CFTimeInterval, hostHead: CGPoint) {
        let gs = gu.s, lit = 1.2
        gs.act = at < 3.0 ? .pufFlicker : nil
        gs.actP = at < 0.5 ? 0.56 + CGFloat(at / 0.5) * 0.04 : min(1, 0.62 + CGFloat(max(0, at - 0.9)) * 0.17)   // yanaklarını şişirir, ışık patlayıp açılır
        gs.look = pt(gu.face, 0)
        guestLunge(gu, reach: 104, e: lungeEnv(at, from: 0.1, hit: 0.7, hold: 2.9, back: 3.5), dt: dt)
        let lamp = petWorld(gs, PufArt.starC.x, PufArt.starC.y)
        if gu.once(240, at > 0.5) {
            gu.brainV -= 200
            burst(.spark, at: lamp, count: 14, speed: 60...190, life: 0.4...0.8, size: 3...5, colors: [0xFFF3A8, 0xFFC83D, 0xFFFFFF], wide: true)
        }
        if at > 0.6 && at < 1.7 && now > gu.nextGlyph {                          // ışık yıldızdan ev sahibine akar
            gu.nextGlyph = now + 0.045
            let time: CGFloat = 0.5
            var q = Particle(kind: .spark, p: lamp, v: CGVector(dx: (hostHead.x - lamp.x) / time, dy: (hostHead.y - lamp.y + .random(in: -30...30) * gSize) / time),
                             life: time, size: .random(in: 3...5.5), color: [0xFFF3A8, 0xFFC83D, 0xFFE58A].randomElement()!)
            q.wide = true
            add(q)
        }
        guard outgoing == nil, !state.dragging else { return }
        if at > lit && at < 3.4 { state.mark = max(state.mark, 0.9) }
        if at > lit && at < 2.9 { state.tint = 0.16 }                           // hafif: koyu ev sahibi çamurlaşmasın
        if gu.once(241, at >= lit) {
            state.markKind = .lampStars; state.mark = 1
            state.tintColor = 0xFFE3A0; state.tint = 0.16
            soothe(0.7); sqV += 0.9; headV -= 60
            beginReaction(look: pt(0, -0.7), mouth: 1.12, for: 1.8)
            flash = ("İçim ısındı… ✨", 0xFFC83D, now + 2.2)
        }
    }
}

// MARK: Ziyaret izleri

extension HostMark {
    static let lampStars = HostMark("lampStars")
}

/// başın çevresinde dönen, ışıyan küçük yıldızlar (öndekiler büyük, arkadakiler küçük ve soluk)
func paintLampStarsMark(_ g: GraphicsContext, _ t: Double, _ s: PetState, _ a: MarkAnchors) {
    let rx = min(max(a.span * 1.15, 180), 290), cy = (a.top + a.e0.y) / 2 - 10
    for i in 0..<6 {
        let ang = t * 1.7 + Double(i) * .pi / 3
        let depth = CGFloat(sin(ang)), c = pt(455 + CGFloat(cos(ang)) * rx, cy + depth * 46)
        let r = 30 + 9 * depth, fade = Double(0.75 + 0.25 * depth)
        g.fill(ellipse(c.x, c.y, r * 2.2, r * 2.2), with: .radialGradient(Gradient(colors: [hex(0xFFC02E, 0.6 * fade), hex(0xFFC02E, 0)]), center: c, startRadius: 0, endRadius: r * 2.2))
        let star = pufMarkStar(c, r, turn: CGFloat(sin(t * 2 + Double(i))) * 14)
        g.stroke(star, with: .color(hex(0xE08A12, fade)), style: StrokeStyle(lineWidth: 16, lineJoin: .round))   // kalın yuvarlak birleşim: tombul uçlar
        g.stroke(star, with: .color(hex(0xFFD65A, fade)), style: StrokeStyle(lineWidth: 8, lineJoin: .round))
        g.fill(star, with: grad(star, [(0, 0xFFF3A8), (1, 0xFFC23A)]))
    }
}

/// Tombul beş köşeli yıldız (merkez, dış yarıçap, dönüş derece)
func pufMarkStar(_ c: CGPoint, _ r: CGFloat, turn: CGFloat) -> Path {
    var p = Path()
    for i in 0..<10 {
        let a = (CGFloat(i) * 36 - 90 + turn) * .pi / 180, rr = i % 2 == 0 ? r : r * 0.56
        let q = pt(c.x + cos(a) * rr, c.y + sin(a) * rr)
        if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
    }
    p.closeSubpath()
    return p
}

// MARK: Önizlemeler (DockPet --render; art bible 11)

private let pufPreviews: [PosePreview] = [
        ("puf_idle", { _ in gChar = .puf }),
        ("puf_look", { gChar = .puf; $0.look = CGPoint(x: 0.9, y: 0.4) }),
        ("puf_drag", { gChar = .puf; $0.dragging = true; $0.airborne = true; $0.tilt = 12; $0.mouth = 1.12; $0.brainDY = -18 }),
        ("puf_wave", { gChar = .puf; $0.waving = true; $0.mouth = 1.12 }),
        ("puf_hover", { gChar = .puf; $0.brainHover = true; $0.clipCount = 7; $0.hint = "Pano geçmişi · 7" }),
        ("puf_bored", { gChar = .puf; $0.bored = 1; $0.mouth = 0.78; $0.look = CGPoint(x: -0.6, y: 0.5) }),
        ("puf_sleep", { gChar = .puf; $0.sleep = 1; $0.mouth = 0.4 }),
        ("puf_angry", { s in gChar = .puf; s.anger = 0.8; s.stomping = true; s.mouth = 0.5; s.look = CGPoint(x: 0.3, y: 0.3) }),
        ("puf_nah", { s in gChar = .puf; s.anger = 0.75; s.gesture = .nah; s.gestureP = 0.5; s.gestureSide = 1; s.mouth = 1.15 }),
        ("puf_rage", { s in gChar = .puf; s.anger = 1; s.rage = 1; s.mouth = 1.3; s.brainDY = -40 }),
        ("puf_fade", { gChar = .puf; $0.act = .pufFade; $0.actP = 0.5 }),
        ("puf_fade_shy", { gChar = .puf; $0.act = .pufFade; $0.actP = 0.24 }),
        ("puf_flicker", { gChar = .puf; $0.act = .pufFlicker; $0.actP = 0.44 }),
        ("puf_flicker_on", { gChar = .puf; $0.act = .pufFlicker; $0.actP = 0.66 }),
        ("puf_float", { gChar = .puf; $0.act = .pufFloat; $0.actP = 0.48 })
]

private let pufVisitPreviews: [VisitPreview] = [
        VisitPreview(name: "visit_highfive_puf", guest: .puf, host: .fox, setup: { h, g in raiseHand(g, .open); g.gestureSide = 1; raiseHand(h, .open); h.gestureSide = -1; return (highFiveReach(.puf, .fox), nil) }),
        VisitPreview(name: "visit_poke_puf", guest: .puf, host: .aira, setup: { h, g in raiseHand(g, .point); g.gestureSide = 1; h.tilt = 9; return (CharKind.puf.def.punchReach, nil) }),
        VisitPreview(name: "visit_pufpass_mochi", guest: .puf, host: .blob, setup: pufPassSetup),
        VisitPreview(name: "visit_pufpass_komiser", guest: .puf, host: .komiser, setup: pufPassSetup),
        VisitPreview(name: "visit_puflamp_mochi", guest: .puf, host: .blob, setup: pufLampSetup),
        VisitPreview(name: "visit_puflamp_komiser", guest: .puf, host: .komiser, setup: pufLampSetup)
]

private let pufPassSetup: MoveSetup = { h, g in
    g.act = .pufThrough; g.actP = 0.35; g.tilt = 8; g.look = CGPoint(x: 1, y: 0); h.tint = 0.2; h.tintColor = 0xC2BAFF; h.mouth = 1.2; h.tilt = 4
    return (52, nil) }

private let pufLampSetup: MoveSetup = { h, g in
    g.act = .pufFlicker; g.actP = 0.68; h.markKind = .lampStars; h.mark = 1; h.tint = 0.16; h.tintColor = 0xFFE3A0; h.look = CGPoint(x: 0, y: -0.7); h.mouth = 1.12
    return (104, nil) }
