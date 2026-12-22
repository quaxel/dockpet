import XCTest
@testable import DockPet

/// Üzgün hareketler: ağlamanın ve yavru bakışın zaman çizelgesi, suyun yüksekliği, gözden çıkan yaşın yolu, camdaki yağmur, izleyene gidişi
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

    /// Yavru bakışta misafirin gözleri büyüyüp dolar, başını düzelterek bitirir
    func testThePuppyEyesFillAndEndCalm() {
        let s = PetState()
        setPuppy(s, at: 3, face: 1)
        XCTAssertEqual(s.sad, 1, accuracy: 0.001)
        XCTAssertNotEqual(s.tilt, 0, "başını yana eğer")
        setPuppy(s, at: kPuppyTime, face: 1)
        XCTAssertEqual(s.sad, 0, accuracy: 0.001)
        XCTAssertEqual(s.tilt, 0, accuracy: 0.001)
    }

    /// Yağmur gözler büyümeye başlayınca gelir, hareket bitmeden usulca silinir
    func testTheRainOnTheGlassFadesInAndOutWithinTheMove() throws {
        XCTAssertNil(rainGlass(at: 0))
        XCTAssertNil(rainGlass(at: kGlassStart - 0.01), "önce gözler büyür")
        XCTAssertNil(rainGlass(at: kGlassStart + kGlassLife))
        XCTAssertLessThan(kGlassStart + kGlassLife, kPuppyTime)
        XCTAssertEqual(try XCTUnwrap(rainGlass(at: 2)).age, 2 - kGlassStart, accuracy: 1e-9)
        XCTAssertEqual(glassFade(0), 0)
        XCTAssertEqual(glassFade(3), 1, accuracy: 0.001)
        XCTAssertEqual(glassFade(kGlassLife), 0, accuracy: 0.001, "birden kaybolmaz")
    }

    /// Damla cama tutunur, sonra yalnız aşağı süzülür: geri çıkmaz, sıçramaz, izinin dışına kaymaz; hangi ekran olursa olsun her yanına düşer
    func testTheDropsOnlySlideDownAndCoverTheScreen() throws {
        for size in [CGSize(width: 1440, height: 900), CGSize(width: 1080, height: 1920), CGSize(width: 3440, height: 1440), CGSize(width: 800, height: 600)] {
            let n = glassDropCount(size)
            XCTAssertTrue((12...90).contains(n), "\(size)")
            for i in 0..<n {
                var last: GlassDrop?
                for age in stride(from: 0, to: kGlassLife, by: 1.0 / 30) {
                    guard let d = glassDrop(i, of: n, age: age, size: size) else { continue }
                    if let p = last {
                        XCTAssertGreaterThanOrEqual(d.fall, p.fall - 1e-9, "\(size) \(i): yukarı çıkmaz")
                        XCTAssertLessThan(d.fall - p.fall, 20, "\(size) \(i): sıçramaz")
                        XCTAssertEqual(d.path(300), p.path(300), "\(size) \(i): iz yerinde durur")
                    } else {
                        XCTAssertEqual(d.fall, 0, "\(size) \(i): önce cama tutunur")
                    }
                    XCTAssertTrue((-8...size.width + 8).contains(d.path(d.y)), "\(size) \(i): ekranın içinde")
                    last = d
                }
                XCTAssertGreaterThan(try XCTUnwrap(last).fall, 20, "\(size) \(i): süzülür")
            }
            let mid = (0..<n).compactMap { glassDrop($0, of: n, age: 3.5, size: size) }.filter { $0.y > 0 && $0.y < size.height }
            for part in 0..<4 {
                let w = size.width / 4
                XCTAssertTrue(mid.contains { $0.x >= CGFloat(part) * w && $0.x < CGFloat(part + 1) * w }, "\(size): \(part + 1). çeyrekte damla var")
            }
        }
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

    /// İzleyen suyu ve camdaki yağmuru görür; iki kare arasında ikisi de akar
    func testWatchersSeeTheWaterAndTheRain() throws {
        func frame(_ t: Double, _ at: Double) -> WatchFrame {
            let host = PetState(), g = PetState()
            host.origin = pt(700, 60); g.origin = pt(560, 60)
            g.charOverride = .pati
            setCry(g, at: at, dir: -1)
            host.sad = 0.6
            host.flood = flood(at)
            host.glass = rainGlass(at: at)
            host.guest = GuestDraw(s: g, name: "Ayşe", text: "", showText: false)
            return WatchFrame(t: t, size: 1, screen: screen, floor: 80, char: .fox, away: false, pet: host, lasers: [])
        }
        let a = frame(1, 3), b = frame(1.1, 3.1)
        let back = try XCTUnwrap(unpackWatchFrame(Data(try XCTUnwrap(packWatchFrame(a)).dropFirst(4))))
        XCTAssertEqual(back.pet.flood, a.pet.flood)
        XCTAssertNotNil(a.pet.glass)
        XCTAssertEqual(back.pet.glass, a.pet.glass)
        XCTAssertEqual(back.pet.sad, 0.6, accuracy: 1e-6)
        XCTAssertEqual(try XCTUnwrap(back.pet.guest).s.cry, try XCTUnwrap(a.pet.guest).s.cry, accuracy: 1e-6)
        let mid = PetState.watchMix(a.pet, b.pet, 0.5, 0.05)
        XCTAssertEqual(try XCTUnwrap(mid.flood).age, 3.05, accuracy: 1e-6, "su karelerin arasında da akar")
        XCTAssertEqual(try XCTUnwrap(mid.glass).age, 3.05 - kGlassStart, accuracy: 1e-6, "yağmur da")
        let dry = PetState()
        XCTAssertNil(PetState.watchMix(a.pet, dry, 0.5, 0.05).flood, "su bitince kaybolur")
        XCTAssertNil(PetState.watchMix(a.pet, dry, 0.5, 0.05).glass)
    }
}
