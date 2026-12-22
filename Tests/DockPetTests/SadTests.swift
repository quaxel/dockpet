import XCTest
@testable import DockPet

/// Üzgün hareketler: ağlamanın ve yavru bakışın zaman çizelgesi, suyun yüksekliği, gözden çıkan yaşın yolu, ekrandaki yüz, izleyene gidişi
final class SadTests: XCTestCase {
    override func tearDown() { gSize = 1 }

    private let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
    private func flood(_ at: Double) -> TearFlood { TearFlood(age: at, bottom: 0, floor: 80, depth: kCryDepth) }
    private func times(_ end: Double) -> [Double] { stride(from: 0, through: end, by: 0.05).map { $0 } }

    // MARK: Ağla

    /// Hareket temiz başlar, temiz biter: misafir ayakta, gözleri kuru, su ve yağmur yok
    func testCryingStartsAndEndsDry() {
        for at in [0, kCryTime] {
            let p = cryPose(at)
            XCTAssertEqual(p.sad, 0, accuracy: 0.01, "\(at)")
            XCTAssertEqual(p.cry, 0, accuracy: 0.01, "\(at)")
            XCTAssertEqual(p.lying, 0, accuracy: 0.01, "\(at)")
            XCTAssertEqual(p.mouth, kSadMouth, accuracy: 0.01, "\(at)")
            XCTAssertEqual(floodLevel(at), 0, accuracy: 0.001, "\(at)")
            XCTAssertEqual(floodRain(at), 0, accuracy: 0.001, "\(at)")
        }
        let mid = cryPose(5)
        XCTAssertEqual(mid.lying, 1, accuracy: 0.01, "ortasında sırtüstü")
        XCTAssertEqual(mid.cry, 1, accuracy: 0.01)
        XCTAssertGreaterThan(mid.mouth, 1.2, "ağzı açık ağlar")
        XCTAssertEqual(floodLevel(5), 1, accuracy: 0.01, "su dolmuş")
    }

    /// Sıra: önce gözler dolar, sonra yaş fışkırır, sonra düşer; su bitince kalkar
    func testTheStoryRunsInOrder() {
        XCTAssertGreaterThan(cryPose(kCryWail).sad, 0.95, "yaş fışkırmadan gözleri dolu")
        XCTAssertEqual(cryPose(kCryFall).lying, 0, accuracy: 0.01)
        XCTAssertGreaterThan(cryPose(kCryFall).cry, 0.95, "ağlayarak düşer")
        XCTAssertLessThan(cryPose(kCryUp).cry, 0.05, "kalkarken susmuş")
        XCTAssertLessThan(floodLevel(kCryUp + 0.4), 0.01, "ayağa kalkınca su çekilmiş")
        for (a, b) in zip(times(kCryCalm), times(kCryCalm).dropFirst()) {
            XCTAssertGreaterThanOrEqual(floodLevel(b), floodLevel(a), "ağlarken su hep yükselir (\(b))")
        }
    }

    /// Su bele kadar gelir: dalgasıyla bile yüzü örtmez; boşken ekranın altında, dalgası da görünmez
    func testTheWaterStopsAtTheWaist() throws {
        for size in [0.1, 0.6, 1, 2] as [CGFloat] {
            gSize = size
            var f = TearFlood(age: 0, bottom: 0, floor: 80, depth: kCryDepth * size)
            for k in CharKind.allCases {
                let eyes = try XCTUnwrap(k.def.fx.eyes.map(\.y).max())
                for at in times(kCryTime) {
                    f.age = at
                    for x in stride(from: 0 as CGFloat, through: 1440, by: 96) {
                        XCTAssertLessThan(f.surface(x) - f.floor, svgHeight(eyes), "\(k.rawValue), boy \(size), \(at) sn: su göze gelmez")
                    }
                }
            }
        }
        for x in stride(from: 0 as CGFloat, through: 1440, by: 24) {
            XCTAssertLessThan(flood(0).surface(x), 0)
            XCTAssertLessThan(flood(0).surface(x, back: true), 0)
            XCTAssertLessThan(flood(kCryTime).surface(x), 0)
        }
    }

    /// Sırtüstü yatan suyun üstünde durur; ayaktayken ya da su sığken yerinden kalkmaz
    func testTheWaterLiftsWhoeverLiesInIt() {
        XCTAssertEqual(flood(5).lift(700, lying: 0, k: 1), 0)
        XCTAssertEqual(flood(1.5).lift(700, lying: 1, k: 1), 0)
        let up = flood(5).lift(700, lying: 1, k: 1)
        XCTAssertGreaterThan(up, 0)
        XCTAssertGreaterThanOrEqual(flood(5).floor + 50 + up, flood(5).surface(700) + 23.9, "gövdenin ortası suyun üstünde")
        for (a, b) in zip(times(kCryTime), times(kCryTime).dropFirst()) {
            let d = flood(b).lift(700, lying: cryPose(b).lying, k: 1) - flood(a).lift(700, lying: cryPose(a).lying, k: 1)
            XCTAssertLessThan(abs(d), 6, "sıçramadan yükselir ve iner (\(b))")
        }
    }

    /// Yaş gözden çıkıp ya suya ya yere düşer; ayaktayken iki yana ayrılır, her karakterde
    func testTearsLandOnTheWaterOrTheGround() throws {
        for k in CharKind.allCases {
            for at in [1.8, 3, 5] {
                let s = PetState()
                s.charOverride = k
                s.origin = pt(600, 80 - kFootPad)
                setCry(s, at: at, dir: -1)
                let f = flood(at)
                s.origin.y += f.lift(s.origin.x + winSize().width / 2, lying: cryPose(at).lying, k: 1)
                let ends = (0..<2).map { tearJet(s, eye: $0, flood: f) }
                XCTAssertGreaterThan(ends.map(\.count).max() ?? 0, 8, "\(k.rawValue) \(at): görünecek kadar uzun")   // yatarken alttaki göz suya yakın
                for path in ends {
                    let end = try XCTUnwrap(path.last)
                    XCTAssertEqual(end.y, max(f.surface(end.x), 80), accuracy: 0.001, "\(k.rawValue) \(at): havada kalmaz")
                }
                if at < kCryFall {
                    let mid = s.origin.x + winSize().width / 2
                    XCTAssertLessThan(try XCTUnwrap(ends[0].last).x, mid - 40, "\(k.rawValue): sol göz sola")
                    XCTAssertGreaterThan(try XCTUnwrap(ends[1].last).x, mid + 40, "\(k.rawValue): sağ göz sağa")
                }
            }
        }
    }

    // MARK: Yavru bakış

    /// Büyüyen gözler birbirine binmez ve karakterin kendi gözlerini örter
    func testTheBigEyesCoverTheRealOnesWithoutOverlapping() {
        for k in CharKind.allCases {
            let fx = k.def.fx, e = sadEyes(fx)
            XCTAssertGreaterThanOrEqual(e.c[1].x - e.c[0].x, e.rx * 2, "\(k.rawValue): iki göz ayrı")
            for i in 0..<2 {
                XCTAssertLessThan(hypot((e.c[i].x - fx.eyes[i].x) / e.rx, (e.c[i].y - fx.eyes[i].y) / e.ry), 0.75, "\(k.rawValue): göz çapasının üstünde")
            }
        }
    }

    /// Ekrandaki yüz misafirin gözlerinden çıkar, ekrana sığar, hareket bitmeden gider
    func testTheFaceOnTheScreenComesFromTheGuestAndFits() throws {
        let s = PetState()
        s.charOverride = .fox
        s.origin = pt(500, 60)
        XCTAssertNil(puppyGaze(at: kGazeStart - 0.01, guest: s, screen: screen), "önce yüzündeki gözler büyür")
        XCTAssertNil(puppyGaze(at: kGazeStart + kGazeLife, guest: s, screen: screen))
        XCTAssertLessThan(kGazeStart + kGazeLife, kPuppyTime)
        let z = try XCTUnwrap(puppyGaze(at: 2, guest: s, screen: screen))
        XCTAssertEqual(z.age, 2 - kGazeStart, accuracy: 1e-9)
        XCTAssertEqual(z.char, .fox, "yüzün rengi misafirden")
        let e = CharKind.fox.def.fx.eyes
        XCTAssertEqual(z.from.x, petWorld(s, (e[0].x + e[1].x) / 2, e[0].y).x, accuracy: 1e-6)
        for r in [screen, CGRect(x: -1920, y: 200, width: 1920, height: 1080), CGRect(x: 0, y: 0, width: 1080, height: 1920), CGRect(x: 0, y: 0, width: 3440, height: 1440)] {
            XCTAssertTrue(r.contains(try XCTUnwrap(puppyGaze(at: 2, guest: s, screen: r)).frame), "\(r.size): ekrana sığar")
        }
    }

    /// Kapalı gözler açılır, sonra dolar, dolmadan damlamaz; damlalar yüz kaybolmadan düşer
    func testTheEyesOpenThenFillThenDrip() {
        XCTAssertEqual(gazeOpen(0.6), 0, "yüz yerine oturduğunda gözler kapalı")
        XCTAssertEqual(gazeOpen(2), 1, accuracy: 0.001)
        XCTAssertLessThan(gazeOpen(2.45), 0.05, "bir kez kırpar")
        XCTAssertEqual(gazeOpen(3), 1, accuracy: 0.001)
        XCTAssertEqual(gazeWet(1.4), 0, "açılmadan dolmaz")
        for tear in kGazeTears {
            XCTAssertGreaterThan(gazeWet(tear.at), 0.95)
            XCTAssertLessThan(tear.at + 1, kGazeLife)
        }
        let s = PetState()
        setPuppy(s, at: 3, face: 1)
        XCTAssertEqual(s.sad, 1, accuracy: 0.001)
        setPuppy(s, at: kPuppyTime, face: 1)
        XCTAssertEqual(s.sad, 0, accuracy: 0.001)
        XCTAssertEqual(s.tilt, 0, accuracy: 0.001, "başını düzelterek bitirir")
    }

    // MARK: Kayıt, izleme

    func testTheSadMovesHaveTheirOwnGroupAndNews() {
        for m in [VisitAction.cry, .puppyEyes] {
            XCTAssertEqual(m.group, "Üzgün")
            XCTAssertTrue(m.sad)
            XCTAssertFalse(m.cute)
            XCTAssertFalse(m.writes)
            XCTAssertEqual(m.fallback, .heart)
            XCTAssertFalse(kRaidMoves.contains(m), "baskında üzülünmez")
        }
        XCTAssertEqual(VisitAction.cry.title, "Ağla")
        XCTAssertEqual(VisitAction.puppyEyes.title, "Yavru bakış")
        XCTAssertEqual(VisitAction.cry.actDuration, kCryTime)
        XCTAssertEqual(VisitAction.puppyEyes.actDuration, kPuppyTime)
        XCTAssertEqual(VisitAction.cry.news(from: "Ayşe"), "Ayşe ağlıyor 😢")
        XCTAssertEqual(VisitAction.heart.news(from: "Ayşe"), "Ayşe: \(VisitAction.heart.title) 💕")
        XCTAssertEqual(VisitAction.fist.news(from: "Ayşe"), "Ayşe: \(VisitAction.fist.title)!")
        for a in VisitAction.allCases { XCTAssertTrue(VisitAction.groups.contains(a.group), "\(a.rawValue) panelde görünür") }
    }

    /// İzleyen suyu ve ekrandaki yüzü görür; iki kare arasında ikisi de akar, kamera yüzü de alır
    func testWatchersSeeTheWaterAndTheFace() throws {
        func frame(_ t: Double, _ at: Double) -> WatchFrame {
            let host = PetState(), g = PetState()
            host.origin = pt(700, 60); g.origin = pt(560, 60)
            g.charOverride = .pati
            setCry(g, at: at, dir: -1)
            host.sad = 0.6
            host.flood = flood(at)
            host.gaze = puppyGaze(at: at, guest: g, screen: screen)
            host.guest = GuestDraw(s: g, name: "Ayşe", text: "", showText: false)
            return WatchFrame(t: t, size: 1, screen: screen, floor: 80, char: .fox, away: false, pet: host, lasers: [])
        }
        let a = frame(1, 3), b = frame(1.1, 3.1)
        let back = try XCTUnwrap(unpackWatchFrame(Data(try XCTUnwrap(packWatchFrame(a)).dropFirst(4))))
        XCTAssertEqual(back.pet.flood, a.pet.flood)
        XCTAssertEqual(back.pet.gaze, a.pet.gaze)
        XCTAssertEqual(back.pet.sad, 0.6, accuracy: 1e-6)
        XCTAssertEqual(try XCTUnwrap(back.pet.guest).s.cry, try XCTUnwrap(a.pet.guest).s.cry, accuracy: 1e-6)
        let mid = PetState.watchMix(a.pet, b.pet, 0.5, 0.05)
        XCTAssertEqual(try XCTUnwrap(mid.flood).age, 3.05, accuracy: 1e-6, "su karelerin arasında da akar")
        XCTAssertEqual(try XCTUnwrap(mid.gaze).age, 3.05 - kGazeStart, accuracy: 1e-6)
        XCTAssertTrue(watchFocus(a).contains(try XCTUnwrap(a.pet.gaze).frame), "kamera ekrandaki yüzü de alır")
        let dry = PetState()
        XCTAssertNil(PetState.watchMix(a.pet, dry, 0.5, 0.05).flood, "su bitince kaybolur")
    }
}
