import SwiftUI

// Alev: kimlik, ölçüler ve davranış. Çizimi AlevArt.swift'te.
extension CharacterDef {
    static let alev = CharacterDef(
        title: "Alev", askLabel: "Alev'e sor", genitive: "Alev'in", dative: "Alev'e",
        jokeWord: "ejderha",
        persona: "Sen Alev'sin: macOS Dock'unun üstünde yaşayan, pembe, pofuduk peluş ejderha kostümü giymiş, kendini korkunç bir ejderha sanan ama ateş yerine kalp püskürten, cesur, dramatik ve minicik bir kedi yavrusu masaüstü asistanı. Arada kükremeye çalışır, 'Miyav!' diye kükrersin.",
        burst: [0xFF7FA3, 0x7CC4B1, 0xFFD36B],
        fx: .alev, draw: drawAlev,
        brainHit: .rect(CGRect(x: 295, y: 92, width: 320, height: 160)),   // kapüşondaki ejderha başı
        punchReach: 84, highFivePalm: pt(304, 414),
        quirks: [Quirk(act: .alevFire, title: "Ateş püskürtme", duration: 4.6, tick: PetController.tickAlevFire),
            Quirk(act: .alevTail, title: "Kuyruk savurma", duration: 4.2, tick: PetController.tickAlevTail),
            Quirk(act: .alevRoar, title: "Kükreme", duration: 3.8, tick: PetController.tickAlevRoar)],
        moves: [VisitMove(action: .alevHeartFire, title: "Kalpli alev", icon: "flame.fill", duration: 3.6, fallback: .heart, run: { c, gu, t in c.guestAlevHeartFire(gu, at: t.at, dt: t.dt, now: t.now, hostHead: t.hostHead) }),
            VisitMove(action: .alevDragonize, title: "Ejderha yap", icon: "lizard.fill", duration: 3.8, fallback: .dance, run: { c, gu, t in c.guestAlevDragonize(gu, at: t.at, dt: t.dt, now: t.now, hostHead: t.hostHead) })],
        marks: [.dragonHood: paintDragonHoodMark],
        laugh: ["mır", "hi", "miyav"],
        previews: alevPreviews, visitPreviews: alevVisitPreviews)
}

// MARK: Tuhaflıklar

// Çizim bunları `s.act == .alevFire` diye okur. Ham değer kısayol ayarında saklanır.
extension PetAct {
    static let alevFire = PetAct("alevFire")
    static let alevTail = PetAct("alevTail")
    static let alevRoar = PetAct("alevRoar")
}

/// Anahtar anlar: bakış, ağız, sıçrama, parçacık, yazı (p: 0…1)
extension PetController {
    func tickAlevFire(_ p: CGFloat, _ now: CFTimeInterval, _ dt: CGFloat) {
        actLook = p < 0.34 ? pt(0, -0.5) : (p < 0.68 ? pt(0, 0.6) : pt(0, 0.3))
        if once(0, p > 0.06) { flash = ("Ateşimi görün! 🐲", 0xFF7FA3, now + 1.6) }
        for i in 0..<6 where once(1 + i, p > 0.38 + CGFloat(i) * 0.045) {        // ateş değil, kalp çıkar
            let side: CGFloat = i % 2 == 0 ? -1 : 1
            glyph("♥", at: world(455 + side * 40, 500), color: [0xFF6F91, 0xFFA3B8, 0xFF4F7B][i % 3], size: 12 + CGFloat(i % 3) * 2,
                  v: CGVector(dx: side * (24 + CGFloat(i) * 7), dy: 10 + CGFloat(i) * 5), life: 1.3)
        }
        if once(8, p > 0.36) { sqV += 1.1; headV += 110 }
        if once(9, p > 0.72) { headV -= 80; brainV -= 120; flash = ("Yine kalp çıktı… 💕", 0xFF8FB0, now + 1.8) }
    }

    func tickAlevTail(_ p: CGFloat, _ now: CFTimeInterval, _ dt: CGFloat) {
        actLook = p < 0.5 ? pt(0.9, 0.6) : pt(0, 0)
        if once(0, p > 0.48) { sqV += 1.4; brainV -= 150; flash = ("Hoop! Kuyruğum ağır geldi! 😵‍💫", 0xFF7FA3, now + 1.8) }
        if once(1, p > 0.84) { headV -= 90 }
    }

    func tickAlevRoar(_ p: CGFloat, _ now: CFTimeInterval, _ dt: CGFloat) {
        actLook = p > 0.72 ? pt(-0.5, 0.6) : pt(0, -0.1)
        if once(0, p > 0.27) {
            sqV -= 1.2; headV -= 120; brainV -= 220
            glyph("MİYAAAV!", at: world(455, 90), color: 0xFF5A6E, size: 17, v: CGVector(dx: 0, dy: 34), life: 1.5)
            burst(.spark, at: world(455, 180), count: 8, speed: 60...150, life: 0.3...0.6, size: 3...5, colors: [0xFFD36B, 0x9ADBC8, 0xFF8FB0])
        }
        if once(1, p > 0.76) { flash = ("Korktun mu? 👉👈", 0xFF8FB0, now + 1.8) }
    }
}

// MARK: Ziyaret hareketleri

// Ad ağda gider: merge'den sonra değiştirme.
extension VisitAction {
    static let alevHeartFire = VisitAction("alevHeartFire")
    static let alevDragonize = VisitAction("alevDragonize")
}

extension PetController {
    /// Alev · Kalpli alev: derin nefes alıp ev sahibine kalpten bir alev üfler; ev sahibi pembeye boyanıp erir
    func guestAlevHeartFire(_ gu: Guest, at: Double, dt: CGFloat, now: CFTimeInterval, hostHead: CGPoint) {
        let gs = gu.s, blow = 1.05, stop = 2.2
        gs.act = at < 3.2 ? .alevFire : nil
        // nefes (%0–34) 1,05 sn'de, üfleme (%36–64) `stop`'a kadar, sonra gurur
        gs.actP = at < blow ? CGFloat(at / blow) * 0.36 : at < stop ? 0.36 + CGFloat((at - blow) / (stop - blow)) * 0.28 : min(1, 0.66 + CGFloat(at - stop) * 0.34)
        gs.look = pt(gu.face, 0); gs.aimSide = gu.face                          // alev ev sahibine döner
        gs.tilt = gu.face * 7 * smooth01(seg(CGFloat(at), 1.0, 1.25)) * (1 - smooth01(seg(CGFloat(at), 2.1, 2.5)))   // üflerken öne eğilir
        guestLunge(gu, reach: 122, e: lungeEnv(at, from: 0.1, hit: 0.7, hold: 2.7, back: 3.4), dt: dt)
        let face = hostFace(hostHead)
        if at > blow && at < stop && now > gu.nextGlyph {
            gu.nextGlyph = now + 0.045
            let mouth = petWorld(gs, 455 + gu.face * 60, 470)
            let time: CGFloat = 0.42, spread = CGFloat.random(in: -34...34) * gSize
            wideGlyph("♥", at: mouth, color: [0xFF5A6E, 0xFF6F91, 0xFFA3B8, 0xFFD36B].randomElement()!, size: .random(in: 10...19) * max(0.6, gSize),
                      v: CGVector(dx: (face.x - mouth.x) / time, dy: (face.y - mouth.y + spread) / time), life: time * 1.15)
        }
        guard outgoing == nil, !state.dragging else { return }
        if gu.once(220, at > 0.3) { beginReaction(look: pt(gu.dir * 0.9, 0), mouth: 0.8, for: 0.9) }
        if gu.once(221, at > blow + 0.35) {
            state.tintColor = 0xFF9CBC; state.tint = 0.16                          // hafif: koyu ev sahibi çamurlaşmasın
            soothe(0.7); sqV += 1.2; headV += 80
            beginReaction(look: pt(gu.dir * 0.4, 0.3), mouth: 1.15, for: 1.8)
            flash = ("İçim eridi! 🥰", 0xFF8FB0, now + 2.2)
        }
        if at > blow + 0.35 && at < stop { state.tint = 0.16; state.tilt = -gu.dir * 5 }
        if gu.once(222, at > 2.5) { gu.sqV += 1; wideGlyph("Yandın!", at: petWorld(gs, 455, 60), color: 0xFF5A6E, size: 14 * max(0.6, gSize), v: CGVector(dx: 0, dy: 34), life: 1) }
    }

    /// Alev · Ejderha yap: patisiyle ev sahibinin başına küçük bir ejderha kapüşonu geçirir, sonra ikisi birlikte kükrer
    func guestAlevDragonize(_ gu: Guest, at: Double, dt: CGFloat, now: CFTimeInterval, hostHead: CGPoint) {
        let gs = gu.s, put = 1.0, roar = 1.9
        gs.look = pt(gu.face, -0.3)
        if at < roar {
            gs.gestureSide = gu.face
            gs.gesture = at < put + 0.6 ? .open : nil
            gs.gestureP = steadyHand(at, up: 0.35, down: put + 0.1)
        } else {
            gs.gesture = nil
            gs.act = at < 3.3 ? .alevRoar : nil
            gs.actP = min(1, 0.26 + CGFloat((at - roar) / 1.4) * 0.6)
            gu.mouthT = at < 2.9 ? 1.3 : 1
        }
        guestLunge(gu, reach: 96, e: lungeEnv(at, from: 0.2, hit: 0.85, hold: 1.5, back: 1.95), dt: dt)
        if gu.once(223, at > 0.3) { wideGlyph("Sen de ejderhasın!", at: petWorld(gs, 455, 60), color: 0xFF7FA3, size: 13 * max(0.6, gSize), v: CGVector(dx: 0, dy: 34), life: 1.2) }
        if gu.once(224, at >= roar) {
            gu.sqV -= 1.2; gu.brainV -= 200
            wideGlyph("MİYAAAV!", at: petWorld(gs, 455, 40), color: 0xFF5A6E, size: 16 * max(0.6, gSize), v: CGVector(dx: 0, dy: 30), life: 1.2)
        }
        guard outgoing == nil, !state.dragging else { return }
        if at > put && at < 3.6 { state.mark = max(state.mark, 0.9) }
        if gu.once(225, at >= put) {
            state.markKind = .dragonHood; state.mark = 1
            sqV += 1.1; headV += 90
            beginReaction(look: pt(0, -0.9), mouth: 1.05, for: 0.9)
            burst(.spark, at: world(455, charFX().top), count: 8, speed: 50...130, life: 0.3...0.6, size: 3...5, colors: [0x9ADBC8, 0xFFD36B, 0xFF8FB0])
        }
        if gu.once(226, at >= roar + 0.3) {
            soothe(0.4); poseUntil = now + 1.1; hostHop(230)
            beginReaction(look: pt(0, -0.2), mouth: 1.3, for: 1.1)
            glyph("RAAWR!", at: world(455, charFX().top - 60), color: 0xFF7FA3, size: 16, v: CGVector(dx: 0, dy: 34), life: 1.3)
            flash = ("Ben ejderhayım! 🐉", 0xFF7FA3, now + 2.2)
        }
    }
}

// MARK: Ziyaret izleri

extension HostMark {
    static let dragonHood = HostMark("dragonHood")
}

/// ev sahibinin başına oturan küçük ejderha kapüşonu: pembe peluş başlık, su yeşili burun ve pullar, düğme gözler, iki krem boynuz, mercan ibik
func paintDragonHoodMark(_ g: GraphicsContext, _ t: Double, _ s: PetState, _ a: MarkAnchors) {
    let k = min(max(a.span / 135, 1.05), 1.5)
    var hg = g
    hg.translateBy(x: 455, y: a.top + max(26 * k, min(84, (a.e0.y - a.top) * 0.3)))   // uzun tepelikli başlarda (Komiser'in sireni) kapüşon aşağı iner
    hg.scaleBy(x: k, y: k)
    let edge = StrokeStyle(lineWidth: 8 / k, lineCap: .round, lineJoin: .round)
    for side in [-1, 1] as [CGFloat] {
        var cg = hg
        cg.scaleBy(x: side, y: 1)
        let horn = svgPath("M46 -66 C46 -92 50 -104 58 -122 C64 -136 80 -132 80 -118 C80 -110 78 -106 78 -100 C88 -108 104 -106 106 -94 C108 -82 94 -78 90 -64 Z")
        cg.fill(horn, with: grad(horn, [(0, 0xFCEAC6), (1, 0xE8C084)]))
        cg.stroke(horn, with: .color(hex(0xBD9055)), style: edge)
    }
    let crest = svgPath("M-34 -70 Q-34 -104 -14 -100 Q-8 -128 8 -120 Q26 -112 18 -96 Q40 -98 34 -70 Z")
    hg.fill(crest, with: grad(crest, [(0, 0xFF9A92), (1, 0xF0636E)]))
    hg.stroke(crest, with: .color(hex(0xC94C5E)), style: edge)
    let cap = svgPath("M-132 24 C-136 -58 -78 -88 0 -88 C78 -88 136 -58 132 24 Q0 -14 -132 24 Z")
    hg.fill(cap, with: grad(cap, [(0, 0xFFDCE4), (1, 0xF4A6BB)]))
    var scales = hg                                                              // burundan ibiğe çıkan pul şeridi
    scales.clip(to: cap)
    for (x, y) in [(-22, -84), (0, -84), (22, -84), (-11, -68), (11, -68), (-33, -68), (33, -68)] as [(CGFloat, CGFloat)] {
        let cell = ellipse(x, y, 12, 13)
        scales.fill(cell, with: .color(hex(0x86C9B8)))
        scales.stroke(cell, with: .color(hex(0x4B8C81, 0.7)), lineWidth: 4 / k)
    }
    hg.stroke(cap, with: .color(hex(0xD8748F)), style: edge)
    let snout = ellipse(0, -30, 58, 25)
    hg.fill(snout, with: grad(snout, [(0, 0xB4E3D3), (1, 0x74BBA9)]))
    hg.stroke(snout, with: .color(hex(0x4B8C81)), style: edge)
    for side in [-1, 1] as [CGFloat] {
        hg.fill(ellipse(side * 18, -35, 6, 5), with: .color(hex(0x2F5E57)))
        hg.fill(ellipse(side * 76, -38, 14, 16), with: .color(hex(0x1C1226)))
        hg.fill(ellipse(side * 76 + 4, -44, 5, 5.5), with: .color(.white))
        hg.fill(ellipse(side * 98, -16, 12, 9), with: .color(hex(0xFF8FA6, 0.75)))
    }
    for i in 0..<15 {                                                            // peluş kenar: üst üste binen yumuşak tutamlar
        let u = CGFloat(i) / 14 * 2 - 1
        let tuft = ellipse(u * 130, 6 + 18 * u * u + (i % 2 == 0 ? 2 : -3), 17, 16)
        hg.fill(tuft, with: grad(tuft, [(0, 0xFFEDF1), (1, 0xF9C3D0)]))
    }
    for side in [-1, 1] as [CGFloat] {
        hg.fill(svgPath(side < 0 ? "M-50 -6 L-32 -8 L-42 16 Z" : "M50 -6 L32 -8 L42 16 Z"), with: .color(hex(0xFFFDF8)))
    }
}

// MARK: Önizlemeler (DockPet --render; art bible 11)

private let alevPreviews: [PosePreview] = [
        ("alev_idle", { _ in gChar = .alev }),
        ("alev_look", { gChar = .alev; $0.look = CGPoint(x: 0.9, y: 0.4) }),
        ("alev_drag", { gChar = .alev; $0.dragging = true; $0.airborne = true; $0.tilt = 12; $0.mouth = 1.12; $0.brainDY = -18 }),
        ("alev_wave", { gChar = .alev; $0.waving = true; $0.mouth = 1.12 }),
        ("alev_hover", { gChar = .alev; $0.brainHover = true; $0.clipCount = 7; $0.hint = "Pano geçmişi · 7" }),
        ("alev_bored", { gChar = .alev; $0.bored = 1; $0.mouth = 0.78; $0.look = CGPoint(x: -0.6, y: 0.5) }),
        ("alev_sleep", { gChar = .alev; $0.sleep = 1; $0.mouth = 0.4 }),
        ("alev_angry", { s in gChar = .alev; s.anger = 0.8; s.stomping = true; s.mouth = 0.5; s.look = CGPoint(x: 0.3, y: 0.3) }),
        ("alev_nah", { s in gChar = .alev; s.anger = 0.75; s.gesture = .nah; s.gestureP = 0.5; s.gestureSide = 1; s.mouth = 1.15 }),
        ("alev_rage", { s in gChar = .alev; s.anger = 1; s.rage = 1; s.mouth = 1.3; s.brainDY = -40 }),
        ("alev_fire_inhale", { gChar = .alev; $0.act = .alevFire; $0.actP = 0.26 }),
        ("alev_fire", { gChar = .alev; $0.act = .alevFire; $0.actP = 0.54 }),
        ("alev_tail", { gChar = .alev; $0.act = .alevTail; $0.actP = 0.4 }),
        ("alev_tail_dizzy", { gChar = .alev; $0.act = .alevTail; $0.actP = 0.68 }),
        ("alev_roar", { gChar = .alev; $0.act = .alevRoar; $0.actP = 0.48; $0.mouth = 1.3 })
]

private let alevVisitPreviews: [VisitPreview] = [
        VisitPreview(name: "visit_highfive_alev", guest: .alev, host: .fox, setup: { h, g in raiseHand(g, .open); g.gestureSide = 1; raiseHand(h, .open); h.gestureSide = -1; return (highFiveReach(.alev, .fox), nil) }),
        VisitPreview(name: "visit_poke_alev", guest: .alev, host: .aira, setup: { h, g in raiseHand(g, .point); g.gestureSide = 1; h.tilt = 9; return (CharKind.alev.def.punchReach, nil) }),
        VisitPreview(name: "visit_alevheartfire_mochi", guest: .alev, host: .blob, setup: alevFireSetup),
        VisitPreview(name: "visit_alevheartfire_komiser", guest: .alev, host: .komiser, setup: alevFireSetup),
        VisitPreview(name: "visit_alevdragonize_mochi", guest: .alev, host: .blob, setup: alevDragonSetup),
        VisitPreview(name: "visit_alevdragonize_komiser", guest: .alev, host: .komiser, setup: alevDragonSetup),
        VisitPreview(name: "visit_alevdragonize_put", guest: .alev, host: .aira, setup: { h, g in raiseHand(g, .open); g.gestureSide = 1; h.markKind = .dragonHood; h.mark = 1; h.look = CGPoint(x: 0, y: -0.9); return (96, nil) })
]

private let alevFireSetup: MoveSetup = { h, g in
    g.act = .alevFire; g.actP = 0.54; g.aimSide = 1; g.tilt = 7; g.look = CGPoint(x: 1, y: 0); h.tint = 0.16; h.tintColor = 0xFF9CBC; h.mouth = 1.15; h.tilt = 5
    return (122, nil) }

private let alevDragonSetup: MoveSetup = { h, g in
    g.act = .alevRoar; g.actP = 0.48; g.mouth = 1.3; h.markKind = .dragonHood; h.mark = 1; h.posing = true; h.mouth = 1.3
    return (150, nil) }
