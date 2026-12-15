import SwiftUI

extension PetController {
    // MARK: Baskın: hedefin ekranı (akış ve kurallar VisitSession+Raid.swift'te, puan ve tabela Raid.swift'te)

    /// Baskının bir karesi: baskıncılar iki kenardan koşarak gelir, ev sahibinin iki yanına dizilir, savunma boyunca
    /// hareketlerini tur tur oynar (vuruş baskıncılara puan); tıklanan uçarak ekrandan çıkar (ev sahibine puan), 3 sn sonra
    /// koşarak döner. Savunma bitince sonuç tabelada, sonra baskıncılar koşarak gider
    func raidTick(_ r: Raid, t: Double, dt: CGFloat, now: CFTimeInterval) {
        showFxLayer()
        let w = winSize().width
        let phase = r.phase(t)
        let hostX = petFrame.midX
        let scr = r.raiders.first?.gu.screen ?? body.currentScreen(for: petFrame).frame
        let face = hostFace(world(455, 330))

        if r.once(0) {
            if mood.sleeping { mood.wake(startle: true) }
            beginReaction(look: CGPoint(x: 0, y: 0.1), mouth: 1.25, for: r.enterT)
            flash = ("Baskın! 😱", 0xFF5A3C, now + 2.2)
        }
        if phase == .fight && r.once(1) {
            for (i, rd) in r.raiders.enumerated() { rd.cycle0 = now + 0.3 + Double(i) * 0.37 }   // aynı anda vurmasınlar
        }
        if phase == .outro && r.once(2) {
            if r.defended {
                hostHop(760)
                soothe(0.5)
                flash = ("Savundum! 😎", 0x9BE04A, now + 2.6)
                burst(.spark, at: face, count: 22, speed: 90...260, life: 0.6...1.2, size: 3...6,
                      colors: [0xA8F07A, 0xFFE36B, 0x8FFFF0, 0xFFFFFF], up: true, gravity: 260)
            } else {
                headV -= 140; brainV -= 220
                flash = ("Yenildim… 😵", 0xFF8A4A, now + 2.6)
            }
        }

        var draws: [GuestDraw] = []
        for (i, rd) in r.raiders.enumerated() {
            let gu = rd.gu, gs = gu.s
            guestSprings(gu, dt: dt)
            gu.prop = nil
            gu.beam = nil
            gs.walking = false
            let base = max(scr.minX + w * 0.25, min(scr.maxX - w * 0.25, hostX + rd.side * rd.gap))
            switch phase {
            case .waiting:
                break
            case .entering:
                let u = CGFloat(min(1, t / rd.enterT))
                gu.x = gu.edgeX + (base - gu.edgeX) * u
                gs.walking = u < 1
                if u < 1 { gs.walkPhase += dt * 15 }
                gs.facing = gu.face
                gs.anger = 0.6
                gs.look = CGPoint(x: gu.face * 0.9, y: 0.1)
            case .fight, .outro:
                if case .fighting = rd.state, phase == .fight {
                    raiderAttack(r, i, rd, base: base, hostX: hostX, face: face, t: t, dt: dt, now: now)
                } else {
                    raiderLoose(r, rd, base: base, won: phase == .outro && !r.defended, dt: dt, now: now)
                }
            case .exit:
                if r.once(10 + i) { gu.exitFromX = gu.x; rd.state = .fighting; gs.tilt = 0; gs.squint = 0; gs.rage = 0 }
                let u = CGFloat(min(1, (t - r.fightEnd - kRaidOutro) / r.exitT))
                gu.x = gu.exitFromX + (gu.edgeX - gu.exitFromX) * u
                gs.walking = true
                gs.walkPhase += dt * 16
                gs.facing = gu.dir
                gs.look = CGPoint(x: gu.dir * 0.9, y: 0.1)
                gs.gesture = nil
            }
            guestMouth(gu, dt: dt)
            gs.origin = pt(gu.x - w / 2, gu.ground + gu.lift)
            if gu.x > scr.minX - w && gu.x < scr.maxX + w {
                draws.append(GuestDraw(s: gs, name: rd.name, text: "", showText: false, prop: gu.prop, beam: gu.beam))
            }
        }
        state.raiders = draws

        let area = NSScreen.screens.first { $0.frame == scr }?.visibleFrame ?? scr
        var hud = RaidHUD(hits: r.hits, flings: r.flings, left: r.left(t), at: pt(area.midX, area.maxY - 12))
        switch phase {
        case .waiting, .entering:
            hud.title = "⚔️ Baskın!"
            hud.sub = raidNames(r.raiders.map(\.name)) + " saldırıyor"
        case .fight where t - r.enterT < 1.8:
            hud.title = "Saldıranlara tıkla! 🛡️"
        case .outro, .exit:
            let v = raidVerdict(hits: r.hits, flings: r.flings)
            hud.title = v.title
            hud.sub = v.sub
        default:
            break
        }
        state.raidHUD = hud
        updateRaidHitPanels(r, t: t)
    }

    /// "Ali, Ayşe ve Can"
    func raidNames(_ names: [String]) -> String {
        names.count < 2 ? names.joined() : names.dropLast().joined(separator: ", ") + " ve " + names.last!
    }

    /// Baskıncı yerinde: hareketini tur tur oynar. Lazerci ilk turda ekrana yazısını yazar, sonra ev sahibini dağlar
    private func raiderAttack(_ r: Raid, _ i: Int, _ rd: Raider, base: CGFloat, hostX: CGFloat, face: CGPoint,
                              t: Double, dt: CGFloat, now: CFTimeInterval) {
        let gu = rd.gu, gs = gu.s, k = max(0.6, gSize)
        gs.facing = gu.face
        gs.tilt = 0
        let c = now - rd.cycle0
        guard c >= 0 else {                                                   // dönüşten sonra soluklanır
            gu.x += (base - gu.x) * min(1, dt * 8)
            gs.look = CGPoint(x: gu.face * 0.9, y: 0.1)
            gs.gesture = nil
            return
        }
        if rd.move == .laser && !rd.laserDone {
            guestLaser(gu, at: c, dt: dt, now: now)
            gu.x += (base - gu.x) * min(1, dt * 8)
            let write = gu.laser?.write ?? 2
            if !rd.laserScored && c >= kLaserWindUp + write {
                rd.laserScored = true
                if r.hit(i, t: t) { raidPoint(face, k: k) }
            }
            if c >= kLaserWindUp + write + 0.4 { rd.laserDone = true; rd.cycle0 = now + 0.2; rd.lastHit = -1; gs.squint = 0 }
            return
        }
        let (period, hitAt) = raidCycle(rd.move)
        let n = Int(c / period), a = c - Double(n) * period
        let visitor = gs.charOverride ?? .fallback
        switch rd.move {
        case .pie:
            gu.x += (base - gu.x) * min(1, dt * 8)
            let throwAt = 0.6, fly = hitAt - throwAt
            gs.gestureSide = gu.face
            gs.gesture = a < throwAt + 0.4 ? .open : nil
            gs.gestureP = steadyHand(a, up: 0.35, down: throwAt)
            let hand = petWorld(gs, 455 + gu.face * 230, 380)
            if a < throwAt {
                gu.prop = VisitProp(kind: .pie, p: hand)
            } else if a < hitAt {
                let u = CGFloat((a - throwAt) / fly)
                gu.prop = VisitProp(kind: .pie, p: pt(hand.x + (face.x - hand.x) * u, hand.y + (face.y - hand.y) * u + 60 * k * 4 * u * (1 - u)),
                                    rot: -gu.dir * 360 * u)
            }
            if a > hitAt + 0.2 { guestLaugh(gu, now: now) }
        case .laser:
            gu.x += (base - gu.x) * min(1, dt * 8)
            let power = smooth01(CGFloat((a - 0.3) / (hitAt - 0.3))) * (1 - smooth01(CGFloat((a - hitAt - 0.35) / 0.2)))
            gs.squint = 0.55 * power
            gu.mouthT = 1.08
            let eyes = charFX(visitor).eyes.map { petWorld(gs, $0.x + gs.look.x * 10, $0.y + gs.look.y * 10) }
            let nE = CGFloat(max(1, eyes.count))
            let mid = eyes.reduce(CGPoint.zero) { pt($0.x + $1.x / nE, $0.y + $1.y / nE) }
            let d = max(1, hypot(face.x - mid.x, face.y - mid.y))
            gs.look = CGPoint(x: 0.9 * (face.x - mid.x) / d, y: -0.9 * (face.y - mid.y) / d)
            gu.beam = power > 0.01 ? LaserBeam(eyes: eyes, to: face, power: power) : nil
        default:
            // yumruk, tokat, dürt, böö: yerinden atılır, ev sahibinin yüzüne indirir, yerine döner
            let reach = (rd.move == .boo ? 96 : visitor.def.punchReach) * gSize
            let contact = hostX + rd.side * reach
            let e = lungeEnv(a, from: 0.12, hit: hitAt, hold: hitAt + 0.22, back: min(period - 0.1, hitAt + 0.7))
            let nx = base + (contact - base) * e
            gs.walking = abs(nx - gu.x) > 0.3
            if gs.walking { gs.walkPhase += dt * 18 }
            gu.x = nx
            gs.gestureSide = gu.face
            gs.look = CGPoint(x: gu.face * 0.9, y: 0.1)
            switch rd.move {
            case .slap:
                gs.anger = 0.6
                gs.gesture = a < hitAt + 0.9 ? .open : nil
                gs.gestureP = steadyHand(a, up: 0.4, down: hitAt + 0.35)
            case .poke:
                gs.anger = 0.3
                gs.gesture = a < hitAt + 0.9 ? .point : nil
                gs.gestureP = steadyHand(a, up: 0.3, down: hitAt + 0.4)
            case .boo:
                gs.rage = a < hitAt + 0.7 ? 0.8 * smooth01(CGFloat(a / 0.12)) : max(0, gs.rage - dt * 3)
                if a > hitAt + 0.8 { guestLaugh(gu, now: now) }
            default:
                gs.anger = 0.75
                gs.gesture = a < hitAt + 0.9 ? .fist : nil
                gs.gestureP = a < 0.55 ? CGFloat(a / 0.55) * 0.18
                    : a < hitAt ? 0.18 + CGFloat((a - 0.55) / (hitAt - 0.55)) * 0.077
                    : a < hitAt + 0.3 ? 0.257 : min(1, 0.86 + CGFloat((a - hitAt - 0.3) / 0.5) * 0.14)
            }
        }
        guard a >= hitAt && n > rd.lastHit else { return }
        rd.lastHit = n
        if r.hit(i, t: t) { raidHit(r, rd, face: face, now: now) }
    }

    /// Baskıncı fırlatıldı (uçar, döner), geri koşuyor ya da sonuç gösterilirken yerinde (kazandıysa sevinir, kaybettiyse surat asar)
    private func raiderLoose(_ r: Raid, _ rd: Raider, base: CGFloat, won: Bool, dt: CGFloat, now: CFTimeInterval) {
        let gu = rd.gu, gs = gu.s, k = max(0.6, gSize)
        gs.gesture = nil
        gs.squint = 0
        switch rd.state {
        case .flung:
            gu.x += rd.vx * dt
            gs.tilt += rd.spin * dt
            gs.rage = 0.8
            gu.mouthT = 1.3
        case .back:
            gs.tilt = 0
            gs.rage = 0
            if (gu.x - gu.edgeX) * rd.side > 0 { gu.x = gu.edgeX }            // uçup çok uzağa gittiyse kenardan girer
            let step = 760 * k * dt
            gu.x += max(-step, min(step, base - gu.x))
            gs.walking = abs(base - gu.x) > 0.5
            if gs.walking { gs.walkPhase += dt * 18 }
            gs.facing = base > gu.x ? 1 : -1
            gs.look = CGPoint(x: gs.facing * 0.9, y: 0.1)
            if !gs.walking {
                rd.state = .fighting
                rd.cycle0 = now + 0.25
                rd.lastHit = -1
            }
        case .fighting:
            gu.x += (base - gu.x) * min(1, dt * 8)
            gs.facing = gu.face
            gs.tilt = 0
            if won {
                gs.anger = 0
                gs.rage = 0.5 + 0.3 * CGFloat(sin(now * 9))                       // kollar havada sevinir
                if gu.lift == 0 && now > gu.nextGlyph { gu.vy = 420 * max(0.35, gSize) }
                guestLaugh(gu, now: now)
            } else {
                gs.rage = 0
                gs.anger = 0.8
                gs.look = CGPoint(x: gu.face * 0.4, y: 0.7)                       // yere bakar
            }
        }
    }

    /// Vuruş ev sahibine değdi: harekete göre etki, ev sahibi sarsılır, "+1"; arada bir yakınır
    private func raidHit(_ r: Raid, _ rd: Raider, face: CGPoint, now: CFTimeInterval) {
        let k = max(0.6, gSize), side = rd.side
        let can = outgoing == nil && !state.dragging
        let p = pt(face.x + side * 30 * gSize, face.y)
        switch rd.move {
        case .slap:
            wideGlyph("Şlak!", at: p, color: 0xFF5A3C, size: 18 * k, v: CGVector(dx: -side * 30, dy: 50), life: 0.9)
            burst(.spark, at: p, count: 10, speed: 60...180, life: 0.3...0.6, size: 3...5, colors: [0xFFF3A0, 0xFFFFFF, 0xFF8A8A])
            if can { state.slapMark = 1; state.slapSide = side; headV += 120; sqV -= 1 }
        case .poke:
            wideGlyph(["hihi", "kıkır", "hi!"].randomElement()!, at: p, color: 0xFFB3DA, size: 13 * k, v: CGVector(dx: -side * 30, dy: 40), life: 1)
            if can { sqV += 1.1; headV += 70; state.tilt = -side * 10 }
        case .boo:
            let speech = (rd.gu.s.charOverride ?? .fallback).def.speech?("BÖÖ!") ?? "BÖÖ!"
            wideGlyph(speech, at: petWorld(rd.gu.s, 455 + rd.gu.face * 150, 100), color: 0x7A3CFF, size: 20 * k,
                      v: CGVector(dx: rd.gu.face * 30, dy: 60), life: 1.1)
            rd.gu.sqV -= 1.5
            if can { endAct(); hostHop(820) }
        case .pie:
            burst(.drool, at: face, count: 8, speed: 40...140, life: 0.6...1.0, size: 3...6, colors: [0xFFF6E8, 0xFFFBF3], gravity: 320)
            if can { state.pie = 1; sqV += 1.5; headV -= 150 }
        case .laser:
            wideGlyph("Cız!", at: p, color: 0xFF3355, size: 15 * k, v: CGVector(dx: -side * 20, dy: 50), life: 0.8)
            burst(.spark, at: face, count: 12, speed: 60...220, life: 0.2...0.5, size: 2...4, colors: [0xFFF3A0, 0xFF8A3D, 0xFFFFFF, 0xFF3355])
            if can { sqV -= 0.8; headV -= 100; brainV -= 200 }
        default:
            wideGlyph("💥", at: p, color: 0xFFB547, size: 24 * k, v: CGVector(dx: -side * 30, dy: 40), life: 0.8)
            if can { sqV -= 1.2; headV -= 160; brainV -= 220 }
        }
        rd.gu.sqV -= 0.8
        raidPoint(face, k: k)
        guard can else { return }
        if temper.anger < 0.4 { addAnger(0.015, reason: .poke) }               // öfke nöbetine dönmesin: oyun sürüyor
        if now > r.nextFlash {
            r.nextFlash = now + 2.6
            flash = (["Ay! 😵", "Yetişin! 😱", "Durun! 😤", "İmdaat! 🆘", "Ama beş kişiye bir! 😫"].randomElement()!, 0xFF8A4A, now + 1.6)
        }
    }

    /// Baskıncılara bir puan: ev sahibinin başının üstünde "+1"
    private func raidPoint(_ face: CGPoint, k: CGFloat) {
        wideGlyph("⚔️+1", at: pt(face.x, face.y + 70 * k), color: 0xFF7A6A, size: 14 * k, v: CGVector(dx: 0, dy: 70), life: 0.9)
    }

    /// Hedef baskıncıya tıkladı: savunmadaysa uçarak ekrandan çıkar (3 sn sonra döner), ev sahibi sevinir
    func raidFling(_ i: Int) {
        guard let r = visits.raid, visits.flingRaider(i) else { return }
        let now = CACurrentMediaTime()
        let rd = r.raiders[i], gu = rd.gu, gs = gu.s, k = max(0.35, gSize)
        rd.vx = rd.side * 1150 * k
        rd.spin = rd.side * 780
        gu.vy = 1250 * k
        gu.lift = max(gu.lift, 1)
        gu.prop = nil; gu.beam = nil
        gs.gesture = nil; gs.squint = 0; gs.walking = false
        rd.laserDone = true                                                    // yarım kalan yazı kendi kendine biter
        let p = petWorld(gs, 455, 260)
        wideGlyph(["Aaaa!", "Uçuyorum!", "Ayyy!", "Dur be!"].randomElement()!, at: p, color: 0xFFE36B, size: 15 * max(0.6, gSize),
                  v: CGVector(dx: rd.side * 60, dy: 70), life: 1)
        wideGlyph("🛡️+1", at: pt(p.x, p.y + 60 * max(0.6, gSize)), color: 0xA8F07A, size: 14 * max(0.6, gSize), v: CGVector(dx: 0, dy: 70), life: 0.9)
        burst(.spark, at: p, count: 14, speed: 80...240, life: 0.3...0.7, size: 3...5, colors: [0xA8F07A, 0xFFFFFF, 0xFFE36B])
        guard outgoing == nil, !state.dragging else { return }
        sqV += 0.8; headV += 60
        if now > r.nextFlash {
            r.nextFlash = now + 2.6
            flash = (["Hadi oradan! 😎", "Sıradaki! 💪", "Uç bakalım! 🛡️", "Bana mı saldırıyorsun?! 😤"].randomElement()!, 0x9BE04A, now + 1.6)
        }
    }

    // MARK: Tıklama pencereleri

    /// Her baskıncının gövdesinin üstünde görünmez küçük bir pencere: tam ekran katmanı tıklamaları geçirir, bunlar yakalar.
    /// Yalnız savunmada ve baskıncı yerindeyken açık
    func updateRaidHitPanels(_ r: Raid, t: Double) {
        let fight = r.phase(t) == .fight
        while visits.raidHitPanels.count < r.raiders.count {
            let i = visits.raidHitPanels.count
            let p = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            p.isOpaque = false
            p.backgroundColor = NSColor(white: 1, alpha: 0.011)                // tamamen saydam pencere tıklamayı geçirir
            p.hasShadow = false
            p.level = .statusBar
            p.animationBehavior = .none
            p.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
            p.hidesOnDeactivate = false
            let v = RaidHitView()
            v.onClick = { [weak self] in self?.raidFling(i) }
            p.contentView = v
            visits.raidHitPanels.append(p)
        }
        let w = winSize().width
        for (i, rd) in r.raiders.enumerated() {
            let p = visits.raidHitPanels[i]
            guard fight, rd.state == .fighting else {
                if p.isVisible { p.orderOut(nil) }
                continue
            }
            let gu = rd.gu
            let h = kFootPad + svgHeight(charFX(gu.s.charOverride ?? .fallback).top) + 8
            let rect = NSRect(x: gu.x - w * 0.27, y: gu.ground + gu.lift, width: w * 0.54, height: h).integral
            if p.frame != rect { p.setFrame(rect, display: false) }
            if !p.isVisible { p.orderFrontRegardless() }
        }
    }

    func closeRaidHitPanels() {
        for p in visits.raidHitPanels { p.orderOut(nil); p.contentView = nil }
        visits.raidHitPanels = []
    }

    // MARK: Davet kartı

    /// Davetli: kurucunun çağrısı karakterin tepesinde açılır (hareket seçilir, katılınır ya da gelinmez)
    func showRaidInvite() {
        closeRaidInvite()
        let im = visits.inviteModel
        im.onJoin = { [weak self] in self?.visits.joinRaid() }
        im.onDecline = { [weak self] in self?.visits.declineRaid() }
        let np = KeyPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        let host = NSHostingView(rootView: RaidInviteView(m: im))
        let size = host.fittingSize
        np.isOpaque = false
        np.backgroundColor = .clear
        np.hasShadow = false
        np.level = .statusBar
        np.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        np.hidesOnDeactivate = false
        np.contentView = host
        np.setContentSize(size)
        let f = petFrame
        let area = body.currentScreen(for: f).visible
        var o = NSPoint(x: f.midX - size.width / 2, y: f.minY + kFootPad + svgHeight(charFX().top) - 10)
        o.x = max(area.minX + 4, min(area.maxX - size.width - 4, o.x))
        o.y = max(area.minY + 4, min(area.maxY - size.height - 4, o.y))
        np.setFrameOrigin(NSPoint(x: round(o.x), y: round(o.y)))
        np.orderFrontRegardless()
        visits.invitePanel = np
        sqV += 1; brainV -= 200
        flash = ("Baskın daveti! ⚔️", 0xFFB547, CACurrentMediaTime() + 2.2)
    }

    func closeRaidInvite() {
        visits.invitePanel?.orderOut(nil)
        visits.invitePanel?.contentView = nil
        visits.invitePanel = nil
    }
}

/// Baskıncının gövdesindeki tıklama yüzeyi: basınca fırlatır, üstüne gelince el imleci
final class RaidHitView: NSView {
    var onClick: () -> Void = {}
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { onClick() }
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }
    override func mouseEntered(with event: NSEvent) { NSCursor.pointingHand.set() }
    override func mouseExited(with event: NSEvent) { NSCursor.arrow.set() }
}
