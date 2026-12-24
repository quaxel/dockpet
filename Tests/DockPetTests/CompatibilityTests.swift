import XCTest
@testable import DockPet

/// Kurulu eski sürümlerle ve kullanıcıların kayıtlı ayarlarıyla uyumluluk: bu listeler değişirse ziyaretler ya da ayarlar bozulur.
/// Bir liste bilerek değişiyorsa (yeni karakter, yeni hareket) burayı da güncelle ve PR'da nedenini yaz.
final class CompatibilityTests: XCTestCase {
    /// Ayarlardaki sıra ve ağda/ayarlarda saklanan ham değer
    func testCharacterRawValuesAndOrder() {
        XCTAssertEqual(CharKind.allCases.map(\.rawValue), ["zombie", "blob", "aira", "komiser", "pati", "fox", "haydo", "eduardo", "bidik", "chibi", "coco", "foster", "panter", "zamazingo", "perry", "patrick", "jack", "johnny", "salca", "alev", "puf"])
        XCTAssertEqual(CharKind(rawValue: "yok") ?? .fallback, .zombie)
    }

    /// Kısayol ayarları tuhaflığın ham değeriyle saklanır
    func testQuirkRawValues() {
        XCTAssertEqual(Set(kQuirks.keys.map(\.rawValue)), ["adjustSpecs", "alevFire", "alevRoar", "alevTail", "bubbleGum", "bubbleSneeze", "butterfly", "caneSwing", "catStretch", "cocoCoconutBonk", "cocoFlamingo", "cocoRuffle", "earDrop", "eggGun", "flapPanic", "flyCatch", "flyKick", "fosterKick", "groom", "groundPeck", "hatFix", "hatTip", "heartCatch", "hornPolish", "howl", "jackLeap", "jackMeditate", "jackSlash", "johnnyComb", "johnnyFlex", "johnnyKarate", "layEgg", "lensPeek", "panterHatPolish", "panterSmugSwish", "panterTongueLick", "patrickDrum", "patrickIceCream", "patrickThink", "perryAgent", "perryChatter", "perryWatch", "photoSnap", "pounce", "pufFade", "pufFlicker", "pufFloat", "pufThrough", "purr", "pushUps", "quickDraw", "ribbonTidy", "salcaCoffee", "salcaCool", "salcaHeist", "salute", "scan", "shyBow", "sirenTest", "sneeze", "snuffle", "split", "starPolish", "susLook", "tailChase", "tailTuck", "twirl", "yeehaw"])
    }

    /// Ziyaret mesajında `act`/`move` olarak gider ("machineGun", "cry" ve "puppyEyes" sonradan eklendi; eski sürüm bilmediği hareketi yedeğiyle oynar)
    func testVisitActionRawValues() {
        XCTAssertEqual(Set(VisitAction.allCases.map(\.rawValue)), ["alevDragonize", "alevHeartFire", "bakaBaka", "bearHug", "bite", "bomb", "boo", "caneSwing", "coconutThrow", "cry", "dance", "eggBarrage", "eggToss", "fanCool", "finger", "fist", "flies", "flyKick", "foam", "fosterKick", "freeze", "giantHeart", "gift", "heart", "highFive", "hornBump", "hug", "jackBow", "jackSwordSlash", "jelly", "johnnyCombHost", "johnnyFlirt", "laserText", "lasso", "machineGun", "magnifyInspect", "nah", "panterHat", "patrickBellyBump", "patrickIceCreamHead", "peck", "perryChop", "perryHatThrow", "photoSnap", "pie", "pinkify", "poke", "pufLamp", "pufPass", "puppyEyes", "rub", "salcaRobbery", "salcaTreat", "slap", "snowDive", "sprinkle", "tailTickle", "tantrum", "ticket", "tongueLick", "wave", "yarnRoll"])
    }

    func testHostMarkRawValues() {
        XCTAssertEqual(Set(kHostMarkPainters.keys.map(\.rawValue)), ["bite", "coconut", "dragonHood", "feathers", "fur", "hat", "heartCheeks", "heartShades", "iceCream", "icedCoffee", "impactStars", "jelly", "lampStars", "pompadour", "rope", "snow", "soot", "sprinkles", "ticket", "tongue", "tuft", "yarn", "yolk"])
    }

    /// UserDefaults anahtarları: değişirse kullanıcıların ayarları kaybolur
    func testUserDefaultsKeys() throws {
        let sources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../Sources").standardized
        var text = ""
        for case let url as URL in FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil)! where url.pathExtension == "swift" {
            text += try String(contentsOf: url, encoding: .utf8)
        }
        var keys = Set<String>()
        for pattern in [#"forKey: *"([^"]+)""#, #"@AppStorage\("([^"]+)"\)"#] {
            let re = try NSRegularExpression(pattern: pattern)
            for m in re.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                keys.insert(String(text[Range(m.range(at: 1), in: text)!]))
            }
        }
        XCTAssertEqual(keys, ["autoStartOff", "balloonBest", "character", "claudeModel", "clipOff", "drawsBackground", "effectsOff", "hotkeys", "hotkeysOff", "juggleBest", "klipyCustomer", "klipyKey", "moodOff", "petSize", "petX", "reactOff", "rem.\\(k.rawValue).min", "rem.\\(k.rawValue).on", "rem.water.count.", "rudeOff", "settingsTab", "statsID", "statsOff", "typingBest", "visitBlocked", "visitManual", "visitRecent", "visitorsOff", "voiceOn", "walkMode", "watchAllow", "watchAuto", "windowPush", "windowsOn"])
    }

    /// Mesaj biçimi (v1): alan adları eski sürümlerle aynı kalmalı
    func testVisitMessageFieldNames() throws {
        var m = VisitMsg(t: "visit", from: "Ali", id: "1", act: "dance", text: "selam", delay: 1, dur: 3, reason: "r", char: "haydo", move: "tantrum")
        m.gif = "https://static.klipy.com/x.gif"; m.img = Data([1]); m.fname = "a.txt"; m.fsize = 1; m.fid = "f"; m.fport = 1
        m.peek = "p"; m.yt = "dQw4w9WgXcQ"; m.sp = "track/4cOdK2wGLETKBW3PvgPWqT"; m.snd = Data([2]); m.sname = "s.m4a"
        m.target = "Ali"; m.seat = "s"; m.crew = [RaidMember(name: "Ali", char: "fox", move: "fist", text: "x")]; m.score = [1, 2]
        m.watch = "bilet"; m.waddr = "10.0.0.2:47474"
        let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(m)) as! [String: Any]
        // baskın alanları (target, seat, crew, score) ve izleme alanları (watch, waddr) eklendi: eski sürümler bilmez,
        // yalnız aynı derlemeler arasında gider. Spotify (sp) de öyle: ziyaret yalnız aynı derlemeler arasında olur
        XCTAssertEqual(Set(json.keys), ["v", "t", "from", "id", "act", "text", "delay", "dur", "reason", "char", "move", "gif", "img",
                                        "fname", "fsize", "fid", "fport", "peek", "yt", "sp", "snd", "sname", "ver", "target", "seat", "crew", "score",
                                        "watch", "waddr"])
        let member = try XCTUnwrap((json["crew"] as? [[String: Any]])?.first)
        XCTAssertEqual(Set(member.keys), ["name", "char", "move", "text"])
        XCTAssertEqual(json["v"] as? Int, 1)
    }

    /// Eski bir sürümün gönderdiği mesaj çözülebilmeli
    func testDecodesAnOldVersionMessage() throws {
        let old = #"{"v":1,"t":"visit","from":"Ali","id":"x","act":"fist","delay":1.5}"#
        let m = try JSONDecoder().decode(VisitMsg.self, from: Data(old.utf8))
        XCTAssertEqual(m.act, "fist"); XCTAssertNil(m.move); XCTAssertNil(m.char)
        XCTAssertNil(m.ver, "eski sürüm derlemesini göndermez: varsayılan değer çözülürken kullanılmaz")
        XCTAssertEqual(resolveVisit(m)?.act, .fist)
        XCTAssertEqual(resolveVisit(m)?.visitor, .zombie)
    }
}
