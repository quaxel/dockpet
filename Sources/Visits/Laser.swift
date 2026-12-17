import CoreText
import SwiftUI

// MARK: - Lazer: misafirin gözlerinden çıkan ışın karşı ekrana neon gibi parlayan bir yazı yazar; yazı tıklanana kadar kalır

/// Lazerin yazabildiği en çok harf (tek satır)
let kLaserMaxLetters = 20
/// Ekranda en çok bu kadar lazer yazısı kalır; yenisi gelince en eskisi kalkar
let kMaxLaserMarks = 6
/// Örnek söz: önizlemeler ve hareketin listedeki süresi (mesaj boşsa lazer yazmaz, doğrudan ev sahibine vurur)
let kLaserDefault = "Hahaha"
/// Gözler ısınır (yazmadan önce) · misafir güler (yazdıktan sonra), sn
let kLaserWindUp = 0.6
let kLaserAfter = 1.6
/// Yazı bitince bir kez parlar (sn); sonra yazının saati durur
let kLaserGlow = 0.6
/// Söz yoksa: ışın ev sahibine `kLaserBlast` sn boyunca her `kLaserPulse` sn'de bir vurur
let kLaserBlast = 1.6
let kLaserPulse = 0.2
let kLaserBlastTime = kLaserWindUp + kLaserBlast + kLaserAfter

/// Lazerin ve makinelinin yazacağı söz: tek satır, en çok `kLaserMaxLetters` harf (ağdan gelen kısaltılır); boşsa nil
/// (yazmadan doğrudan ev sahibine sıkarlar)
func laserText(_ text: String) -> String? {
    let s = VisitNames.clean(text, max: kLaserMaxLetters).trimmingCharacters(in: .whitespaces)
    return s.isEmpty ? nil : s
}

/// Yazılacak söz, boşsa örnek söz (önizlemeler)
func laserWords(_ text: String) -> String { laserText(text) ?? kLaserDefault }

/// Gönderirken: mesaj yazan harekete (lazer, makineli) sığmıyorsa gösterilecek neden, sığıyorsa nil
func laserProblem(_ text: String, move: VisitAction = .laser) -> String? {
    let n = VisitNames.clean(text, max: 60).count
    return n > kLaserMaxLetters ? "\(move.title) en çok \(kLaserMaxLetters) harf yazar, mesajın \(n) harf: kısalt ✂️" : nil
}

/// Yazma süresi: harf başına 0,3 sn (en az 1,8, en çok 6,6)
func laserWriteTime(_ words: String) -> Double { min(6.6, max(1.8, 0.6 + 0.3 * Double(words.count))) }
/// Hareketin karşı ekrandaki süresi (yürüme hariç): ısınma, yazma, gülme
func laserActTime(_ words: String) -> Double { kLaserWindUp + laserWriteTime(words) + kLaserAfter }

/// Lazer yazısının yeri (ekran koordinatı, sol alt köşe): ekranın görünür alanında (`area`), karakterlerin üstünde
/// (`floor`'un altına inmez), var olan yazılara ve notlara (`taken`) binmeden. Binmeyen yer yoksa en az binen.
/// `random`: 0 … 1 (uygulamada rastgele, testte sabit)
func laserPlace(_ size: CGSize, area: CGRect, floor: CGFloat, taken: [CGRect], random: () -> CGFloat) -> CGPoint {
    let m: CGFloat = 8
    let x0 = area.minX + m, x1 = max(x0, area.maxX - size.width - m)
    let y1 = area.maxY - size.height - m
    let y0 = min(max(area.minY + m, floor), max(area.minY + m, y1))
    let top = max(y0, y1)
    var best = CGPoint(x: x0, y: y0), bestOverlap = CGFloat.infinity
    for _ in 0..<24 {
        let p = CGPoint(x: x0 + (x1 - x0) * random(), y: y0 + (top - y0) * random())
        let r = CGRect(origin: p, size: size)
        let overlap = taken.reduce(CGFloat(0)) { sum, t in
            let i = r.intersection(t)
            return i.isNull ? sum : sum + i.width * i.height
        }
        if overlap < bestOverlap { best = p; bestOverlap = overlap }
        if overlap == 0 { break }
    }
    return CGPoint(x: round(best.x), y: round(best.y))
}

/// Kazınan yazının şekli: harflerin dış hatları (panelin sol üstünden, y aşağı), her harfin bittiği yer ve panelin boyu.
/// Kalem harfleri sırayla, hepsinde aynı hızla dolaşır (boşluklar ve şekli olmayan emojiler atlanır)
struct LaserGlyphs {
    let words: String
    let fontSize: CGFloat
    let size: CGSize
    let letters: [Path]
    /// Her harfin bittiği yer: toplam yol uzunluğunun oranı (0 … 1, artan)
    let ends: [CGFloat]
    /// Yazının çevresindeki boşluk (hale ve ışının ucu sığsın)
    static let pad: CGFloat = 28

    init(_ words: String, fontSize: CGFloat) {
        self.words = words
        self.fontSize = fontSize
        let font = CTFontCreateWithName("Noteworthy-Light" as CFString, fontSize, nil)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: words, attributes: [.font: font]))
        var ascent: CGFloat = 0, descent: CGFloat = 0, leading: CGFloat = 0
        let width = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &leading))
        let pad = Self.pad
        var letters: [Path] = [], lengths: [CGFloat] = []
        for run in (CTLineGetGlyphRuns(line) as? [CTRun]) ?? [] {
            let attrs = CTRunGetAttributes(run) as NSDictionary
            var runFont = font                                                   // eksik harfte CoreText yedek yazı tipi seçer
            if let f = attrs[kCTFontAttributeName as String] { runFont = f as! CTFont }
            let n = CTRunGetGlyphCount(run)
            var glyphs = [CGGlyph](repeating: 0, count: n), pos = [CGPoint](repeating: .zero, count: n)
            CTRunGetGlyphs(run, CFRange(location: 0, length: n), &glyphs)
            CTRunGetPositions(run, CFRange(location: 0, length: n), &pos)
            for i in 0..<n {
                var flip = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: pad + pos[i].x, ty: pad + ascent - pos[i].y)
                guard let cg = CTFontCreatePathForGlyph(runFont, glyphs[i], &flip), !cg.isEmpty else { continue }
                letters.append(Path(cg))
                lengths.append(max(1, laserPathLength(cg)))
            }
        }
        let total = lengths.reduce(0, +)
        var sum: CGFloat = 0
        ends = lengths.map { sum += $0; return total > 0 ? sum / total : 1 }
        self.letters = letters
        size = CGSize(width: ceil(width) + pad * 2, height: ceil(ascent + descent) + pad * 2)
    }

    /// Ekrana sığan yazı: 64 pt, ekranın %70'inden genişse küçülür
    init(fitting words: String, width: CGFloat) {
        let big = LaserGlyphs(words, fontSize: 64)
        let k = min(1, width * 0.7 / max(1, big.size.width - Self.pad * 2))
        self = k < 1 ? LaserGlyphs(words, fontSize: max(24, floor(64 * k))) : big
    }

    /// İlerleme `p`'de (0 … 1) kalemin olduğu harf ve o harfin ne kadarının yazıldığı (0 … 1)
    func at(_ p: CGFloat) -> (index: Int, local: CGFloat) {
        guard let i = ends.firstIndex(where: { $0 > p }) else { return (letters.count, 1) }
        let from = i == 0 ? 0 : ends[i - 1]
        return (i, max(0, min(1, (p - from) / max(1e-6, ends[i] - from))))
    }

    /// Kalemin ucu (panelin sol üstünden, y aşağı)
    func pen(_ p: CGFloat) -> CGPoint {
        guard !letters.isEmpty else { return CGPoint(x: size.width / 2, y: size.height / 2) }
        let (i, local) = at(min(p, 0.9999))
        let path = letters[min(i, letters.count - 1)]
        return path.trimmedPath(from: 0, to: max(0.002, local)).currentPoint ?? path.boundingRect.origin
    }
}

/// Yolun uzunluğu (eğriler 8 parçaya bölünerek)
func laserPathLength(_ p: CGPath) -> CGFloat {
    var len: CGFloat = 0, cur = CGPoint.zero, start = CGPoint.zero
    p.applyWithBlock { e in
        let el = e.pointee
        var pts: [CGPoint] = []
        switch el.type {
        case .moveToPoint: cur = el.points[0]; start = cur; return
        case .addLineToPoint: pts = [el.points[0]]
        case .addQuadCurveToPoint: pts = laserBezier([cur, el.points[0], el.points[1]])
        case .addCurveToPoint: pts = laserBezier([cur, el.points[0], el.points[1], el.points[2]])
        case .closeSubpath: pts = [start]
        @unknown default: return
        }
        for q in pts { len += hypot(q.x - cur.x, q.y - cur.y); cur = q }
    }
    return len
}

/// Bezier eğrisinin üstünde eşit aralıklı 8 nokta (de Casteljau; başlangıç hariç)
func laserBezier(_ c: [CGPoint]) -> [CGPoint] {
    (1...8).map { k in
        let u = CGFloat(k) / 8
        var q = c
        while q.count > 1 { q = zip(q, q.dropFirst()).map { a, b in CGPoint(x: a.x + (b.x - a.x) * u, y: a.y + (b.y - a.y) * u) } }
        return q[0]
    }
}

// MARK: Lazer yazısı

/// Lazer yazısı: `e` yazmanın başından beri geçen süre, `write` yazma süresi. Işının ucu harflerin üstünden geçtikçe
/// yazı neon gibi parlayan bir çizgi olarak hemen belirir (kızıl hale, pembe-beyaz çekirdek); bitince bir kez parlar ve öyle kalır
func drawLaserText(_ g: GraphicsContext, _ lg: LaserGlyphs, e: Double, write: Double) {
    let p = CGFloat(max(0, min(1, e / write)))
    let (cur, local) = lg.at(p)
    let flash = p >= 1 ? 1 - smooth01(CGFloat((e - write) / kLaserGlow)) : 0     // bitince bir kez parlar
    var shown = Path()                                                            // tamamı yazılmış harfler
    for letter in lg.letters.prefix(cur) { shown.addPath(letter) }
    laserNeon(g, shown, flash: flash)
    if cur < lg.letters.count && local > 0 {                                      // yazılan harf: ışının geçtiği yer kadarı
        let trace = lg.letters[cur].trimmedPath(from: 0, to: local)
        var core = g, glow = g
        core.clip(to: trace.strokedPath(StrokeStyle(lineWidth: 18, lineCap: .round, lineJoin: .round)))
        glow.clip(to: trace.strokedPath(StrokeStyle(lineWidth: 40, lineCap: .round, lineJoin: .round)))
        laserNeon(core, lg.letters[cur], flash: 0, glow: glow)
    }
    // ışının ucu: beyaz çekirdek, kızıl hale, kıvılcımlar
    guard p < 1 else { return }
    let tip = lg.pen(p)
    let r = 15 * (1 + 0.2 * CGFloat(sin(e * 47)))
    g.fill(ellipse(tip.x, tip.y, r, r), with: .radialGradient(
        Gradient(colors: [hex(0xFFFFFF), hex(0xFFD6DE, 0.95), hex(0xFF3355, 0.5), hex(0xFF2A4A, 0)]), center: tip, startRadius: 0, endRadius: r))
    for k in 0..<6 {
        let seed = CGFloat(Int(e * 24) * 7 + k * 13)
        let a = seed * 2.399, d = 7 + 14 * abs(sin(seed * 1.7))
        var s = Path()
        s.move(to: pt(tip.x + cos(a) * d * 0.4, tip.y + sin(a) * d * 0.4))
        s.addLine(to: pt(tip.x + cos(a) * d, tip.y + sin(a) * d))
        g.stroke(s, with: .color(hex(k % 2 == 0 ? 0xFFFFFF : 0xFF8FA3)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
    }
}

/// Neon çizgi: bulanık kızıl hale, kızıl kenar, pembe-beyaz çekirdek (açık ve koyu masaüstünde okunur).
/// `glow`: halenin çizileceği bağlam (yazılan harfte çekirdekten geniş kırpılır); `flash`: bitişteki parlama (0 … 1)
func laserNeon(_ g: GraphicsContext, _ path: Path, flash: CGFloat, glow: GraphicsContext? = nil) {
    (glow ?? g).drawLayer { l in
        l.addFilter(.blur(radius: 7))
        l.stroke(path, with: .color(hex(0xFF2A4A, Double(0.85 + 0.15 * flash))), style: StrokeStyle(lineWidth: 7 + 6 * flash, lineJoin: .round))
    }
    g.stroke(path, with: .color(hex(0xFF3355)), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
    g.fill(path, with: .color(hex(0xFFE6EB)))
}

/// Ekrana yazılan yazının şekli: lazer ya da makinelinin kurşun delikleri (pencere, izleme ve önizleme ortak kullanır)
enum ScreenWriting {
    case laser(LaserGlyphs), bullets(BulletGlyphs)
    var size: CGSize { switch self { case .laser(let l): l.size; case .bullets(let b): b.size } }
    var words: String { switch self { case .laser(let l): l.words; case .bullets(let b): b.words } }
    var fontSize: CGFloat { switch self { case .laser(let l): l.fontSize; case .bullets(let b): b.fontSize } }
    var isBullets: Bool { if case .bullets = self { true } else { false } }
    /// Bu andan sonra çizim değişmez (saat durur): lazer bitince bir kez parlar, deliklerin koru söner
    func settle(write: Double) -> Double { isBullets ? write + kBulletSettle : write + kLaserGlow + 0.2 }
    func draw(_ g: GraphicsContext, e: Double, write: Double) {
        switch self {
        case .laser(let l): drawLaserText(g, l, e: e, write: write)
        case .bullets(let b): drawBulletText(g, b, e: e, write: write)
        }
    }
}

/// Ekranda kalan yazının şekli ve saati (izleyene giden karede yeniden kurulur)
struct ScreenMark {
    let shape: ScreenWriting
    let start: CFTimeInterval
    let write: Double
}

/// Ekranda kalan yazı (lazer ya da kurşun delikleri). Yazılırken saati işler (ışının ucu ya da mermi geçtikçe hemen belirir),
/// sonra durur (boşta işlemci harcamaz). Yazıya tıklayınca silinir: lazer dağılır, delikler cam kırığı gibi dökülür
/// (yazının boş yerleri tıklamayı alttaki pencereye geçirir)
struct WritingView: View {
    let shape: ScreenWriting
    let write: Double
    /// Önizleme: yazmanın başından beri geçen süre (saat okunmaz)
    let fixed: Double?
    let onClose: () -> Void
    /// Yazmanın başladığı an, TimelineView'in saatinde. Canvas zamanı buradan okumalı: saati kendisi okursa
    /// SwiftUI girdisi değişmeyen Canvas'ı yeniden çizmiyor, yazı ancak bitince görünüyordu
    private let begin: Date
    @State private var settled = false
    @State private var gone = false

    /// `start`: yazmanın başladığı an (CACurrentMediaTime; ışın ve mermiler de bu saatle çizilir)
    init(_ shape: ScreenWriting, start: CFTimeInterval, write: Double, fixed: Double? = nil, onClose: @escaping () -> Void = {}) {
        self.shape = shape
        self.write = write
        self.fixed = fixed
        self.onClose = onClose
        begin = Date(timeIntervalSinceNow: start - CACurrentMediaTime())
    }

    var body: some View {
        let falls = shape.isBullets
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: settled || fixed != nil)) { tl in
            let e = fixed ?? tl.date.timeIntervalSince(begin)
            Canvas { g, _ in shape.draw(g, e: e, write: write) }
        }
        .frame(width: shape.size.width, height: shape.size.height)
        .onTapGesture {
            withAnimation(.easeIn(duration: falls ? 0.4 : 0.3)) { gone = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + (falls ? 0.42 : 0.32)) { onClose() }
        }
        .help("Silmek için tıkla")
        .scaleEffect(gone && !falls ? 1.15 : 1)
        .blur(radius: gone && !falls ? 10 : 0)
        .rotationEffect(.degrees(gone && falls ? 4 : 0))
        .offset(y: gone && falls ? 60 : 0)
        .opacity(gone ? 0 : 1)
        .task {
            guard fixed == nil else { return }
            let left = shape.settle(write: write) - Date().timeIntervalSince(begin)
            if left > 0 { try? await Task.sleep(nanoseconds: UInt64(left * 1e9)) }
            settled = true
        }
    }
}

// MARK: Işın

/// Misafirin gözlerinden çıkan ışın (ekran koordinatı, y yukarı): gözler, kalemin ucu, güç (0 … 1)
struct LaserBeam: Codable {
    var eyes: [CGPoint]
    var to: CGPoint
    var power: CGFloat
}

/// Işını tam ekran katmanına çizer: gözlerde kızıl parlama, her gözden kaleme kızıl hale ve açık çekirdek
func drawLaserBeam(_ g: GraphicsContext, _ b: LaserBeam, size: CGSize, o: CGPoint, t: Double) {
    guard b.power > 0.01 else { return }
    let k = max(0.6, gSize), w = b.power * (0.88 + 0.12 * CGFloat(sin(t * 53)))
    let to = pt(b.to.x - o.x, size.height - (b.to.y - o.y))
    let eyes = b.eyes.map { pt($0.x - o.x, size.height - ($0.y - o.y)) }
    var beams = Path()
    for e in eyes { beams.move(to: e); beams.addLine(to: to) }
    g.drawLayer { l in
        l.addFilter(.blur(radius: 5 * k))
        l.stroke(beams, with: .color(hex(0xFF2A4A, Double(0.6 * w))), style: StrokeStyle(lineWidth: 9 * k * w, lineCap: .round))
    }
    g.stroke(beams, with: .color(hex(0xFFD6DE, Double(min(1, 1.2 * w)))), style: StrokeStyle(lineWidth: 2.4 * k * w, lineCap: .round))
    for e in eyes + [to] {
        let r = (e == to ? 9 : 11) * k * w
        g.fill(ellipse(e.x, e.y, r, r), with: .radialGradient(
            Gradient(colors: [hex(0xFFFFFF), hex(0xFF3355, 0.85), hex(0xFF3355, 0)]), center: e, startRadius: 0, endRadius: r))
    }
}

/// Misafirin yazacağı lazer yazısı: şekli, yeri (panelin sol alt köşesi, ekran) ve yazmanın başladığı an
struct GuestLaser {
    let glyphs: LaserGlyphs
    let origin: CGPoint
    let write: Double
    var start: CFTimeInterval?
    /// Panelin içindeki nokta (sol üstten, y aşağı) ekranda
    func screenPoint(_ p: CGPoint) -> CGPoint { CGPoint(x: origin.x + p.x, y: origin.y + glyphs.size.height - p.y) }
}
