import CoreText
import SwiftUI

// MARK: - Makineli: misafir karşı ekrana sözü kurşun delikleriyle yazar, sonra ev sahibine sıkar; mermiler ondan seker

/// Silahı çıkarıp nişan alır · ev sahibine döner · ona seri ateş açar · güler ve silahı indirir (sn)
let kGunWindUp = 0.7
let kGunTurn = 0.35
let kGunBurst = 1.5
let kGunAfter = 1.4
/// Ev sahibine sıkılan mermi
let kGunBurstShots = 12
/// Mermi izinin hızı (pt/sn; ekranın üstünde uçar, karakter boyuyla değişmez)
let kGunTracerSpeed: CGFloat = 3600
/// Silahın çizim ölçeği (karakter ~110 pt boyunda: silah ~40 pt)
let kGunScale: CGFloat = 0.62
/// Namlunun ucu, silahın çiziminde (elden; ölçeklenmeden önce, y aşağı, sağa bakarken)
let kGunMuzzle = CGPoint(x: 52, y: -5)

/// Yazma süresi lazerinkiyle aynı (`laserWriteTime`); delikler bu sürede eşit aralıkla açılır. Söz yoksa (`words` nil)
/// yazmadan doğrudan ev sahibine sıkar
func gunActTime(_ words: String?) -> Double {
    words.map { kGunWindUp + laserWriteTime($0) + kGunTurn + kGunBurst + kGunAfter } ?? kGunWindUp + kGunBurst + kGunAfter
}

/// Yeni deliğin koru bu sürede söner (sn, üstel); `kBulletSettle` sonra yazı soğumuş, saati durur
let kBulletCool = 0.9
let kBulletSettle = 4.5

/// 0 … 1, sıra numarasından (delik titremesi ve çatlaklar her çizimde, her Mac'te ve izleyende aynı çıksın)
func gunNoise(_ i: Int, _ k: Int) -> CGFloat {
    var z = UInt64(bitPattern: Int64((i &* 73_856_093) ^ (k &* 19_349_663))) &+ 0x9E37_79B9_7F4A_7C15
    z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
    z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
    return CGFloat((z ^ (z >> 31)) >> 11) / CGFloat(UInt64(1) << 53)
}

/// Yazıdaki bir kurşun deliği: yeri (panelin sol üstünden, y aşağı), yarıçapı, kendi tohumu (biçimi, isi) ve merminin geliş
/// yönü (is o yöne uzar)
struct BulletHole: Equatable {
    var p: CGPoint
    var r: CGFloat
    var seed: Int
    var dir: CGVector
}

/// Kurşun deliklerinden yazı: kalın yuvarlak yazı tipinin her harfi incelterek orta çizgisine indirilir, makineli o çizgiyi
/// yazılış sırasıyla izler. Aralık ve yanal sapma düzensiz (sarsıntı), ara sıra iki delik iç içe. Her Mac'te ve izleyende aynı çıkar
struct BulletGlyphs {
    let words: String
    let fontSize: CGFloat
    let size: CGSize
    let holes: [BulletHole]
    /// Yazının çevresindeki boşluk (is ve duman sığsın)
    static let pad: CGFloat = 30

    init(_ words: String, fontSize: CGFloat) {
        self.words = words
        self.fontSize = fontSize
        let font = CTFontCreateWithName("ArialRoundedMTBold" as CFString, fontSize, nil)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: words, attributes: [.font: font]))
        var ascent: CGFloat = 0, descent: CGFloat = 0, leading: CGFloat = 0
        let width = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &leading))
        let pad = Self.pad, r0 = fontSize * 0.053
        var holes: [BulletHole] = [], n = 0
        for run in (CTLineGetGlyphRuns(line) as? [CTRun]) ?? [] {
            let attrs = CTRunGetAttributes(run) as NSDictionary
            var runFont = font                                                   // eksik harfte CoreText yedek yazı tipi seçer
            if let f = attrs[kCTFontAttributeName as String] { runFont = f as! CTFont }
            let c = CTRunGetGlyphCount(run)
            var glyphs = [CGGlyph](repeating: 0, count: c), pos = [CGPoint](repeating: .zero, count: c)
            CTRunGetGlyphs(run, CFRange(location: 0, length: c), &glyphs)
            CTRunGetPositions(run, CFRange(location: 0, length: c), &pos)
            for i in 0..<c {
                var flip = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: pad + pos[i].x, ty: pad + ascent - pos[i].y)
                guard let cg = CTFontCreatePathForGlyph(runFont, glyphs[i], &flip), !cg.isEmpty else { continue }
                for stroke in glyphCenterlines(cg) { holes += strokeHoles(stroke, r0: r0, n: &n) }
            }
        }
        self.holes = holes
        size = CGSize(width: ceil(width) + pad * 2, height: ceil(ascent + descent) + pad * 2)
    }

    /// Ekrana sığan yazı: 64 pt, ekranın %70'inden genişse küçülür
    init(fitting words: String, width: CGFloat) {
        let big = BulletGlyphs(words, fontSize: 64)
        let k = min(1, width * 0.7 / max(1, big.size.width - Self.pad * 2))
        self = k < 1 ? BulletGlyphs(words, fontSize: max(24, floor(64 * k))) : big
    }

    /// `i`. deliğin açıldığı an (yazmanın başından, sn)
    func time(_ i: Int, write: Double) -> Double { write * Double(i + 1) / Double(max(1, holes.count)) }
    /// Yazmanın başından `e` sn sonra açılmış delik sayısı
    func shown(_ e: Double, write: Double) -> Int {
        guard write > 0 else { return holes.count }
        return max(0, min(holes.count, Int(e / write * Double(holes.count) + 1e-9)))
    }
    /// Deliğin koru: 1 yeni açıldı … 0 soğudu
    func heat(_ i: Int, e: Double, write: Double) -> CGFloat {
        let age = e - time(i, write: write)
        return age < 0 ? 0 : CGFloat(exp(-age / kBulletCool))
    }
}

/// Harfin orta çizgileri (panel noktası): harf 4× çözünürlükte boyanır, Zhang-Suen ile tek piksele inceltilir, uçtan başlayarak
/// (soldan sağa) yol yol izlenir ve yumuşatılır
private func glyphCenterlines(_ cg: CGPath) -> [[CGPoint]] {
    let b = cg.boundingBox.insetBy(dx: -3, dy: -3), k: CGFloat = 4
    let w = Int(ceil(b.width * k)), h = Int(ceil(b.height * k))
    guard w > 2, h > 2 else { return [] }
    var px = [UInt8](repeating: 0, count: w * h)
    px.withUnsafeMutableBytes { buf in
        guard let ctx = CGContext(data: buf.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w,
                                  space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0) else { return }
        ctx.translateBy(x: 0, y: CGFloat(h)); ctx.scaleBy(x: k, y: -k)        // y aşağı, panelle aynı
        ctx.translateBy(x: -b.minX, y: -b.minY)
        ctx.addPath(cg); ctx.setFillColor(gray: 1, alpha: 1); ctx.fillPath()
    }
    var img = px.map { $0 > 127 ? UInt8(1) : 0 }
    thinSkeleton(&img, w, h)
    return traceSkeleton(img, w, h).map { path in
        smoothLine(path, 3).map { CGPoint(x: b.minX + $0.x / k, y: b.minY + $0.y / k) }
    }
}

/// Zhang-Suen inceltme (1: dolu). Yalnız dolu pikseller dolaşılır (harf başına birkaç ms)
private func thinSkeleton(_ img: inout [UInt8], _ w: Int, _ h: Int) {
    var on: [Int] = []
    for y in 1..<(h - 1) { for x in 1..<(w - 1) where img[y * w + x] == 1 { on.append(y * w + x) } }
    var del: [Int] = []
    var changed = true
    while changed {
        changed = false
        for step in 0..<2 {
            del.removeAll(keepingCapacity: true)
            for i in on where img[i] == 1 {
                let p2 = img[i - w], p3 = img[i - w + 1], p4 = img[i + 1], p5 = img[i + w + 1]
                let p6 = img[i + w], p7 = img[i + w - 1], p8 = img[i - 1], p9 = img[i - w - 1]
                let nb = Int(p2) + Int(p3) + Int(p4) + Int(p5) + Int(p6) + Int(p7) + Int(p8) + Int(p9)
                guard nb >= 2, nb <= 6 else { continue }
                var a = 0                                                         // 0 → 1 geçişi, çevrede tek olmalı
                if p2 == 0 && p3 == 1 { a += 1 }
                if p3 == 0 && p4 == 1 { a += 1 }
                if p4 == 0 && p5 == 1 { a += 1 }
                if p5 == 0 && p6 == 1 { a += 1 }
                if p6 == 0 && p7 == 1 { a += 1 }
                if p7 == 0 && p8 == 1 { a += 1 }
                if p8 == 0 && p9 == 1 { a += 1 }
                if p9 == 0 && p2 == 1 { a += 1 }
                guard a == 1 else { continue }
                if step == 0 ? (p2 & p4 & p6 != 0 || p4 & p6 & p8 != 0) : (p2 & p4 & p8 != 0 || p2 & p6 & p8 != 0) { continue }
                del.append(i)
            }
            for i in del { img[i] = 0 }
            if !del.isEmpty { changed = true }
        }
        on.removeAll { img[$0] == 0 }
    }
}

/// İnceltilmiş harfi yollara böler: önce uçlardan (soldan), kalanı halkalardan; dallanmada yol yeniden ana çizgiye bağlanır.
/// Dolu pikseller kenara değmez (harf 3 pt boşlukla boyanır), komşuya sınır denetimi gerekmez
private func traceSkeleton(_ img: [UInt8], _ w: Int, _ h: Int) -> [[CGPoint]] {
    var seen = [Bool](repeating: false, count: w * h)
    let offs = [1, w, -1, -w, w + 1, w - 1, -w - 1, -w + 1]               // sağ, alt, sol, üst, sonra çaprazlar
    var pixels: [Int] = []
    for x in 1..<(w - 1) { for y in 1..<(h - 1) where img[y * w + x] == 1 { pixels.append(y * w + x) } }
    func point(_ i: Int) -> CGPoint { CGPoint(x: i % w, y: i / w) }
    var out: [[CGPoint]] = []
    while true {
        var best = -1, bestRank = Int.max
        for i in pixels where !seen[i] {
            var free = 0
            for o in offs where img[i + o] == 1 && !seen[i + o] { free += 1 }
            let rank = free == 1 ? 0 : free == 0 ? 1 : 2
            if rank < bestRank { bestRank = rank; best = i; if rank == 0 { break } }
        }
        guard best >= 0 else { break }
        var cur = best
        var path: [CGPoint] = []
        if let j = offs.first(where: { img[cur + $0] == 1 && seen[cur + $0] }) { path.append(point(cur + j)) }
        while true {
            seen[cur] = true
            path.append(point(cur))
            guard let n = offs.first(where: { img[cur + $0] == 1 && !seen[cur + $0] }) else { break }
            cur += n
        }
        out.append(path)
        pixels.removeAll { seen[$0] }
    }
    return out
}

private func smoothLine(_ p: [CGPoint], _ r: Int) -> [CGPoint] {
    guard p.count > 2 * r + 1 else { return p }
    return p.indices.map { i in
        guard i >= r, i < p.count - r else { return p[i] }
        var x: CGFloat = 0, y: CGFloat = 0
        for j in (i - r)...(i + r) { x += p[j].x; y += p[j].y }
        return CGPoint(x: x / CGFloat(2 * r + 1), y: y / CGFloat(2 * r + 1))
    }
}

/// Bir çizgi boyunca delikler: aralık 1.25 … 2.15 yarıçap, yana ±0.45 yarıçap sapar, ara sıra iç içe ikinci delik. Mermi
/// aşağıdan gelir (yazı karakterlerin üstünde): is yukarı, biraz yana uzar
private func strokeHoles(_ s: [CGPoint], r0: CGFloat, n: inout Int) -> [BulletHole] {
    func dir(_ i: Int) -> CGVector {
        let a = (gunNoise(i, 6) - 0.5) * 0.9
        return CGVector(dx: sin(a), dy: -cos(a))
    }
    guard s.count > 1 else {
        defer { n += 1 }
        return s.first.map { [BulletHole(p: $0, r: r0, seed: n, dir: dir(n))] } ?? []
    }
    var out: [BulletHole] = []
    var d: CGFloat = 0, next: CGFloat = 0
    for k in 1..<s.count {
        let tx = s[k].x - s[k - 1].x, ty = s[k].y - s[k - 1].y, tl = hypot(tx, ty)
        d += tl
        guard d >= next, tl > 1e-6 else { continue }
        let r = r0 * (0.72 + gunNoise(n, 1) * 0.6)
        let side = (gunNoise(n, 2) - 0.5) * r0 * 0.9
        let p = CGPoint(x: s[k].x - ty / tl * side, y: s[k].y + tx / tl * side)
        out.append(BulletHole(p: p, r: r, seed: n, dir: dir(n)))
        if gunNoise(n, 3) > 0.86 {                                               // iç içe ikinci delik
            let a = gunNoise(n, 4) * 2 * .pi
            out.append(BulletHole(p: CGPoint(x: p.x + cos(a) * r * 0.9, y: p.y + sin(a) * r * 0.9), r: r * 0.75, seed: n + 100_000, dir: dir(n)))
        }
        n += 1
        next = d + r0 * (1.25 + gunNoise(n, 5) * 0.9)
    }
    return out
}

/// Yırtık kenarlı delik biçimi: düzensiz, yumuşak köşeli; `scale` kenar halkaları için büyütür
func bulletHoleShape(_ h: BulletHole, scale: CGFloat = 1) -> Path {
    let n = 13
    var pts: [CGPoint] = []
    for j in 0..<n {
        let a = CGFloat(j) / CGFloat(n) * 2 * .pi + gunNoise(h.seed, 60) * 6
        let rr = h.r * scale * (0.78 + gunNoise(h.seed, j + 61) * 0.36)
        pts.append(CGPoint(x: h.p.x + cos(a) * rr, y: h.p.y + sin(a) * rr))
    }
    func mid(_ a: CGPoint, _ b: CGPoint) -> CGPoint { CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2) }
    var p = Path()
    p.move(to: mid(pts[n - 1], pts[0]))
    for j in 0..<n { p.addQuadCurve(to: mid(pts[j], pts[(j + 1) % n]), control: pts[j]) }
    p.closeSubpath()
    return p
}

/// Yanık kurşun deliği yazısı: `e` yazmanın başından beri geçen süre. Her delikte mermi yönünde uzayan düzensiz is, kahve
/// kömür halkası ve kül rengi kenar (koyu masaüstünde de seçilir), kömür siyahı delik. Yeni delikte kıvılcım, sonra turuncudan
/// kızıla sönen kor ve yükselen soluk duman; `kBulletSettle` sonra yazı soğumuş halde kalır
func drawBulletText(_ g: GraphicsContext, _ bg: BulletGlyphs, e: Double, write: Double) {
    let n = bg.shown(e, write: write)
    guard n > 0 else { return }
    let holes = bg.holes.prefix(n)
    for h in holes {                                                              // is: üst üste binip harfi koyulaştırır
        for k in 0..<2 {
            let off = CGFloat(k) * 0.7 + gunNoise(h.seed, 80 + k) * 0.6
            let c = CGPoint(x: h.p.x + h.dir.dx * h.r * off + (gunNoise(h.seed, 90 + k) - 0.5) * h.r * 1.2,
                            y: h.p.y + h.dir.dy * h.r * off + (gunNoise(h.seed, 95 + k) - 0.5) * h.r * 1.2)
            let rad = h.r * (2.0 + gunNoise(h.seed, 100 + k) * 1.6)
            let a = 0.2 + Double(gunNoise(h.seed, 105 + k)) * 0.16
            g.fill(ellipse(c.x, c.y, rad, rad), with: .radialGradient(Gradient(stops: [.init(color: hex(0x24140A, a), location: 0),
                                                                                      .init(color: hex(0x3A2210, a * 0.45), location: 0.5),
                                                                                      .init(color: hex(0x3A2210, 0), location: 1)]),
                                                                      center: c, startRadius: 0, endRadius: rad))
        }
    }
    var specks = Path(), singe = Path(), char = Path(), ash = Path(), black = Path()
    for h in holes {
        if gunNoise(h.seed, 120) > 0.55 {                                         // saçılmış kurum zerresi
            let a = gunNoise(h.seed, 121) * 2 * .pi, d = h.r * (2 + gunNoise(h.seed, 122) * 2.5), s = 0.5 + gunNoise(h.seed, 123) * 0.8
            specks.addPath(ellipse(h.p.x + cos(a) * d, h.p.y + sin(a) * d, s, s))
        }
        singe.addPath(bulletHoleShape(h, scale: 1.55))
        char.addPath(bulletHoleShape(h, scale: 1.25))
        ash.addPath(bulletHoleShape(h, scale: 1.12))
        black.addPath(bulletHoleShape(h))
    }
    g.fill(specks, with: .color(hex(0x1A120C, 0.55)))
    g.fill(singe, with: .color(hex(0x4A2A12, 0.5)))
    g.fill(char, with: .color(hex(0x1E120A, 0.85)))
    g.stroke(ash, with: .color(hex(0xC9C0B4, 0.5)), lineWidth: 0.8)             // koyu masaüstünde deliği ayırır
    for (i, h) in holes.enumerated() {                                            // kor: turuncu → kızıl, söner
        let t = bg.heat(i, e: e, write: write)
        guard t > 0.02 else { continue }
        let glow = h.r * (2.2 + t)
        g.fill(ellipse(h.p.x, h.p.y, glow, glow), with: .radialGradient(Gradient(stops: [.init(color: hex(0xFF6A1A, 0.55 * Double(t)), location: 0.35),
                                                                                       .init(color: hex(0xFF6A1A, 0), location: 1)]),
                                                                         center: h.p, startRadius: 0, endRadius: glow))
        g.stroke(bulletHoleShape(h, scale: 1.18), with: .color(hex(t > 0.5 ? 0xFFB040 : 0xE0461A, 0.95 * Double(t))), lineWidth: 1.6)
        if t > 0.5 { g.stroke(bulletHoleShape(h, scale: 1.05), with: .color(hex(0xFFE6A0, Double(t - 0.5) * 1.6)), lineWidth: 0.7) }
    }
    g.fill(black, with: .color(hex(0x070504)))
    for (i, h) in holes.enumerated() {
        let t = bg.heat(i, e: e, write: write)
        if t > 0.3 && gunNoise(h.seed, 130) > 0.5 {                               // sıcak delikten yükselen duman
            for k in 0..<3 {
                let up = CGFloat(k + 1) * h.r * 1.6 * (1.2 - t)
                let c = CGPoint(x: h.p.x + sin(CGFloat(k) * 1.7 + gunNoise(h.seed, 131) * 6) * h.r, y: h.p.y - up - h.r)
                let rad = h.r * (1.4 + CGFloat(k) * 0.5)
                g.fill(ellipse(c.x, c.y, rad, rad), with: .radialGradient(Gradient(colors: [hex(0xBDB6AE, 0.22 * Double(t)), hex(0xBDB6AE, 0)]),
                                                                          center: c, startRadius: 0, endRadius: rad))
            }
        }
        let age = e - bg.time(i, write: write)                                    // yeni açılan: kıvılcım
        if age >= 0 && age < 0.12 {
            let u = CGFloat(1 - age / 0.12)
            g.fill(sparkle(h.p, h.r * 3.4 * u, rot: gunNoise(h.seed, 20) * 6), with: .color(hex(0xFFE9A0, Double(u))))
            g.fill(ellipse(h.p.x, h.p.y, h.r * 1.2 * u, h.r * 1.2 * u), with: .color(.white.opacity(Double(u))))
        }
    }
}

// MARK: Silah, nişan, sekme

/// Silahı tutan el: yumruk (kabzayı kavrar)
let kGunGrip = PetGesture.fist
private var gunGripCache: [String: CGPoint] = [:]

/// Silahı tutan yumruğun ortası, karakterin penceresinde (sol alttan, y yukarı; pt). Her karakterin kolu başka yerde: karakteri
/// o el hareketiyle bir kez görünmeden çizip yumruğu ölçer (önbellek: karakter, yan, el yüksekliği, boyut). `p` el hareketinin
/// ilerleyişi (0 … 0.16 kalkar)
@MainActor
func gunGrip(_ kind: CharKind, side: CGFloat, p: CGFloat) -> CGPoint {
    let q = (min(0.16, max(0, p)) / 0.04).rounded() * 0.04
    let key = "\(kind.rawValue)|\(side)|\(q)|\(gSize)"
    if let c = gunGripCache[key] { return c }
    let win = winSize()
    let s = PetState()
    s.charOverride = kind
    s.noGlow = true
    s.facing = side
    s.gesture = kGunGrip; s.gestureSide = side; s.gestureP = q
    let rec = HandRecorder(draws: false)
    var base = CGAffineTransform.identity
    let view = Canvas { g, _ in
        base = g.transform
        var g = g
        rec.record { drawCharacter(&g, size: win, t: 1, s: s) }
    }.frame(width: win.width, height: win.height)
    let r = ImageRenderer(content: view)
    r.scale = 1
    _ = r.cgImage
    let inv = base.inverted()
    let fists = rec.hands.filter { $0.kind == kGunGrip }.map { CGPoint.zero.applying($0.transform.concatenating(inv)) }
    let c = fists.max { $0.x * side < $1.x * side }.map { pt($0.x, win.height - $0.y) }
        ?? pt(win.width / 2 + side * 230 * kScale * gSize, kFootPad + svgHeight(380))
    gunGripCache[key] = c
    return c
}

/// Namlunun yönü: elden hedefe (derece, y aşağı; drawVisitProp'un dönüşü)
func gunAim(from hand: CGPoint, to target: CGPoint) -> CGFloat {
    atan2(hand.y - target.y, target.x - hand.x) * 180 / .pi
}

/// Silah sola dönükken ters çevrilir (şarjör altta kalsın); çizim ve namlu ucu aynı kuralı kullanır
func gunFlipped(_ rot: CGFloat) -> Bool { cos(rot * .pi / 180) < 0 }

/// Namlunun ucu (ekran, y yukarı): silah elde (`hand`), `rot` yönünde
func gunMuzzle(hand: CGPoint, rot: CGFloat, k: CGFloat) -> CGPoint {
    let a = rot * .pi / 180
    let lx = kGunMuzzle.x * kGunScale, ly = (gunFlipped(rot) ? -kGunMuzzle.y : kGunMuzzle.y) * kGunScale
    return CGPoint(x: hand.x + (lx * cos(a) - ly * sin(a)) * k, y: hand.y - (lx * sin(a) + ly * cos(a)) * k)
}

/// Mermi ya da lazer darbesinin ev sahibine verdiği hız (pt/sn, y yukarı; `k` karakter boyu). Yerdeyse havaya kaldırır; havadaysa
/// biraz daha yükseltip `away` yana iter. Serideki `n`. darbe zayıflar (12 mermilik seri ev sahibini iki boyu kadar uçurur,
/// sonsuza dek havada tutmaz), yan hız sınırlı (ekranın öbür ucuna gitmesin)
func knockVelocity(vx: CGFloat, vy: CGFloat, airborne: Bool, away: CGFloat, n: Int, k: CGFloat) -> CGVector {
    guard airborne else { return CGVector(dx: away * 220 * k, dy: 760 * k) }
    let fade = max(0.3, 1 - 0.08 * CGFloat(n))
    return CGVector(dx: max(-450 * k, min(450 * k, vx + away * 40 * k * fade)), dy: max(vy * 0.3, 0) + 420 * k * fade)
}

/// Ev sahibinden seken merminin hızı (pt/sn, y yukarı): geliş yönünün değdiği yerdeki yansıması ile gövdenin dışı arası,
/// `random` (0 … 1) ±40° saçar, yukarı eğilimli. Hep gövdenin dışına doğru
func ricochetVelocity(impact: CGPoint, center: CGPoint, from muzzle: CGPoint, random: () -> CGFloat) -> CGVector {
    func unit(_ v: CGVector) -> CGVector { let l = max(1e-6, hypot(v.dx, v.dy)); return CGVector(dx: v.dx / l, dy: v.dy / l) }
    let away = CGVector(dx: impact.x - center.x, dy: impact.y - center.y)
    let n = hypot(away.dx, away.dy) < 1 ? unit(CGVector(dx: muzzle.x - impact.x, dy: muzzle.y - impact.y)) : unit(away)
    let d = unit(CGVector(dx: impact.x - muzzle.x, dy: impact.y - muzzle.y))
    let dot = d.dx * n.dx + d.dy * n.dy
    let refl = CGVector(dx: d.dx - 2 * dot * n.dx, dy: d.dy - 2 * dot * n.dy)
    var dir = unit(CGVector(dx: refl.dx * 0.6 + n.dx * 0.4, dy: refl.dy * 0.6 + n.dy * 0.4 + 0.35))
    let a = (random() - 0.5) * 80 * .pi / 180
    dir = CGVector(dx: dir.dx * cos(a) - dir.dy * sin(a), dy: dir.dx * sin(a) + dir.dy * cos(a))
    if dir.dx * n.dx + dir.dy * n.dy < 0.2 { dir = unit(CGVector(dx: dir.dx + n.dx, dy: dir.dy + n.dy)) }
    let speed = 520 + 360 * random()
    return CGVector(dx: dir.dx * speed, dy: dir.dy * speed)
}

/// Misafirin makineliyle yazdığı yazı: şekli, yeri, yazmanın başladığı an ve yazıya sıkılan mermi
struct GuestGun {
    let glyphs: BulletGlyphs
    let origin: CGPoint
    let write: Double
    var start: CFTimeInterval?
    var fired = 0
    /// Panelin içindeki nokta (sol üstten, y aşağı) ekranda
    func screenPoint(_ p: CGPoint) -> CGPoint { CGPoint(x: origin.x + p.x, y: origin.y + glyphs.size.height - p.y) }
}

/// Makinelinin ev sahibine ateşi: bu turda sıkılan, havadaki mermiler, geri tepme
struct GunFire {
    var round = -1                                      // baskında tur (her tur sayaç baştan)
    var shots = 0
    var hits = 0                                        // ev sahibine değen (uçurma her darbede zayıflar)
    var flying: [(at: CFTimeInterval, p: CGPoint, from: CGPoint)] = []   // değeceği an, gövdedeki SVG noktası, çıktığı namlu
    var kick: CGFloat = 0                               // geri tepme ve namlu alevi (her atışta 1, söner)
}

// MARK: Çizimler (ortak nesneler: VisitProp.Kind .gun, .bullet, .casing)

/// Çizgi film makinelisi: tahta dipçik ve kabza, gri gövde, delikli namlu kılıfı, tambur şarjör. El kabzada (0, 0), namlu +x;
/// `open` namlu alevi (0 … 1)
func paintGunProp(_ g: GraphicsContext, _ pr: VisitProp) {
    var g = g
    g.scaleBy(x: kGunScale, y: gunFlipped(pr.rot) ? -kGunScale : kGunScale)
    let wood = GraphicsContext.Shading.linearGradient(Gradient(colors: [hex(0xB8753C), hex(0x7A4320)]), startPoint: pt(0, -10), endPoint: pt(0, 12))
    let metal = GraphicsContext.Shading.linearGradient(Gradient(colors: [hex(0x6A7386), hex(0x2B3039)]), startPoint: pt(0, -12), endPoint: pt(0, 1))
    let edge = GraphicsContext.Shading.color(hex(0x1A1D24))
    var stock = Path()                                                       // dipçik
    stock.move(to: pt(-12, -9)); stock.addLine(to: pt(-31, -7)); stock.addQuadCurve(to: pt(-31, 4), control: pt(-34, -2))
    stock.addLine(to: pt(-12, -1)); stock.closeSubpath()
    g.fill(stock, with: wood); g.stroke(stock, with: edge, lineWidth: 1.2)
    let grip = Path(roundedRect: CGRect(x: -5, y: -3, width: 8, height: 15), cornerRadius: 3)   // kabza (el burada)
    g.fill(grip, with: wood); g.stroke(grip, with: edge, lineWidth: 1.2)
    let drum = ellipse(13, 7, 8.5, 8.5)                                      // tambur şarjör
    g.fill(drum, with: .radialGradient(Gradient(colors: [hex(0x5A6274), hex(0x1E2128)]), center: pt(10, 4), startRadius: 1, endRadius: 11))
    g.stroke(drum, with: edge, lineWidth: 1.2)
    g.stroke(ellipse(13, 7, 4, 4), with: .color(hex(0x8A93A6, 0.6)), lineWidth: 1)
    var guardP = Path()                                                      // tetik korkuluğu ve tetik
    guardP.move(to: pt(2, 0)); guardP.addQuadCurve(to: pt(-1, 6), control: pt(5, 6))
    g.stroke(guardP, with: edge, lineWidth: 1.4)
    let shroud = Path(roundedRect: CGRect(x: 26, y: -9, width: 20, height: 7), cornerRadius: 2)   // delikli namlu kılıfı
    g.fill(shroud, with: metal); g.stroke(shroud, with: edge, lineWidth: 1.2)
    for i in 0..<3 { g.fill(ellipse(31 + CGFloat(i) * 5, -5.5, 1.4, 1.4), with: edge) }
    let barrel = Path(roundedRect: CGRect(x: 45, y: -7.5, width: 8, height: 5), cornerRadius: 1.5)
    g.fill(barrel, with: metal); g.stroke(barrel, with: edge, lineWidth: 1.2)
    let body = Path(roundedRect: CGRect(x: -14, y: -11, width: 42, height: 11), cornerRadius: 3.5)   // gövde
    g.fill(body, with: metal); g.stroke(body, with: edge, lineWidth: 1.4)
    g.fill(Path(roundedRect: CGRect(x: -10, y: -9.5, width: 34, height: 2.2), cornerRadius: 1.1), with: .color(.white.opacity(0.28)))
    g.fill(Path(roundedRect: CGRect(x: 19, y: -14.5, width: 3, height: 4), cornerRadius: 1), with: edge)      // arpacık
    g.fill(Path(roundedRect: CGRect(x: -6, y: -13.5, width: 5, height: 3), cornerRadius: 1), with: edge)      // gez
    guard pr.open > 0.05 else { return }
    let m = kGunMuzzle, f = pr.open                                         // namlu alevi
    var flame = g
    flame.translateBy(x: m.x + 6 * f, y: m.y)
    flame.fill(sparkle(.zero, 13 * f, rot: 0), with: .color(hex(0xFF8A3D, Double(f))))
    flame.fill(sparkle(.zero, 8 * f, rot: 0.4), with: .color(hex(0xFFE36B, Double(f))))
    flame.fill(ellipse(0, 0, 3.4 * f, 3.4 * f), with: .color(.white.opacity(Double(f))))
}

/// Seken mermi: pirinç gövde, bakır uç (dönerek uçar)
func paintBulletProp(_ g: GraphicsContext, _ pr: VisitProp) {
    g.fill(Path(roundedRect: CGRect(x: -4.5, y: -2, width: 6, height: 4), cornerRadius: 0.8), with: .color(hex(0xD9A441)))
    g.fill(ellipse(2, 0, 3, 2), with: .color(hex(0xC0703A)))
    g.fill(Path(CGRect(x: -4, y: -1.6, width: 5, height: 0.9)), with: .color(.white.opacity(0.45)))
}

/// Boş kovan: kısa pirinç silindir, koyu ağız
func paintCasingProp(_ g: GraphicsContext, _ pr: VisitProp) {
    g.fill(Path(roundedRect: CGRect(x: -3.2, y: -1.7, width: 6.4, height: 3.4), cornerRadius: 0.7), with: .color(hex(0xE0B04E)))
    g.fill(Path(CGRect(x: 2.4, y: -1.7, width: 0.8, height: 3.4)), with: .color(hex(0x8A6420)))
    g.fill(Path(CGRect(x: -2.8, y: -1.3, width: 4.6, height: 0.8)), with: .color(.white.opacity(0.5)))
}
