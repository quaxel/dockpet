import Network
import SwiftUI
import XCTest
@testable import DockPet

/// İzlemenin ağı yerine: kimin bağlandığını test söyler, gönderilenleri ve açılan akışları kaydeder
final class FakeWatchLink: WatchLink {
    final class Stream: WatchStream {
        let ep: NWEndpoint, ticket: String
        let onFrame: (Data) -> Void, onEnd: (String?) -> Void
        var cancelled = false
        init(ep: NWEndpoint, ticket: String, onFrame: @escaping (Data) -> Void, onEnd: @escaping (String?) -> Void) {
            self.ep = ep; self.ticket = ticket; self.onFrame = onFrame; self.onEnd = onEnd
        }
        func cancel() { cancelled = true }
    }
    var onWatch: (String) -> Bool = { _ in false }
    var viewersOf: [String: Int] = [:]
    var sent: [(packet: Data, ticket: String)] = []
    var ended: [String] = []
    var streams: [Stream] = []
    func broadcast(_ packet: Data, ticket: String) -> Int { sent.append((packet, ticket)); return viewersOf[ticket] ?? 0 }
    func viewers(_ ticket: String) -> Int { viewersOf[ticket] ?? 0 }
    func endWatch(_ ticket: String) { ended.append(ticket); viewersOf[ticket] = nil }
    func watch(_ ep: NWEndpoint, ticket: String, onFrame: @escaping (Data) -> Void, onEnd: @escaping (String?) -> Void) -> WatchStream {
        let s = Stream(ep: ep, ticket: ticket, onFrame: onFrame, onEnd: onEnd)
        streams.append(s)
        return s
    }
}

/// İzleme: sahne karesinin paketi (ne gider, ne gitmez), akış okuyucu, kamera, başlık, adres, bilet ve akış (sahte ağ, sahte saat)
final class WatchTests: XCTestCase {
    private final class Host: WatchHost {
        var frames = 0
        var cues: [String] = []
        var lastFrame: WatchFrame?
        func watchFrame() -> WatchFrame? { frames += 1; return WatchTests.raidFrame() }
        func watchCue(_ c: WatchCue) {
            switch c {
            case .viewers(let n): cues.append("viewers \(n)")
            case .open(let title): cues.append("open \(title)")
            case .frame(let f): cues.append("frame"); lastFrame = f
            case .ended(let why): cues.append("ended \(why ?? "-")")
            }
        }
    }

    private var suite: String!, defaults: UserDefaults!, link: FakeWatchLink!, host: Host!, hub: WatchHub!
    private var t: CFTimeInterval = 1000

    override func setUp() {
        suite = "dockpet.test.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)!
        link = FakeWatchLink()
        host = Host()
        hub = WatchHub(link: link, defaults: defaults, clock: { [unowned self] in t })
        hub.host = host
    }
    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
        gSize = 1
    }

    private func run(_ seconds: Double) {
        for _ in 0..<Int((seconds * 60).rounded()) { t += 1.0 / 60; hub.update(now: t) }
    }

    // MARK: Oynatma

    /// İki karenin arası: akan değerler karışır, açılıp kapananlar sonraki kareden gelir, dönüş kısa yoldan gider, yön
    /// sıçrar, parçacıklar ilerler, misafirin gövdesi ve elindeki nesne de karışır; kareler değişmez
    func testBlendingTwoFramesMovesWhatFlowsAndSwitchesWhatToggles() {
        let a = PetState(), b = PetState()
        a.origin = pt(100, 80); b.origin = pt(200, 120)
        a.spin = 350; b.spin = 10
        a.facing = 1; b.facing = -1
        a.act = PetAct("tailChase"); b.act = PetAct("tailChase"); a.actP = 0.2; b.actP = 0.4
        a.mouth = 1; b.mouth = 2
        b.airborne = true
        a.particles = [Particle(kind: .dust, p: .zero, v: CGVector(dx: 100, dy: 0), life: 1, size: 3, color: 0)]
        let ga = PetState(), gb = PetState()
        ga.origin = pt(10, 0); gb.origin = pt(30, 0)
        a.guest = GuestDraw(s: ga, name: "Ali", text: "", showText: false, prop: VisitProp(kind: .pie, p: .zero, rot: 0))
        b.guest = GuestDraw(s: gb, name: "Ali", text: "Hop!", showText: true, prop: VisitProp(kind: .pie, p: pt(100, 0), rot: 90))
        let o = PetState.watchMix(a, b, 0.5, 0.1)
        XCTAssertEqual(o.origin, pt(150, 100))
        XCTAssertEqual(o.spin, 360, accuracy: 0.001, "350'den 10'a kısa yoldan (20°), geri sarmaz")
        XCTAssertEqual(o.facing, -1, "yön ara değer almaz: gövde incelip kalınlaşmaz")
        XCTAssertEqual(o.actP, 0.3, accuracy: 1e-6)
        XCTAssertEqual(o.mouth, 1.5)
        XCTAssertTrue(o.airborne)
        XCTAssertEqual(o.particles.first?.p.x ?? 0, 10, accuracy: 0.01, "parçacık a'dan 0,1 sn ilerler")
        XCTAssertEqual(o.guest?.s.origin, pt(20, 0))
        XCTAssertEqual(o.guest?.prop?.p, pt(50, 0))
        XCTAssertEqual(o.guest?.prop?.rot ?? 0, 45, accuracy: 0.001)
        XCTAssertEqual(o.guest?.text, "Hop!")
        XCTAssertEqual(a.origin, pt(100, 80), "kareler değişmez")
        XCTAssertEqual(gb.origin, pt(30, 0), "kareler değişmez")
        b.act = PetAct("pounce"); b.actP = 0.05
        XCTAssertEqual(PetState.watchMix(a, b, 0.5, 0.1).actP, 0.05, "yeni hareket baştan başlar, ilerleme geri süpürmez")
    }

    /// Hedefte saniyede 300 pt yürüyen karakter; kareler ağdan sırayla ama düzensiz gelir (20–65 ms, bir kez 80 ms).
    /// İzleyende çizim eşit adımlarla akar, saat geri gitmez, karakter sıçramadan yürür. İki Mac'in saati farklıdır
    func testPlaybackFlowsSmoothlyThroughAJitteryNetwork() {
        let speed: CGFloat = 300
        let xs = playback(seconds: 4) { i in 0.02 + [0.0, 0.03, 0.01, 0.045, 0.005, 0.02][i % 6] + (i == 60 ? 0.06 : 0) }
        let steady = xs.filter { $0.t > 0.5 && $0.t < 3.8 }
        XCTAssertGreaterThan(steady.count, 150)
        for (p, q) in zip(steady, steady.dropFirst()) {
            XCTAssertGreaterThan(q.t, p.t, "saat geri gitmez")
            XCTAssertEqual(q.t - p.t, 1.0 / 60, accuracy: 0.3 / 60, "adımlar eşit (\(p.t))")
            XCTAssertEqual(q.x - p.x, speed * CGFloat(q.t - p.t), accuracy: 0.5, "karakter saatle birlikte yürür (\(p.t))")
        }
    }

    /// Ağ birden 0,3 sn yavaşlar: çizim beklenen karede durur, geri sarmaz, bir saniye içinde yeniden düzgün akar
    func testPlaybackRecoversWhenTheNetworkSlowsDown() {
        let xs = playback(seconds: 5) { i in 0.02 + (i >= 60 ? 0.3 : 0) + [0.0, 0.01, 0.02][i % 3] }
        for (p, q) in zip(xs, xs.dropFirst()) {
            XCTAssertGreaterThanOrEqual(q.t, p.t, "saat geri gitmez (\(p.t))")
            XCTAssertGreaterThanOrEqual(q.x, p.x, "karakter geri gitmez (\(p.t))")
        }
        let after = xs.filter { $0.t > 3.2 && $0.t < 4.7 }
        XCTAssertGreaterThan(after.count, 60)
        for (p, q) in zip(after, after.dropFirst()) {
            XCTAssertEqual(q.t - p.t, 1.0 / 60, accuracy: 0.3 / 60, "yeniden eşit adımlar (\(p.t))")
        }
    }

    /// Saniyede `kWatchFPS` kare; `i`. kare `delay(i)` sn sonra gelir (TCP: geç gelen sonrakileri de bekletir). İzleyen
    /// 60 Hz çizer; çizilen saat ve karakterin x'i
    private func playback(seconds: Double, delay: (Int) -> Double) -> [(t: Double, x: CGFloat)] {
        let skew = 5000.0
        var arrivals: [(at: Double, f: WatchFrame)] = []
        for i in 0..<Int(seconds * kWatchFPS) {
            let ft = Double(i) / kWatchFPS, s = PetState()
            s.origin = pt(300 * CGFloat(ft), 80)
            let at = max(arrivals.last?.at ?? 0, skew + ft + delay(i))
            arrivals.append((at, WatchFrame(t: ft, size: 1, screen: CGRect(x: 0, y: 0, width: 3000, height: 1200), floor: 60,
                                            char: .zombie, away: false, pet: s)))
        }
        var pb = WatchPlayback(), out: [(t: Double, x: CGFloat)] = [], next = 0, now = skew
        while now < skew + seconds + 0.2 {
            while next < arrivals.count && arrivals[next].at <= now { pb.push(arrivals[next].f, now: arrivals[next].at); next += 1 }
            if let f = pb.frame(now: now) { out.append((f.t, f.pet.origin.x)) }
            now += 1.0 / 60
        }
        return out
    }

    // MARK: Sahne

    /// Baskın: havada dönen, bombalı, yara bantlı ev sahibi; yumrukçu ve pasta atıp lazer sıkan baskıncı; parçacıklar,
    /// patlama, tabela, yazılmakta olan lazer yazısı, karakterin sözü
    static func raidFrame() -> WatchFrame {
        gSize = 1
        gRandom = PetRandom("watch-raid")
        let host = PetState()
        host.origin = pt(1300, 80); host.spin = -38; host.airborne = true; host.mouth = 1.3
        host.slapMark = 1; host.slapSide = 1; host.bandage = 120; host.bomb = (0.4, 0.7, 1)
        host.particles = [Particle(kind: .spark, p: pt(1400, 300), v: CGVector(dx: 10, dy: 20), life: 1, size: 5, color: 0xFFB547, wide: true),
                          Particle(kind: .zzz, p: pt(1420, 260), v: .zero, life: 2, size: 9, color: 0xFFFFFF, glyph: "!")]
        host.fx = [ScreenFx(kind: .boom, p: pt(1380, 300), age: 0.2, life: 0.8, size: 160, color: 0xFFB547)]
        let fox = PetState()
        fox.charOverride = .fox; fox.origin = pt(1500, 80); fox.facing = -1
        fox.gesture = .fist; fox.gestureSide = -1; fox.gestureP = 0.257
        let aira = PetState()
        aira.charOverride = .aira; aira.origin = pt(1050, 80); aira.squint = 0.5
        host.raiders = [GuestDraw(s: fox, name: "Ayşe", text: "", showText: false),
                        GuestDraw(s: aira, name: "Mert", text: "Hop!", showText: true, prop: VisitProp(kind: .pie, p: pt(1200, 260), rot: 140),
                                  beam: LaserBeam(eyes: [pt(1150, 250), pt(1170, 252)], to: pt(1390, 300), power: 1))]
        host.raidHUD = RaidHUD(hits: 7, flings: 4, left: 12, at: pt(1500, 1100))
        return WatchFrame(t: 1, size: 1, screen: CGRect(x: 0, y: 0, width: 3000, height: 1200), floor: 60, char: .zombie, away: false, pet: host,
                          lasers: [WatchLaser(words: "SELAM", font: 52, origin: pt(1100, 600), e: 0.6, write: 1.2)], hint: "Ay! 💥", hintColor: 0xFFB547)
    }

    private func roundTrip(_ f: WatchFrame) throws -> WatchFrame {
        let p = try XCTUnwrap(packWatchFrame(f))
        XCTAssertEqual(Int(p.prefix(4).reduce(UInt32(0)) { $0 << 8 | UInt32($1) }), p.count - 4, "4 baytlık uzunluk öneki")
        return try XCTUnwrap(unpackWatchFrame(Data(p.dropFirst(4))))
    }

    private func json(_ f: WatchFrame) throws -> String {
        let e = JSONEncoder()
        e.outputFormatting = .sortedKeys
        return String(decoding: try e.encode(f), as: UTF8.self)
    }

    /// Çizim durumuna eklenen her alan ya pakete girer ya bilerek dışarıda kalır (nedeniyle)
    func testEveryDrawingStateFieldIsSentOrDeliberatelySkipped() {
        let stored = Set(Mirror(reflecting: PetState()).children.compactMap(\.label))
        let sent = PetState.watchFields.map(\.name), skipped = Set(PetState.watchSkipped.keys)
        XCTAssertEqual(Set(sent).count, sent.count, "bir alan iki kez yazılmış")
        XCTAssertTrue(Set(sent).isDisjoint(with: skipped))
        XCTAssertEqual(Set(sent).union(skipped), stored, "PetState'e eklenen alan watchFields'e ya da watchSkipped'e girmeli")
    }

    /// Karede çizilen her ayrıntı paketten aynen çıkar: yeniden paketlemek aynı metni verir
    func testAFrameSurvivesPackingWithEveryDrawnDetail() throws {
        let f = Self.raidFrame()
        let back = try roundTrip(f)
        XCTAssertEqual(try json(back), try json(f))
        XCTAssertEqual(back.pet.bomb?.fuse, 0.7, "bomba demeti de gider")
        XCTAssertEqual(back.pet.raiders.map(\.name), ["Ayşe", "Mert"])
        XCTAssertEqual(back.pet.raiders[0].s.charOverride, .fox)
        XCTAssertEqual(back.pet.raiders[1].prop?.kind, .pie)
        XCTAssertEqual(back.pet.raiders[1].beam?.to, pt(1390, 300))
        XCTAssertEqual(back.pet.particles.map(\.glyph), ["", "!"])
        XCTAssertEqual(back.pet.raidHUD?.hits, 7)
        XCTAssertEqual(back.lasers, f.lasers)
        XCTAssertEqual(back.hint, "Ay! 💥")
        let size = try XCTUnwrap(packWatchFrame(f)).count
        XCTAssertLessThan(size * Int(kWatchFPS), 100_000, "bir izleyene saniyede 100 KB'tan az (\(size) bayt/kare)")
    }

    /// Paketten çıkan kare aynı resmi çizer (piksel piksel)
    func testTheUnpackedFrameDrawsTheSamePicture() throws {
        let f = Self.raidFrame()
        let back = try roundTrip(f)
        let a = try pixels(f), b = try pixels(back)
        XCTAssertEqual(a.count, b.count)
        let off = zip(a, b).filter { abs(Int($0) - Int($1)) > 6 }.count
        XCTAssertEqual(off, 0, "farklı piksel kanalı")
        XCTAssertGreaterThan(Set(a).count, 50, "boş resim değil")
    }

    private func pixels(_ f: WatchFrame) throws -> [UInt8] {
        try MainActor.assumeIsolated {
            let cam = watchCamera(focus: watchFocus(f, laserSizes: f.lasers.map { LaserGlyphs($0.words, fontSize: $0.font).size }), screen: f.screen,
                                  aspect: kWatchAspect, minWidth: kWinW * 3.2)
            let view = Canvas { g, size in
                var g = g
                drawWatch(&g, size: size, f: f, cam: cam, shapes: { .laser(LaserGlyphs($0.words, fontSize: $0.font)) })
            }.frame(width: 480, height: 300)
            var img: CGImage?
            for _ in 0..<3 {                                        // ilk iki çizimde gradyan önbelleği oturur (savePNG)
                gRandom = PetRandom("watch-draw")
                let r = ImageRenderer(content: view)
                r.scale = 1
                img = r.cgImage
            }
            let cg = try XCTUnwrap(img)
            let w = cg.width, h = cg.height
            var out = [UInt8](repeating: 0, count: w * h * 4)
            let ctx = try XCTUnwrap(CGContext(data: &out, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                              space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
            return out
        }
    }

    /// Kişisel durum Mac'ten çıkmaz: ipucu (Claude Code projesi, hatırlatıcı), pano, menü, klavye, müzik
    func testPrivateStateNeverLeavesTheMac() throws {
        let f = Self.raidFrame()
        f.pet.hint = "Claude izin bekliyor · gizli-proje"
        f.pet.clipCount = 7; f.pet.menuT = 1; f.pet.waving = true; f.pet.typing = 0.8; f.pet.music = 0.5; f.pet.eyesRest = true
        f.pet.watchBadge = WatchBadge(n: 2, at: .zero)
        let text = try json(f)
        XCTAssertFalse(text.contains("gizli-proje"))
        let back = try roundTrip(f)
        XCTAssertNil(back.pet.hint)
        XCTAssertEqual(back.pet.clipCount, 0)
        XCTAssertEqual(back.pet.menuT, 0)
        XCTAssertFalse(back.pet.waving)
        XCTAssertFalse(back.pet.eyesRest)
        XCTAssertNil(back.pet.watchBadge)
    }

    func testTheStreamReaderSplitsTheReplyAndFramesAcrossChunks() throws {
        let p1 = try XCTUnwrap(packWatchFrame(Self.raidFrame()))
        let f2 = Self.raidFrame(); f2.pet.origin.y = 400
        let p2 = try XCTUnwrap(packWatchFrame(f2))
        var all = try VisitNet.encoder.encode(VisitMsg(t: "ack")); all.append(10)
        all += p1 + p2
        var r = WatchStreamReader(), items: [WatchStreamReader.Item] = []
        var i = 0
        while i < all.count { items += r.feed(all[i..<min(all.count, i + 7)]); i += 7 }
        XCTAssertEqual(items, [.accepted, .frame(Data(p1.dropFirst(4))), .frame(Data(p2.dropFirst(4)))])

        var no = WatchStreamReader()
        XCTAssertEqual(no.feed(Data(#"{"v":1,"t":"no","reason":"İzlenemiyor"}"#.utf8) + [10]), [.refused("İzlenemiyor")])
        XCTAssertEqual(no.feed(p1), [], "reddedildikten sonra okumaz")

        var bad = WatchStreamReader()
        XCTAssertEqual(bad.feed(Data(#"{"v":1,"t":"ack"}"#.utf8) + [10, 0xFF, 0xFF, 0xFF, 0xFF]), [.accepted, .broken], "1 MB'tan büyük kare")
        var long = WatchStreamReader()
        XCTAssertEqual(long.feed(Data(repeating: 65, count: 20_000)), [.broken], "satır sonu gelmeyen cevap")
    }

    func testInflatingStopsAtTheLimit() throws {
        let zeros = Data(count: 3_000_000)
        let z = try XCTUnwrap(watchDeflate(zeros))
        XCTAssertLessThan(z.count, 20_000)
        XCTAssertNil(watchInflate(z, max: 1 << 20), "sıkıştırma bombası açılmaz")
        XCTAssertEqual(watchInflate(z, max: 4_000_000), zeros)
        XCTAssertNil(unpackWatchFrame(Data([1, 2, 3])))
    }

    // MARK: Kamera

    func testTheCameraFollowsTheActionAndZoomsOutWhenTheHostFlies() {
        let screen = CGRect(x: 0, y: 0, width: 3000, height: 1200)
        let host = CGRect(x: 1300, y: 80, width: 240, height: 230)
        let close = watchCamera(focus: [host], screen: screen, aspect: 1.6, minWidth: 768)
        XCTAssertEqual(close, CGRect(x: 1036, y: 0, width: 768, height: 480), "yakın plan, ortalı, ekranın altına yaslı")

        let flown = host.offsetBy(dx: 0, dy: 820)
        let wide = watchCamera(focus: [host, flown], screen: screen, aspect: 1.6, minWidth: 768)
        XCTAssertGreaterThan(wide.width, close.width, "ev sahibi uçunca uzaklaşır")
        XCTAssertEqual(wide.width / wide.height, 1.6, accuracy: 1e-9)
        XCTAssertTrue(wide.minX <= host.minX && wide.maxX >= host.maxX && wide.minY <= host.minY && wide.maxY >= flown.maxY)
        XCTAssertTrue(wide.minX >= screen.minX && wide.maxX <= screen.maxX)

        let full = CGRect(x: 0, y: -337.5, width: 3000, height: 1875)
        XCTAssertEqual(watchCamera(focus: [host.offsetBy(dx: -1300, dy: 0), host.offsetBy(dx: 1450, dy: 0)], screen: screen, aspect: 1.6, minWidth: 768), full,
                       "iki uçtakiler: bütün ekran")
        XCTAssertEqual(watchCamera(focus: [], screen: screen, aspect: 1.6, minWidth: 768), full)
        XCTAssertEqual(watchCamera(focus: [host.offsetBy(dx: -3000, dy: 0)], screen: screen, aspect: 1.6, minWidth: 768), full, "ekran dışındaki sayılmaz")
    }

    func testTheCameraWatchesTheLaserOnlyWhileItWrites() {
        var f = Self.raidFrame()
        let size = CGSize(width: 300, height: 120)
        XCTAssertEqual(watchFocus(f, laserSizes: [size]).count, 4, "ev sahibi, iki baskıncı, yazılan yazı")
        f.lasers[0].e = 10
        XCTAssertEqual(watchFocus(f, laserSizes: [size]).count, 3, "biten yazı kamerayı tutmaz")
        var away = f; away.away = true
        XCTAssertEqual(watchFocus(away, laserSizes: [size]).count, 2)
    }

    // MARK: Başlık ve adres

    func testTheTitleFollowsVowelHarmony() {
        XCTAssertEqual(watchTitle("Ali"), "Ali'nin ekranı")
        XCTAssertEqual(watchTitle("Mustafa"), "Mustafa'nın ekranı")
        XCTAssertEqual(watchTitle("Ömür"), "Ömür'ün ekranı")
        XCTAssertEqual(watchTitle("Ufuk"), "Ufuk'un ekranı")
        XCTAssertEqual(watchTitle("Can"), "Can'ın ekranı")
        XCTAssertEqual(watchTitle("Ece"), "Ece'nin ekranı")
        XCTAssertEqual(watchTitle("Tolga"), "Tolga'nın ekranı")
        XCTAssertEqual(watchTitle("İnci"), "İnci'nin ekranı")
        XCTAssertEqual(watchTitle("Bu Mac"), "Bu Mac'in ekranı", "Mac \"mek\" okunur")
        XCTAssertEqual(watchTitle("X"), "X'in ekranı")
    }

    func testCrewReachesTheTargetThroughTheAddressTheOrganizerKnows() {
        let port = NWEndpoint.Port(rawValue: 47474)!
        XCTAssertEqual(watchAddress(.hostPort(host: "10.0.0.2", port: port)), "10.0.0.2:47474")
        XCTAssertEqual(watchEndpoint("10.0.0.2:47474", via: "10.0.0.9"), .hostPort(host: "10.0.0.2", port: port))
        XCTAssertEqual(watchEndpoint("127.0.0.1:47474", via: "10.0.0.9"), .hostPort(host: "10.0.0.9", port: port), "hedef kurucunun kendi Mac'i (test)")
        let svc = NWEndpoint.service(name: "Ali", type: kVisitService, domain: "local.", interface: nil)
        XCTAssertEqual(watchAddress(svc), "@Ali")
        XCTAssertEqual(watchEndpoint("@Ali", via: nil), svc)
        for junk in ["abc", "1.2.3.4:0", "1.2.3.4:99999", "@", ":47474", "@" + String(repeating: "a", count: 80)] {
            XCTAssertNil(watchEndpoint(junk, via: nil), junk)
        }
    }

    // MARK: Ağ (loopback, rastgele port; çalışan DockPet'e dokunmaz)

    /// Hedefin VisitNet'i bileti denetler, kareleri akıtır, bitince kapatır; izleyenin VisitNet'i okur
    func testAViewerWatchesTheTargetOverTheNetwork() throws {
        let target = VisitNet()
        target.onWatch = { $0 == "bilet" }
        let p = NWParameters.tcp
        p.requiredLocalEndpoint = .hostPort(host: .ipv4(.loopback), port: .any)
        let listener = try NWListener(using: p)
        defer { listener.cancel() }
        listener.newConnectionHandler = { target.serve($0) }
        let ready = expectation(description: "dinleyici")
        listener.stateUpdateHandler = { if case .ready = $0 { ready.fulfill() } }
        listener.start(queue: .main)
        wait(for: [ready], timeout: 5)
        let ep = NWEndpoint.hostPort(host: .ipv4(.loopback), port: try XCTUnwrap(listener.port))

        let viewer = VisitNet()
        var frames: [WatchFrame] = [], ended: [String?] = []
        let stream = viewer.watch(ep, ticket: "bilet", onFrame: { if let f = unpackWatchFrame($0) { frames.append(f) } }, onEnd: { ended.append($0) })
        spin { target.viewers("bilet") == 1 }
        XCTAssertEqual(target.viewers("bilet"), 1)
        let f2 = Self.raidFrame(); f2.pet.origin.y = 333
        for f in [Self.raidFrame(), f2] {
            let packet = try XCTUnwrap(packWatchFrame(f))
            spin { target.broadcast(packet, ticket: "bilet") == 1 }
            let n = frames.count
            spin { frames.count > n }
        }
        XCTAssertEqual(frames.map(\.pet.origin.y), [80, 333])
        XCTAssertEqual(frames.last?.pet.raiders.map(\.name), ["Ayşe", "Mert"])
        target.endWatch("bilet")
        spin { !ended.isEmpty }
        XCTAssertEqual(ended, [nil], "hedef kapattı: bitti (hata değil)")
        XCTAssertEqual(target.viewers("bilet"), 0)
        stream.cancel()

        var refused: [String?] = []
        let wrong = viewer.watch(ep, ticket: "yanlış", onFrame: { _ in XCTFail("kare gelmemeli") }, onEnd: { refused.append($0) })
        spin { !refused.isEmpty }
        wrong.cancel()
        XCTAssertEqual(refused, ["İzlenemiyor"])

        let again = viewer.watch(ep, ticket: "bilet", onFrame: { _ in }, onEnd: { _ in })
        spin { target.viewers("bilet") == 1 }
        again.cancel()
        spin { target.viewers("bilet") == 0 }
        XCTAssertEqual(target.viewers("bilet"), 0, "izleyen pencereyi kapatınca hedef bırakır")
    }

    /// Koşul sağlanana kadar (en çok 5 sn) ana döngüyü çalıştırır
    private func spin(_ done: () -> Bool) {
        let end = Date().addingTimeInterval(5)
        while !done() && Date() < end { RunLoop.current.run(until: Date().addingTimeInterval(0.01)) }
    }

    // MARK: Bilet ve akış

    func testTicketsOpenTheStreamOnlyWhileValid() throws {
        let ticket = try XCTUnwrap(hub.issue(until: t + 10))
        XCTAssertTrue(link.onWatch(ticket))
        XCTAssertFalse(link.onWatch("yanlış"))
        link.viewersOf[ticket] = kWatchMaxViewers
        XCTAssertFalse(link.onWatch(ticket), "izleyen sınırı")
        link.viewersOf[ticket] = 0
        t += 11
        XCTAssertFalse(link.onWatch(ticket), "süresi doldu")
        let second = try XCTUnwrap(hub.issue(until: t + 10))
        hub.allowed = false
        XCTAssertFalse(link.onWatch(second), "ayar kapanınca eski bilet de geçmez")
        XCTAssertNil(hub.issue(until: t + 10))
        XCTAssertEqual(defaults.object(forKey: "watchAllow") as? Bool, false)
    }

    func testFramesGoOutThirtyTimesASecondOnlyWhileSomeoneWatches() throws {
        let ticket = try XCTUnwrap(hub.issue(until: t + 30))
        run(1)
        XCTAssertEqual(host.frames, 0, "izleyen yokken kare kurulmaz")
        link.viewersOf[ticket] = 1
        run(2)
        XCTAssertEqual(Double(host.frames), 2 * kWatchFPS, accuracy: 1)
        XCTAssertTrue(link.sent.allSatisfy { $0.ticket == ticket })
        XCTAssertEqual(host.cues, ["viewers 1"])
        // ekran yenilemesi ±1,5 ms oynasa da kare iki turda bir gider: aralık bir sonraki tura (50 ms) kaymaz
        var gaps: [Double] = [], lastT = t, sent = link.sent.count
        for i in 0..<120 {
            t += 1.0 / 60 + (i % 2 == 0 ? 0.0015 : -0.0015)
            hub.update(now: t)
            if link.sent.count > sent { gaps.append(t - lastT); lastT = t; sent = link.sent.count }
        }
        XCTAssertEqual(Double(gaps.count), 2 * kWatchFPS, accuracy: 1)
        XCTAssertLessThan(gaps.dropFirst().max() ?? 1, 0.04, "kare aralığı 33 ms civarında kalır")
    }

    func testTheStreamClosesShortlyAfterTheVisitAndTheBadgeGoes() throws {
        let ticket = try XCTUnwrap(hub.issue(until: t + 30))
        link.viewersOf[ticket] = 2
        run(0.1)
        XCTAssertEqual(host.cues, ["viewers 2"])
        hub.finish(ticket, at: t + kWatchGrace)
        run(kWatchGrace - 0.2)
        XCTAssertTrue(link.ended.isEmpty, "sonuç görünsün")
        run(0.4)
        XCTAssertEqual(link.ended, [ticket])
        XCTAssertEqual(host.cues, ["viewers 2", "viewers 0"])
        XCTAssertFalse(link.onWatch(ticket))
    }

    func testTheViewerOpensOnceWhenAllowedAndShowsWhatArrives() throws {
        let ep = NWEndpoint.hostPort(host: "10.0.0.2", port: 47474)
        hub.autoOpen = false
        hub.view(ep, ticket: "bilet", title: "Ali'nin ekranı")
        XCTAssertTrue(link.streams.isEmpty, "ayar kapalı")
        hub.autoOpen = true
        hub.view(ep, ticket: "bilet", title: "Ali'nin ekranı")
        hub.view(ep, ticket: "bilet", title: "Ali'nin ekranı")
        XCTAssertEqual(link.streams.count, 1, "aynı bilet bir kez (kurucu kendini davet ettiyse raidGo ona da gelir)")
        XCTAssertEqual(link.streams[0].ep, ep)
        let s = link.streams[0]
        s.onFrame(Data(try XCTUnwrap(packWatchFrame(Self.raidFrame())).dropFirst(4)))
        s.onFrame(Data([1, 2, 3]))
        XCTAssertEqual(host.cues, ["open Ali'nin ekranı", "frame"])
        XCTAssertEqual(host.lastFrame?.pet.raiders.count, 2)
        s.onEnd(nil)
        XCTAssertEqual(host.cues.last, "ended -")
        XCTAssertNil(hub.viewing)

        hub.view(ep, ticket: "yeni", title: "Ayşe'nin ekranı")
        hub.view(ep, ticket: "daha-yeni", title: "Can'ın ekranı")
        XCTAssertTrue(link.streams[1].cancelled, "en son olan izlenir")
        link.streams[1].onEnd("Bağlantı koptu 😕")
        XCTAssertEqual(host.cues.last, "open Can'ın ekranı", "bırakılan akışın sonu pencereyi kapatmaz")
        hub.stopViewing()
        XCTAssertTrue(link.streams[2].cancelled)
        XCTAssertEqual(defaults.object(forKey: "watchAuto") as? Bool, true)
    }
}
