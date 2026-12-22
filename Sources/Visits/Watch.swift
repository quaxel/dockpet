import SwiftUI
import Network
import Compression

// MARK: İzleme: ziyaretin ya da baskının hedef ekranda olanı, katılanın kendi Mac'inde küçük bir pencerede
//
// Ekran görüntüsü gitmez. Hedef saniyede `kWatchFPS` kez sahnenin çizim durumunu (`WatchFrame`: karakterler, misafir,
// baskıncılar, parçacıklar, lazer yazıları, tabela) paketleyip açık bağlantıdan akıtır; izleyen aynı çizim koduyla
// (`renderScene`, `drawScreenFx`) yeniden çizer. Kareler `kWatchDelay` geriden, hedefin saatiyle oynatılır ve iki kare
// arası ara değerle dolar (`WatchPlayback`): ağın düzensizliği ve kare hızı görünmez. Kişisel metin taşıyan durum (hatırlatıcı, pano, Claude Code, ipucu,
// menü) pakete hiç girmez: `PetState.watchSkipped`. Bağlantıyı yalnız hedefin verdiği bilet açar (`WatchHub`).

let kWatchFPS = 30.0
let kWatchDelay = 0.1                     // izleyen bu kadar geriden oynatır: geç gelen kare de yerini bulur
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
    var gun: Bool? = nil                  // makinelinin kurşun delikleri (yoksa lazer)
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

// MARK: Oynatma

/// İzleyende karelerin akışı. Kareler ağdan düzensiz aralıklarla gelir; çizim hedefin saatiyle (`WatchFrame.t`),
/// `kWatchDelay` geriden ve gerçek hızda akar, iki kare arasını `PetState.watchMix` ile doldurur. Saat geri gitmez:
/// gecikme değişince hızı en çok %30 oynayarak yetişir; yarım saniyeden çok kayarsa atlar
struct WatchPlayback {
    private(set) var frames: [WatchFrame] = []
    /// Yerel saat − hedefin saati: görülen en kısa yol (ağ gecikmesi + iki saatin farkı); yavaşça büyüyebilir
    private var lag: Double?
    /// Çizilen an (hedefin saatiyle)
    private(set) var play: Double?
    private var last: Double?

    mutating func push(_ f: WatchFrame, now: Double) {
        guard f.t > (frames.last?.t ?? -.infinity) else { return }
        frames.append(f)
        if frames.count > 90 { frames.removeFirst(frames.count - 90) }
        let l = now - f.t
        if let p = play, f.t < p - kWatchDelay {                    // kare çok geç geldi: ağ yavaşladı, yeniden ayarla
            lag = l
            play = max(frames[0].t, now - l - kWatchDelay)          // beklenen karenin yerinden sürer, geri sarmaz
        } else {
            lag = lag.map { l < $0 ? l : $0 + (l - $0) * 0.02 } ?? l
        }
    }

    /// `now` anında çizilecek kare; ilk kare gelmeden nil
    mutating func frame(now: Double) -> WatchFrame? {
        guard let lag, let first = frames.first else { return nil }
        let target = now - lag - kWatchDelay
        let dt = min(0.1, max(0, now - (last ?? now)))
        last = now
        if let p = play, abs(target - p) < 0.5 {
            play = p + dt + max(-0.3 * dt, min(0.3 * dt, target - p - dt))
        } else {
            play = target
        }
        let p = play ?? target
        guard let i = frames.lastIndex(where: { $0.t <= p }) else { return first }
        if i > 0 { frames.removeFirst(i) }
        guard frames.count > 1 else { return frames[0] }            // yeni kare gecikti: sonuncuda bekler
        let a = frames[0], b = frames[1]
        var f = b
        f.t = p
        f.pet = PetState.watchMix(a.pet, b.pet, CGFloat(min(1, max(0, (p - a.t) / max(0.001, b.t - a.t)))), CGFloat(p - a.t))
        f.lasers = b.lasers.map { var l = $0; l.e = max(0, l.e - (b.t - p)); return l }
        return f
    }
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
    if let z = f.pet.gaze { r.append(z.frame) }                      // yavru bakış: ekranın ortasındaki yüz de görünsün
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

/// Kareyi `cam` görüntüsünden `size`'a çizer: gece mavisi zemin, Dock şeridi, lazer ve makineli yazıları, tam ekran katmanı
/// (misafir, baskıncılar, parçacıklar), ev sahibi; tabela pencerenin tepesinde. Çizerken karakter ve boyut hedefinki olur
func drawWatch(_ g: inout GraphicsContext, size: CGSize, f: WatchFrame, cam: CGRect, shapes: (WatchLaser) -> ScreenWriting) {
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
        let shape = shapes(l)
        var lc = w
        lc.translateBy(x: l.origin.x - S.minX, y: S.maxY - l.origin.y - shape.size.height)
        shape.draw(lc, e: l.e, write: l.write)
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
/// İki kare arasında bir alanın ara değeri. Sayı ve nokta olmayan alanlar her zaman sonraki kareden gelir
enum WatchMix {
    case line                             // doğrusal
    case angle                            // derece: kısa yoldan (360'tan 0'a geri sarmaz)
    case grow                             // ilerleme: yalnız artarken (yeni hareket 0'dan başlar, geri süpürmez)
    case snap                             // ara değer yok: yön (-1 / 1) gibi
}

/// `a` ile `b` arasında `k` (0 … 1): CGFloat, CGPoint ve bunların Optional'ı karışır, gerisi `b`
func watchLerp<V>(_ a: V, _ b: V, _ k: CGFloat, _ m: WatchMix) -> V {
    guard m != .snap else { return b }
    switch (a, b) {
    case let (x as CGFloat, y as CGFloat):
        let v: CGFloat
        switch m {
        case .angle:
            var d = (y - x).truncatingRemainder(dividingBy: 360)
            if d > 180 { d -= 360 } else if d < -180 { d += 360 }
            v = k >= 1 ? y : x + d * k
        case .grow: v = y >= x ? x + (y - x) * k : y
        default: v = x + (y - x) * k
        }
        return v as? V ?? b
    case let (x as CGPoint, y as CGPoint):
        return CGPoint(x: x.x + (y.x - x.x) * k, y: x.y + (y.y - x.y) * k) as? V ?? b
    default:
        return b
    }
}

struct WatchField {
    let name: String
    let write: (PetState, inout KeyedEncodingContainer<WatchKey>) throws -> Void
    let read: (PetState, KeyedDecodingContainer<WatchKey>) throws -> Void
    /// Çizilecek duruma `a` ile `b` arasını yazar (`k` 0 … 1; `dt`: `a`'dan bu yana geçen sn)
    let mix: (_ to: PetState, _ a: PetState, _ b: PetState, _ k: CGFloat, _ dt: CGFloat) -> Void

    init<V: Codable>(_ name: String, _ kp: ReferenceWritableKeyPath<PetState, V>, _ m: WatchMix = .line) {
        self.name = name
        write = { s, c in try c.encode(s[keyPath: kp], forKey: WatchKey(name)) }
        read = { s, c in if let v = try c.decodeIfPresent(V.self, forKey: WatchKey(name)) { s[keyPath: kp] = v } }
        mix = { o, a, b, k, _ in o[keyPath: kp] = watchLerp(a[keyPath: kp], b[keyPath: kp], k, m) }
    }

    /// Kendi ara değeriyle: parçacıklar, misafirler
    init<V: Codable>(_ name: String, _ kp: ReferenceWritableKeyPath<PetState, V>, mix f: @escaping (V, V, CGFloat, CGFloat) -> V) {
        self.name = name
        write = { s, c in try c.encode(s[keyPath: kp], forKey: WatchKey(name)) }
        read = { s, c in if let v = try c.decodeIfPresent(V.self, forKey: WatchKey(name)) { s[keyPath: kp] = v } }
        mix = { o, a, b, k, dt in o[keyPath: kp] = f(a[keyPath: kp], b[keyPath: kp], k, dt) }
    }

    init(_ name: String, write: @escaping (PetState, inout KeyedEncodingContainer<WatchKey>) throws -> Void,
         read: @escaping (PetState, KeyedDecodingContainer<WatchKey>) throws -> Void,
         mix: @escaping (PetState, PetState, PetState, CGFloat, CGFloat) -> Void) {
        self.name = name; self.write = write; self.read = read; self.mix = mix
    }
}

/// Misafir ya da baskıncı: gövdesi, seyircileri, elindeki nesne ve ışını karışır (sayılar tutmuyorsa sonraki kare)
func watchMixGuest(_ a: GuestDraw, _ b: GuestDraw, _ k: CGFloat, _ dt: CGFloat) -> GuestDraw {
    var o = GuestDraw(s: PetState.watchMix(a.s, b.s, k, dt), name: b.name, text: b.text, showText: b.showText, prop: b.prop,
                      spectators: b.spectators, beam: b.beam)
    if a.spectators.count == b.spectators.count {
        o.spectators = zip(a.spectators, b.spectators).map { PetState.watchMix($0, $1, k, dt) }
    }
    if let pa = a.prop, var pb = b.prop, pa.kind == pb.kind {
        pb.p = watchLerp(pa.p, pb.p, k, .line)
        pb.rot = watchLerp(pa.rot, pb.rot, k, .angle)
        pb.radius = watchLerp(pa.radius, pb.radius, k, .line)
        pb.open = watchLerp(pa.open, pb.open, k, .line)
        pb.alpha = watchLerp(pa.alpha, pb.alpha, k, .line)
        pb.tether = watchLerp(pa.tether, pb.tether, k, .line)
        o.prop = pb
    }
    if let ba = a.beam, var bb = b.beam {
        if ba.eyes.count == bb.eyes.count { bb.eyes = zip(ba.eyes, bb.eyes).map { watchLerp($0, $1, k, .line) } }
        bb.to = watchLerp(ba.to, bb.to, k, .line)
        bb.power = watchLerp(ba.power, bb.power, k, .line)
        o.beam = bb
    }
    return o
}

extension PetState: Codable {
    /// Pakete giren alanlar (ad, özelliğin adıyla aynı). Yeni bir alan ya buraya ya `watchSkipped`'e girer:
    /// `WatchTests.testEveryDrawingStateFieldIsSentOrDeliberatelySkipped`
    static let watchFields: [WatchField] = [
        WatchField("squash", \.squash), WatchField("tilt", \.tilt, .angle), WatchField("dragging", \.dragging),
        WatchField("airborne", \.airborne), WatchField("walking", \.walking), WatchField("walkPhase", \.walkPhase, .grow),
        WatchField("facing", \.facing, .snap), WatchField("look", \.look), WatchField("headDY", \.headDY),
        WatchField("brainDY", \.brainDY), WatchField("brainTilt", \.brainTilt), WatchField("mouth", \.mouth),
        WatchField("origin", \.origin),
        // yeni doğan bir kare geç çıkar. Mermi izleri ayrı anahtarda: eski izleyen bilmediği türü okuyamayıp bütün kareyi kaçırmasın
        WatchField("particles", write: { s, c in
            try c.encode(s.particles.filter { $0.kind != .tracer }, forKey: WatchKey("particles"))
            let tracers = s.particles.filter { $0.kind == .tracer }
            if !tracers.isEmpty { try c.encode(tracers, forKey: WatchKey("tracers")) }
        }, read: { s, c in
            if let p = try c.decodeIfPresent([Particle].self, forKey: WatchKey("particles")) { s.particles = p }
            s.particles += (try? c.decodeIfPresent([Particle].self, forKey: WatchKey("tracers"))) ?? []
        }, mix: { o, a, _, _, dt in var p = a.particles; integrateParticles(&p, dt); o.particles = p }),
        WatchField("sleep", \.sleep),
        WatchField("bored", \.bored), WatchField("yawn", \.yawn), WatchField("tapping", \.tapping),
        WatchField("charOverride", \.charOverride), WatchField("act", \.act), WatchField("tantrumTime", \.tantrumTime, .grow),
        WatchField("fosterCheekY", \.fosterCheekY), WatchField("aimSide", \.aimSide, .snap), WatchField("embrace", \.embrace),
        WatchField("highFivePalmY", \.highFivePalmY), WatchField("pushing", \.pushing), WatchField("chibiTapTarget", \.chibiTapTarget),
        WatchField("actP", \.actP, .grow), WatchField("squint", \.squint), WatchField("spin", \.spin, .angle),
        WatchField("grab", \.grab), WatchField("grabAt", \.grabAt), WatchField("hang", \.hang, .angle),
        WatchField("hangLimb", \.hangLimb, .snap), WatchField("slide", \.slide), WatchField("bodyInFx", \.bodyInFx),
        WatchField("dizzy", \.dizzy), WatchField("anger", \.anger), WatchField("stomping", \.stomping),
        WatchField("rage", \.rage),
        WatchField("fx", \.fx) { a, _, _, dt in a.compactMap { var e = $0; e.age += dt; return e.age < e.life ? e : nil } },
        WatchField("noGlow", \.noGlow),
        WatchField("pie", \.pie),
        WatchField("bomb", write: { s, c in
            if let b = s.bomb { try c.encode([b.lift, b.fuse, b.side], forKey: WatchKey("bomb")) }
        }, read: { s, c in
            if let a = try c.decodeIfPresent([CGFloat].self, forKey: WatchKey("bomb")), a.count == 3 { s.bomb = (a[0], a[1], a[2]) }
        }, mix: { o, a, b, k, _ in
            guard let x = a.bomb, let y = b.bomb else { o.bomb = b.bomb; return }
            o.bomb = (watchLerp(x.lift, y.lift, k, .line), watchLerp(x.fuse, y.fuse, k, .line), y.side)
        }),
        WatchField("slapMark", \.slapMark), WatchField("bandage", \.bandage), WatchField("slapSide", \.slapSide, .snap),
        WatchField("hug", \.hug), WatchField("tintColor", \.tintColor), WatchField("tint", \.tint),
        WatchField("frozen", \.frozen), WatchField("markKind", \.markKind), WatchField("mark", \.mark),
        WatchField("swarm", \.swarm), WatchField("hugSide", \.hugSide, .snap), WatchField("hugPartner", \.hugPartner),
        WatchField("tickle", \.tickle), WatchField("tickleSide", \.tickleSide, .snap),
        WatchField("guest", \.guest) { a, b, k, dt in
            guard let a, let b else { return b }
            return watchMixGuest(a, b, k, dt)
        },
        WatchField("raiders", \.raiders) { a, b, k, dt in
            guard a.count == b.count else { return b }                      // biri girdi ya da çıktı
            return zip(a, b).map { watchMixGuest($0, $1, k, dt) }
        },
        WatchField("sad", \.sad), WatchField("cry", \.cry),
        WatchField("flood", \.flood) { a, b, _, dt in
            guard var f = a, b != nil else { return b }
            f.age += Double(dt)
            return f
        },
        WatchField("gaze", \.gaze) { a, b, _, dt in
            guard var z = a, b != nil else { return b }
            z.age += Double(dt)
            return z
        },
        WatchField("raidHUD", \.raidHUD), WatchField("wideOrigin", \.wideOrigin, .snap),
        WatchField("gesture", \.gesture), WatchField("gestureP", \.gestureP, .grow), WatchField("gestureSide", \.gestureSide, .snap),
        WatchField("variant", \.variant), WatchField("brainTint", \.brainTint),
    ]

    /// İki karenin arası: akan değerler (konum, eğim, ağız, hareketin ilerlemesi…) karışır, açılıp kapananlar (eylem,
    /// havada mı) sonraki kareden gelir, parçacıklar `a`'dan `dt` kadar ilerler. Kareleri değiştirmez, yeni durum döner
    static func watchMix(_ a: PetState, _ b: PetState, _ k: CGFloat, _ dt: CGFloat) -> PetState {
        let o = PetState()
        for f in watchFields { f.mix(o, a, b, k, dt) }
        return o
    }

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
