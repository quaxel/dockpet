import Network
import SwiftUI

/// Baskının ağ akışı. Kurucu: plan, davetler, katılanlar, başlatma, iptal. Davetli: kart, katılma, yola çıkma.
/// Hedef: kabul ya da ret, zaman çizelgesi ve sonuç. Sonuç hedeften kurucuya, kurucudan katılanlara gider.
/// Kurallar: kurucu dahil 2…5 kişi; davet 2 dk geçerli; ziyaretçiler kapalıysa ya da kurucu engelliyse hedef reddeder,
/// engellenen katılan baskına girmez; misafiri ya da baskını olan, evde olmayan hedef reddeder; bombası olan ya da
/// başka ziyarette olan katılamaz
extension VisitSession {
    // MARK: Kurucu

    /// Paneldeki "Baskın kur": seçili Mac hedef olur; davet edilecekler ve hareket seçilir
    func openRaid() {
        guard let pid = model.selected, let peer = model.peers.first(where: { $0.id == pid }) else {
            model.status = ("Önce kime baskın yapılacağını seç", true); return
        }
        if let why = peer.buildProblem { model.status = (why, true); return }
        model.raid = RaidPlan(id: UUID().uuidString, target: peer)
        model.status = nil
    }

    /// Davet edilecek Mac'i seçer ya da seçimi kaldırır (kurucu dahil en çok `kRaidMax`)
    func toggleRaidPick(_ id: String) {
        guard var plan = model.raid, plan.seats.isEmpty else { return }
        if let i = plan.picked.firstIndex(of: id) {
            plan.picked.remove(at: i)
        } else if plan.picked.count < kRaidMax - 1 {
            plan.picked.append(id)
        } else {
            model.status = ("Baskına en çok \(kRaidMax) kişi gidebilir (sen dahil)", true); return
        }
        model.raid = plan
        model.status = nil
    }

    func setRaidMove(_ a: VisitAction) {
        guard kRaidMoves.contains(a), model.raid?.starting == false else { return }
        model.raid?.move = a
    }

    /// Davetleri gönderir: her davetliye kurucunun adı, hedef ve davetin anahtarı gider
    func sendRaidInvites() {
        guard var plan = model.raid, plan.seats.isEmpty else { return }
        guard !plan.picked.isEmpty else { model.status = ("Önce kimleri çağıracağını seç", true); return }
        plan.seats = plan.picked.compactMap { id in model.peers.first { $0.id == id } }
            .map { RaidSeat(id: $0.id, peerName: $0.isSelf ? VisitNames.computer : $0.name, endpoint: $0.endpoint, token: UUID().uuidString) }
        guard !plan.seats.isEmpty else { model.status = ("Seçtiğin Mac'ler ağda görünmüyor", true); return }
        plan.invitedAt = clock()
        model.raid = plan
        model.status = ("Davet gitti. Katılan olunca başlatabilirsin (davet 2 dk geçerli)", false)
        Analytics.track("raid_invite", ["n": plan.seats.count, "self": plan.target.isSelf])
        for seat in plan.seats {
            let m = VisitMsg(t: "raidInvite", from: VisitNames.me, id: plan.id, fport: net.port, target: plan.targetName, seat: seat.token)
            net.send(m, to: seat.endpoint, timeout: 2.5) { [weak self] r in
                guard r?.t != "ack" else { return }
                self?.updateSeat(plan.id, token: seat.token) {
                    $0.state = .failed
                    $0.reason = r?.reason.map { VisitNames.clean($0, max: 80) } ?? "Ulaşamadım"
                }
            }
        }
    }

    private func updateSeat(_ id: String, token: String, _ change: (inout RaidSeat) -> Void) {
        guard var plan = model.raid, plan.id == id, let i = plan.seats.firstIndex(where: { $0.token == token }) else { return }
        change(&plan.seats[i])
        model.raid = plan
    }

    /// Baskını başlatır: hedefe baskıncılar gider; kabul ederse katılanlara "yola çık", cevap vermeyenlere iptal gider
    /// ve kurucu da yola çıkar (test için kendi Mac'ine yapılıyorsa evde kalır, kopyaları gelir)
    func startRaid() {
        guard var plan = model.raid, plan.canStart, let h = host else { return }
        if h.hasBomb { model.status = ("Önce bombadan kurtul: Bombayı birine at 💣", true); return }
        guard outgoing == nil else { model.status = ("Önce eve dön 🏠", true); return }
        if plan.move.writes, let why = laserProblem(model.text, move: plan.move) { model.status = (why, true); return }
        let text = VisitNames.clean(model.text, max: 60)
        let me = RaidMember(name: VisitNames.me, char: gChar.rawValue, move: plan.move.rawValue,
                            text: plan.move.writes && !text.isEmpty ? text : nil)
        let crew = [me] + plan.joined
        plan.starting = true
        model.raid = plan
        model.status = ("\(plan.targetName) bağlanıyor…", false)
        let m = VisitMsg(t: "raid", from: VisitNames.me, id: plan.id, delay: kRaidLead, fport: net.port, crew: crew)
        net.send(m, to: plan.target.endpoint, timeout: 3) { [weak self] r in
            guard let self else { return }
            let now = self.clock()
            guard let r, r.t == "ack", let dur = r.dur, dur > 0, dur < 90 else {
                let why = r?.reason.map { VisitNames.clean($0, max: 120) } ?? "Ulaşamadım 😕 (ağ izni ya da aynı Wi-Fi?)"
                if self.model.raid?.id == plan.id { self.model.raid?.starting = false }
                self.model.status = (why, true)
                self.host?.infoFlash(why, 0xFFB547, now + 2.6)
                self.host?.visitCue(.unreachable, now: now)
                return
            }
            let joined = plan.seats.filter { $0.state == .joined }
            self.wentRaid = (plan.id, plan.targetName, joined.map(\.endpoint))
            for s in plan.seats where s.state == .waiting {
                self.net.send(VisitMsg(t: "raidCancel", id: plan.id, reason: "Baskın sensiz başladı"), to: s.endpoint, timeout: 2) { _ in }
            }
            let waddr = r.watch == nil ? nil : watchAddress(plan.target.endpoint)
            for s in joined {
                self.net.send(VisitMsg(t: "raidGo", id: plan.id, dur: dur, target: plan.targetName, watch: waddr == nil ? nil : r.watch, waddr: waddr),
                              to: s.endpoint, timeout: 2.5) { _ in }
            }
            if let t = r.watch { self.watch?.view(plan.target.endpoint, ticket: t, title: watchTitle(plan.target.isSelf ? "Bu Mac" : plan.targetName)) }
            self.model.raid = nil
            self.model.text = ""
            self.model.status = ("Baskın başladı: \(crew.count) kişi ⚔️", false)
            Analytics.track("raid_start", ["n": crew.count, "self": plan.target.isSelf])
            if plan.target.isSelf {                              // test: evdeki kalır, kopyalar saldırır
                self.host?.visitCue(.setOff, now: now)
                self.host?.infoFlash("Baskın geliyor 👀 Saldıranlara tıkla!", 0xFFB547, now + 2.4)
            } else {
                self.goAway(dur: dur, to: plan.targetName)
                self.host?.infoFlash("Baskına! ⚔️", 0xFF8A4A, now + 2)
            }
        }
    }

    /// Kurucu vazgeçti ya da davetin süresi doldu: davet edilenlere iptal gider (`why`: durum satırına)
    func cancelRaid(_ why: String? = nil) {
        guard let plan = model.raid else { return }
        for s in plan.seats where s.state == .waiting || s.state == .joined {
            net.send(VisitMsg(t: "raidCancel", id: plan.id, reason: why ?? "\(VisitNames.me) baskından vazgeçti"), to: s.endpoint, timeout: 2) { _ in }
        }
        model.raid = nil
        model.status = why.map { ($0, true) }
    }

    // MARK: Davetli

    /// Davet kartındaki "Katıl": seçilen hareketle kurucunun lobisine girer
    func joinRaid() {
        guard let inv = invite, !inv.joined, !inviteModel.sending, let h = host else { return }
        let im = inviteModel
        if h.hasBomb { im.note = ("Önce bombadan kurtul: Bombayı birine at 💣", true); return }
        guard outgoing == nil else { im.note = ("Şu an başka bir ziyarettesin", true); return }
        if im.move.writes, let why = laserProblem(im.text, move: im.move) { im.note = (why, true); return }
        let text = VisitNames.clean(im.text, max: 60)
        im.sending = true
        im.note = nil
        let m = VisitMsg(t: "raidJoin", from: VisitNames.me, id: inv.id, act: im.move.rawValue,
                         text: im.move.writes && !text.isEmpty ? text : nil, char: gChar.rawValue, seat: inv.seat)
        net.send(m, to: inv.reply, timeout: 2.5) { [weak self] r in
            guard let self, self.invite?.id == inv.id else { return }
            im.sending = false
            guard r?.t == "ack" else {
                im.note = (r?.reason.map { VisitNames.clean($0, max: 80) } ?? "Ulaşamadım 😕", true); return
            }
            self.invite?.joined = true
            im.joined = true
            im.note = ("Katıldın! \(inv.organizer) başlatınca yola çıkacaksın", false)
            Analytics.track("raid_join", ["move": im.move.rawValue])
        }
    }

    /// Davet kartındaki "Gelmem" (katıldıysa "Vazgeç"): kurucuya haber gider, kart kapanır
    func declineRaid() {
        guard let inv = invite else { return }
        net.send(VisitMsg(t: "raidLeave", from: VisitNames.me, id: inv.id, seat: inv.seat), to: inv.reply, timeout: 2) { _ in }
        invite = nil
        host?.visitCue(.raidInviteClosed, now: clock())
    }

    // MARK: Hedef

    /// Hedef baskıncıya tıkladı: savunmadaysa fırlatılır (ev sahibine puan; havadaysa 2)
    func flingRaider(_ i: Int, air: Bool = false) -> Bool {
        guard let r = raid else { return false }
        let now = clock()
        return r.fling(i, t: now - r.startAt, now: now, air: air)
    }

    /// Her kare: lobinin ve davetin süresi, baskının zaman çizelgesi; savunma bitince sonuç kurucuya gider
    func updateRaids(now: CFTimeInterval, dt: CGFloat) {
        if let plan = model.raid, let at = plan.invitedAt, !plan.starting, now - at > kRaidInviteLife {
            cancelRaid("Davetin süresi doldu, baskın iptal")
        }
        if let inv = invite, now > inv.expires + (inv.joined ? 15 : 0) {     // katıldıysa kurucunun iptali gelir: biraz daha bekler
            invite = nil
            host?.visitCue(.raidInviteClosed, now: now)
            if !inv.joined { host?.infoFlash("Baskın davetinin süresi doldu", 0xB49CFF, now + 2.2) }
        }
        guard let r = raid else { return }
        let t = now - r.startAt
        guard t >= 0 else { return }
        r.update(t: t, now: now)
        if !r.reported && t >= r.fightEnd {
            r.reported = true
            if let ep = r.reply { net.send(VisitMsg(t: "raidEnd", id: r.id, score: [r.hits, r.flings, r.maxCombo]), to: ep, timeout: 2.5) { _ in } }
        }
        if t >= r.total {
            raid = nil
            host?.visitCue(.raidOver, now: now)
            return
        }
        host?.raidTick(r, t: t, dt: dt, now: now)
    }

    // MARK: Gelen mesajlar

    func receiveRaid(_ m: VisitMsg, host addr: NWEndpoint.Host?) -> VisitMsg {
        let now = clock()
        if let why = visitBuildProblem(from: m.ver, to: kVisitBuild) { return VisitMsg(t: "no", reason: why) }
        guard let id = m.id, (1...64).contains(id.count) else { return VisitMsg(t: "no", reason: "Anlaşılmayan istek") }
        let ack = VisitMsg(t: "ack")
        switch m.t {
        case "raidInvite": return receiveInvite(m, id: id, addr: addr, now: now)
        case "raidJoin", "raidLeave": return receiveJoin(m, id: id, now: now)
        case "raid": return receiveRaidStart(m, id: id, addr: addr, now: now)
        case "raidGo":
            guard let inv = invite, inv.id == id, inv.joined else { return VisitMsg(t: "no", reason: "Davet yok") }
            invite = nil
            host?.visitCue(.raidInviteClosed, now: now)
            if wentRaid?.id != id { wentRaid = (id, inv.target, []) }     // kurucu kendini davet ettiyse aktaracakları kalsın
            if raid?.id != id, let dur = m.dur, dur > 0, dur < 90 {        // hedef kendisiyse (test) evde kalır
                goAway(dur: dur, to: inv.target)
                host?.infoFlash("Baskına! ⚔️", 0xFF8A4A, now + 2)
            }
            if let t = m.watch, let a = m.waddr, let ep = watchEndpoint(a, via: addr) { watch?.view(ep, ticket: t, title: watchTitle(inv.target)) }
            return ack
        case "raidCancel":
            guard let inv = invite, inv.id == id else { return ack }
            invite = nil
            host?.visitCue(.raidInviteClosed, now: now)
            host?.infoFlash(m.reason.map { VisitNames.clean($0, max: 80) } ?? "Baskın iptal oldu", 0xB49CFF, now + 2.6)
            return ack
        case "raidEnd":
            // puan: [baskıncılar, ev sahibi, en uzun kombo]
            guard let went = wentRaid, went.id == id, let sc = m.score, (2...3).contains(sc.count), sc.allSatisfy({ (0...999).contains($0) }) else { return ack }
            wentRaid = nil
            for ep in went.relay { net.send(VisitMsg(t: "raidEnd", id: id, score: sc), to: ep, timeout: 2.5) { _ in } }
            let text = raidReport(target: went.target, hits: sc[0], flings: sc[1], combo: sc.count > 2 ? sc[2] : 0)
            if outgoing == nil { host?.infoFlash(text, 0xFFB547, now + 3.4) } else { raidResult = text }   // yoldaysa dönünce söyler
            return ack
        default:
            return VisitMsg(t: "no", reason: "Anlaşılmayan istek")
        }
    }

    /// Cevabın gideceği yer: bağlantının geldiği adres ve gönderenin dinlediği port
    private func replyTo(_ addr: NWEndpoint.Host?, _ port: UInt16?) -> NWEndpoint? {
        guard let addr, let p = port.flatMap(NWEndpoint.Port.init(rawValue:)) else { return nil }
        return .hostPort(host: addr, port: p)
    }

    /// Davetli: kart açılır (aynı anda tek davet; katıldığı başka bir baskın varsa ret)
    private func receiveInvite(_ m: VisitMsg, id: String, addr: NWEndpoint.Host?, now: CFTimeInterval) -> VisitMsg {
        let from = VisitNames.clean(m.from ?? "", max: 24)
        guard !from.isEmpty, let seat = m.seat, (1...64).contains(seat.count), let reply = replyTo(addr, m.fport) else {
            return VisitMsg(t: "no", reason: "Anlaşılmayan istek")
        }
        guard !blocked.contains(from) else { return VisitMsg(t: "no", reason: "Seni engellemiş 🚫") }
        if let inv = invite, inv.joined, inv.id != id { return VisitMsg(t: "no", reason: "Başka bir baskına katılmış") }
        let target = VisitNames.clean(m.target ?? "", max: 40)
        invite = RaidInvite(id: id, organizer: from, target: target.isEmpty ? "?" : target, reply: reply, seat: seat, expires: now + kRaidInviteLife)
        let im = inviteModel
        im.organizer = from
        im.target = target.isEmpty ? "?" : target
        im.joined = false
        im.sending = false
        im.note = nil
        im.text = ""
        im.expires = Date(timeIntervalSinceNow: kRaidInviteLife)
        host?.visitCue(.raidInvite, now: now)
        return VisitMsg(t: "ack")
    }

    /// Kurucu: davetli katıldı ya da gelmiyor
    private func receiveJoin(_ m: VisitMsg, id: String, now: CFTimeInterval) -> VisitMsg {
        guard var plan = model.raid, plan.id == id, let i = plan.seats.firstIndex(where: { $0.token == m.seat }) else {
            return VisitMsg(t: "no", reason: "Bu baskın artık yok")
        }
        guard !plan.starting else { return VisitMsg(t: "no", reason: "Baskın başladı bile") }
        if m.t == "raidLeave" {
            plan.seats[i].state = .declined
            plan.seats[i].member = nil
            model.raid = plan
            return VisitMsg(t: "ack")
        }
        guard plan.seats[i].state == .joined || plan.joined.count + 1 < kRaidMax else { return VisitMsg(t: "no", reason: "Baskın dolu") }
        let name = VisitNames.clean(m.from ?? "", max: 24)
        guard !name.isEmpty else { return VisitMsg(t: "no", reason: "Adsız katılım") }
        let move = kRaidMoves.first { $0.rawValue == m.act } ?? .fist
        let text = VisitNames.clean(m.text ?? "", max: 60)
        plan.seats[i].state = .joined
        plan.seats[i].member = RaidMember(name: name, char: (CharKind(rawValue: m.char ?? "") ?? .fallback).rawValue, move: move.rawValue,
                                          text: move.writes && !text.isEmpty ? text : nil)
        model.raid = plan
        host?.infoFlash("\(name) baskına katıldı ⚔️", 0xFFB547, now + 2.2)
        return VisitMsg(t: "ack")
    }

    /// Hedef: baskıncılar ekranın iki yanından koşarak gelir, ev sahibinin çevresine dizilir
    private func receiveRaidStart(_ m: VisitMsg, id: String, addr: NWEndpoint.Host?, now: CFTimeInterval) -> VisitMsg {
        let from = VisitNames.clean(m.from ?? "", max: 24)
        guard !from.isEmpty, let crew = m.crew, (1...kRaidMax).contains(crew.count) else { return VisitMsg(t: "no", reason: "Anlaşılmayan istek") }
        guard let h = host else { return VisitMsg(t: "no", reason: "Kapalı") }
        guard visitorsOn else { return VisitMsg(t: "no", reason: "Ziyaretçi kabul etmiyor 🚪") }
        guard !blocked.contains(from) else { return VisitMsg(t: "no", reason: "Seni engellemiş 🚫") }
        guard guest == nil, raid == nil else { return VisitMsg(t: "no", reason: "Şu an başka bir misafiri var, birazdan dene") }
        guard outgoing == nil else { return VisitMsg(t: "no", reason: "Evde değil, sonra dene 🏃") }
        let members = crew.compactMap(\.cleaned).filter { !blocked.contains($0.name) }
        guard !members.isEmpty else { return VisitMsg(t: "no", reason: "Baskına kimse kalmadı") }
        let f = h.petFrame
        let scr = h.visitScreen(for: f).frame
        let ground = h.visitGround(scr), w = winSize().width
        let slots = raidSlots(members.count, hostX: f.midX, screen: scr, width: w)
        let speed = 560 * max(0.6, gSize)
        var raiders: [Raider] = [], far: CGFloat = 0
        for (i, mb) in members.enumerated() {
            let (side, gap) = slots[i]
            let gu = Guest(act: mb.move, from: mb.name, text: mb.text, hostX: f.midX, ground: ground, screen: scr, delay: 0,
                           char: mb.char, side: side, now: now)
            let dist = abs(f.midX + side * gap - gu.edgeX)
            far = max(far, dist)
            raiders.append(Raider(name: mb.name, move: mb.move, gu: gu, side: side, gap: gap, enterT: Double(dist / speed) + Double(i) * 0.2))
        }
        let r = Raid(id: id, organizer: from, reply: replyTo(addr, m.fport), raiders: raiders,
                     startAt: now + max(0, min(4, m.delay ?? kRaidLead)), exitT: Double(far / (speed * 1.6)))
        raid = r
        for mb in members.reversed() { noteRecent(mb.name) }                 // engellenebilsinler
        Analytics.track("raid_in", ["n": raiders.count])
        return VisitMsg(t: "ack", dur: r.total + 0.3, watch: issueWatch(dur: r.total + 0.3, now: now))
    }
}
