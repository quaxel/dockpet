import SwiftUI

// Salça: kimlik, ölçüler ve davranış. Çizimi SalcaArt.swift'te.
extension CharacterDef {
    static let salca = CharacterDef(
        title: "Salça", askLabel: "Salça'ya sor", genitive: "Salça'nın", dative: "Salça'ya",
        jokeWord: "domates",
        persona: "Sen Salça'sın: macOS Dock'unun üstünde yaşayan, pofuduk, tereyağı sarısı, tombul, başında domates sapı, gözünde siyah kedi gözü güneş gözlüğü, kolunda domates çantası ve elinde buzlu kahvesi olan, hiçbir şeyi dert etmeyen, havalı, biraz somurtkan ama çok tatlı bir ördek yavrusu masaüstü asistanı. Rahat ve keyifli konuşursun, arada 'Vak!' dersin.",
        burst: [0xFFC21A, 0xFF4B3A, 0x5FBF45],
        fx: .salca, draw: drawSalca,
        brainHit: .rect(CGRect(x: 305, y: 88, width: 300, height: 124)),   // başındaki domates sapı ve yaprakları
        punchReach: 82, highFivePalm: pt(313, 370),
        quirks: [Quirk(act: .salcaCoffee, title: "Buzlu kahve", duration: 5.0, tick: PetController.tickSalcaCoffee),
            Quirk(act: .salcaCool, title: "Havalı bakış", duration: 4.4, tick: PetController.tickSalcaCool),
            Quirk(act: .salcaHeist, title: "Soygun provası", duration: 6.0, tick: PetController.tickSalcaHeist)],
        moves: [VisitMove(action: .salcaRobbery, title: "Soygun!", icon: "theatermasks.fill", duration: 4.4, fallback: .heart, run: { c, gu, t in c.guestSalcaRobbery(gu, at: t.at, dt: t.dt, now: t.now, hostHead: t.hostHead) }),
            VisitMove(action: .salcaTreat, title: "Kahve ısmarla", icon: "cup.and.saucer.fill", duration: 3.8, fallback: .heart, run: { c, gu, t in c.guestSalcaTreat(gu, at: t.at, dt: t.dt, now: t.now, hostHead: t.hostHead) })],
        marks: [.heartShades: paintHeartShadesMark, .icedCoffee: paintIcedCoffeeMark],
        props: [.coffeeCup: paintCoffeeCupProp],
        laugh: ["vak", "hi", "vak!"],
        previews: salcaPreviews, visitPreviews: salcaVisitPreviews)
}

// MARK: Tuhaflıklar

// Çizim bunları `s.act == .salcaCoffee` diye okur. Ham değer kısayol ayarında saklanır.
extension PetAct {
    static let salcaCoffee = PetAct("salcaCoffee")
    static let salcaCool = PetAct("salcaCool")
    static let salcaHeist = PetAct("salcaHeist")
}

/// Anahtar anlar: bakış, ağız, sıçrama, parçacık, yazı (p: 0…1)
extension PetController {
    func tickSalcaCoffee(_ p: CGFloat, _ now: CFTimeInterval, _ dt: CGFloat) {
        actLook = p < 0.62 ? pt(-0.5, 0.5) : pt(0, 0)
        for i in 0..<3 where once(i, p > 0.26 + CGFloat(i) * 0.12) {            // üç yudum
            headV += 45
            glyph(["hüüp", "hüp", "hüüüp"][i], at: world(560, 400), color: 0xB9835A, size: 11, v: CGVector(dx: 26, dy: 30), life: 0.9)
        }
        if once(3, p > 0.68) { brainV -= 130; flash = ("Oh be… buz gibi. 🧋", 0xFFC21A, now + 2) }
    }

    func tickSalcaCool(_ p: CGFloat, _ now: CFTimeInterval, _ dt: CGFloat) {
        actLook = p > 0.3 && p < 0.44 ? pt(0.7, -0.1) : pt(0, 0)                   // gözlüğün üstünden yana bakar, göz kırpar
        if once(0, p > 0.32) { headV += 40 }
        if once(1, p > 0.7) {
            headV -= 50; brainV -= 90
            burst(.spark, at: world(612, 262), count: 5, speed: 20...60, life: 0.3...0.6, size: 3...5, colors: [0xFFFFFF, 0xFFE58A])
            flash = ("Dert etme, hallederiz. 😎", 0xFFC21A, now + 2)
        }
    }

    /// Prova: poşet ve kalpli gözlük takılır, pembe su tabancası üç kez fışkırtır
    func tickSalcaHeist(_ p: CGFloat, _ now: CFTimeInterval, _ dt: CGFloat) {
        actLook = p > 0.2 && p < 0.85 ? pt(0.7, 0) : pt(0, 0)
        if once(0, p > 0.2) { sqV += 0.8; flash = ("Eller yukarı! Kalbini ver! 💗", 0xFF6FAE, now + 2) }
        for i in 0..<3 where once(1 + i, p > 0.42 + CGFloat(i) * 0.1) {
            sqV += 0.3
            salcaSquirt(from: world(SalcaArt.muzzle.x, SalcaArt.muzzle.y), dir: 1, wide: false)
        }
        if once(4, p > 0.86) { brainV -= 100; flash = ("Provaydı canım. 💅", 0xFFC21A, now + 1.8) }
    }

    /// Su tabancasının fışkırttığı damlalar
    private func salcaSquirt(from muzzle: CGPoint, dir: CGFloat, wide: Bool) {
        for _ in 0..<7 {
            var q = Particle(kind: .sweat, p: muzzle, v: CGVector(dx: dir * .random(in: 130...250), dy: .random(in: 20...80)),
                             life: .random(in: 0.45...0.7), size: .random(in: 2.4...3.8), color: [0x8FDCFF, 0xBFEBFF, 0x5CC4FF].randomElement()!)
            q.gravity = 320
            q.wide = wide
            add(q)
        }
    }
}

// MARK: Ziyaret hareketleri

// Ad ağda gider: merge'den sonra değiştirme.
extension VisitAction {
    static let salcaRobbery = VisitAction("salcaRobbery")
    static let salcaTreat = VisitAction("salcaTreat")
}

extension PetController {
    /// Salça · Soygun!: pembe poşet ve kalpli gözlükle gelir, su tabancasını doğrultur; ev sahibi ellerini kaldırır, ıslanır,
    /// kalbi ördeğe uçar ve suç ortağı olarak gözünde kalpli gözlük kalır
    func guestSalcaRobbery(_ gu: Guest, at: Double, dt: CGFloat, now: CFTimeInterval, hostHead: CGPoint) {
        let gs = gu.s, steal = 2.3
        gs.act = at < 4.1 ? .salcaHeist : nil
        gs.actP = CGFloat(min(0.98, at / 4.1)); gs.aimSide = gu.face            // tabanca hep ev sahibine dönük; geri tepmeler %42, 52, 62
        gs.look = pt(gu.face, -0.1)
        gu.mouthT = at > 0.6 && at < 2.2 ? 1.15 : 1
        guestLunge(gu, reach: 128, e: lungeEnv(at, from: 0.3, hit: 0.9, hold: 3.3, back: 4.1), dt: dt)
        let face = hostFace(hostHead)
        if gu.once(200, at > 0.75) {
            wideGlyph("Eller yukarı!", at: petWorld(gs, 455, 60), color: 0xFF6FAE, size: 15 * max(0.6, gSize), v: CGVector(dx: 0, dy: 34), life: 1.3)
            if outgoing == nil && !state.dragging { poseUntil = now + 1.7; sqV += 1; beginReaction(look: pt(gu.dir * 0.9, 0), mouth: 1.2, for: 1.5) }   // ev sahibinin elleri havada
        }
        for i in 0..<3 where gu.once(201 + i, at > (0.42 + Double(i) * 0.1) * 4.1) {
            let m = petWorld(gs, 455 + gu.face * (SalcaArt.muzzle.x - 455), SalcaArt.muzzle.y)
            salcaSquirt(from: m, dir: gu.face, wide: true)
            burst(.sweat, at: face, count: 4, speed: 50...130, life: 0.3...0.6, size: 2.4...3.6, colors: [0x8FDCFF, 0xBFEBFF], gravity: 300, wide: true)
            if outgoing == nil && !state.dragging { headV -= 70; state.tilt = -gu.dir * 6 }
        }
        if at > steal && at < steal + 0.7 {                                     // çalınan kalp ev sahibinden ördeğe uçar
            let u = smooth01(CGFloat((at - steal) / 0.7)), to = petWorld(gs, 455, 560)
            if now > gu.nextGlyph {
                gu.nextGlyph = now + 0.06
                wideGlyph("♥", at: pt(face.x + (to.x - face.x) * u, face.y + (to.y - face.y) * u + sin(u * .pi) * 46 * gSize),
                          color: [0xFF4F8B, 0xFF86B8].randomElement()!, size: (18 - 5 * u) * max(0.6, gSize), v: CGVector(dx: 0, dy: 8), life: 0.4)
            }
        }
        if gu.once(210, at > steal + 0.7) {
            gu.sqV += 1.2
            wideGlyph("Kalbini çaldım!", at: petWorld(gs, 455, 60), color: 0xFF4F8B, size: 14 * max(0.6, gSize), v: CGVector(dx: 0, dy: 34), life: 1.3)
        }
        guard outgoing == nil, !state.dragging else { return }
        if at > steal && at < 4.0 { state.mark = max(state.mark, 0.9) }
        if gu.once(211, at > steal) {
            state.markKind = .heartShades; state.mark = 1
            soothe(0.5); hostHop(210); brainV -= 160
            flash = ("Kalbimi çaldı! 💘", 0xFF6FAE, now + 2.2)
        }
    }

    /// Salça · Kahve ısmarla: elindeki buzlu kahveyi ev sahibine uzatır, bardak ağzında kalır; iki yudumdan sonra kafein çarpar
    func guestSalcaTreat(_ gu: Guest, at: Double, dt: CGFloat, now: CFTimeInterval, hostHead: CGPoint) {
        let gs = gu.s, give = 0.9, land = 1.35
        gs.gestureSide = gu.face
        gs.gesture = at < 1.9 ? .open : nil
        gs.gestureP = steadyHand(at, up: 0.3, down: 1.4)
        gs.look = pt(gu.face, 0)
        guestLunge(gu, reach: 118, e: lungeEnv(at, from: 0.2, hit: 0.8, hold: 2.9, back: 3.6), dt: dt)
        let hand = petWorld(gs, 455 + gu.face * 330, 370), mouth = outgoing == nil ? world(charFX().mouth.x, charFX().mouth.y + 60) : hostHead
        if at > 0.25 && at < land {                                              // bardak avuçta, sonra küçük bir yayla ev sahibinin ağzına
            let u = smooth01(seg(CGFloat(at), CGFloat(give), CGFloat(land)))
            gu.prop = VisitProp(kind: .coffeeCup, p: pt(hand.x + (mouth.x - hand.x) * u, hand.y + (mouth.y - hand.y) * u + sin(u * .pi) * 24 * gSize), rot: gu.face * 8 * sin(u * .pi))
        } else { gu.prop = nil }
        if gu.once(212, at > 0.35) { wideGlyph("Benden olsun!", at: petWorld(gs, 455, 60), color: 0xFFC21A, size: 14 * max(0.6, gSize), v: CGVector(dx: 0, dy: 34), life: 1.2) }
        guard outgoing == nil, !state.dragging else { return }
        if at > land && at < 2.6 { state.markKind = .icedCoffee; state.mark = 1 }
        if gu.once(213, at >= land) { beginReaction(look: pt(0, 0.8), mouth: 0.6, for: 1.2); sqV += 0.6 }
        for i in 0..<2 where gu.once(214 + i, at > land + 0.3 + Double(i) * 0.45) {
            headV += 60
            glyph("hüüp", at: world(charFX().mouth.x + 90, charFX().mouth.y), color: 0xB9835A, size: 12, v: CGVector(dx: 24, dy: 32), life: 0.9)
        }
        if gu.once(216, at > 2.6) {                                              // kafein
            soothe(0.6); hostHop(330); brainV -= 260; sqV += 1.6
            beginReaction(look: pt(0, -0.3), mouth: 1.25, for: 1.2)
            burst(.spark, at: world(455, charFX().top), count: 9, speed: 60...170, life: 0.3...0.7, size: 3...5, colors: [0xFFE36B, 0xFFFFFF, 0xFFB000])
            flash = ("Turbo açıldı! ⚡️", 0xFFC21A, now + 2.2)
        }
        if at > 2.6 && at < 3.6 { state.tilt = 5 * CGFloat(sin(at * 34)) * (1 - seg(CGFloat(at), 2.6, 3.6)) }   // kafein titremesi
    }
}

// MARK: Ziyaret izleri ve nesneleri

extension HostMark {
    static let heartShades = HostMark("heartShades")
    static let icedCoffee = HostMark("icedCoffee")
}

/// ev sahibinin gözünde kalan pembe kalpli gözlük: kalın parlak çerçeve, dış üst köşesi kedi gözü gibi sivri
func paintHeartShadesMark(_ g: GraphicsContext, _ t: Double, _ s: PetState, _ a: MarkAnchors) {
    let r = min(max(a.span * 0.44, 46), 92)
    var bridge = Path()
    bridge.move(to: pt(a.e0.x + r * 0.7, a.e0.y - r * 0.2))
    bridge.addQuadCurve(to: pt(a.e1.x - r * 0.7, a.e1.y - r * 0.2), control: pt((a.e0.x + a.e1.x) / 2, a.e0.y - r * 0.5))
    g.stroke(bridge, with: .color(hex(0xD65C92)), style: StrokeStyle(lineWidth: r * 0.34, lineCap: .round))
    g.stroke(bridge, with: .color(hex(0xF88DB9)), style: StrokeStyle(lineWidth: r * 0.34 - 10, lineCap: .round))
    for (e, side) in [(a.e0, -1), (a.e1, 1)] as [(CGPoint, CGFloat)] {
        var lg = g
        lg.translateBy(x: e.x, y: e.y)
        lg.scaleBy(x: side, y: 1)                                                // sağ cam gibi çizilir, solda aynalanır
        lg.rotate(by: .degrees(6))
        let frame = salcaHeart(.zero, r * 1.06), lens = salcaHeart(pt(-r * 0.02, r * 0.02), r * 0.76)
        var tip = Path()
        tip.move(to: pt(r * 0.5, -r * 0.8))
        tip.addQuadCurve(to: pt(r * 1.42, -r * 0.98), control: pt(r * 0.95, -r * 0.82))
        tip.addQuadCurve(to: pt(r * 0.9, r * 0.2), control: pt(r * 1.36, -r * 0.3))
        tip.closeSubpath()
        for q in [tip, frame] { lg.stroke(q, with: .color(hex(0xC9447F)), style: StrokeStyle(lineWidth: 10, lineJoin: .round)) }
        for q in [tip, frame] { lg.fill(q, with: .linearGradient(Gradient(colors: [hex(0xFFA9CB), hex(0xEE74A8)]), startPoint: pt(0, -r), endPoint: pt(0, r))) }
        lg.fill(lens, with: grad(lens, [(0, 0x4A2136), (1, 0x260D18)]))
        lg.fill(Path(roundedRect: CGRect(x: r * 0.16, y: -r * 0.42, width: r * 0.34, height: r * 0.2), cornerRadius: r * 0.07), with: .color(.white.opacity(0.7)))
        lg.stroke(line(r * 0.55, -r * 0.84, r * 1.12, -r * 0.88), with: .color(.white.opacity(0.7)), style: StrokeStyle(lineWidth: 8, lineCap: .round))
    }
}

/// Tek parça kalp (ortak `heartShape` üç parçadır, kenar çizgisi içeride görünür)
func salcaHeart(_ c: CGPoint, _ r: CGFloat) -> Path {
    var p = Path()
    p.move(to: pt(c.x, c.y + r * 0.95))
    p.addCurve(to: pt(c.x - r, c.y - r * 0.28), control1: pt(c.x - r * 0.35, c.y + r * 0.62), control2: pt(c.x - r, c.y + r * 0.25))
    p.addCurve(to: pt(c.x, c.y - r * 0.42), control1: pt(c.x - r, c.y - r * 0.98), control2: pt(c.x - r * 0.18, c.y - r * 0.98))
    p.addCurve(to: pt(c.x + r, c.y - r * 0.28), control1: pt(c.x + r * 0.18, c.y - r * 0.98), control2: pt(c.x + r, c.y - r * 0.98))
    p.addCurve(to: pt(c.x, c.y + r * 0.95), control1: pt(c.x + r, c.y + r * 0.25), control2: pt(c.x + r * 0.35, c.y + r * 0.62))
    p.closeSubpath()
    return p
}

/// ağzın önünde buzlu kahve: pipet ağza değer, kahve iz söndükçe azalır
func paintIcedCoffeeMark(_ g: GraphicsContext, _ t: Double, _ s: PetState, _ a: MarkAnchors) {
    let k = min(min(max(a.span / 140, 1.15), 1.4), max(0.85, (806 - a.m.y) / 178))   // ağzı alçak ev sahibinde (Mochi) bardak yere taşmaz
    var cg = g
    cg.translateBy(x: a.m.x + 8 * k, y: a.m.y + 108 * k)
    cg.scaleBy(x: k, y: k)
    paintSalcaCup(cg, level: 0.35 + 0.4 * s.mark)
}

/// Buzlu kahve bardağı (SVG birimi, orijin bardağın ortası; pipetin ucu (-8, -108))
func paintSalcaCup(_ g: GraphicsContext, level: CGFloat) {
    let cup = svgPath("M-46 -56 L46 -56 L35 58 Q34 66 26 66 L-26 66 Q-34 66 -35 58 Z")
    g.stroke(line(4, -40, -8, -104), with: .color(hex(0x1C181D)), style: StrokeStyle(lineWidth: 12, lineCap: .round))
    g.fill(cup, with: .color(hex(0xF4F1EE, 0.6)))
    var inside = g
    inside.clip(to: cup)
    let top = 66 - 122 * min(1, max(0, level))
    let coffee = Path(CGRect(x: -50, y: top, width: 100, height: 70 - top))
    inside.fill(coffee, with: grad(coffee, [(0, 0x5A2E17), (1, 0x2A130A)]))
    for (x, y, r) in [(-16, 6, -12), (17, 14, 16)] as [(CGFloat, CGFloat, CGFloat)] {
        var ice = inside
        ice.rotate(r, around: pt(x, top + y))
        ice.fill(Path(roundedRect: CGRect(x: x - 14, y: top + y - 14, width: 28, height: 28), cornerRadius: 7), with: .color(hex(0xE7C7A6, 0.55)))
    }
    for x in [-20, 2, 22] as [CGFloat] {                                         // bardağın kabartma olukları
        inside.fill(Path(roundedRect: CGRect(x: x - 4, y: top + 34, width: 8, height: 70), cornerRadius: 4), with: .color(hex(0xA9673A, 0.45)))
    }
    inside.fill(Path(roundedRect: CGRect(x: -36, y: -44, width: 9, height: 86), cornerRadius: 4.5), with: .color(.white.opacity(0.55)))
    g.stroke(cup, with: .color(hex(0xC9BDB4)), style: StrokeStyle(lineWidth: 8, lineJoin: .round))
    let lid = Path(roundedRect: CGRect(x: -54, y: -68, width: 108, height: 18), cornerRadius: 9)
    g.fill(lid, with: .color(hex(0xFFFFFF, 0.9)))
    g.stroke(lid, with: .color(hex(0xC9BDB4)), lineWidth: 8)
}

extension VisitProp.Kind {
    static let coffeeCup = VisitProp.Kind("coffeeCup")
}

/// Salça'nın uzattığı bardak (nokta biriminde, merkez 0,0)
func paintCoffeeCupProp(_ g: GraphicsContext, _ pr: VisitProp) {
    var cg = g
    cg.scaleBy(x: kScale * 1.1, y: kScale * 1.1)
    paintSalcaCup(cg, level: 0.75)
}

// MARK: Önizlemeler (DockPet --render; art bible 11)

private let salcaPreviews: [PosePreview] = [
        ("salca_idle", { _ in gChar = .salca }),
        ("salca_look", { gChar = .salca; $0.look = CGPoint(x: 0.9, y: 0.4) }),
        ("salca_drag", { gChar = .salca; $0.dragging = true; $0.airborne = true; $0.tilt = 12; $0.mouth = 1.12; $0.brainDY = -18 }),
        ("salca_wave", { gChar = .salca; $0.waving = true; $0.mouth = 1.12 }),
        ("salca_hover", { gChar = .salca; $0.brainHover = true; $0.clipCount = 7; $0.hint = "Pano geçmişi · 7" }),
        ("salca_bored", { gChar = .salca; $0.bored = 1; $0.mouth = 0.78; $0.look = CGPoint(x: -0.6, y: 0.5) }),
        ("salca_sleep", { gChar = .salca; $0.sleep = 1; $0.mouth = 0.4 }),
        ("salca_angry", { s in gChar = .salca; s.anger = 0.8; s.stomping = true; s.mouth = 0.5; s.look = CGPoint(x: 0.3, y: 0.3) }),
        ("salca_nah", { s in gChar = .salca; s.anger = 0.75; s.gesture = .nah; s.gestureP = 0.5; s.gestureSide = 1; s.mouth = 1.15 }),
        ("salca_rage", { s in gChar = .salca; s.anger = 1; s.rage = 1; s.mouth = 1.3; s.brainDY = -40 }),
        ("salca_coffee", { gChar = .salca; $0.act = .salcaCoffee; $0.actP = 0.4 }),
        ("salca_cool", { gChar = .salca; $0.act = .salcaCool; $0.actP = 0.54 }),
        ("salca_heist", { gChar = .salca; $0.act = .salcaHeist; $0.actP = 0.52; $0.mouth = 1.1 })
]

private let salcaVisitPreviews: [VisitPreview] = [
        VisitPreview(name: "visit_highfive_salca", guest: .salca, host: .fox, setup: { h, g in raiseHand(g, .open); g.gestureSide = 1; raiseHand(h, .open); h.gestureSide = -1; return (highFiveReach(.salca, .fox), nil) }),
        VisitPreview(name: "visit_poke_salca", guest: .salca, host: .aira, setup: { h, g in raiseHand(g, .point); g.gestureSide = 1; h.tilt = 9; return (CharKind.salca.def.punchReach, nil) }),
        VisitPreview(name: "visit_salcarobbery_mochi", guest: .salca, host: .blob, setup: salcaRobberySetup),
        VisitPreview(name: "visit_salcarobbery_komiser", guest: .salca, host: .komiser, setup: salcaRobberySetup),
        VisitPreview(name: "visit_salcarobbery_up", guest: .salca, host: .pati, setup: { h, g in g.act = .salcaHeist; g.actP = 0.42; g.aimSide = 1; g.mouth = 1.15; h.posing = true; h.mouth = 1.2; return (128, nil) }),
        VisitPreview(name: "visit_salcatreat_mochi", guest: .salca, host: .blob, setup: salcaTreatSetup),
        VisitPreview(name: "visit_salcatreat_komiser", guest: .salca, host: .komiser, setup: salcaTreatSetup)
]

private let salcaRobberySetup: MoveSetup = { h, g in
    g.act = .salcaHeist; g.actP = 0.66; g.aimSide = 1; g.mouth = 1.1; h.markKind = .heartShades; h.mark = 1; h.mouth = 1.2; h.tilt = 4
    return (128, nil) }

private let salcaTreatSetup: MoveSetup = { h, g in
    raiseHand(g, .open); g.gestureSide = 1; h.markKind = .icedCoffee; h.mark = 1; h.look = CGPoint(x: 0, y: 0.8); h.mouth = 0.6
    return (118, nil) }
