import Network
import SwiftUI

// MARK: - Baskın: kurucu ağdakileri davet eder, kabul edenlerle birlikte bir Mac'e saldırır; hedef 20 sn tıklayarak savunur

/// Baskında oynanan hareketler (her katılan kendisininkini seçer)
let kRaidMoves: [VisitAction] = [.fist, .slap, .pie, .poke, .boo, .laser, .gun]
/// Baskında makinelinin bir turda sıktığı mermi
let kRaidGunShots = 5
/// Kurucu dahil en çok ve en az baskıncı
let kRaidMax = 5
let kRaidMin = 2
/// Davet ve lobi bu kadar geçerli (sn): kurucu bu sürede başlatmazsa baskın iptal olur
let kRaidInviteLife: Double = 120
/// Savunma süresi (sn)
let kRaidFight: Double = 20
/// Fırlatılan baskıncı bu kadar sonra koşarak geri gelir (sn)
let kRaidComeback: Double = 3
/// Baskıncılar yola çıktıktan bu kadar sonra hedefin ekranına girer (sn)
let kRaidLead: Double = 1.5
/// Savunma bitince sonuç bu kadar görünür (önce nakavt, sonra sonuç), sonra baskıncılar koşarak gider (sn)
let kRaidOutro: Double = 3.4
/// Ev sahibinin uçuşunun gücü: uçuran ve havadaki vuruşların hızı bununla çarpılır
let kRaidFly: CGFloat = 1.5
/// Yerdeki ev sahibine inen her vuruş onu havaya uçurur; yalnız yere indikten `kRaidLaunchRest` sn sonra (inişi görünsün)
let kRaidLaunchRest: Double = 0.35
/// Baskında yere çarpan ev sahibi bu hızın üstündeyse seker (hızının `kRaidBounce` katıyla, yerde durana kadar)
let kRaidBounceMin: CGFloat = 380
let kRaidBounce: CGFloat = 0.5
/// Havadaki ev sahibine inen vuruş da, havadaki baskıncıyı fırlatmak da bu kadar puan
let kRaidAirPoints = 2
/// Son saniye nakavtı: savunmanın bitmesine `kRaidKORun` sn kala bir baskıncı koşar, `kRaidKOHit` sn kala vurur (puan yok)
let kRaidKORun: Double = 1.1
let kRaidKOHit: Double = 0.25
/// Nakavt yazısı sonuçtan önce bu kadar görünür (sn)
let kRaidKOShow: Double = 1.2
/// Baskından sonra yüzde yara bandı ve morluk bu kadar kalır (sn)
let kRaidBandage: CGFloat = 300

/// Baskına katılan: adı, karakteri, hareketi ve lazerde yazısı ("raid" mesajıyla hedefe gider)
struct RaidMember: Codable, Equatable {
    var name: String
    var char: String
    var move: String
    var text: String? = nil

    /// Hedefin kabul ettiği hali: ad temizlenir, bilinmeyen karakter yedeğe, baskın dışı hareket yumruğa döner; adsızsa nil
    var cleaned: (name: String, char: CharKind, move: VisitAction, text: String)? {
        let n = VisitNames.clean(name, max: 24)
        guard !n.isEmpty else { return nil }
        let m = kRaidMoves.first { $0.rawValue == move } ?? .fist
        return (n, CharKind(rawValue: char) ?? .fallback, m, VisitNames.clean(text ?? "", max: 60))
    }
}

/// Baskın hareketinin bir turu: süresi ve vuruş anı (sn). Baskıncı turları arka arkaya oynar
func raidCycle(_ m: VisitAction) -> (period: Double, hit: Double) {
    switch m {
    case .slap: return (1.7, 0.7)
    case .pie: return (2.3, 1.15)
    case .poke: return (1.6, 0.6)
    case .boo: return (2.6, 0.35)
    case .laser: return (2.2, 1.0)
    case .gun: return (1.8, 0.9)
    default: return (1.9, 0.75)
    }
}

/// Baskıncıların ev sahibinin yanındaki yerleri: geniş taraftan başlayıp iki yana sırayla dizilir (yakından uzağa).
/// `gap`: merkezler arası uzaklık. Ekrana sığmayan yer atlanır; hiç sığmıyorsa geniş tarafa üst üste dizilir
func raidSlots(_ n: Int, hostX: CGFloat, screen: CGRect, width w: CGFloat) -> [(side: CGFloat, gap: CGFloat)] {
    let first: CGFloat = hostX - screen.minX > screen.maxX - hostX ? -1 : 1
    var out: [(side: CGFloat, gap: CGFloat)] = []
    for rank in 0..<max(1, n) {
        for side in [first, -first] {
            let gap = w * (0.62 + 0.5 * CGFloat(rank))
            let x = hostX + side * gap
            if x - w * 0.3 >= screen.minX && x + w * 0.3 <= screen.maxX { out.append((side, gap)) }
        }
    }
    var rank = 0
    while out.count < n { out.append((first, w * (0.62 + 0.35 * CGFloat(rank)))); rank += 1 }
    return Array(out.prefix(n))
}

extension VisitAction {
    /// Baskında yakın dövüşen hareket: ev sahibi havadayken zıplayıp vurur (ötekiler yerden yukarı saldırır)
    var raidMelee: Bool { self == .fist || self == .slap || self == .poke }
}

/// Takla atan gövdede bir nokta (y yukarı): çizimdeki gibi ayaktan 50 birim (× boyut) yukarıdaki `pivot` çevresinde, saat yönünde
/// `deg` derece döner. Havada dönen ev sahibinin yüzünü bulmak için: pasta, lazer ve yumruk dönmüş yüze gider
func spunPoint(_ p: CGPoint, pivot c: CGPoint, deg: CGFloat) -> CGPoint {
    let a = deg * .pi / 180, dx = p.x - c.x, dy = p.y - c.y
    return pt(c.x + dx * cos(a) + dy * sin(a), c.y - dx * sin(a) + dy * cos(a))
}

/// Yerdeki vuruş ev sahibini havaya uçurur mu: yere ineli `kRaidLaunchRest` sn olduysa her zaman
func raidLaunches(sinceLanding: Double) -> Bool {
    sinceLanding >= kRaidLaunchRest
}

/// "3'lü KOMBO!": sayının okunuşuna göre 'li, 'lı, 'lu, 'lü
func raidComboText(_ n: Int) -> String {
    let ones = ["", "li", "li", "lü", "lü", "li", "lı", "li", "li", "lu"]
    let tens = ["", "lu", "li", "lu", "lı", "li", "lı", "li", "li", "lı"]
    let suffix = n % 100 == 0 ? "lü" : n % 10 != 0 ? ones[n % 10] : tens[n / 10 % 10]
    return "\(n)'\(suffix) KOMBO!"
}

// MARK: Kurucu

/// Kurucunun davet ettiği Mac ve cevabı
struct RaidSeat: Identifiable, Equatable {
    enum State: Equatable { case waiting, joined, declined, failed }
    let id: String                     // eşin kimliği (VisitPeer.id)
    let peerName: String
    let endpoint: NWEndpoint
    let token: String                  // bu daveti tanır: cevap onunla gelir
    var state: State = .waiting
    var member: RaidMember?
    var reason: String?
}

/// Kurucunun baskını: hedef, davet edilecekler, kendi hareketi, davetlerin cevapları (panel gösterir)
struct RaidPlan: Equatable {
    let id: String
    let target: VisitPeer
    var picked: [String] = []          // davet edilecek eşler (seçiliş sırasıyla)
    var move: VisitAction = .fist
    var seats: [RaidSeat] = []         // davetler gittiyse
    var invitedAt: CFTimeInterval?
    var starting = false
    var joined: [RaidMember] { seats.compactMap { $0.state == .joined ? $0.member : nil } }
    /// Kurucu dahil en az `kRaidMin` kişi
    var canStart: Bool { !starting && joined.count + 1 >= kRaidMin }
    /// Hedefin adı: test için kendi Mac'ine yapılıyorsa bu Mac'in adı
    var targetName: String { target.isSelf ? VisitNames.computer : target.name }
}

// MARK: Davetli

/// Davetlinin kartı: kim çağırıyor, hedef, seçtiği hareket, katıldı mı
final class RaidInviteModel: ObservableObject {
    @Published var organizer = ""
    @Published var target = ""
    @Published var move: VisitAction = .fist
    @Published var text = ""
    @Published var joined = false
    @Published var sending = false
    @Published var note: (text: String, bad: Bool)?
    @Published var expires = Date.distantFuture
    var onJoin: () -> Void = {}
    var onDecline: () -> Void = {}
}

// MARK: Hedef: savunma oyunu

/// Hedefin ekranındaki baskıncı. Görüntüsü ve yayları misafirinkiyle aynı (`gu`)
final class Raider {
    enum State: Equatable {
        case fighting                       // yerinde, saldırı turlarını oynar
        case flung(CFTimeInterval)          // fırlatıldı (o an): uçup ekrandan çıkar
        case back(CFTimeInterval)           // geri koşuyor (o andan beri)
    }
    let name: String
    let move: VisitAction
    let gu: Guest
    var side: CGFloat                       // ev sahibinin hangi yanında: -1 sol, +1 sağ (ev sahibi uçup kenara düşerse yan değişir)
    var gap: CGFloat                        // ev sahibine uzaklığı (merkezler arası)
    let enterT: Double                      // kenardan yerine koşma süresi
    var state = State.fighting
    var cycle0: CFTimeInterval = 0          // saldırı turlarının başladığı an (savunma başlayınca kurulur)
    var lastHit = -1                        // vuruşu sayılan son tur
    var hits = 0
    var vx: CGFloat = 0, spin: CGFloat = 0  // fırlatılınca
    var writeDone = false                   // lazer, makineli ilk turda ekrana yazar, sonra yalnız ev sahibine sıkar
    var writeScored = false
    var writeAt: CFTimeInterval?            // yazıya başladığı an (yazının kendi saati)
    var air = false                         // ev sahibi havada: kendi tarzıyla yukarı saldırır (yakın dövüşen zıplar)
    var jumpAt: CFTimeInterval?             // havadaki ev sahibine zıpladı (o an)
    var nextJump: CFTimeInterval = 0        // bir sonraki zıplama en erken

    init(name: String, move: VisitAction, gu: Guest, side: CGFloat, gap: CGFloat, enterT: Double) {
        self.name = name; self.move = move; self.gu = gu; self.side = side; self.gap = gap; self.enterT = enterT
    }

    /// Lazerci ve makineli ilk turda ekrana yazısını bir kez yazar; yazmaya başladığından beri geçen süre, yazmıyorsa nil.
    /// Yazının saati saldırı turlarından ayrı: ev sahibi uçup konunca tur (`cycle0`) baştan başlar, yazı baştan başlamaz.
    /// Bitince (`writeDone`) ya da söz yoksa yalnız ev sahibine sıkar
    func writing(now: CFTimeInterval) -> Double? {
        guard move.writes, !writeDone, laserText(gu.text) != nil else { return nil }   // söz yoksa yazmadan sıkar
        if writeAt == nil && now >= cycle0 { writeAt = now }
        return writeAt.map { now - $0 }
    }
}

/// Hedefin baskını: zaman çizelgesi (giriş, 20 sn savunma, sonuç, çıkış), puan (baskıncıların vuruşu, ev sahibinin
/// fırlatması; havada 2 puan) ve ev sahibinin havada art arda yediği vuruşlar (kombo)
final class Raid {
    enum Phase: Equatable { case waiting, entering, fight, outro, exit }
    let id: String
    let organizer: String
    let reply: NWEndpoint?                  // sonuç buraya gider (kurucu)
    let raiders: [Raider]
    let startAt: CFTimeInterval
    let enterT: Double
    let exitT: Double
    private(set) var hits = 0, flings = 0
    /// Ev sahibi bu uçuşta havada kaç vuruş yedi; baskının en uzunu
    private(set) var combo = 0, maxCombo = 0
    var hostAir = false                     // ev sahibi havada (son kare)
    var groundSince: CFTimeInterval = 0     // ev sahibi en son ne zaman yere indi
    var koBy: Int?                          // son saniye nakavtını vuracak baskıncı
    var koLanded = false                    // nakavt indi: sonuçtan önce "K.O.!" yazar
    var random: () -> Double = { .random(in: 0..<1) }
    var reported = false
    var nextFlash: CFTimeInterval = 0       // ev sahibinin yakınması seyrek olsun
    private var fired: Set<Int> = []

    init(id: String, organizer: String, reply: NWEndpoint?, raiders: [Raider], startAt: CFTimeInterval, exitT: Double) {
        self.id = id; self.organizer = organizer; self.reply = reply; self.raiders = raiders; self.startAt = startAt
        enterT = (raiders.map(\.enterT).max() ?? 1) + 0.5
        self.exitT = exitT
    }

    var fightEnd: Double { enterT + kRaidFight }
    var total: Double { fightEnd + kRaidOutro + exitT }
    /// Savunma sonucu: fırlatma vuruşa yetişti mi
    var defended: Bool { flings >= hits }

    func phase(_ t: Double) -> Phase {
        t < 0 ? .waiting : t < enterT ? .entering : t < fightEnd ? .fight : t < fightEnd + kRaidOutro ? .outro : .exit
    }
    /// Savunmanın kalan süresi (sn)
    func left(_ t: Double) -> Double { max(0, min(kRaidFight, fightEnd - t)) }

    func once(_ id: Int, _ cond: Bool = true) -> Bool {
        guard cond else { return false }
        return fired.insert(id).inserted
    }

    /// Hedef baskıncıya tıkladı: savunmada ve kavgadaysa fırlatılır, ev sahibine puan (zıplamış, havadaysa 2)
    @discardableResult func fling(_ i: Int, t: Double, now: CFTimeInterval, air: Bool = false) -> Bool {
        guard raiders.indices.contains(i), phase(t) == .fight, raiders[i].state == .fighting else { return false }
        raiders[i].state = .flung(now)
        raiders[i].jumpAt = nil
        if koBy == i { koBy = nil }
        flings += air ? kRaidAirPoints : 1
        return true
    }

    /// Baskıncının vuruşu ev sahibine değdi: savunmada ve kavgadaysa baskıncılara puan. Ev sahibi havadaysa 2 puan ve kombo
    @discardableResult func hit(_ i: Int, t: Double, air: Bool = false) -> Bool {
        guard raiders.indices.contains(i), phase(t) == .fight, raiders[i].state == .fighting else { return false }
        raiders[i].hits += 1
        hits += air ? kRaidAirPoints : 1
        if air { combo += 1; maxCombo = max(maxCombo, combo) }
        return true
    }

    /// Ev sahibi yere indi: bu uçuşun kombosu biter (döner) ve sıfırlanır
    func landed(now: CFTimeInterval) -> Int {
        defer { combo = 0 }
        groundSince = now
        return combo
    }

    /// Yerdeki vuruş ev sahibini uçurur mu (savunmada, yere ineli yeterince olduysa)
    func launches(now: CFTimeInterval) -> Bool {
        raidLaunches(sinceLanding: now - groundSince)
    }

    /// Fırlatılan baskıncı `kRaidComeback` sonra geri koşar (sonuç gösterilene kadar; çıkışta dönmez)
    func update(t: Double, now: CFTimeInterval) {
        for r in raiders {
            if case .flung(let at) = r.state, now - at >= kRaidComeback, t < fightEnd + kRaidOutro { r.state = .back(now) }
        }
    }
}

/// Savunmanın ekrandaki tabelası (tam ekran katmanı çizer): puan ve kalan süre, ya da başta/sonda büyük yazı
struct RaidHUD: Codable {
    var hits: Int
    var flings: Int
    var left: Double
    var title: String? = nil
    var sub: String? = nil
    var at: CGPoint                         // tabelanın üst ortası (ekran koordinatı, y yukarı)
}

/// Tabela: ortada kalan süre, solda baskıncıların vuruşu, sağda ev sahibinin fırlatması; `title` varsa altında büyük yazı
func drawRaidHUD(_ g: GraphicsContext, _ h: RaidHUD, size: CGSize, o: CGPoint) {
    let top = pt(h.at.x - o.x, size.height - (h.at.y - o.y))
    func text(_ s: String, _ size: CGFloat, _ color: Color, _ weight: Font.Weight = .heavy) -> GraphicsContext.ResolvedText {
        g.resolve(Text(s).font(.system(size: size, weight: weight, design: .rounded).monospacedDigit()).foregroundColor(color))
    }
    let secs = Int(ceil(h.left))
    let parts = [text("⚔️ \(h.hits)", 17, hex(0xFFB3A0)), text(String(format: "0:%02d", secs), 17, h.left <= 5 && h.left > 0 ? hex(0xFF7A6A) : .white),
                 text("🛡️ \(h.flings)", 17, hex(0xA8F07A))]
    let sizes = parts.map { $0.measure(in: CGSize(width: 200, height: 40)) }
    let gapW: CGFloat = 22
    let w = sizes.reduce(0) { $0 + $1.width } + gapW * 2 + 36, ph: CGFloat = 38
    let pill = CGRect(x: top.x - w / 2, y: top.y, width: w, height: ph)
    g.fill(Path(roundedRect: pill, cornerRadius: ph / 2), with: .color(hex(0x1E1A2E, 0.88)))
    g.stroke(Path(roundedRect: pill, cornerRadius: ph / 2), with: .color(hex(0xFF5A3C, 0.6)), lineWidth: 1.5)
    var x = pill.minX + 18
    for (p, s) in zip(parts, sizes) {
        g.draw(p, at: pt(x + s.width / 2, pill.midY))
        x += s.width + gapW
    }
    guard let title = h.title else { return }
    let tt = text(title, 30, .white), ts = tt.measure(in: CGSize(width: 900, height: 80))
    let st = h.sub.map { text($0, 15, .white.opacity(0.85), .bold) }
    let ss = st?.measure(in: CGSize(width: 900, height: 40)) ?? .zero
    let bw = max(ts.width, ss.width) + 48, bh = ts.height + (st == nil ? 0 : ss.height + 6) + 24
    let banner = CGRect(x: top.x - bw / 2, y: pill.maxY + 14, width: bw, height: bh)
    g.fill(Path(roundedRect: banner, cornerRadius: 18), with: .color(hex(0x1E1A2E, 0.9)))
    g.stroke(Path(roundedRect: banner, cornerRadius: 18), with: .color(hex(0xFFB547, 0.7)), lineWidth: 2)
    g.draw(tt, at: pt(banner.midX, banner.minY + 12 + ts.height / 2))
    if let st { g.draw(st, at: pt(banner.midX, banner.maxY - 12 - ss.height / 2)) }
}

/// Puanlar ve en uzun kombo: "⚔️ 14 · 🛡️ 9 · en uzun kombo 4" (kombo 2'den azsa yazılmaz)
func raidScoreLine(hits: Int, flings: Int, combo: Int) -> String {
    "⚔️ \(hits) · 🛡️ \(flings)" + (combo >= 2 ? " · en uzun kombo \(combo)" : "")
}

/// Savunmanın sonucu: ev sahibinin gördüğü başlık ve alt yazı
func raidVerdict(hits: Int, flings: Int, combo: Int = 0) -> (title: String, sub: String) {
    let sub = raidScoreLine(hits: hits, flings: flings, combo: combo)
    return flings >= hits ? ("Savundun! 🛡️", sub) : ("Baskıncılar kazandı 😈", sub)
}

/// Baskıncıların eve dönünce gördüğü sonuç
func raidReport(target: String, hits: Int, flings: Int, combo: Int = 0) -> String {
    (flings >= hits ? "\(target) savundu 😤 " : "Baskını kazandık 😈 ") + raidScoreLine(hits: hits, flings: flings, combo: combo)
}
