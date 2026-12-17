import XCTest
@testable import DockPet

/// Makineli: kurşun deliği yazısı, süresi, silahın namlusu, seken mermi, ev sahibini uçurması, hareketin kaydı ve izleyene gidişi
final class GunTests: XCTestCase {
    func testBulletTextHolesStayInsideTheirPanelAndComeOutTheSameEveryTime() {
        for words in ["Hahaha", "Toplantı başladı ağa", "İĞÜŞÇÖ ığüşçö"] {
            let bg = BulletGlyphs(words, fontSize: 64)
            let letters = words.filter { $0 != " " }.count
            XCTAssertGreaterThan(bg.holes.count, letters * 6, "\(words): her harf delik delik okunur")
            XCTAssertLessThan(bg.holes.count, letters * 24, "\(words): yazma süresine sığacak kadar")
            for h in bg.holes {
                let m = h.r * 4                                                    // is ve kömür halkası kesilmez
                XCTAssertTrue(h.p.x > m && h.p.x < bg.size.width - m && h.p.y > m && h.p.y < bg.size.height - m,
                              "\(words): delik \(h.p) panelin içinde")
                XCTAssertTrue(h.r > 0 && h.r < 64 * 0.08, "delik yazıyla orantılı: \(h.r)")
            }
            XCTAssertEqual(BulletGlyphs(words, fontSize: 64).holes, bg.holes, "her Mac'te ve izleyende aynı delikler")
        }
    }

    /// Delikler harfin orta çizgisinde, yazılış sırasıyla: soldan sağa ilerler, aynı yere üst üste binmez
    func testHolesFollowTheLettersInWritingOrder() {
        let bg = BulletGlyphs("I I", fontSize: 64)
        let firstI = bg.holes.filter { $0.p.x < bg.size.width / 2 }, secondI = bg.holes.filter { $0.p.x >= bg.size.width / 2 }
        XCTAssertFalse(firstI.isEmpty || secondI.isEmpty)
        XCTAssertEqual(Array(bg.holes.prefix(firstI.count)), firstI, "önce birinci harf biter")
        let xs = firstI.map(\.p.x)
        XCTAssertLessThan((xs.max() ?? 0) - (xs.min() ?? 0), 64 * 0.12, "I'nın delikleri tek çizgide, sarsıntı kadar sapar")
        for (a, b) in zip(firstI, firstI.dropFirst()) where b.seed < 100_000 {
            XCTAssertGreaterThan(hypot(b.p.x - a.p.x, b.p.y - a.p.y), a.r * 0.5, "ardışık delikler aynı yere binmez")
        }
    }

    func testFreshHolesGlowThenCoolBeforeTheTextSettles() {
        let bg = BulletGlyphs("Hahaha", fontSize: 64), write = laserWriteTime("Hahaha"), n = bg.holes.count
        XCTAssertEqual(bg.heat(0, e: bg.time(0, write: write), write: write), 1, accuracy: 1e-9, "yeni delik kızgın")
        XCTAssertEqual(bg.heat(5, e: 0, write: write), 0, "açılmamış delik soğuk")
        XCTAssertGreaterThan(bg.heat(0, e: 0.1, write: write), bg.heat(0, e: 1, write: write), "kor söner")
        XCTAssertLessThan(bg.heat(n - 1, e: write + kBulletSettle, write: write), 0.01, "saat durmadan önce son delik de soğur")
        XCTAssertEqual(ScreenWriting.bullets(bg).settle(write: write), write + kBulletSettle)
    }

    func testBulletTextShrinksToFitTheScreen() {
        let long = String(repeating: "Ğ", count: kLaserMaxLetters)
        let bg = BulletGlyphs(fitting: long, width: 600)
        XCTAssertLessThanOrEqual(bg.size.width - BulletGlyphs.pad * 2, 600 * 0.7 + 1)
        XCTAssertGreaterThanOrEqual(bg.fontSize, 24)
        XCTAssertEqual(BulletGlyphs(fitting: "Hahaha", width: 1500).fontSize, 64, "geniş ekranda küçülmez")
    }

    func testHolesOpenOneByOneOverTheWriteTime() {
        let bg = BulletGlyphs("Hahaha", fontSize: 64), write = laserWriteTime("Hahaha"), n = bg.holes.count
        XCTAssertEqual(bg.shown(-0.1, write: write), 0)
        XCTAssertEqual(bg.shown(0, write: write), 0)
        XCTAssertEqual(bg.shown(write, write: write), n, "yazma bitince hepsi açık")
        XCTAssertEqual(bg.shown(write * 10, write: write), n)
        XCTAssertEqual(bg.time(n - 1, write: write), write, accuracy: 1e-9)
        for i in 0..<n {
            XCTAssertEqual(bg.shown(bg.time(i, write: write), write: write), i + 1, "delik \(i) kendi anında açılır (mermisi o an değer)")
        }
    }

    func testTheMoveLastsAsLongAsItsTextPlusTheBurst() {
        let short = gunActTime("Hahaha"), long = gunActTime(String(repeating: "a", count: kLaserMaxLetters))
        XCTAssertLessThan(short, long)
        XCTAssertEqual(long - short, laserWriteTime(String(repeating: "a", count: kLaserMaxLetters)) - laserWriteTime("Hahaha"), accuracy: 1e-9)
        XCTAssertLessThanOrEqual(long, kGunWindUp + 6.6 + kGunTurn + kGunBurst + kGunAfter, "en uzun yazı da sınırlı")
        XCTAssertEqual(gunActTime(nil), kGunWindUp + kGunBurst + kGunAfter, accuracy: 1e-9, "söz yoksa yazmadan, dönmeden sıkar")
    }

    /// Her değen mermi ev sahibini uçurur: yerdeyse kaldırır, havadaysa biraz daha; seri zayıflar, yan hız sınırlı
    func testEachHitLaunchesTheHostAndLaterHitsFade() throws {
        let ground = knockVelocity(vx: 0, vy: 0, airborne: false, away: 1, n: 0, k: 1)
        XCTAssertGreaterThan(ground.dy, 600, "yerden kalkar")
        XCTAssertGreaterThan(ground.dx, 0, "misafirden uzağa")
        XCTAssertLessThan(knockVelocity(vx: 0, vy: 0, airborne: false, away: -1, n: 0, k: 1).dx, 0)
        let early = knockVelocity(vx: 0, vy: -300, airborne: true, away: 1, n: 1, k: 1)
        let late = knockVelocity(vx: 0, vy: -300, airborne: true, away: 1, n: 11, k: 1)
        XCTAssertGreaterThan(early.dy, 0, "düşerken vurulan yeniden yükselir")
        XCTAssertGreaterThan(early.dy, late.dy, "serinin sonundaki darbe zayıf")
        XCTAssertGreaterThan(late.dy, 0)
        XCTAssertLessThanOrEqual(knockVelocity(vx: 449, vy: 0, airborne: true, away: 1, n: 0, k: 1).dx, 450, "yan hız sınırlı")
        XCTAssertEqual(knockVelocity(vx: 0, vy: 0, airborne: false, away: 1, n: 0, k: 0.5).dy, ground.dy * 0.5, accuracy: 1e-6, "küçük karakter az uçar (yerçekimi de az)")
        // 12 mermilik seri (her ~0,09 sn) ev sahibini yerçekimine karşı iki-üç boy uçurur, sonsuza dek tutmaz
        var y: CGFloat = 0, vy: CGFloat = 0, peak: CGFloat = 0, air = false, t = 0.0, n = 0, landed: Double?
        while t < 4 {
            if n < kGunBurstShots && t >= Double(n) * kGunBurst * 0.75 / Double(kGunBurstShots) {
                vy = knockVelocity(vx: 0, vy: vy, airborne: air, away: 1, n: n, k: 1).dy
                air = true; n += 1
            }
            if air {
                vy -= 1800 / 600; y += vy / 600
                if y <= 0 { y = 0; vy = 0; air = false; if n == kGunBurstShots && landed == nil { landed = t } }
            }
            peak = max(peak, y); t += 1.0 / 600
        }
        XCTAssertTrue(peak > 150 && peak < 400, "tepe \(peak) pt")
        XCTAssertLessThan(try XCTUnwrap(landed), kGunBurst + kGunAfter - 0.3, "misafir gitmeden yere iner")
    }

    func testTheMuzzleIsAtTheBarrelTipFacingEitherWay() {
        let tip = kGunMuzzle.x * kGunScale, lift = -kGunMuzzle.y * kGunScale
        let right = gunMuzzle(hand: .zero, rot: 0, k: 1)
        XCTAssertEqual(right.x, tip, accuracy: 1e-6)
        XCTAssertEqual(right.y, lift, accuracy: 1e-6, "namlu elin biraz üstünde")
        let left = gunMuzzle(hand: .zero, rot: 180, k: 1)
        XCTAssertEqual(left.x, -tip, accuracy: 1e-6)
        XCTAssertEqual(left.y, lift, accuracy: 1e-6, "sola dönünce ters çevrilir: şarjör yine altta, namlu yine üstte")
        XCTAssertEqual(gunMuzzle(hand: pt(10, 20), rot: 0, k: 2).x, 10 + tip * 2, accuracy: 1e-6, "karakterle büyür")
        XCTAssertEqual(gunAim(from: .zero, to: pt(10, 10)), -45, accuracy: 1e-6, "sağ üst: y aşağı dönüşle -45°")
        XCTAssertEqual(abs(gunAim(from: .zero, to: pt(-10, 0))), 180, accuracy: 1e-6)
        XCTAssertTrue(gunFlipped(180) && gunFlipped(-150) && !gunFlipped(0) && !gunFlipped(-80))
        XCTAssertEqual(lerpAngle(170, -170, 0.5), 180, accuracy: 1e-6, "kısa yoldan döner")
    }

    func testRicochetsAlwaysFlyAwayFromTheBody() {
        let center = pt(500, 300), muzzle = pt(200, 320)
        for impact in [pt(460, 320), pt(470, 360), pt(520, 250), pt(500, 300), pt(540, 330)] {
            for r in [0.0, 0.25, 0.5, 0.75, 1.0] as [CGFloat] {
                let v = ricochetVelocity(impact: impact, center: center, from: muzzle, random: { r })
                let out = impact == center ? CGVector(dx: muzzle.x - impact.x, dy: muzzle.y - impact.y)
                    : CGVector(dx: impact.x - center.x, dy: impact.y - center.y)
                XCTAssertGreaterThan(v.dx * out.dx + v.dy * out.dy, 0, "\(impact) r=\(r): gövdenin dışına seker")
                let sp = hypot(v.dx, v.dy)
                XCTAssertTrue(sp >= 519 && sp <= 881, "hız \(sp)")
            }
        }
    }

    func testTheMachineGunWritesLikeTheLaserAndJoinsRaids() {
        XCTAssertTrue(VisitAction.gun.writes)
        XCTAssertTrue(VisitAction.laser.writes)
        XCTAssertFalse(VisitAction.fist.writes)
        XCTAssertEqual(VisitAction.gun.group, "Şaka")
        XCTAssertEqual(VisitAction.gun.title, "Makineli")
        XCTAssertTrue(kRaidMoves.contains(.gun))
        XCTAssertEqual(raidCycle(.gun).hit, 0.9)
        let why = laserProblem(String(repeating: "a", count: 21), move: .gun)
        XCTAssertTrue(why?.hasPrefix("Makineli en çok") == true, why ?? "")
        XCTAssertNil(laserProblem(String(repeating: "a", count: 20), move: .gun))
        func gu(_ m: VisitAction, _ text: String) -> Guest {
            Guest(act: m, from: "Ayşe", text: text, hostX: 500, ground: 0, screen: CGRect(x: 0, y: 0, width: 1000, height: 800), delay: 0, now: 0)
        }
        XCTAssertEqual(gu(.gun, "").actT, gunActTime(nil), accuracy: 1e-9, "boş söz: yazmadan doğrudan sıkar")
        XCTAssertEqual(gu(.gun, "  ").actT, gunActTime(nil), accuracy: 1e-9)
        XCTAssertEqual(gu(.gun, "Hahaha").actT, gunActTime("Hahaha"), accuracy: 1e-9)
        XCTAssertEqual(gu(.laser, "").actT, kLaserBlastTime, accuracy: 1e-9, "boş söz: lazer kesik kesik vurur")
    }

    /// Mermi izleri karede ayrı anahtarda gider: bu türü bilmeyen eski izleyen parçacıkları okuyamayıp bütün kareyi kaçırmasın
    func testTracersTravelApartSoOlderWatchersStillReadTheFrame() throws {
        let host = PetState()
        host.particles = [Particle(kind: .spark, p: pt(10, 20), v: .zero, life: 1, size: 3, color: 0xFFB547, wide: true),
                          Particle(kind: .tracer, p: pt(30, 40), v: CGVector(dx: 900, dy: 0), life: 0.1, size: 1.6, color: 0xFF8A3D, wide: true)]
        let f = WatchFrame(t: 1, size: 1, screen: CGRect(x: 0, y: 0, width: 1000, height: 800), floor: 70, char: .zombie, away: false, pet: host,
                           lasers: [WatchLaser(words: "Hahaha", font: 64, origin: pt(100, 400), e: 2, write: 2.4, gun: true)])
        let obj = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(f)) as? [String: Any])
        let pet = try XCTUnwrap(obj["pet"] as? [String: Any])
        let old = try JSONSerialization.data(withJSONObject: try XCTUnwrap(pet["particles"]))
        XCTAssertFalse(String(decoding: old, as: UTF8.self).contains("tracer"), "eski anahtarda yalnız bilinen türler")
        XCTAssertEqual((pet["tracers"] as? [Any])?.count, 1)
        let back = try JSONDecoder().decode(WatchFrame.self, from: JSONEncoder().encode(f))
        XCTAssertEqual(back.pet.particles.map(\.kind), [.spark, .tracer], "yeni izleyen ikisini de çizer")
        XCTAssertEqual(back.lasers.first?.gun, true, "kurşun deliği yazısı lazer diye çizilmez")
        let laser = try JSONDecoder().decode(WatchLaser.self, from: Data(#"{"words":"Hi","font":64,"origin":[0,0],"e":1,"write":2}"#.utf8))
        XCTAssertNil(laser.gun, "eski sürümün yazısı lazer")
    }
}
