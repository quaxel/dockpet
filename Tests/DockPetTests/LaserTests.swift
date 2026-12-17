import XCTest
@testable import DockPet

/// Lazer: yazının kuralları, süresi, yeri ve şekli (saf fonksiyonlar; pencere ve saat yok)
final class LaserTests: XCTestCase {
    func testWordsAreOneLineAtMostTwentyLettersAndNothingWhenEmpty() {
        XCTAssertNil(laserText(""), "söz yoksa yazmaz, doğrudan vurur")
        XCTAssertNil(laserText("  \n "))
        XCTAssertEqual(laserText(" Selam "), "Selam")
        XCTAssertEqual(laserWords(""), "Hahaha", "önizlemelerin örnek sözü")
        XCTAssertEqual(laserWords("   "), "Hahaha")
        XCTAssertEqual(laserWords("Kahve\nısmarla"), "Kahve ısmarla")
        XCTAssertEqual(laserWords(String(repeating: "ğ", count: 40)).count, kLaserMaxLetters, "ağdan gelen uzun söz kesilir")
        XCTAssertEqual(laserWords("resim\u{202E}gnp"), "resimgnp", "yön karakterleri atılır")
    }

    func testSendingRefusesOnlyLongerThanTwentyLetters() {
        XCTAssertNil(laserProblem(""))
        XCTAssertNil(laserProblem(String(repeating: "a", count: 20)))
        XCTAssertNil(laserProblem("  " + String(repeating: "a", count: 20) + "  "), "kenar boşlukları sayılmaz")
        let why = laserProblem(String(repeating: "a", count: 21))
        XCTAssertNotNil(why)
        XCTAssertTrue(why?.contains("21") == true, why ?? "")
    }

    func testWritingTimeGrowsWithTheLettersWithinLimits() {
        XCTAssertEqual(laserWriteTime("Hi"), 1.8)
        XCTAssertEqual(laserWriteTime(kLaserDefault), 2.4, accuracy: 1e-9)
        XCTAssertEqual(laserWriteTime(String(repeating: "a", count: 20)), 6.6, accuracy: 1e-9)
        XCTAssertLessThan(laserWriteTime("abcdefg"), laserWriteTime("abcdefgh"))
        XCTAssertEqual(laserActTime(kLaserDefault), kLaserWindUp + 2.4 + kLaserAfter, accuracy: 1e-9)
        XCTAssertEqual(kLaserBlastTime, kLaserWindUp + kLaserBlast + kLaserAfter, accuracy: 1e-9, "söz yoksa kesik kesik vurur")
        XCTAssertEqual(Int((kLaserBlast / kLaserPulse).rounded()), 8, "sekiz darbe")
    }

    /// Sabit tohumlu 0 … 1 dizisi
    private func numbers(_ seed: UInt64) -> () -> CGFloat {
        var g = PetRandom("lazer\(seed)")
        return { CGFloat.random(in: 0...1, using: &g) }
    }

    func testPlaceStaysOnScreenAboveThePetsAndOffOtherMarks() {
        let area = CGRect(x: 0, y: 70, width: 1440, height: 805), size = CGSize(width: 320, height: 140), floor: CGFloat = 220
        let taken = [CGRect(x: 100, y: 500, width: 600, height: 300), CGRect(x: 900, y: 250, width: 300, height: 200)]
        for seed in 0..<40 {
            let o = laserPlace(size, area: area, floor: floor, taken: taken, random: numbers(UInt64(seed)))
            let r = CGRect(origin: o, size: size)
            XCTAssertTrue(area.contains(r), "\(r)")
            XCTAssertGreaterThanOrEqual(r.minY, floor, "karakterlerin üstünde")
            XCTAssertFalse(taken.contains { $0.intersects(r) }, "\(r) başka bir yazıya biniyor")
        }
    }

    func testPlaceWithoutRoomStillStaysOnScreen() {
        let area = CGRect(x: 1440, y: 0, width: 400, height: 300)
        let o = laserPlace(CGSize(width: 600, height: 500), area: area, floor: 250, taken: [], random: { 0.5 })
        XCTAssertEqual(o.x, area.minX + 8, "sığmayan yazı soldan başlar")
        XCTAssertEqual(o.y, area.minY + 8)
        let full = laserPlace(CGSize(width: 300, height: 100), area: CGRect(x: 0, y: 0, width: 800, height: 600), floor: 0,
                              taken: [CGRect(x: 0, y: 0, width: 800, height: 600)], random: numbers(1))
        XCTAssertTrue(CGRect(x: 0, y: 0, width: 800, height: 600).contains(CGRect(origin: full, size: CGSize(width: 300, height: 100))),
                      "her yer doluysa da ekranda")
    }

    func testGlyphsTraceEveryLetterInOrder() {
        let lg = LaserGlyphs(kLaserDefault, fontSize: 64)
        XCTAssertEqual(lg.letters.count, 6)
        XCTAssertEqual(lg.ends.last ?? 0, 1, accuracy: 1e-9)
        XCTAssertEqual(lg.ends, lg.ends.sorted(), "harfler sırayla")
        XCTAssertGreaterThan(lg.size.width, 200)
        XCTAssertTrue(CGRect(origin: .zero, size: lg.size).insetBy(dx: LaserGlyphs.pad - 2, dy: 4)
                        .contains(lg.letters.map(\.boundingRect).reduce(CGRect.null) { $0.union($1) }), "harfler panelin içinde")
        XCTAssertEqual(lg.at(0).index, 0)
        XCTAssertEqual(lg.at(1).index, 6, "bitti")
        for (p, i) in [(CGFloat(0.01), 0), (0.5, 3), (0.99, 5)] {
            XCTAssertTrue(lg.letters[lg.at(p).index].boundingRect.insetBy(dx: -2, dy: -2).contains(lg.pen(p)), "kalem \(i). harfte")
            XCTAssertEqual(lg.at(p).index, lg.ends.firstIndex { $0 > p })
        }
        XCTAssertLessThan(lg.pen(0.05).x, lg.pen(0.95).x, "soldan sağa")
    }

    func testSpacesAreSkippedAndTurkishLettersHaveShapes() {
        XCTAssertEqual(LaserGlyphs("a b", fontSize: 40).letters.count, 2)
        XCTAssertEqual(LaserGlyphs("ğüşİıçö", fontSize: 40).letters.count, 7)
    }

    func testLongWordsShrinkToFitTheScreen() {
        let words = String(repeating: "W", count: kLaserMaxLetters)
        let lg = LaserGlyphs(fitting: words, width: 800)
        XCTAssertLessThanOrEqual(lg.size.width - LaserGlyphs.pad * 2, 800 * 0.7 + 1)
        XCTAssertEqual(LaserGlyphs(fitting: kLaserDefault, width: 1440).size, LaserGlyphs(kLaserDefault, fontSize: 64).size, "sığan yazı küçülmez")
    }

    func testScreenPointFlipsThePanel() {
        let lz = GuestLaser(glyphs: LaserGlyphs(kLaserDefault, fontSize: 64), origin: CGPoint(x: 100, y: 400), write: 2.4)
        XCTAssertEqual(lz.screenPoint(.zero), CGPoint(x: 100, y: 400 + lz.glyphs.size.height), "panelin sol üstü")
        XCTAssertEqual(lz.screenPoint(CGPoint(x: 10, y: lz.glyphs.size.height)), CGPoint(x: 110, y: 400))
    }
}
