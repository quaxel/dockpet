import Network
import XCTest
@testable import DockPet

/// Baskın: yerleşim, puan kuralları, davet ve lobi, hedefin kabulü ve savunması, sonucun iletilmesi.
/// Sahte saat, sahte ağ (her gönderinin cevabı ayrı verilir), sahte ev sahibi, geçici ayar deposu
final class RaidTests: XCTestCase {
    private final class Net: VisitLink {
        var onPeers: ([VisitPeer]) -> Void = { _ in }
        var onVisit: (VisitMsg, NWEndpoint.Host?) -> VisitMsg = { _, _ in VisitMsg(t: "no") }
        var port: UInt16? = 47474
        var sent: [(msg: VisitMsg, to: NWEndpoint, reply: (VisitMsg?) -> Void)] = []
        func start(name: String) {}
        func addManual(_ ip: String) {}
        func removeManual(_ ip: String) {}
        func offer(_ url: URL, size: Int64) -> String { "" }
        func send(_ m: VisitMsg, to ep: NWEndpoint, timeout: Double, reply: @escaping (VisitMsg?) -> Void) { sent.append((m, ep, reply)) }
        func fetch(_ f: VisitFile, to dest: URL, progress: @escaping (Double) -> Void, done: @escaping (String?) -> Void) { XCTFail("dosya istenmemeli") }
        func of(_ t: String) -> [(msg: VisitMsg, to: NWEndpoint, reply: (VisitMsg?) -> Void)] { sent.filter { $0.msg.t == t } }
    }

    /// Karakter x 900…1140 (ortası 1020: sağ taraf daha geniş), ekran 3000 pt
    private final class Host: VisitHost {
        var petFrame = NSRect(x: 900, y: 56, width: 240, height: 230)
        var screen = CGRect(x: 0, y: 0, width: 3000, height: 1200)
        var dragging = false, hasBomb = false, rudeOn = true
        func visitScreen(for f: NSRect) -> (frame: CGRect, openL: Bool, openR: Bool) { (screen, false, false) }
        func visitGround(_ screen: CGRect) -> CGFloat { 56 }
        var flashes: [String] = [], cues: [VisitCue] = [], raidTicks = 0
        var events: [VisitCue] { cues.filter { if case .walk = $0 { return false } else { return true } } }
        func infoFlash(_ text: String, _ color: UInt32, _ until: CFTimeInterval) { flashes.append(text) }
        func visitCue(_ c: VisitCue, now: CFTimeInterval) { cues.append(c) }
        func guestTick(_ gu: Guest, t: Double, waiting: Bool, dt: CGFloat, now: CFTimeInterval) {}
        func raidTick(_ r: Raid, t: Double, dt: CGFloat, now: CFTimeInterval) { raidTicks += 1 }
    }

    private static let port = NWEndpoint.Port(rawValue: kVisitPort)!
    private static func peer(_ id: String, _ name: String, _ ip: String) -> VisitPeer {
        VisitPeer(id: id, name: name, endpoint: .hostPort(host: NWEndpoint.Host(ip), port: port), isSelf: false, manual: false, build: kVisitBuild)
    }
    private let ali = RaidTests.peer("a", "Ali'nin Mac'i", "10.0.0.2")
    private let ayse = RaidTests.peer("b", "Ayşe'nin Mac'i", "10.0.0.3")
    private let can = RaidTests.peer("c", "Can'ın Mac'i", "10.0.0.4")
    private let me = VisitPeer(id: "self", name: "Bu Mac (test)", endpoint: .hostPort(host: "127.0.0.1", port: RaidTests.port), isSelf: true, manual: false)
    private let organizer = NWEndpoint.hostPort(host: "10.0.0.9", port: 50000)

    private var suite: String!, defaults: UserDefaults!, host: Host!, net: Net!, visits: VisitSession!
    private var t: CFTimeInterval = 1000, f = NSRect.zero
    private let dt = 1.0 / 60

    override func setUp() {
        suite = "dockpet.test.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)!
        host = Host()
        net = Net()
        visits = VisitSession(net: net, defaults: defaults, clock: { [unowned self] in t })
        visits.host = host
        visits.peersChanged([ali, ayse, can, me])
        f = host.petFrame
    }
    override func tearDown() { defaults.removePersistentDomain(forName: suite) }

    private func run(_ seconds: Double) {
        for _ in 0..<Int((seconds * 60).rounded()) { t += dt; visits.update(now: t, dt: CGFloat(dt), f: &f) }
    }
    private func crew(_ names: [String]) -> [RaidMember] { names.map { RaidMember(name: $0, char: "zombie", move: "fist") } }
    private func raidMsg(_ crew: [RaidMember], from: String = "Mustafa", id: String = "r1") -> VisitMsg {
        VisitMsg(t: "raid", from: from, id: id, delay: kRaidLead, fport: 50000, crew: crew)
    }

    // MARK: Kurallar

    func testRaidersLineUpOnBothSidesStartingFromTheWiderOne() {
        let s = raidSlots(5, hostX: 1020, screen: CGRect(x: 0, y: 0, width: 3000, height: 1200), width: 240)
        XCTAssertEqual(s.map(\.side), [1, -1, 1, -1, 1], "sağ taraf geniş: önce sağ, sonra sırayla iki yan")
        XCTAssertEqual(s.map(\.gap), [148.8, 148.8, 268.8, 268.8, 388.8].map { CGFloat($0) })
        let edge = raidSlots(3, hostX: 200, screen: CGRect(x: 0, y: 0, width: 3000, height: 1200), width: 240)
        XCTAssertEqual(edge.map(\.side), [1, 1, 1], "solda yer yok: hepsi sağa")
        XCTAssertEqual(raidSlots(2, hostX: 100, screen: CGRect(x: 0, y: 0, width: 200, height: 100), width: 240).count, 2, "hiç sığmasa da herkese yer")
    }

    func testMembersAreCleanedAndEveryMoveHitsInsideItsTurn() {
        XCTAssertEqual(RaidMember(name: " Ali ", char: "fox", move: "slap").cleaned?.name, "Ali")
        XCTAssertEqual(RaidMember(name: "Ali", char: "yok", move: "hug").cleaned?.move, .fist, "baskın dışı hareket yumruk olur")
        XCTAssertEqual(RaidMember(name: "Ali", char: "yok", move: "fist").cleaned?.char, .fallback)
        XCTAssertNil(RaidMember(name: "  ", char: "fox", move: "fist").cleaned)
        for m in kRaidMoves {
            let (p, h) = raidCycle(m)
            XCTAssertTrue(h > 0 && h < p, m.rawValue)
        }
        XCTAssertEqual(raidVerdict(hits: 3, flings: 3).title, "Savundun! 🛡️", "berabere ev sahibinin")
        XCTAssertEqual(raidVerdict(hits: 4, flings: 3).title, "Baskıncılar kazandı 😈")
    }

    // MARK: Dayak: havada puan, kombo, uçurma, nakavt

    func testAirHitsAndAirFlingsScoreDoubleAndHitsInTheAirMakeACombo() throws {
        _ = visits.receive(raidMsg(crew(["Mustafa", "Ayşe", "Can"])), host: "10.0.0.9")
        let raid = try XCTUnwrap(visits.raid)
        run(kRaidLead + raid.enterT + 0.5)
        let now = t - raid.startAt
        XCTAssertTrue(raid.hit(0, t: now))
        XCTAssertTrue(raid.hit(1, t: now, air: true))
        XCTAssertTrue(raid.hit(2, t: now, air: true))
        XCTAssertEqual(raid.hits, 1 + 2 * kRaidAirPoints)
        XCTAssertEqual(raid.combo, 2, "yerdeki vuruş komboya girmez")
        XCTAssertEqual(raid.landed(now: t), 2, "inince kombo biter")
        XCTAssertEqual(raid.combo, 0)
        XCTAssertTrue(raid.hit(1, t: now, air: true))
        XCTAssertEqual(raid.maxCombo, 2, "en uzunu kalır")
        XCTAssertTrue(visits.flingRaider(0, air: true))
        XCTAssertTrue(visits.flingRaider(1))
        XCTAssertEqual(raid.flings, kRaidAirPoints + 1, "havadakini fırlatmak 2 puan")
        run(raid.fightEnd - (t - raid.startAt) + 0.05)
        XCTAssertEqual(net.of("raidEnd").first?.msg.score, [raid.hits, raid.flings, 2])
    }

    func testEveryGroundHitLaunchesTheHostOnceItHasLanded() {
        XCTAssertTrue(raidLaunches(sinceLanding: kRaidLaunchRest))
        XCTAssertFalse(raidLaunches(sinceLanding: kRaidLaunchRest - 0.01), "inişi görünsün")
        _ = visits.receive(raidMsg(crew(["Mustafa", "Ayşe"])), host: "10.0.0.9")
        let raid = visits.raid!
        _ = raid.landed(now: 500)
        XCTAssertFalse(raid.launches(now: 500.2))
        XCTAssertTrue(raid.launches(now: 500.5))
    }

    func testTheLaserWritesItsTextOnceOnItsOwnClockThenOnlyAimsAtTheHost() {
        func gu(_ m: VisitAction, _ text: String = "Hahaha") -> Guest {
            Guest(act: m, from: "Ayşe", text: text, hostX: 500, ground: 0, screen: CGRect(x: 0, y: 0, width: 1000, height: 800), delay: 0, now: 0)
        }
        for move in [VisitAction.laser, .gun] {                                // makineli de ilk turda bir kez yazar
            let rd = Raider(name: "Ayşe", move: move, gu: gu(move), side: 1, gap: 200, enterT: 1)
            rd.cycle0 = 10
            XCTAssertNil(rd.writing(now: 9.9), "tur başlamadan yazmaz")
            XCTAssertEqual(rd.writing(now: 10), 0)
            rd.cycle0 = 12.5                                                   // ev sahibi uçup kondu: tur baştan
            XCTAssertEqual(rd.writing(now: 12), 2, "yazı baştan başlamaz, sürer")
            rd.writeDone = true
            XCTAssertNil(rd.writing(now: 13), "bitince yalnız ev sahibine sıkar")
            let quiet = Raider(name: "Can", move: move, gu: gu(move, " "), side: 1, gap: 200, enterT: 1)
            quiet.cycle0 = 10
            XCTAssertNil(quiet.writing(now: 11), "söz yoksa yazmadan doğrudan ev sahibine sıkar")
        }
        XCTAssertNil(Raider(name: "Can", move: .fist, gu: gu(.fist), side: 1, gap: 200, enterT: 1).writing(now: 20))
    }

    func testFlingingTheKnockoutRaiderCancelsTheKnockout() throws {
        _ = visits.receive(raidMsg(crew(["Mustafa", "Ayşe"])), host: "10.0.0.9")
        let raid = try XCTUnwrap(visits.raid)
        run(kRaidLead + raid.fightEnd - kRaidKORun + 0.2)
        raid.koBy = 1
        XCTAssertTrue(visits.flingRaider(1))
        XCTAssertNil(raid.koBy, "son anda savuştu")
    }

    func testComboTextFollowsTurkishVowelHarmony() {
        XCTAssertEqual([2, 3, 4, 5, 6, 7, 8, 9, 10, 12, 20, 30, 40, 60, 90, 100].map(raidComboText),
                       ["2'li KOMBO!", "3'lü KOMBO!", "4'lü KOMBO!", "5'li KOMBO!", "6'lı KOMBO!", "7'li KOMBO!", "8'li KOMBO!", "9'lu KOMBO!",
                        "10'lu KOMBO!", "12'li KOMBO!", "20'li KOMBO!", "30'lu KOMBO!", "40'lı KOMBO!", "60'lı KOMBO!", "90'lı KOMBO!", "100'lü KOMBO!"])
    }

    func testResultLinesShowPointsAndTheLongestCombo() {
        XCTAssertEqual(raidVerdict(hits: 14, flings: 9, combo: 4).sub, "⚔️ 14 · 🛡️ 9 · en uzun kombo 4")
        XCTAssertEqual(raidVerdict(hits: 3, flings: 5, combo: 1).sub, "⚔️ 3 · 🛡️ 5", "tek vuruş kombo değil")
        XCTAssertEqual(raidReport(target: "Ali", hits: 3, flings: 5), "Ali savundu 😤 ⚔️ 3 · 🛡️ 5")
        XCTAssertEqual(raidReport(target: "Ali", hits: 14, flings: 9, combo: 4), "Baskını kazandık 😈 ⚔️ 14 · 🛡️ 9 · en uzun kombo 4")
    }

    func testSpunPointTurnsClockwiseAroundThePivot() {
        let p = spunPoint(pt(0, 10), pivot: .zero, deg: 90)
        XCTAssertEqual(p.x, 10, accuracy: 1e-9, "yukarıdaki nokta saat yönünde sağa gelir")
        XCTAssertEqual(p.y, 0, accuracy: 1e-9)
        XCTAssertEqual(spunPoint(pt(5, 7), pivot: pt(5, 2), deg: 0), pt(5, 7))
    }

    func testRaidersFollowTheirResultWithTheLongestCombo() {
        _ = visits.receive(VisitMsg(t: "raidInvite", from: "Mustafa", id: "r1", fport: 50000, target: "Ali", seat: "s1"), host: "10.0.0.9")
        visits.joinRaid()
        net.of("raidJoin")[0].reply(VisitMsg(t: "ack"))
        _ = visits.receive(VisitMsg(t: "raidGo", id: "r1", dur: 25, target: "Ali"))
        XCTAssertEqual(visits.receive(VisitMsg(t: "raidEnd", id: "r1", score: [9, 2, 3, 1])).t, "ack")
        XCTAssertNotNil(visits.wentRaid, "fazla alanlı sonuç sayılmaz")
        _ = visits.receive(VisitMsg(t: "raidEnd", id: "r1", score: [9, 2, 3]))
        run(40)
        XCTAssertTrue(host.flashes.contains(raidReport(target: "Ali", hits: 9, flings: 2, combo: 3)))
    }

    // MARK: Hedef

    func testTargetAcceptsDefendsAndReportsTheScore() throws {
        let members = [RaidMember(name: "Mustafa", char: "zombie", move: "fist"), RaidMember(name: "Ayşe", char: "fox", move: "laserText", text: "Hahaha"),
                       RaidMember(name: " ", char: "fox", move: "fist")]
        let r = visits.receive(raidMsg(members), host: "10.0.0.9")
        XCTAssertEqual(r.t, "ack")
        let raid = try XCTUnwrap(visits.raid)
        XCTAssertEqual(raid.raiders.map(\.name), ["Mustafa", "Ayşe"], "adsız baskıncı girmez")
        XCTAssertEqual(raid.raiders.map(\.move), [.fist, .laser])
        XCTAssertEqual(try XCTUnwrap(r.dur), raid.total + 0.3, accuracy: 0.001)
        XCTAssertEqual(raid.raiders.map(\.side), [1, -1])
        XCTAssertEqual(visits.model.recent.prefix(2), ["Mustafa", "Ayşe"], "engellenebilsinler")
        XCTAssertEqual(visits.receive(VisitMsg(t: "visit", from: "Can", id: "v", act: "wave")).t, "no", "baskın sürerken misafir gelmez")
        XCTAssertEqual(visits.receive(raidMsg(crew(["Can"]), from: "Can", id: "r2")).t, "no", "ikinci baskın gelmez")

        run(kRaidLead + raid.enterT + 1)
        var now = t - raid.startAt
        XCTAssertEqual(raid.phase(now), .fight)
        XCTAssertFalse(raid.hit(5, t: now))
        XCTAssertTrue(visits.flingRaider(0))
        XCTAssertFalse(visits.flingRaider(0), "uçan bir daha fırlatılmaz")
        XCTAssertFalse(raid.hit(0, t: now), "uçarken vuramaz")
        XCTAssertTrue(raid.hit(1, t: now))
        XCTAssertTrue(raid.hit(1, t: now))
        run(kRaidComeback + 0.1)
        guard case .back = raid.raiders[0].state else { return XCTFail("3 sn sonra geri koşar") }

        run(raid.fightEnd - (t - raid.startAt) + 0.05)
        now = t - raid.startAt
        XCTAssertEqual(raid.phase(now), .outro)
        XCTAssertFalse(raid.hit(1, t: now), "savunma bitince puan yok")
        XCTAssertFalse(raid.fling(1, t: now, now: t))
        let end = try XCTUnwrap(net.of("raidEnd").first)
        XCTAssertEqual(end.to, organizer)
        XCTAssertEqual(end.msg.id, "r1")
        XCTAssertEqual(end.msg.score, [2, 1, 0], "baskıncılar, ev sahibi, en uzun kombo")
        XCTAssertFalse(raid.defended)

        run(raid.total - (t - raid.startAt) + 0.1)
        XCTAssertNil(visits.raid)
        XCTAssertEqual(host.events.last, .raidOver)
        XCTAssertGreaterThan(host.raidTicks, 0)
        XCTAssertEqual(net.of("raidEnd").count, 1, "sonuç bir kez gider")
    }

    func testTargetRefusesLikeAVisitAndDropsBlockedRaiders() {
        visits.visitorsOn = false
        XCTAssertEqual(visits.receive(raidMsg(crew(["Mustafa", "Ayşe"]))).reason, "Ziyaretçi kabul etmiyor 🚪")
        visits.visitorsOn = true
        visits.toggleBlock("Mustafa")
        XCTAssertEqual(visits.receive(raidMsg(crew(["Mustafa", "Ayşe"]))).reason, "Seni engellemiş 🚫")
        XCTAssertEqual(visits.receive(raidMsg(crew(Array(repeating: "X", count: kRaidMax + 1)), from: "Can")).t, "no", "en çok 5")
        var old = raidMsg(crew(["Can"]), from: "Can")
        old.ver = nil
        XCTAssertEqual(visits.receive(old).t, "no", "farklı derleme")
        XCTAssertEqual(visits.receive(raidMsg(crew(["Can", "Mustafa"]), from: "Can"), host: "10.0.0.9").t, "ack")
        XCTAssertEqual(visits.raid?.raiders.map(\.name), ["Can"], "engellenen katılan baskına girmez")
    }

    func testTargetAwayRefuses() {
        visits.goAway(dur: 10, to: "Ali")
        XCTAssertEqual(visits.receive(raidMsg(crew(["Mustafa"]))).reason, "Evde değil, sonra dene 🏃")
    }

    // MARK: Kurucu

    private func openWithInvites(_ ids: [String], move: VisitAction = .pie) -> RaidPlan {
        visits.model.selected = ali.id
        visits.openRaid()
        ids.forEach(visits.toggleRaidPick)
        visits.setRaidMove(move)
        visits.sendRaidInvites()
        return visits.model.raid!
    }

    func testOrganizerInvitesStartsAndEveryoneSetsOff() throws {
        let plan = openWithInvites([ayse.id, can.id])
        let inv = net.of("raidInvite")
        XCTAssertEqual(inv.map(\.to), [ayse.endpoint, can.endpoint])
        XCTAssertEqual(inv[0].msg.target, ali.name)
        XCTAssertEqual(inv[0].msg.fport, 47474)
        XCTAssertEqual(inv[0].msg.id, plan.id)
        XCTAssertNotEqual(inv[0].msg.seat, inv[1].msg.seat)
        inv.forEach { $0.reply(VisitMsg(t: "ack")) }
        XCTAssertFalse(plan.canStart, "kimse katılmadan başlamaz")
        visits.startRaid()
        XCTAssertTrue(net.of("raid").isEmpty)

        XCTAssertEqual(visits.receive(VisitMsg(t: "raidJoin", from: "Ayşe", id: plan.id, act: "slap", char: "fox", seat: inv[0].msg.seat)).t, "ack")
        XCTAssertEqual(visits.receive(VisitMsg(t: "raidJoin", from: "Sahte", id: plan.id, act: "fist", seat: "yanlış")).t, "no")
        XCTAssertEqual(visits.receive(VisitMsg(t: "raidLeave", from: "Can", id: plan.id, seat: inv[1].msg.seat)).t, "ack")
        XCTAssertEqual(visits.model.raid?.seats.map(\.state), [.joined, .declined])
        XCTAssertEqual(visits.model.raid?.joined, [RaidMember(name: "Ayşe", char: "fox", move: "slap")])
        XCTAssertTrue(host.flashes.contains("Ayşe baskına katıldı ⚔️"))

        visits.startRaid()
        let go = try XCTUnwrap(net.of("raid").first)
        XCTAssertEqual(go.to, ali.endpoint)
        XCTAssertEqual(go.msg.crew?.map(\.name), [VisitNames.me, "Ayşe"])
        XCTAssertEqual(go.msg.crew?.map(\.move), ["pie", "slap"])
        XCTAssertEqual(visits.receive(VisitMsg(t: "raidJoin", from: "Geç", id: plan.id, act: "fist", seat: inv[1].msg.seat)).t, "no", "başlarken katılım yok")
        go.reply(VisitMsg(t: "ack", dur: 30))
        XCTAssertEqual(net.of("raidGo").map(\.to), [ayse.endpoint])
        XCTAssertEqual(net.of("raidGo").first?.msg.dur, 30)
        XCTAssertTrue(net.of("raidCancel").isEmpty, "gelmeyen zaten cevap verdi")
        XCTAssertNil(visits.model.raid)
        XCTAssertNotNil(visits.outgoing, "kurucu da yola çıkar")

        _ = visits.receive(VisitMsg(t: "raidEnd", id: plan.id, score: [7, 9]))
        XCTAssertEqual(net.of("raidEnd").map(\.to), [ayse.endpoint], "sonuç katılanlara iletilir")
        XCTAssertEqual(net.of("raidEnd").first?.msg.score, [7, 9])
        let report = raidReport(target: ali.name, hits: 7, flings: 9)
        XCTAssertFalse(host.flashes.contains(report), "yoldayken söylemez")
        run(40)
        XCTAssertNil(visits.outgoing)
        XCTAssertTrue(host.flashes.contains(report), "eve dönünce söyler")
    }

    /// Hedef baskını kabul ederken bilet verir; kurucu bileti ve hedefin adresini katılanlara iletir, hepsi izler
    func testTheRaidIsWatchedByTheOrganizerAndTheCrew() throws {
        let link = FakeWatchLink()
        visits.watch = WatchHub(link: link, defaults: defaults, clock: { [unowned self] in t })
        let plan = openWithInvites([ayse.id])
        let inv = net.of("raidInvite")
        inv[0].reply(VisitMsg(t: "ack"))
        XCTAssertEqual(visits.receive(VisitMsg(t: "raidJoin", from: "Ayşe", id: plan.id, act: "slap", char: "fox", seat: inv[0].msg.seat)).t, "ack")
        visits.startRaid()
        try XCTUnwrap(net.of("raid").first).reply(VisitMsg(t: "ack", dur: 30, watch: "bilet"))
        let go = try XCTUnwrap(net.of("raidGo").first)
        XCTAssertEqual(go.msg.watch, "bilet")
        XCTAssertEqual(go.msg.waddr, "10.0.0.2:\(kVisitPort)")
        XCTAssertEqual(link.streams.map(\.ep), [ali.endpoint], "kurucu da izler")
        XCTAssertEqual(link.streams.first?.ticket, "bilet")
    }

    func testARaiderWatchesThroughTheForwardedTicket() {
        let link = FakeWatchLink()
        visits.watch = WatchHub(link: link, defaults: defaults, clock: { [unowned self] in t })
        _ = visits.receive(VisitMsg(t: "raidInvite", from: "Mustafa", id: "r1", fport: 50000, target: "Ali", seat: "s1"), host: "10.0.0.9")
        visits.joinRaid()
        net.of("raidJoin")[0].reply(VisitMsg(t: "ack"))
        _ = visits.receive(VisitMsg(t: "raidGo", id: "r1", dur: 25, target: "Ali", watch: "bilet", waddr: "127.0.0.1:47474"), host: "10.0.0.9")
        XCTAssertEqual(link.streams.map(\.ep), [.hostPort(host: "10.0.0.9", port: 47474)], "hedef kurucunun kendi Mac'i: kurucunun adresi")
        XCTAssertEqual(link.streams.first?.ticket, "bilet")
    }

    func testTheRaidTargetHandsOutATicketUntilTheRaidEnds() throws {
        let link = FakeWatchLink()
        visits.watch = WatchHub(link: link, defaults: defaults, clock: { [unowned self] in t })
        let ack = visits.receive(raidMsg(crew(["Ayşe", "Can"])), host: "10.0.0.9")
        let ticket = try XCTUnwrap(ack.watch)
        XCTAssertTrue(link.onWatch(ticket))
        let limit = t + 120
        while visits.raid != nil && t < limit { run(dt) }
        XCTAssertNil(visits.raid)
        run(kWatchGrace + 0.1)
        XCTAssertEqual(link.ended, [ticket])
    }

    func testOrganizerLimitsAndCancels() {
        visits.peersChanged([ali, ayse, can, me, RaidTests.peer("d", "D", "10.0.0.5"), RaidTests.peer("e", "E", "10.0.0.6")])
        let plan = openWithInvites(["b", "c", "self", "d", "e"])
        XCTAssertEqual(plan.seats.map(\.id), ["b", "c", "self", "d"], "kurucu dahil en çok 5")
        net.of("raidInvite")[1].reply(nil)
        XCTAssertEqual(visits.model.raid?.seats[1].state, .failed)
        net.of("raidInvite")[2].reply(VisitMsg(t: "no", reason: "Seni engellemiş 🚫"))
        XCTAssertEqual(visits.model.raid?.seats[2].reason, "Seni engellemiş 🚫")
        visits.cancelRaid()
        XCTAssertEqual(net.of("raidCancel").map(\.to), [ayse.endpoint, RaidTests.peer("d", "D", "10.0.0.5").endpoint], "yalnız bekleyenlere")
        XCTAssertNil(visits.model.raid)
    }

    func testLobbyExpiresAfterTwoMinutes() {
        _ = openWithInvites([ayse.id])
        run(kRaidInviteLife - 1)
        XCTAssertNotNil(visits.model.raid)
        run(2)
        XCTAssertNil(visits.model.raid)
        XCTAssertEqual(net.of("raidCancel").count, 1)
        XCTAssertEqual(visits.model.status?.bad, true)
    }

    func testUnreachableTargetKeepsTheLobby() {
        let plan = openWithInvites([ayse.id])
        _ = visits.receive(VisitMsg(t: "raidJoin", from: "Ayşe", id: plan.id, act: "fist", seat: net.of("raidInvite")[0].msg.seat))
        visits.startRaid()
        net.of("raid")[0].reply(VisitMsg(t: "no", reason: "Şu an başka bir misafiri var, birazdan dene"))
        XCTAssertEqual(visits.model.raid?.starting, false, "yeniden denenebilir")
        XCTAssertEqual(visits.model.status?.text, "Şu an başka bir misafiri var, birazdan dene")
        XCTAssertTrue(net.of("raidGo").isEmpty)
        XCTAssertNil(visits.outgoing)
    }

    func testRaidOnThisMacForTryingAlone() {
        visits.model.selected = me.id
        visits.openRaid()
        visits.toggleRaidPick(me.id)
        visits.sendRaidInvites()
        let inv = net.of("raidInvite")[0]
        XCTAssertEqual(inv.to, me.endpoint, "kendini davet edebilir: tek başına denenir")
        XCTAssertEqual(inv.msg.target, VisitNames.computer)
        _ = visits.receive(inv.msg, host: "127.0.0.1")
        XCTAssertEqual(host.events.last, .raidInvite)
        visits.joinRaid()
        net.of("raidJoin")[0].reply(visits.receive(net.of("raidJoin")[0].msg))
        XCTAssertTrue(visits.model.raid!.canStart)
        visits.startRaid()
        let go = net.of("raid")[0]
        go.reply(visits.receive(go.msg, host: "127.0.0.1"))
        XCTAssertNotNil(visits.raid)
        XCTAssertEqual(visits.raid?.raiders.count, 2)
        _ = visits.receive(net.of("raidGo")[0].msg)
        XCTAssertNil(visits.outgoing, "hedef kendisi: kimse yola çıkmaz")
        XCTAssertNil(visits.invite)
    }

    // MARK: Davetli

    private func invite(_ id: String = "r1", seat: String = "s1") -> VisitMsg {
        VisitMsg(t: "raidInvite", from: "Mustafa", id: id, fport: 50000, target: "Ali'nin Mac'i", seat: seat)
    }

    func testInviteeJoinsAndSetsOffWithTheRaid() throws {
        XCTAssertEqual(visits.receive(invite(), host: "10.0.0.9").t, "ack")
        XCTAssertEqual(host.events.last, .raidInvite)
        XCTAssertEqual(visits.inviteModel.organizer, "Mustafa")
        XCTAssertEqual(visits.inviteModel.target, "Ali'nin Mac'i")
        visits.inviteModel.move = .poke
        visits.joinRaid()
        let j = try XCTUnwrap(net.of("raidJoin").first)
        XCTAssertEqual(j.to, organizer)
        XCTAssertEqual(j.msg.seat, "s1")
        XCTAssertEqual(j.msg.act, "poke")
        XCTAssertEqual(j.msg.char, gChar.rawValue)
        j.reply(VisitMsg(t: "ack"))
        XCTAssertTrue(visits.inviteModel.joined)
        XCTAssertEqual(visits.receive(invite("r9"), host: "10.0.0.9").t, "no", "katıldığı baskın varken başkasına çağrılamaz")

        XCTAssertEqual(visits.receive(VisitMsg(t: "raidGo", id: "r1", dur: 25, target: "Ali'nin Mac'i")).t, "ack")
        XCTAssertNil(visits.invite)
        XCTAssertEqual(host.events.suffix(3), [.raidInviteClosed, .leave, .setOff])
        XCTAssertNotNil(visits.outgoing)
        _ = visits.receive(VisitMsg(t: "raidEnd", id: "r1", score: [9, 2]))
        XCTAssertTrue(net.of("raidEnd").isEmpty, "katılan iletmez")
        run(40)
        XCTAssertTrue(host.flashes.contains(raidReport(target: "Ali'nin Mac'i", hits: 9, flings: 2)))
    }

    func testInviteeCannotJoinWithTheBombAndInvitesExpireOrGetCancelled() {
        _ = visits.receive(invite(), host: "10.0.0.9")
        host.hasBomb = true
        visits.joinRaid()
        XCTAssertTrue(net.of("raidJoin").isEmpty)
        XCTAssertEqual(visits.inviteModel.note?.bad, true)
        visits.inviteModel.move = .laser
        visits.inviteModel.text = String(repeating: "a", count: kLaserMaxLetters + 1)
        host.hasBomb = false
        visits.joinRaid()
        XCTAssertTrue(net.of("raidJoin").isEmpty, "lazer en çok 20 harf")
        run(kRaidInviteLife + 1)
        XCTAssertNil(visits.invite)
        XCTAssertEqual(host.events.last, .raidInviteClosed)
        XCTAssertTrue(host.flashes.contains("Baskın davetinin süresi doldu"))

        _ = visits.receive(invite("r2"), host: "10.0.0.9")
        _ = visits.receive(VisitMsg(t: "raidCancel", id: "r2", reason: "Mustafa baskından vazgeçti"))
        XCTAssertNil(visits.invite)
        XCTAssertTrue(host.flashes.contains("Mustafa baskından vazgeçti"))

        _ = visits.receive(invite("r3"), host: "10.0.0.9")
        visits.declineRaid()
        XCTAssertEqual(net.of("raidLeave").first?.msg.seat, "s1")
        XCTAssertNil(visits.invite)
    }

    func testBlockedOrganizerCannotInvite() {
        visits.toggleBlock("Mustafa")
        XCTAssertEqual(visits.receive(invite(), host: "10.0.0.9").reason, "Seni engellemiş 🚫")
        XCTAssertNil(visits.invite)
    }
}
