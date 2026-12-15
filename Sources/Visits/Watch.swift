import SwiftUI
import Network
import Compression

// MARK: İzleme: ziyaretin ya da baskının hedef ekranda olanı, katılanın kendi Mac'inde küçük bir pencerede
//
// Ekran görüntüsü gitmez. Hedef saniyede `kWatchFPS` kez sahnenin çizim durumunu (`WatchFrame`: karakterler, misafir,
// baskıncılar, parçacıklar, lazer yazıları, tabela) paketleyip açık bağlantıdan akıtır; izleyen aynı çizim koduyla
// (`renderScene`, `drawScreenFx`) yeniden çizer. Kişisel metin taşıyan durum (hatırlatıcı, pano, Claude Code, ipucu,
// menü) pakete hiç girmez: `PetState.watchSkipped`. Bağlantıyı yalnız hedefin verdiği bilet açar (`WatchHub`).

let kWatchFPS = 20.0
let kWatchMaxViewers = 6                  // bir bilete aynı anda bağlanabilecek izleyen
let kWatchGrace = 3.0                     // ziyaret ya da baskın bittikten sonra sonucun görünmesi için akış biraz sürer
let kWatchFrameMax = 1 << 20              // sıkıştırılmış bir karenin en büyüğü
let kWatchJSONMax = 8 << 20               // açılmış bir karenin en büyüğü (sıkıştırma bombasına karşı)
let kWatchAspect: CGFloat = 16.0 / 10.0   // izleme penceresinin en-boy oranı

/// Hedefin ekranındaki lazer yazısı: izleyen aynı yazıyı aynı boyda kendisi kurar (`LaserGlyphs(_:fontSize:)`)
struct WatchLaser: Codable, Equatable {
    var words: String
    var font: CGFloat
    var origin: CGPoint                   // yazı penceresinin sol altı (ekran koordinatı, y yukarı)
    var e: Double                         // yazmaya başlayalı geçen süre
    var write: Double
}

/// Hedefin bir karesi
struct WatchFrame: Codable {
    var t: Double                         // hedefin çizim saati (göz kırpma, nefes)
    var size: CGFloat                     // hedefin karakter boyutu (gSize)
    var screen: CGRect                    // hedefin ekranı (global, y yukarı)
    var floor: CGFloat                    // görünür alanın altı: Dock'un üstü, karakterlerin bastığı yer
    var char: CharKind                    // ev sahibinin karakteri
    var away: Bool                        // ev sahibi ekranda değil
    var pet: PetState
    var lasers: [WatchLaser] = []
    var hint: String? = nil               // karakterin o anki sözü (yalnız kendi tepkisi; ipuçları gitmez)
    var hintColor: UInt32? = nil
}

// MARK: Paket: 4 bayt uzunluk + sıkıştırılmış JSON

func packWatchFrame(_ f: WatchFrame) -> Data? {
    guard let json = try? JSONEncoder().encode(f), let z = watchDeflate(json), z.count <= kWatchFrameMax else { return nil }
    var d = Data()
    withUnsafeBytes(of: UInt32(z.count).bigEndian) { d.append(contentsOf: $0) }
    d.append(z)
    return d
}

/// Uzunluk öneki olmadan paketin içi
func unpackWatchFrame(_ z: Data) -> WatchFrame? {
    guard let json = watchInflate(z) else { return nil }
    return try? JSONDecoder().decode(WatchFrame.self, from: json)
}

func watchDeflate(_ d: Data) -> Data? {
    guard !d.isEmpty else { return nil }
    let cap = d.count + 4096
    var out = Data(count: cap)
    let n = out.withUnsafeMutableBytes { o in
        d.withUnsafeBytes { i in
            compression_encode_buffer(o.bindMemory(to: UInt8.self).baseAddress!, cap, i.bindMemory(to: UInt8.self).baseAddress!, d.count, nil, COMPRESSION_ZLIB)
        }
    }
    guard n > 0 else { return nil }
    out.count = n
    return out
}

/// En çok `max` bayta açar; sığmazsa nil
func watchInflate(_ d: Data, max: Int = kWatchJSONMax) -> Data? {
    guard !d.isEmpty else { return nil }
    var out = Data(count: max)
    let n = out.withUnsafeMutableBytes { o in
        d.withUnsafeBytes { i in
            compression_decode_buffer(o.bindMemory(to: UInt8.self).baseAddress!, max, i.bindMemory(to: UInt8.self).baseAddress!, d.count, nil, COMPRESSION_ZLIB)
        }
    }
    guard n > 0, n < max else { return nil }
    out.count = n
    return out
}

/// İzleyenin okuyucusu: önce hedefin cevap satırı (`ack` ya da `no`), sonra uzunluk önekli kareler
struct WatchStreamReader {
    enum Item: Equatable { case accepted, refused(String?), frame(Data), broken }
    private var buf = Data()
    private var header = true
    private(set) var done = false

    mutating func feed(_ d: Data) -> [Item] {
        guard !done else { return [] }
        buf.append(d)
        var out: [Item] = []
        if header {
            guard let i = buf.firstIndex(of: 10) else {
                if buf.count > 16_384 { done = true; return [.broken] }
                return []
            }
            let m = try? JSONDecoder().decode(VisitMsg.self, from: Data(buf[buf.startIndex..<i]))
            buf = Data(buf[(i + 1)...])
            header = false
            guard let m, m.t == "ack" else { done = true; return [.refused(m?.reason.map { VisitNames.clean($0, max: 120) })] }
            out.append(.accepted)
        }
        while buf.count >= 4 {
            let n = Int(buf.prefix(4).reduce(UInt32(0)) { $0 << 8 | UInt32($1) })
            guard n > 0, n <= kWatchFrameMax else { done = true; return out + [.broken] }
            guard buf.count >= 4 + n else { break }
            out.append(.frame(Data(buf[4..<(4 + n)])))
            buf = Data(buf[(4 + n)...])
        }
        return out
    }
}

// MARK: Adres: baskıncılar hedefe kurucunun bildiği adresle bağlanır

/// "ip:port" ya da Bonjour adı ("@ad")
func watchAddress(_ ep: NWEndpoint) -> String? {
    switch ep {
    case .hostPort(let h, let p): return "\(h):\(p.rawValue)"
    case .service(let name, _, _, _): return "@" + name
    default: return nil
    }
}

/// `via`: mesajın geldiği adres (kurucu). Hedef kurucunun kendi Mac'iyse (test, 127.0.0.1) onun adresi kullanılır
func watchEndpoint(_ s: String, via: NWEndpoint.Host?) -> NWEndpoint? {
    if s.hasPrefix("@") {
        let name = String(s.dropFirst())
        guard (1...63).contains(name.count) else { return nil }
        return .service(name: name, type: kVisitService, domain: "local.", interface: nil)
    }
    guard let i = s.lastIndex(of: ":"), let n = UInt16(s[s.index(after: i)...]), n > 0, let port = NWEndpoint.Port(rawValue: n) else { return nil }
    let h = String(s[..<i])
    guard (1...255).contains(h.count) else { return nil }
    if ["127.0.0.1", "::1", "localhost"].contains(h), let via { return .hostPort(host: via, port: port) }
    return .hostPort(host: NWEndpoint.Host(h), port: port)
}

/// Pencerenin başlığı: "Ali'nin ekranı" (ek, adın son ünlüsüne uyar: Mustafa'nın, Ömür'ün, Ufuk'un)
func watchTitle(_ name: String) -> String {
    let n = name.trimmingCharacters(in: .whitespaces)
    let lower = n.lowercased(with: Locale(identifier: "tr_TR"))
    guard !lower.hasSuffix("mac"), let v = lower.last(where: { "aeıioöuü".contains($0) }) else { return "\(n)'in ekranı" }   // Mac "mek" okunur
    let core: String
    switch v {
    case "a", "ı": core = "ın"
    case "e", "i": core = "in"
    case "o", "u": core = "un"
    default: core = "ün"
    }
    let vowelEnd = lower.last.map { "aeıioöuü".contains($0) } ?? false
    return "\(n)'\(vowelEnd ? "n" : "")\(core) ekranı"
}

// MARK: Kamera

/// Karenin ilgi alanları: ev sahibi, misafir, baskıncılar ve yazılmakta olan lazer yazıları (ekran koordinatı, y yukarı)
func watchFocus(_ f: WatchFrame, laserSizes: [CGSize] = []) -> [CGRect] {
    let win = CGSize(width: kWinW * max(1, f.size), height: kWinH * max(1, f.size))
    var r: [CGRect] = []
    if !f.away { r.append(CGRect(origin: f.pet.origin, size: win)) }
    if let g = f.pet.guest { r.append(CGRect(origin: g.s.origin, size: win)) }
    for g in f.pet.raiders { r.append(CGRect(origin: g.s.origin, size: win)) }
    for (l, s) in zip(f.lasers, laserSizes) where l.e < l.write + 1.5 { r.append(CGRect(origin: l.origin, size: s)) }
    return r
}

/// İlgi alanlarını kapsayan, `aspect` oranında, en az `minWidth` genişliğinde ve ekrandan taşmayan görüntü; kapsamak için
/// bütün ekran gerekiyorsa ekranın tamamı (oran tutmazsa ortalanır)
func watchCamera(focus: [CGRect], screen: CGRect, aspect: CGFloat, minWidth: CGFloat) -> CGRect {
    var fw = screen.width, fh = fw / aspect
    if fh < screen.height { fh = screen.height; fw = fh * aspect }
    let full = CGRect(x: screen.midX - fw / 2, y: screen.midY - fh / 2, width: fw, height: fh)
    let inside = focus.map { $0.intersection(screen) }.filter { !$0.isNull && $0.width > 0 && $0.height > 0 }
    guard var u = inside.first else { return full }
    for r in inside.dropFirst() { u = u.union(r) }
    let w = max(u.width * 1.3, u.height * 1.3 * aspect, minWidth)
    guard w < fw else { return full }
    let h = w / aspect
    let x = max(screen.minX, min(screen.maxX - w, u.midX - w / 2))
    let y = h > screen.height ? screen.midY - h / 2 : max(screen.minY, min(screen.maxY - h, u.midY - h / 2))
    return CGRect(x: x, y: y, width: w, height: h)
}

// MARK: Çizim

/// Kareyi `cam` görüntüsünden `size`'a çizer: gece mavisi zemin, Dock şeridi, lazer yazıları, tam ekran katmanı
/// (misafir, baskıncılar, parçacıklar), ev sahibi; tabela pencerenin tepesinde. Çizerken karakter ve boyut hedefinki olur
func drawWatch(_ g: inout GraphicsContext, size: CGSize, f: WatchFrame, cam: CGRect, glyphs: (WatchLaser) -> LaserGlyphs) {
    let (keepSize, keepChar) = (gSize, gChar)
    gSize = f.size
    gChar = f.char
    defer { gSize = keepSize; gChar = keepChar }
    g.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(Gradient(colors: [hex(0x2E3657), hex(0x161B2E)]),
                                                                          startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
    let S = f.screen, k = size.width / max(1, cam.width)
    var w = g
    w.scaleBy(x: k, y: k)
    w.translateBy(x: S.minX - cam.minX, y: cam.maxY - S.maxY)               // hedefin ekranı: sol üstten, y aşağı
    w.fill(Path(CGRect(x: 0, y: S.maxY - f.floor, width: S.width, height: max(0, f.floor - S.minY))), with: .color(hex(0xFFFFFF, 0.08)))
    w.fill(Path(CGRect(x: 0, y: S.maxY - f.floor, width: S.width, height: 2 / k)), with: .color(hex(0xFFFFFF, 0.16)))
    for l in f.lasers {
        let lg = glyphs(l)
        var lc = w
        lc.translateBy(x: l.origin.x - S.minX, y: S.maxY - l.origin.y - lg.size.height)
        drawLaserText(lc, lg, e: l.e, write: l.write)
    }
    let s = f.pet
    let hud = s.raidHUD, wo = s.wideOrigin
    s.raidHUD = nil
    s.wideOrigin = S.origin
    drawScreenFx(&w, size: S.size, t: f.t, s: s)
    s.raidHUD = hud
    s.wideOrigin = wo
    if !f.away {
        let (hint, hc) = (s.hint, s.hintColor)
        s.hint = f.hint.map { String($0.prefix(80)) }
        if let c = f.hintColor { s.hintColor = c }
        defer { s.hint = hint; s.hintColor = hc }
        let win = winSize()
        var p = w
        p.translateBy(x: s.origin.x - S.minX, y: S.maxY - s.origin.y - win.height)
        p.clip(to: Path(CGRect(origin: .zero, size: win)))
        renderScene(&p, size: win, t: f.t, s: s)
    }
    if var h = hud {
        var hg = g
        hg.translateBy(x: size.width / 2, y: 6)
        let hk = min(0.7, size.width / 700)
        hg.scaleBy(x: hk, y: hk)
        h.at = .zero
        drawRaidHUD(hg, h, size: .zero, o: .zero)
    }
}

// MARK: Çizim durumunun paketi

extension CharKind: Codable {}
extension PetGesture: Codable {}

extension PetAct: Codable {
    init(from d: Decoder) throws { self.init(try d.singleValueContainer().decode(String.self)) }
    func encode(to e: Encoder) throws { var c = e.singleValueContainer(); try c.encode(rawValue) }
}

extension HostMark: Codable {
    init(from d: Decoder) throws { self.init(try d.singleValueContainer().decode(String.self)) }
    func encode(to e: Encoder) throws { var c = e.singleValueContainer(); try c.encode(rawValue) }
}

extension VisitProp.Kind: Codable {
    init(from d: Decoder) throws { self.init(try d.singleValueContainer().decode(String.self)) }
    func encode(to e: Encoder) throws { var c = e.singleValueContainer(); try c.encode(rawValue) }
}

struct WatchKey: CodingKey {
    let stringValue: String
    init(_ s: String) { stringValue = s }
    init?(stringValue: String) { self.stringValue = stringValue }
    var intValue: Int? { nil }
    init?(intValue: Int) { nil }
}

/// `PetState`'in pakete giren bir alanı
struct WatchField {
    let name: String
    let write: (PetState, inout KeyedEncodingContainer<WatchKey>) throws -> Void
    let read: (PetState, KeyedDecodingContainer<WatchKey>) throws -> Void

    init<V: Codable>(_ name: String, _ kp: ReferenceWritableKeyPath<PetState, V>) {
        self.name = name
        write = { s, c in try c.encode(s[keyPath: kp], forKey: WatchKey(name)) }
        read = { s, c in if let v = try c.decodeIfPresent(V.self, forKey: WatchKey(name)) { s[keyPath: kp] = v } }
    }

    init(_ name: String, write: @escaping (PetState, inout KeyedEncodingContainer<WatchKey>) throws -> Void,
         read: @escaping (PetState, KeyedDecodingContainer<WatchKey>) throws -> Void) {
        self.name = name; self.write = write; self.read = read
    }
}

extension PetState: Codable {
    /// Pakete giren alanlar (ad, özelliğin adıyla aynı). Yeni bir alan ya buraya ya `watchSkipped`'e girer:
    /// `WatchTests.testEveryDrawingStateFieldIsSentOrDeliberatelySkipped`
    static let watchFields: [WatchField] = [
        WatchField("squash", \.squash), WatchField("tilt", \.tilt), WatchField("dragging", \.dragging),
        WatchField("airborne", \.airborne), WatchField("walking", \.walking), WatchField("walkPhase", \.walkPhase),
        WatchField("facing", \.facing), WatchField("look", \.look), WatchField("headDY", \.headDY),
        WatchField("brainDY", \.brainDY), WatchField("brainTilt", \.brainTilt), WatchField("mouth", \.mouth),
        WatchField("origin", \.origin), WatchField("particles", \.particles), WatchField("sleep", \.sleep),
        WatchField("bored", \.bored), WatchField("yawn", \.yawn), WatchField("tapping", \.tapping),
        WatchField("charOverride", \.charOverride), WatchField("act", \.act), WatchField("tantrumTime", \.tantrumTime),
        WatchField("fosterCheekY", \.fosterCheekY), WatchField("aimSide", \.aimSide), WatchField("embrace", \.embrace),
        WatchField("highFivePalmY", \.highFivePalmY), WatchField("pushing", \.pushing), WatchField("chibiTapTarget", \.chibiTapTarget),
        WatchField("actP", \.actP), WatchField("squint", \.squint), WatchField("spin", \.spin),
        WatchField("grab", \.grab), WatchField("grabAt", \.grabAt), WatchField("hang", \.hang),
        WatchField("hangLimb", \.hangLimb), WatchField("slide", \.slide), WatchField("bodyInFx", \.bodyInFx),
        WatchField("dizzy", \.dizzy), WatchField("anger", \.anger), WatchField("stomping", \.stomping),
        WatchField("rage", \.rage), WatchField("fx", \.fx), WatchField("noGlow", \.noGlow),
        WatchField("pie", \.pie),
        WatchField("bomb", write: { s, c in
            if let b = s.bomb { try c.encode([b.lift, b.fuse, b.side], forKey: WatchKey("bomb")) }
        }, read: { s, c in
            if let a = try c.decodeIfPresent([CGFloat].self, forKey: WatchKey("bomb")), a.count == 3 { s.bomb = (a[0], a[1], a[2]) }
        }),
        WatchField("slapMark", \.slapMark), WatchField("bandage", \.bandage), WatchField("slapSide", \.slapSide),
        WatchField("hug", \.hug), WatchField("tintColor", \.tintColor), WatchField("tint", \.tint),
        WatchField("frozen", \.frozen), WatchField("markKind", \.markKind), WatchField("mark", \.mark),
        WatchField("swarm", \.swarm), WatchField("hugSide", \.hugSide), WatchField("hugPartner", \.hugPartner),
        WatchField("tickle", \.tickle), WatchField("tickleSide", \.tickleSide), WatchField("guest", \.guest),
        WatchField("raiders", \.raiders), WatchField("raidHUD", \.raidHUD), WatchField("wideOrigin", \.wideOrigin),
        WatchField("gesture", \.gesture), WatchField("gestureP", \.gestureP), WatchField("gestureSide", \.gestureSide),
        WatchField("variant", \.variant), WatchField("brainTint", \.brainTint),
    ]

    /// Pakete bilerek girmeyen alanlar ve nedeni: izleyene ait değil ya da hedefin kişisel bilgisini taşır
    static let watchSkipped: [String: String] = [
        "menuT": "radyal menü: hedefin kendi arayüzü", "menuHover": "radyal menü", "brainHover": "imleç", "dropHover": "imleç",
        "waving": "Claude Code bekliyor: kişisel", "stretching": "hatırlatıcı: kişisel", "eyesRest": "hatırlatıcı: kişisel",
        "typing": "klavye temposu: kişisel", "music": "çalan ses: kişisel", "posing": "ekran görüntüsü: kişisel",
        "camFlash": "ekran görüntüsü: kişisel", "hint": "ipucu metni", "hintColor": "ipucu metni", "clipCount": "pano: kişisel",
        "walkOn": "ayar", "fxOn": "ayar", "autoOn": "ayar", "balloons": "oyun", "balloonHUD": "oyun",
        "watchBadge": "hedefin kendi rozeti",
    ]

    convenience init(from d: Decoder) throws {
        self.init()
        let c = try d.container(keyedBy: WatchKey.self)
        for f in Self.watchFields { try f.read(self, c) }
    }

    func encode(to e: Encoder) throws {
        var c = e.container(keyedBy: WatchKey.self)
        for f in Self.watchFields { try f.write(self, &c) }
    }
}

// MARK: Hedefteki rozet

struct WatchBadge: Equatable {
    var n: Int
    var at: CGPoint                       // rozetin sağ üstü (ekran koordinatı, y yukarı)
}

/// "📺 2 kişi izliyor": tam ekran katmanında, görünür alanın sağ üstünde
func drawWatchBadge(_ g: GraphicsContext, _ b: WatchBadge, size: CGSize, o: CGPoint) {
    let text = g.resolve(Text("📺 \(b.n) kişi izliyor").font(.system(size: 13, weight: .heavy, design: .rounded)).foregroundColor(.white))
    let ts = text.measure(in: CGSize(width: 400, height: 40))
    let r = CGRect(x: b.at.x - o.x - ts.width - 24, y: size.height - (b.at.y - o.y), width: ts.width + 24, height: ts.height + 12)
    g.fill(Path(roundedRect: r, cornerRadius: r.height / 2), with: .color(hex(0x1B1F33, 0.86)))
    g.stroke(Path(roundedRect: r, cornerRadius: r.height / 2), with: .color(hex(0xFF5A5A, 0.8)), lineWidth: 1.5)
    g.draw(text, at: CGPoint(x: r.midX, y: r.midY))
}
