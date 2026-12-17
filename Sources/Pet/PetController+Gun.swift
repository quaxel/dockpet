import SwiftUI

extension PetController {
    // MARK: Makineli (yazının şekli, silahın çizimi ve sekme Gun.swift'te)

    /// Makineli: misafir silahını çıkarır, yazıya döner ve sözü ekranın rastgele bir yerine yanık kurşun delikleriyle yazar. Sonra
    /// ev sahibine döner, ona da sıkar: mermiler kıvılcımla seker, her değen mermi ev sahibini biraz daha uçurur. Söz yoksa yazmadan
    /// doğrudan ev sahibine sıkar. Misafir namludaki dumana bakıp güler. Delikler tıklanana kadar ekranda kalır.
    /// `writeOnly`: baskının ilk turu, yalnız yazar
    func guestGun(_ gu: Guest, at: Double, dt: CGFloat, now: CFTimeInterval, hostHead: CGPoint, writeOnly: Bool = false) {
        let gs = gu.s
        if gu.gun == nil, laserText(gu.text) != nil { gu.gun = planGun(gu) }
        var gn = gu.gun
        let holes = gn?.glyphs.holes ?? []
        let fire = at - kGunWindUp                                              // yazmanın (söz yoksa ateşin) başından beri
        let write = gn?.write ?? 0
        let bt = writeOnly ? -1 : gn == nil ? fire : fire - write - kGunTurn    // ev sahibine ateşin başından beri
        let writing = gn != nil && fire < write
        let target = gn.map { g in holes.isEmpty ? g.screenPoint(.zero) : g.screenPoint(holes[min(g.fired, holes.count - 1)].p) }
        let face = hostAim(hostHead)
        let side: CGFloat = writing || writeOnly ? ((target?.x ?? 0) >= gu.x ? 1 : -1) : gu.face   // yazarken yazıya, sonra ev sahibine döner
        gs.facing = side
        gu.mouthT = bt < kGunBurst * 0.75 ? 1.0 : nil
        if var g = gn, g.start == nil, fire >= 0 {
            g.start = now - fire
            gn = g
            showScreenMark(.bullets(g.glyphs), origin: g.origin, start: g.start ?? now, write: g.write)
        }

        let burstEnd = kGunBurst * 0.75
        let firing = (fire > -0.25 && writing) || (bt >= 0 && bt < burstEnd)
        let pose = gunPose(gu, side: side, aim: writing || writeOnly ? target ?? face : face, at: at,
                           raise: smooth01(CGFloat(at / 0.5)), lower: smooth01(CGFloat((bt - burstEnd) / 0.3)), firing: firing, dt: dt)

        // yazı: her delik kendi mermisi değdiğinde açılır (iz, deliğin açılacağı ana göre namludan çıkar)
        var shots = 0
        if var g = gn {
            while g.fired < holes.count {
                let p = g.screenPoint(holes[g.fired].p)
                let left = g.glyphs.time(g.fired, write: g.write) - fire
                guard left <= gunTravel(from: pose.muzzle, to: p) else { break }
                tracer(from: pose.muzzle, to: p, time: CGFloat(max(1.0 / 60, left)))
                g.fired += 1
                shots += 1
            }
            gn = g
            if let target, writing && fire >= 0 && outgoing == nil && !state.dragging {   // ev sahibi delikleri gözüyle izler
                hostWatch(target, face: face, mouth: 1.2, now: now)
            }
            if gu.once(301, fire >= g.write) && outgoing == nil && !state.dragging {
                sqV += 0.8; headV += 70
                flash = (["Ekranım delik deşik! 😳", "Duvarımı mı deldin?! 😳"].randomElement()!, 0xFF8A4A, now + 1.4)
            }
        }
        if gu.once(300, fire >= 0) { gunSound(gu) }

        // ev sahibine seri ateş: her mermi gövdesinde rastgele bir yere gider; değince seker ve ev sahibini uçurur
        if gu.once(302, bt >= 0) { gu.sqV += 0.8; if gn != nil { gunSound(gu) } }
        while bt >= 0 && gu.fire.shots < kGunBurstShots && bt >= Double(gu.fire.shots) / Double(kGunBurstShots) * burstEnd {
            gunShootHost(gu, from: pose.muzzle, face: face, now: now)
            shots += 1
        }
        gunLand(gu, now: now, away: -gu.dir)
        if bt >= 0 && bt < kGunBurst && outgoing == nil && !state.dragging {    // ev sahibi namluya bakar, ağzı açık
            hostWatch(pose.muzzle, face: face, mouth: 1.4, now: now)
        }
        if gu.once(303, bt >= burstEnd + 0.25) && outgoing == nil && !state.dragging {
            addAnger(0.15, reason: .poke)
            flash = (["Kurşun geçirmez miyim ben?! 😤", "Delik deşik ettin beni! 😤"].randomElement()!, 0xFF8A4A, now + 2.4)
        }
        gunAfter(gu, pose: pose, shots: shots, smoke: bt > burstEnd && bt < kGunBurst + 0.6, now: now, dt: dt)
        if bt > burstEnd + 0.3 { guestLaugh(gu, now: now) }
        gu.gun = gn
    }

    /// Yazının şekli ve yeri: lazerinkiyle aynı kurallar (görünür alanda, karakterlerin üstünde, öbür yazılara, notlara binmeden)
    func planGun(_ gu: Guest) -> GuestGun {
        let words = laserWords(gu.text)
        let area = NSScreen.screens.first { $0.frame == gu.screen }?.visibleFrame ?? gu.screen
        let glyphs = BulletGlyphs(fitting: words, width: area.width)
        let taken = (visits.laserPanels + visits.notePanels + [visits.giftPanel].compactMap { $0 }).map(\.frame)
        let floor = gu.ground + kFootPad + svgHeight(40) + 24
        let o = laserPlace(glyphs.size, area: area, floor: floor, taken: taken, random: { .random(in: 0...1) })
        return GuestGun(glyphs: glyphs, origin: o, write: laserWriteTime(words))
    }

    /// Silah elde: `side` yanındaki el kalkık, namlu `aim`'e döner. `raise` 0 … 1 aşağıdan kalkar, `lower` 0 … 1 namlu yukarı
    /// (duman); ateş ederken geri teper ve titrer
    func gunPose(_ gu: Guest, side: CGFloat, aim: CGPoint, at: Double, raise: CGFloat, lower: CGFloat, firing: Bool, dt: CGFloat)
        -> (hand: CGPoint, rot: CGFloat, muzzle: CGPoint) {
        let gs = gu.s, k = max(0.6, gSize)
        gs.gestureSide = side
        gs.gesture = kGunGrip
        gs.gestureP = steadyHand(at, up: 0.35, down: .infinity)
        let rel = CGPoint(x: aim.x - gu.x, y: aim.y - petWorld(gs, 455, 330).y)
        let d = max(1, hypot(rel.x, rel.y))
        gs.look = CGPoint(x: 0.9 * rel.x / d, y: -0.9 * rel.y / d)              // nişan aldığı yere bakar
        let grip = MainActor.assumeIsolated { gunGrip(gs.charOverride ?? .fallback, side: side, p: gs.gestureP) }   // tick ana iş parçacığında çalışır
        var hand = pt(gs.origin.x + gs.slide + grip.x, gs.origin.y + grip.y)
        var rot = gunAim(from: hand, to: aim)
        if raise < 1 { rot = lerpAngle(side > 0 ? 70 : 110, rot, raise) }
        if lower > 0 { rot = lerpAngle(rot, side > 0 ? -70 : -110, min(1, lower)) }
        gu.fire.kick = max(0, gu.fire.kick - dt * 16)
        if firing {
            let a = rot * .pi / 180
            hand.x -= cos(a) * gu.fire.kick * 2.5 * k + .random(in: -0.8...0.8) * k
            hand.y += sin(a) * gu.fire.kick * 2.5 * k + .random(in: -0.8...0.8) * k
            rot += .random(in: -2...2)
        }
        return (hand, rot, gunMuzzle(hand: hand, rot: rot, k: k))
    }

    /// Atıştan sonra: namlu alevi, arada bir boş kovan; `smoke` namludan duman; silahı ele koyar
    func gunAfter(_ gu: Guest, pose: (hand: CGPoint, rot: CGFloat, muzzle: CGPoint), shots: Int, smoke: Bool, now: CFTimeInterval, dt: CGFloat) {
        if shots > 0 {
            gu.fire.kick = 1
            if Int.random(in: 0..<4) < shots { gunCasing(hand: pose.hand, side: gu.s.gestureSide, k: max(0.6, gSize)) }
        }
        if smoke && Int(now * 8) != Int((now - Double(dt)) * 8) {
            burst(.dust, at: pose.muzzle, count: 1, speed: 10...30, life: 0.6...1.0, size: 2.5...4, colors: [0xE6E6E6, 0xC8C8C8],
                  up: true, spread: 2, wide: true)
        }
        let k = gu.fire.kick
        gu.prop = VisitProp(kind: .gun, p: pose.hand, rot: pose.rot, open: k > 0.3 ? k * .random(in: 0.7...1) : 0)
    }

    /// Ev sahibine bir mermi: iz namludan gövdesinde rastgele bir yere gider, değdiği an `gunLand`'de seker. Değeceği yer
    /// gövdenin bir noktası: ev sahibi uçarken o an neredeyse oraya değer
    func gunShootHost(_ gu: Guest, from muzzle: CGPoint, face: CGPoint, now: CFTimeInterval) {
        let k = max(0.6, gSize)
        let svg = pt(455 + .random(in: -150...150), .random(in: 250...520))
        let p = outgoing == nil ? hostPoint(svg) : pt(face.x + .random(in: -24...24) * k, face.y + .random(in: -40...20) * k)
        let travel = gunTravel(from: muzzle, to: p)
        tracer(from: muzzle, to: p, time: CGFloat(travel))
        gu.fire.flying.append((at: now + travel, p: svg, from: muzzle))
        gu.fire.shots += 1
    }

    /// Havadaki mermilerden değenler seker; `away` verilirse her biri ev sahibini o yana uçurur (baskında uçurma baskının kuralıyla)
    func gunLand(_ gu: Guest, now: CFTimeInterval, away: CGFloat?) {
        for hit in gu.fire.flying where now >= hit.at {
            guard outgoing == nil else { continue }                              // ev sahibi evde değil: mermi boşluğa gider
            gunImpact(at: hostPoint(hit.p), from: hit.from, now: now)
            if let away {
                knockHost(away: away, n: gu.fire.hits)
                gu.fire.hits += 1
            }
        }
        gu.fire.flying.removeAll { now >= $0.at }
    }

    /// Ev sahibinin gövdesindeki bir SVG noktası ekranda (havada dönüyorsa dönüşüyle)
    func hostPoint(_ svg: CGPoint) -> CGPoint {
        let f = petFrame
        return spunPoint(world(svg.x, svg.y), pivot: pt(f.midX, f.minY + kFootPad + 50 * gSize), deg: state.tilt + state.spin)
    }

    /// Nişan: ev sahibinin yüzü (havada dönüyorsa dönüşüyle); ev sahibi evde değilse misafirin baktığı yer
    func hostAim(_ fallback: CGPoint) -> CGPoint {
        guard outgoing == nil else { return fallback }
        let f = petFrame
        return spunPoint(hostFace(fallback), pivot: pt(f.midX, f.minY + kFootPad + 50 * gSize), deg: state.tilt + state.spin)
    }

    /// Mermi ya da lazer darbesi ev sahibini uçurur: yerdeyse havaya kaldırır, havadaysa biraz daha yükseltip iter (aynı serideki
    /// darbeler zayıflar, sonsuza dek havada kalmaz); takla atar, inince başı döner. `away`: savrulduğu yan, `n`: serideki sırası
    func knockHost(away: CGFloat, n: Int) {
        guard outgoing == nil, !state.dragging else { return }
        if !state.airborne { endAct() }
        let v = knockVelocity(vx: vx, vy: vy, airborne: state.airborne, away: away, n: n, k: max(0.35, gSize))
        vx = v.dx; vy = v.dy
        thrown = true; wallHits = 0
        punchSpin = vx < 0 ? -400 : 400
        var f = petFrame
        f.origin.y += 2
        placePanel(f.origin)
    }

    /// Mermi ev sahibine değdi: kıvılcım, "Tıng!", mermi gövdenin dışına seker. Üçü de ev sahibinin önünde çizilir (efekt
    /// katmanı onun arkasında; mermi gövdesine değdiği için orada görünmezdi), pencereden taşınca efekt katmanına geçer
    func gunImpact(at p: CGPoint, from: CGPoint, now: CFTimeInterval) {
        guard outgoing == nil else { return }
        let center = hostPoint(pt(455, 430))
        burst(.spark, at: p, count: 5, speed: 120...340, life: 0.12...0.3, size: 1.6...3.2, colors: [0xFFF3A0, 0xFFFFFF, 0xFFB547],
              gravity: 300, spread: 2)
        var q = Particle(kind: .shot, p: p, v: ricochetVelocity(impact: p, center: center, from: from, random: { .random(in: 0...1) }),
                         life: 0.6, size: 1, color: 0)
        q.sprite = .bullet
        q.gravity = 700
        state.particles.append(q)
        showFxLayer()
        if now > nextTing {
            nextTing = now + 0.22
            hitGlyph(["Tıng!", "Çın!"].randomElement()!, at: pt(p.x, p.y + 10), color: 0xFFF3A0, size: 12 * max(0.6, gSize),
                     v: CGVector(dx: p.x > center.x ? 50 : -50, dy: 60), life: 0.7)
        }
        guard !state.dragging else { return }
        sqV += 0.3
        headV += (p.x > center.x ? -1 : 1) * 60
    }

    /// İsabet yazısı ("Tıng!", "Cız!"): ev sahibinin önünde çizilir, pencereden çıkınca efekt katmanında sürer
    func hitGlyph(_ s: String, at p: CGPoint, color: UInt32, size: CGFloat, v: CGVector, life: CGFloat) {
        var q = Particle(kind: .zzz, p: p, v: v, life: life, size: size, color: color)
        q.glyph = s
        q.drag = 0.4
        add(q)
    }

    /// İzin namludan hedefe uçuş süresi (sn)
    func gunTravel(from: CGPoint, to: CGPoint) -> Double {
        Double(max(0.03, min(0.22, hypot(to.x - from.x, to.y - from.y) / kGunTracerSpeed)))
    }

    /// Ateşin yazısı: misafirin başının üstünde "Tak-tak-tak!"
    func gunSound(_ gu: Guest) {
        wideGlyph("Tak-tak-tak!", at: petWorld(gu.s, 455, 80), color: 0xFFB547, size: 15 * max(0.6, gSize), v: CGVector(dx: 0, dy: 50), life: 1)
    }

    /// Ev sahibi bir noktayı gözüyle izler, ağzı açık
    func hostWatch(_ p: CGPoint, face: CGPoint, mouth: CGFloat, now: CFTimeInterval) {
        let d = max(1, hypot(p.x - face.x, p.y - face.y))
        reactLook = CGPoint(x: 0.9 * (p.x - face.x) / d, y: -0.9 * (p.y - face.y) / d)
        reactMouth = mouth
        reactUntil = now + 0.2
    }

    /// Boş kovan: silahın yanından geriye ve yukarı fırlar, düşer
    func gunCasing(hand: CGPoint, side: CGFloat, k: CGFloat) {
        var q = Particle(kind: .shot, p: pt(hand.x + side * 4 * k, hand.y + 6 * k),
                         v: CGVector(dx: -side * .random(in: 60...140), dy: .random(in: 180...300)), life: 0.7, size: 1, color: 0)
        q.sprite = .casing
        q.gravity = 900
        q.wide = true
        state.particles.append(q)
        showFxLayer()
    }

    /// Mermi izi: `from`'dan `to`'ya `time` saniyede (hareketin parçası: efekt ayarından bağımsız)
    func tracer(from: CGPoint, to: CGPoint, time: CGFloat) {
        let t = max(1e-3, time)
        let q = Particle(kind: .tracer, p: from, v: CGVector(dx: (to.x - from.x) / t, dy: (to.y - from.y) / t), life: t, size: 1.6,
                         color: 0xFF8A3D, wide: true)
        state.particles.append(q)
        showFxLayer()
    }
}

/// İki açı arasında kısa yoldan (derece)
func lerpAngle(_ a: CGFloat, _ b: CGFloat, _ u: CGFloat) -> CGFloat {
    var d = (b - a).truncatingRemainder(dividingBy: 360)
    if d > 180 { d -= 360 }
    if d < -180 { d += 360 }
    return a + d * u
}
