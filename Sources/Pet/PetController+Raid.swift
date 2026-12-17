import SwiftUI

extension PetController {
    // MARK: Baskın: hedefin ekranı (akış ve kurallar VisitSession+Raid.swift'te, puan ve tabela Raid.swift'te)

    /// Baskının bir karesi: baskıncılar iki kenardan koşarak gelir, ev sahibinin iki yanına dizilir, savunma boyunca
    /// hareketlerini tur tur oynar (vuruş baskıncılara puan). Yerdeki her vuruş ev sahibini havaya uçurur, yere çarpınca seker; havadayken
    /// herkes kendi tarzıyla yukarı saldırır (yakın dövüşen zıplar; 2 puan, kombo), ev sahibi vuruşlarla oradan oraya savrulur,
    /// düştüğü yere baskıncılar koşar. Tıklanan baskıncı uçarak ekrandan çıkar (ev sahibine puan; havadaysa 2), 3 sn sonra döner.
    /// Son saniyede en çok vuran nakavtı indirir; sonuç tabelada, ev sahibinin yüzünde yara bandı, baskıncılar koşarak gider
    func raidTick(_ r: Raid, t: Double, dt: CGFloat, now: CFTimeInterval) {
        showFxLayer()
        let w = winSize().width
        let phase = r.phase(t)
        let hostX = petFrame.midX
        let scr = r.raiders.first?.gu.screen ?? body.currentScreen(for: petFrame).frame
        let f = petFrame
        let face = spunPoint(hostFace(world(455, 330)), pivot: pt(f.midX, f.minY + kFootPad + 50 * gSize), deg: state.tilt + state.spin)
        let k = max(0.6, gSize)
        let air = body.thrown && state.airborne && !state.dragging

        if r.hostAir && !air {                                                  // yere indi: kombo biter
            let c = r.landed(now: now)
            if c >= 2 {
                wideGlyph(raidComboText(c), at: pt(face.x, face.y + 100 * k), color: 0xFFD23F, size: 22 * k, v: CGVector(dx: 0, dy: 50), life: 1.5)
            }
        }
        r.hostAir = air
        if r.once(0) {
            if mood.sleeping { mood.wake(startle: true) }
            beginReaction(look: CGPoint(x: 0, y: 0.1), mouth: 1.25, for: r.enterT)
            flash = ("Baskın! 😱", 0xFF5A3C, now + 2.2)
        }
        if phase == .fight && r.once(1) {
            for (i, rd) in r.raiders.enumerated() { rd.cycle0 = now + 0.3 + Double(i) * 0.37 }   // aynı anda vurmasınlar
            r.groundSince = now
        }
        if phase == .fight && t >= r.fightEnd - kRaidKORun && r.once(3) {     // son saniye: en çok vuran nakavtı indirir
            let ready = r.raiders.indices.filter { r.raiders[$0].state == .fighting }
            r.koBy = ready.first { i in ready.allSatisfy { r.raiders[$0].hits <= r.raiders[i].hits } }
        }
        if phase == .outro && t >= r.fightEnd + (r.koLanded ? kRaidKOShow : 0) && r.once(2) {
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
            if r.hits > 0 {                                                     // dayağın izi: yara bandı ve morluk
                state.bandage = kRaidBandage
                wideGlyph("🩹", at: pt(face.x + 40 * k, face.y + 30 * k), color: 0xFFFFFF, size: 22 * k, v: CGVector(dx: 0, dy: 40), life: 1.2)
            }
        }
        if phase == .entering || phase == .fight || phase == .outro { raidRelayout(r, hostX: hostX, scr: scr, w: w) }

        var draws: [GuestDraw] = []
        for (i, rd) in r.raiders.enumerated() {
            let gu = rd.gu, gs = gu.s
            guestSprings(gu, dt: dt)
            gu.prop = nil
            gu.beam = nil
            gs.walking = false
            if rd.air != air {                                                  // ev sahibi uçtu ya da indi: saldırı biçimi değişir
                rd.air = air
                rd.jumpAt = nil
                if air { rd.nextJump = now + 0.1 + r.random() * 0.35 } else { rd.cycle0 = now + 0.35 + r.random() * 0.4; rd.lastHit = -1 }
            }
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
                    if r.koBy == i {
                        raiderKO(r, rd, hostX: hostX, face: face, t: t, dt: dt, now: now)
                    } else if air && rd.move.raidMelee {
                        raiderJump(r, i, rd, hostX: hostX, face: face, t: t, dt: dt, now: now)
                    } else {
                        raiderAttack(r, i, rd, base: base, hostX: hostX, face: face, t: t, dt: dt, now: now)
                    }
                } else {
                    raiderLoose(r, rd, base: base, hostX: hostX, scr: scr, won: phase == .outro && !r.defended, dt: dt, now: now)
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
            if gu.lift > 1 { gs.walking = false }                              // havada bacaklar yürümez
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
        case .outro where r.koLanded && t < r.fightEnd + kRaidKOShow:
            hud.title = "K.O.! 💥"
        case .outro, .exit:
            let v = raidVerdict(hits: r.hits, flings: r.flings, combo: r.maxCombo)
            hud.title = v.title
            hud.sub = v.sub
        default:
            break
        }
        state.raidHUD = hud
        updateRaidClicks(r, t: t)
    }

    /// "Ali, Ayşe ve Can"
    func raidNames(_ names: [String]) -> String {
        names.count < 2 ? names.joined() : names.dropLast().joined(separator: ", ") + " ve " + names.last!
    }

    /// Ev sahibi uçup bir kenara düştüyse baskıncıların yerleri ekrana sığmaz: yeni yerler dağıtılır, her biri en yakın boş yere
    private func raidRelayout(_ r: Raid, hostX: CGFloat, scr: CGRect, w: CGFloat) {
        let lo = scr.minX + w * 0.3, hi = scr.maxX - w * 0.3
        guard r.raiders.contains(where: { rd in let x = hostX + rd.side * rd.gap; return x < lo || x > hi }) else { return }
        var slots = raidSlots(r.raiders.count, hostX: hostX, screen: scr, width: w)
        func dist(_ j: Int, _ rd: Raider) -> CGFloat { abs(hostX + slots[j].side * slots[j].gap - rd.gu.x) }
        for rd in r.raiders.sorted(by: { abs($0.gu.x - hostX) < abs($1.gu.x - hostX) }) {
            guard let j = slots.indices.min(by: { dist($0, rd) < dist($1, rd) }) else { break }
            rd.side = slots[j].side
            rd.gap = slots[j].gap
            slots.remove(at: j)
        }
    }

    /// Koşarak bir yere gider (adım boyu hızla sınırlı), yürüme adımı ve yüzü gidişe dönük
    private func raiderRun(_ gu: Guest, to x: CGFloat, speed: CGFloat, dt: CGFloat) {
        let step = speed * max(0.35, gSize) * dt, d = x - gu.x
        gu.x += max(-step, min(step, d))
        gu.s.walking = abs(d) > 1
        if gu.s.walking { gu.s.walkPhase += dt * 20; gu.s.facing = d > 0 ? 1 : -1 }
    }

    /// Baskıncı yerinde: hareketini tur tur oynar. Lazerci ve makineli ilk turda ekrana yazısını yazar, sonra ev sahibine sıkar.
    /// Ev sahibi uçup başka yere düştüyse önce yanına koşar. Yerdeki vuruş onu uçurur; havadakine uzaktan
    /// vuranlar (pasta, lazer, makineli, böö) da 2 puan alır
    private func raiderAttack(_ r: Raid, _ i: Int, _ rd: Raider, base: CGFloat, hostX: CGFloat, face: CGPoint,
                              t: Double, dt: CGFloat, now: CFTimeInterval) {
        let gu = rd.gu, gs = gu.s, k = max(0.6, gSize)
        let fc: CGFloat = hostX >= gu.x ? 1 : -1                                // ev sahibine bakar
        let side = -fc                                                         // ev sahibinin hangi yanında
        let visitor = gs.charOverride ?? .fallback
        let reach = (rd.move == .boo ? 96 : visitor.def.punchReach) * gSize
        let contact = rd.move.raidMelee || rd.move == .boo ? hostX + side * reach : base
        gs.tilt = 0
        if let c = rd.writing(now: now) {                                      // ilk tur: yazıyı yerinden ayrılmadan bitirir
            gs.facing = fc
            let windUp = rd.move == .gun ? kGunWindUp : kLaserWindUp
            if rd.move == .gun {
                guestGun(gu, at: c, dt: dt, now: now, hostHead: face, writeOnly: true)
            } else {
                guestLaser(gu, at: c, dt: dt, now: now, hostHead: face)
            }
            let write = (rd.move == .gun ? gu.gun?.write : gu.laser?.write) ?? 2
            if !rd.writeScored && c >= windUp + write {
                rd.writeScored = true
                if r.hit(i, t: t) { raidPoint(face, k: k, points: 1) }
            }
            if c >= windUp + write + 0.4 { rd.writeDone = true; rd.cycle0 = now + 0.2; rd.lastHit = -1; gs.squint = 0 }
            return
        }
        if gu.x < min(base, contact) - 40 * k || gu.x > max(base, contact) + 40 * k {   // yerinden uzak: önce koşar
            raiderRun(gu, to: base, speed: 900, dt: dt)
            gs.gesture = nil
            gs.look = CGPoint(x: gs.facing * 0.9, y: 0.1)
            rd.cycle0 = max(rd.cycle0, now + 0.25)
            rd.lastHit = -1
            return
        }
        gs.facing = fc
        let c = now - rd.cycle0
        guard c >= 0 else {                                                   // dönüşten sonra soluklanır
            gu.x += (base - gu.x) * min(1, dt * 8)
            gs.look = CGPoint(x: fc * 0.9, y: 0.1)
            gs.gesture = nil
            return
        }
        let (period, hitAt) = raidCycle(rd.move)
        let n = Int(c / period), a = c - Double(n) * period
        switch rd.move {
        case .pie:
            gu.x += (base - gu.x) * min(1, dt * 8)
            let throwAt = 0.6, fly = hitAt - throwAt
            gs.gestureSide = fc
            gs.gesture = a < throwAt + 0.4 ? .open : nil
            gs.gestureP = steadyHand(a, up: 0.35, down: throwAt)
            let hand = petWorld(gs, 455 + fc * 230, 380)
            if a < throwAt {
                gu.prop = VisitProp(kind: .pie, p: hand)
            } else if a < hitAt {                                              // havadaki ev sahibine de yetişir (yüzünü izler)
                let u = CGFloat((a - throwAt) / fly)
                gu.prop = VisitProp(kind: .pie, p: pt(hand.x + (face.x - hand.x) * u, hand.y + (face.y - hand.y) * u + 60 * k * 4 * u * (1 - u)),
                                    rot: fc * 360 * u)
            }
            gs.look = CGPoint(x: fc * 0.8, y: r.hostAir ? -0.6 : 0.1)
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
        case .gun:
            // kısa seri: havadaki ev sahibine yukarı nişan alır (yüzünü izler); mermiler vuruş anı çevresinde değer, seker
            gu.x += (base - gu.x) * min(1, dt * 8)
            if gu.fire.round != n { gu.fire.round = n; gu.fire.shots = 0 }
            let t0 = hitAt - 0.3, per = 0.07
            let pose = gunPose(gu, side: fc, aim: face, at: rd.writeAt == nil && n == 0 ? a : 1,
                               raise: rd.writeAt == nil && n == 0 ? smooth01(CGFloat(a / 0.4)) : 1,
                               lower: smooth01(CGFloat((a - hitAt - 0.3) / 0.3)) * (1 - smooth01(CGFloat((a - period + 0.35) / 0.3))),
                               firing: a > t0 - 0.05 && a < t0 + per * Double(kRaidGunShots), dt: dt)
            var shots = 0
            if gu.fire.shots == 0 && a >= t0 { wideGlyph("Tak-tak!", at: petWorld(gs, 455, 80), color: 0xFFB547, size: 14 * k,
                                                         v: CGVector(dx: 0, dy: 50), life: 0.8) }
            while gu.fire.shots < kRaidGunShots && a >= t0 + per * Double(gu.fire.shots) {
                gunShootHost(gu, from: pose.muzzle, face: face, now: now)
                shots += 1
            }
            gunLand(gu, now: now, away: nil)
            gunAfter(gu, pose: pose, shots: shots, smoke: a > hitAt + 0.3 && a < hitAt + 0.8, now: now, dt: dt)
            gu.mouthT = a < hitAt + 0.3 ? 1.0 : nil
            if a > hitAt + 0.3 { guestLaugh(gu, now: now) }
        default:
            // yumruk, tokat, dürt, böö: yerinden atılır, ev sahibinin yüzüne indirir, yerine döner
            let e = lungeEnv(a, from: 0.12, hit: hitAt, hold: hitAt + 0.22, back: min(period - 0.1, hitAt + 0.7))
            let nx = base + (contact - base) * e
            gs.walking = abs(nx - gu.x) > 0.3
            if gs.walking { gs.walkPhase += dt * 18 }
            gu.x = nx
            gs.gestureSide = fc
            gs.look = CGPoint(x: fc * 0.9, y: r.hostAir ? -0.6 : 0.1)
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
        let inAir = r.hostAir
        guard r.hit(i, t: t, air: inAir) else { return }
        if inAir {
            raidAirHit(r, rd, side: side, face: face, now: now)
        } else {
            raidHit(r, rd, face: face, now: now)
            if r.launches(now: now) { raidLaunch(rd, side: side, face: face) }
        }
    }

    /// Ev sahibi havada: yakın dövüşen (yumruk, tokat, dürt) altına koşar, zıplayıp havada vurur (2 puan, kombo), düşer ve
    /// yeniden dener. Zıplayış ev sahibinin yüzünü izler: vuruş hep değer
    private func raiderJump(_ r: Raid, _ i: Int, _ rd: Raider, hostX: CGFloat, face: CGPoint, t: Double, dt: CGFloat, now: CFTimeInterval) {
        let gu = rd.gu, gs = gu.s, k = max(0.6, gSize)
        let fc: CGFloat = hostX >= gu.x ? 1 : -1, side = -fc
        let visitor = gs.charOverride ?? .fallback
        let tx = hostX + side * visitor.def.punchReach * gSize
        let handH = petWorld(gs, 455, 380).y - gs.origin.y                     // elin ayaktan yüksekliği
        let want = max(0, min(760 * k, face.y - gu.ground - handH))
        gs.facing = fc
        gs.tilt = 0
        gs.look = CGPoint(x: fc * 0.6, y: -0.7)                               // yukarıya, ev sahibine
        gs.anger = 0.75
        gs.gestureSide = fc
        gs.gesture = rd.move == .slap ? .open : rd.move == .poke ? .point : .fist
        let ready: CGFloat = rd.move == .fist ? 0.18 : 0.16, strike: CGFloat = rd.move == .fist ? 0.257 : 0.16
        defer { gs.airborne = false }                                          // havada panik pozu yok: vuran el görünsün
        if let j = rd.jumpAt {
            let u = CGFloat(min(1, (now - j) / 0.3))
            gu.lift = want * (1 - (1 - u) * (1 - u))
            gu.vy = 0
            gu.x += (tx - gu.x) * min(1, dt * 14)
            gs.gestureP = ready + (strike - ready) * u
            guard u >= 1 else { return }
            rd.jumpAt = nil
            rd.nextJump = now + 0.45 + r.random() * 0.5
            gu.vy = 160 * k
            if r.hit(i, t: t, air: true) { raidAirHit(r, rd, side: side, face: face, now: now) }
            return
        }
        gs.gestureP = gu.lift > 0 ? strike : ready
        if gu.lift > 0 { gu.x += (tx - gu.x) * min(1, dt * 4); return }      // düşüyor
        raiderRun(gu, to: tx, speed: 1100, dt: dt)
        if !gs.walking { gs.facing = fc }
        if abs(gu.x - tx) < 70 * k && now >= rd.nextJump && face.y - gu.ground - handH < 700 * k {
            rd.jumpAt = now
            gu.sqV -= 2.2
        }
    }

    /// Son saniye nakavtı: en çok vuran baskıncı ev sahibine koşar (havadaysa uçarak), son anda büyük bir yumrukla onu
    /// ekranın öbür ucuna yollar; puan yok. Yetişemezse ya da fırlatılırsa nakavt olmaz
    private func raiderKO(_ r: Raid, _ rd: Raider, hostX: CGFloat, face: CGPoint, t: Double, dt: CGFloat, now: CFTimeInterval) {
        let gu = rd.gu, gs = gu.s, k = max(0.6, gSize), kb = max(0.35, gSize)
        let fc: CGFloat = hostX >= gu.x ? 1 : -1, side = -fc
        let visitor = gs.charOverride ?? .fallback
        let tx = hostX + side * visitor.def.punchReach * gSize
        let handH = petWorld(gs, 455, 380).y - gs.origin.y
        let want = max(0, min(760 * k, face.y - gu.ground - handH))
        gu.lift += (want - gu.lift) * min(1, dt * 10)
        gu.vy = 0
        let step = 1700 * kb * dt
        gu.x += max(-step, min(step, tx - gu.x))
        gs.walking = gu.lift < 4 && abs(tx - gu.x) > 1
        if gs.walking { gs.walkPhase += dt * 24 }
        gs.facing = fc
        gs.tilt = 0
        gs.look = CGPoint(x: fc * 0.9, y: 0)
        gs.rage = 0.9
        gs.anger = 1
        gs.gesture = .fist
        gs.gestureSide = fc
        gu.mouthT = 1.3
        gs.airborne = false                                                    // uçarken de yumruğu görünsün
        let hitT = r.fightEnd - kRaidKOHit
        gs.gestureP = t < hitT ? 0.18 : 0.257
        if r.once(5) {
            wideGlyph("Son darbe! 💪", at: petWorld(gs, 455, 120), color: 0xFF5A3C, size: 16 * k, v: CGVector(dx: 0, dy: 60), life: 1)
        }
        guard t >= hitT, r.once(4) else { return }
        r.koBy = nil
        gu.vy = 200 * k
        guard abs(gu.x - tx) < 90 * k, outgoing == nil, !state.dragging else { return }   // yetişemedi
        r.koLanded = true
        let dir = -side                                                        // vuranın tersine, ekranın öbür ucuna
        body.vx = dir * 2700 * kb
        body.vy = max(body.vy, 0) + 700 * kb
        body.thrown = true
        body.wallHits = 0
        punchSpin = dir * 720
        var f = petFrame
        f.origin.y += 2
        placePanel(f.origin)
        wideGlyph("K.O.!", at: pt(face.x, face.y + 120 * k), color: 0xFF3B3B, size: 44 * k, v: CGVector(dx: dir * 40, dy: 40), life: 1.6)
        burst(.spark, at: face, count: 30, speed: 120...420, life: 0.4...0.9, size: 4...7, colors: [0xFFF3A0, 0xFFFFFF, 0xFF5A3C, 0xFFB547])
        headV -= 200; brainV -= 400
        flash = ("Nakavt! 😵", 0xFF5A3C, now + 1.6)
    }

    /// Baskıncı fırlatıldı (uçar, döner), geri koşuyor ya da sonuç gösterilirken ev sahibinin yanında (kazandıysa sevinir,
    /// kaybettiyse surat asar)
    private func raiderLoose(_ r: Raid, _ rd: Raider, base: CGFloat, hostX: CGFloat, scr: CGRect, won: Bool, dt: CGFloat, now: CFTimeInterval) {
        let gu = rd.gu, gs = gu.s, k = max(0.6, gSize)
        let w = winSize().width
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
            gu.x = max(scr.minX - w * 0.6, min(scr.maxX + w * 0.6, gu.x))         // uçup çok uzağa gittiyse kenardan girer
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
            raiderRun(gu, to: base, speed: 900, dt: dt)
            if !gs.walking { gs.facing = hostX >= gu.x ? 1 : -1 }
            gs.tilt = 0
            if won {
                gs.anger = 0
                gs.rage = 0.5 + 0.3 * CGFloat(sin(now * 9))                       // kollar havada sevinir
                if gu.lift == 0 && now > gu.nextGlyph { gu.vy = 420 * max(0.35, gSize) }
                guestLaugh(gu, now: now)
            } else {
                gs.rage = 0
                gs.anger = 0.8
                gs.look = CGPoint(x: gs.facing * 0.4, y: 0.7)                     // yere bakar
            }
        }
    }

    /// Yerdeki ev sahibi havaya uçar: vuranın tersine savrulur, takla atar (yumruk uzağa, böö dimdik yukarı)
    private func raidLaunch(_ rd: Raider, side: CGFloat, face: CGPoint) {
        guard outgoing == nil, !state.dragging else { return }
        let k = max(0.6, gSize), kb = max(0.35, gSize)
        let (up, out): (CGFloat, CGFloat) = switch rd.move {
        case .boo: (1250, 140)
        case .slap: (1000, 650)
        case .poke: (900, 420)
        case .pie, .laser, .gun: (850, 380)
        default: (1150, 560)
        }
        body.vy = up * kRaidFly * kb * CGFloat.random(in: 0.9...1.1)
        body.vx = -side * out * kRaidFly * kb * CGFloat.random(in: 0.85...1.15)
        body.thrown = true
        body.wallHits = 0
        punchSpin = -side * (rd.move == .slap ? 720 : 540)
        var f = petFrame
        f.origin.y += 2
        placePanel(f.origin)
        wideGlyph(["Hoppaa!", "Uçuyor!", "Vınnn!", "Havaya!"].randomElement()!, at: pt(face.x, face.y + 80 * k), color: 0xFFE36B,
                  size: 17 * k, v: CGVector(dx: -side * 40, dy: 70), life: 1)
        burst(.spark, at: face, count: 16, speed: 80...280, life: 0.3...0.7, size: 3...6, colors: [0xFFF3A0, 0xFFFFFF, 0xFFB547])
    }

    /// Havadaki ev sahibine vuruş: harekete göre vuranın tersine savrulur ve biraz daha yükselir (kombo uzadıkça zayıflar,
    /// sonsuza dek havada kalmaz); 2 puan, ikinciden sonra kombo yazısı
    private func raidAirHit(_ r: Raid, _ rd: Raider, side: CGFloat, face: CGPoint, now: CFTimeInterval) {
        let k = max(0.6, gSize), kb = max(0.35, gSize)
        let p = pt(face.x + side * 30 * gSize, face.y)
        let fade = max(0.3, 1 - 0.13 * CGFloat(r.combo - 1))
        let (up, out): (CGFloat, CGFloat)
        switch rd.move {
        case .slap:
            (up, out) = (640, 640)
            wideGlyph("Şlak!", at: p, color: 0xFF5A3C, size: 18 * k, v: CGVector(dx: -side * 30, dy: 50), life: 0.9)
            state.slapMark = 1; state.slapSide = side
        case .poke:
            (up, out) = (560, 380)
            wideGlyph(["hihi", "kıkır", "dürt!"].randomElement()!, at: p, color: 0xFFB3DA, size: 13 * k, v: CGVector(dx: -side * 30, dy: 40), life: 1)
        case .pie:
            (up, out) = (420, 300)
            burst(.drool, at: face, count: 8, speed: 40...140, life: 0.6...1.0, size: 3...6, colors: [0xFFF6E8, 0xFFFBF3], gravity: 320)
            state.pie = 1
        case .gun:
            (up, out) = (380, 260)                                             // mermiler değdiği yerde seker ("Tıng!")
        case .laser:
            (up, out) = (360, 260)
            wideGlyph("Cız!", at: p, color: 0xFF3355, size: 15 * k, v: CGVector(dx: -side * 20, dy: 50), life: 0.8)
            burst(.spark, at: face, count: 12, speed: 60...220, life: 0.2...0.5, size: 2...4, colors: [0xFFF3A0, 0xFF8A3D, 0xFFFFFF, 0xFF3355])
        case .boo:
            (up, out) = (820, 120)                                             // korkup daha da yükseğe zıplar
            let speech = (rd.gu.s.charOverride ?? .fallback).def.speech?("BÖÖ!") ?? "BÖÖ!"
            wideGlyph(speech, at: petWorld(rd.gu.s, 455, 120), color: 0x7A3CFF, size: 20 * k, v: CGVector(dx: 0, dy: 60), life: 1.1)
        default:
            (up, out) = (760, 520)
            wideGlyph(["💥", "Pat!", "Güm!"].randomElement()!, at: p, color: 0xFFB547, size: 22 * k, v: CGVector(dx: -side * 30, dy: 40), life: 0.8)
        }
        burst(.spark, at: p, count: 10, speed: 60...200, life: 0.3...0.6, size: 3...5, colors: [0xFFF3A0, 0xFFFFFF, 0xFFB547])
        rd.gu.sqV -= 0.8
        raidPoint(face, k: k, points: kRaidAirPoints)
        guard outgoing == nil, !state.dragging else { return }
        body.vy = max(body.vy * 0.25, 0) + up * kRaidFly * kb * fade
        body.vx = -side * out * kRaidFly * kb * CGFloat.random(in: 0.85...1.15)
        body.thrown = true
        punchSpin = -side * 540
        headV -= 120; brainV -= 200
        if r.combo >= 2 {
            wideGlyph(raidComboText(r.combo), at: pt(face.x, face.y + 110 * k), color: 0xFFD23F, size: (16 + min(8, CGFloat(r.combo))) * k,
                      v: CGVector(dx: 0, dy: 60), life: 1)
        }
        if now > r.nextFlash {
            r.nextFlash = now + 2.6
            flash = (["Aaaa! 😱", "İndirin beni! 😫", "Yer neredee! 🌀", "Bırakın! 😵"].randomElement()!, 0xFF8A4A, now + 1.6)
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
        case .gun:
            if can { sqV -= 0.8; headV -= 90; brainV -= 160 }                   // mermiler değdiği yerde seker ("Tıng!")
        default:
            wideGlyph("💥", at: p, color: 0xFFB547, size: 24 * k, v: CGVector(dx: -side * 30, dy: 40), life: 0.8)
            if can { sqV -= 1.2; headV -= 160; brainV -= 220 }
        }
        rd.gu.sqV -= 0.8
        raidPoint(face, k: k, points: 1)
        guard can else { return }
        if temper.anger < 0.4 { addAnger(0.015, reason: .poke) }               // öfke nöbetine dönmesin: oyun sürüyor
        if now > r.nextFlash {
            r.nextFlash = now + 2.6
            flash = (["Ay! 😵", "Yetişin! 😱", "Durun! 😤", "İmdaat! 🆘", "Ama beş kişiye bir! 😫"].randomElement()!, 0xFF8A4A, now + 1.6)
        }
    }

    /// Baskıncılara puan: ev sahibinin başının üstünde "⚔️+1" (havada "+2")
    private func raidPoint(_ face: CGPoint, k: CGFloat, points: Int) {
        wideGlyph("⚔️+\(points)", at: pt(face.x, face.y + 70 * k), color: 0xFF7A6A, size: 14 * k, v: CGVector(dx: 0, dy: 70), life: 0.9)
    }

    /// Hedef baskıncıya tıkladı: savunmadaysa uçarak ekrandan çıkar (3 sn sonra döner), ev sahibi sevinir. Zıplamış,
    /// havadaki baskıncı 2 puan
    func raidFling(_ i: Int) {
        guard let r = visits.raid, r.raiders.indices.contains(i) else { return }
        let rd = r.raiders[i], gu = rd.gu, gs = gu.s, k = max(0.35, gSize)
        let air = gu.lift > 12 * max(0.6, gSize)
        guard visits.flingRaider(i, air: air) else { return }
        let now = CACurrentMediaTime()
        let side: CGFloat = gu.x >= petFrame.midX ? 1 : -1                      // ev sahibinden uzağa uçar
        rd.vx = side * 1150 * k
        rd.spin = side * 780
        gu.vy = 1250 * k
        gu.lift = max(gu.lift, 1)
        gu.prop = nil; gu.beam = nil; gu.fire.flying.removeAll()
        gs.gesture = nil; gs.squint = 0; gs.walking = false
        rd.writeDone = true                                                    // yarım kalan yazı kendi kendine biter
        let p = petWorld(gs, 455, 260)
        wideGlyph(["Aaaa!", "Uçuyorum!", "Ayyy!", "Dur be!"].randomElement()!, at: p, color: 0xFFE36B, size: 15 * max(0.6, gSize),
                  v: CGVector(dx: side * 60, dy: 70), life: 1)
        wideGlyph("🛡️+\(air ? kRaidAirPoints : 1)", at: pt(p.x, p.y + 60 * max(0.6, gSize)), color: 0xA8F07A, size: 14 * max(0.6, gSize), v: CGVector(dx: 0, dy: 70), life: 0.9)
        burst(.spark, at: p, count: 14, speed: 80...240, life: 0.3...0.7, size: 3...5, colors: [0xA8F07A, 0xFFFFFF, 0xFFE36B])
        guard outgoing == nil, !state.dragging else { return }
        sqV += 0.8; headV += 60
        if now > r.nextFlash {
            r.nextFlash = now + 2.6
            flash = (["Hadi oradan! 😎", "Sıradaki! 💪", "Uç bakalım! 🛡️", "Bana mı saldırıyorsun?! 😤"].randomElement()!, 0x9BE04A, now + 1.6)
        }
    }

    // MARK: Tıklama

    /// Savunmada fare hangi baskıncının üstünde (gövdesinin kutusu; zıplamışsa havada). Yalnız yerinde dövüşenler tıklanır
    func raidRaider(at m: CGPoint, _ r: Raid, t: Double) -> Int? {
        guard r.phase(t) == .fight else { return nil }
        let w = winSize().width
        for (i, rd) in r.raiders.enumerated() where rd.state == .fighting {
            let gu = rd.gu
            let h = kFootPad + svgHeight(charFX(gu.s.charOverride ?? .fallback).top) + 8
            if NSRect(x: gu.x - w * 0.27, y: gu.ground + gu.lift, width: w * 0.54, height: h).contains(m) { return i }
        }
        return nil
    }

    /// Baskıncılar tam ekran katmanında çizilir; katman tıklamayı (balonlardaki gibi) yalnız fare bir baskıncının üstündeyken
    /// alır, başka yerde altındaki pencerelere geçirir. Ayrı görünmez pencere yok: koyu zeminde saydam bir kutu gibi görünüyordu
    func updateRaidClicks(_ r: Raid, t: Double) {
        let over = raidRaider(at: NSEvent.mouseLocation, r, t: t) != nil
        if let fp = fxPanel, fxShown, fp.ignoresMouseEvents == over { fp.ignoresMouseEvents = !over }
        if over { NSCursor.pointingHand.set() } else if visits.raidHover { NSCursor.arrow.set() }
        visits.raidHover = over
    }

    /// Katmana tıklandı: altındaki baskıncı uçar
    func raidClick(at m: CGPoint) {
        guard let r = visits.raid, let i = raidRaider(at: m, r, t: CACurrentMediaTime() - r.startAt) else { return }
        raidFling(i)
    }

    /// Baskın bitti: katman yine bütün tıklamaları geçirir
    func endRaidClicks() {
        fxPanel?.ignoresMouseEvents = true
        if visits.raidHover { NSCursor.arrow.set() }
        visits.raidHover = false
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
