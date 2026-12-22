import SwiftUI

// MARK: - Üzgün hareketler: "Ağla" karşı ekranın altını gözyaşıyla doldurur, "Yavru bakış"ta kocaman dolu gözlerle bakarken ekrandan yağmur süzülür
//
// Duruşlar, su ve camdaki yağmur yalnız geçen süreye bakan saf fonksiyonlardır: uygulama, izleyen, önizleme ve test aynı şeyi çizer.
// Koreografi ve ev sahibinin tepkisi PetController+Sad.swift'te.

/// Gözyaşı ve su renkleri
enum Tear {
    static let light: UInt32 = 0xD9EEFF, body: UInt32 = 0x8FC7FA, deep: UInt32 = 0x4F93E0
    static let ink: UInt32 = 0x2B1740                                      // göz kenarı, kirpik, burun, ağız (siyah değil, koyu erik)
}

// MARK: Ağla: zaman çizelgesi (sn, hareketin başından)

let kCryTime = 8.4
let kCryWail = 0.9                        // gözyaşı fışkırmaya başlar
let kCryFall = 2.2                        // sırtüstü düşer
let kCryCalm = 6.1                        // susar, su çekilmeye başlar
let kCryUp = 6.9                          // ayağa kalkar
/// Sırtüstü yatarken gövdenin dönüşü (derece): tam 90 değil, iki göz üst üste binmesin
let kCryLie: CGFloat = 76
/// Suyun ayaktan yüksekliği (1× pt): bele kadar
let kCryDepth: CGFloat = 32

/// Suyun doluluğu 0 … 1: ağlamayla dolar, susunca çekilir
func floodLevel(_ at: Double) -> CGFloat {
    smooth01(CGFloat((at - kCryWail - 0.2) / 3.3)) * (1 - smooth01(CGFloat((at - kCryCalm - 0.1) / 1.1)))
}
/// Yağan gözyaşlarının sıklığı 0 … 1
func floodRain(_ at: Double) -> CGFloat {
    smooth01(CGFloat((at - 1.3) / 1.1)) * (1 - smooth01(CGFloat((at - kCryCalm + 0.7) / 0.6)))
}

/// Ağlayan misafirin bir anı. `lying`: 0 ayakta … 1 sırtüstü
struct CryPose { var sad: CGFloat, cry: CGFloat, lying: CGFloat, mouth: CGFloat }
func cryPose(_ at: Double) -> CryPose {
    let fall = CGFloat(min(1, max(0, (at - kCryFall) / 0.42)))
    let after = CGFloat(min(1, max(0, (at - kCryFall - 0.42) / 0.36)))
    let down = fall * fall - 0.07 * sin(after * .pi)                      // hızlanarak düşer, bir kez seker
    let up = smooth01(CGFloat((at - kCryUp) / 0.5))
    let cry = smooth01(CGFloat((at - kCryWail) / 0.35)) * (1 - smooth01(CGFloat((at - kCryCalm + 0.2) / 0.7)))
    let sad = smooth01(CGFloat(at / 0.45)) * (1 - smooth01(CGFloat((at - kCryTime + 0.7) / 0.5)))
    return CryPose(sad: sad, cry: cry, lying: down * (1 - up), mouth: kSadMouth + (1.32 - kSadMouth) * cry)
}

/// Ağlayan misafirin çizim durumu; `dir`: geldiği yan (başı ev sahibinden uzağa düşer)
func setCry(_ gs: PetState, at: Double, dir: CGFloat) {
    let p = cryPose(at)
    gs.sad = p.sad
    gs.cry = p.cry
    gs.spin = dir * kCryLie * p.lying
    gs.tilt = CGFloat(sin(at * 2.1)) * 4 * floodLevel(at) * p.lying           // suyun üstünde sallanır
    gs.look = p.lying > 0.5 ? CGPoint(x: 0, y: -0.5) : CGPoint(x: -dir * 0.6, y: 0.15)
}

/// Ekranın altını dolduran gözyaşı (ekran koordinatı, y yukarı). `age`: ağlamanın başından beri
struct TearFlood: Codable, Equatable {
    var age: Double
    var bottom: CGFloat                   // ekranın altı
    var floor: CGFloat                    // ayakların bastığı yer
    var depth: CGFloat                    // dolunca ayaktan yüksekliği

    /// Dalgasız su yüzü. Boşken ekranın biraz altında, dalgası da görünmez
    var still: CGFloat {
        let empty = bottom - 20
        return empty + (floor + depth - empty) * floodLevel(age)
    }
    /// Su yüzü: `x`'teki dalgasıyla. `back`: karakterlerin arkasındaki dalga, başka fazda ve biraz yüksekte
    func surface(_ x: CGFloat, back: Bool = false) -> CGFloat {
        let a = CGFloat(age), amp = min(1, floodLevel(age) * 4) * max(0.15, depth / kCryDepth)
        let w = back ? 3.4 * sin(x * 0.018 - a * 1.9 + 2) + 2 * sin(x * 0.041 + a * 2.6) + 7
                     : 3.2 * sin(x * 0.021 + a * 2.3) + 1.9 * sin(x * 0.047 - a * 3.1 + 1.3)
        return still + amp * w
    }
    /// Sırtüstü yatanı suyun üstünde tutan kalkış (pt): gövdenin ortası su yüzünden 24 pt (× boyut) yukarıda
    func lift(_ x: CGFloat, lying: CGFloat, k: CGFloat) -> CGFloat {
        lying * max(0, surface(x) - floor - (50 - 24) * k)
    }
}

// MARK: Yavru bakış: zaman çizelgesi

let kPuppyTime = 6.7
let kGlassStart = 0.5                     // gözler büyürken cama ilk damlalar düşer
let kGlassLife = 6.0

/// Üzgünken ağız: küçülür, sırıtan karakterde bile gülmez
let kSadMouth: CGFloat = 0.4

/// Yavru bakan misafirin çizim durumu; `face`: ev sahibinin yanı
func setPuppy(_ gs: PetState, at: Double, face: CGFloat) {
    gs.sad = smooth01(CGFloat(at / 0.45)) * (1 - smooth01(CGFloat((at - kPuppyTime + 0.7) / 0.5)))
    gs.look = CGPoint(x: face * 0.8, y: -0.1)
    gs.tilt = -face * 7 * gs.sad                                              // başını yana eğer
}
/// Ekranın camından süzülen yağmur. Her damlanın yeri ve hızı yalnız `age`'den ve ekranın boyundan çıkar
struct RainGlass: Codable, Equatable { var age: Double }

/// O an camdaki yağmur; daha başlamadıysa ya da dindiyse nil
func rainGlass(at: Double) -> RainGlass? {
    let age = at - kGlassStart
    return age >= 0 && age < kGlassLife ? RainGlass(age: age) : nil
}
/// Camın görünürlüğü 0 … 1: usulca belirir, sonunda kuruyup silinir
func glassFade(_ age: Double) -> CGFloat {
    smooth01(CGFloat(age / 0.4)) * (1 - smooth01(CGFloat((age - kGlassLife + 1.3) / 1.3)))
}

/// Camda süzülen bir damla (katman koordinatı, y aşağı). `top`: cama düştüğü yer, `fall`: oradan beri süzüldüğü yol
struct GlassDrop {
    var i: Int, x: CGFloat, top: CGFloat, fall: CGFloat, r: CGFloat
    var y: CGFloat { top + fall }
    /// İzin geçtiği yer: damla hafifçe kıvrılarak iner, yolu yalnız yüksekliğe bağlıdır (iz damlanın geçtiği yerde kalır)
    func path(_ y: CGFloat) -> CGFloat {
        x + 5 * sin(y * 0.019 + 6 * seeded(i + 71)) + 2.2 * sin(y * 0.053 + 6 * seeded(i + 97))
    }
}
/// Ekrana göre süzülen damla sayısı
func glassDropCount(_ size: CGSize) -> Int { max(12, min(90, Int(size.width * size.height / 21_000))) }
/// `i`. damla; cama daha düşmediyse ya da izi bile ekrandan çıktıysa nil
func glassDrop(_ i: Int, of n: Int, age: Double, size: CGSize) -> GlassDrop? {
    let e = CGFloat(age) - 3.4 * seeded(i + 11)
    guard e > 0 else { return nil }
    let big = seeded(i + 211), r = 4.2 + 7.5 * big * big * big                   // çoğu ince, birkaçı iri ve hızlı
    let u = max(0, e - 0.35 - 0.5 * seeded(i + 307)), v = 20 + 21 * r        // önce tutunur, sonra ağırlaşıp kayar
    let w = 2 + 2 * seeded(i + 401), ph = 6 * seeded(i + 503)
    let fall = v * (u - 0.85 * (sin(w * u + ph) - sin(ph)) / w)              // dura kalka iner, hiç geri çıkmaz
    let d = GlassDrop(i: i, x: (CGFloat(i) + 0.1 + 0.8 * seeded(i + 601)) * size.width / CGFloat(n), top: size.height * (0.82 * seeded(i + 701) - 0.06),
                      fall: fall, r: r * smooth01(e / 0.4))
    return d.y < size.height + kGlassTrail ? d : nil
}
/// Damlanın arkasında kalan ıslak izin boyu (pt)
let kGlassTrail: CGFloat = 220

// MARK: - Çizim: damla ve göz

/// Gözyaşı damlası: ucu yukarıda, `r` alttaki yuvarlağın yarıçapı
func tearShape(_ c: CGPoint, _ r: CGFloat) -> Path {
    var p = Path()
    p.move(to: pt(c.x, c.y - r * 1.9))
    p.addCurve(to: pt(c.x + r, c.y), control1: pt(c.x + r * 0.22, c.y - r * 1.15), control2: pt(c.x + r, c.y - r * 0.7))
    p.addArc(center: c, radius: r, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
    p.addCurve(to: pt(c.x, c.y - r * 1.9), control1: pt(c.x - r, c.y - r * 0.7), control2: pt(c.x - r * 0.22, c.y - r * 1.15))
    p.closeSubpath()
    return p
}

func drawTear(_ g: GraphicsContext, _ c: CGPoint, _ r: CGFloat, alpha: Double = 1) {
    var g = g
    g.opacity *= alpha
    let drop = tearShape(c, r)
    g.fill(drop, with: grad(drop, [(0, Tear.light), (0.55, Tear.body), (1, Tear.deep)]))
    g.fill(ellipse(c.x - r * 0.36, c.y - r * 0.1, r * 0.22, r * 0.38, rot: 14), with: .color(.white.opacity(0.92)))
    g.fill(ellipse(c.x + r * 0.3, c.y + r * 0.46, r * 0.24, r * 0.12, rot: -30), with: .color(.white.opacity(0.45)))
}

/// Kocaman, ıslak, parlak göz (karakterin yüzünde, SVG). `side`: -1 sol, 1 sağ göz (dış köşe o yanda); `wet`: alt kapakta biriken yaş
func drawGlossyEye(_ g: GraphicsContext, _ c: CGPoint, _ rx: CGFloat, _ ry: CGFloat, side: CGFloat, look: CGPoint, t: Double, wet: CGFloat) {
    let ink = GraphicsContext.Shading.color(hex(Tear.ink))
    g.fill(ellipse(c.x, c.y, rx * 1.07, ry * 1.06), with: ink)
    var eg = g
    let white = ellipse(c.x, c.y, rx, ry)
    eg.fill(white, with: grad(white, [(0, 0xC9D6EE), (0.4, 0xFFFFFF), (1, 0xF1F8FF)]))
    eg.clip(to: white)
    // iri göz bebeği: koyu üst, aşağıda ışığı toplayan mavi-mor
    let shine = CGFloat(sin(t * 8.5)), shine2 = CGFloat(sin(t * 12.3 + 1))
    let i = pt(c.x + look.x * rx * 0.13, c.y + ry * 0.03 + look.y * ry * 0.1)
    let iris = ellipse(i.x, i.y, rx * 0.89, ry * 0.91)
    eg.fill(iris, with: grad(iris, [(0, 0x140A26), (0.42, 0x2C1A57), (0.72, 0x5A49BE), (1, 0xA6DDFF)]))
    eg.fill(ellipse(i.x, i.y - ry * 0.1, rx * 0.6, ry * 0.6), with: .color(hex(0x0E0619, 0.88)))
    for k in 0..<5 {                                                       // alttaki ışık huzmeleri
        let a = CGFloat(k - 2) * 0.34
        eg.stroke(line(i.x + sin(a) * rx * 0.52, i.y + cos(a) * ry * 0.52, i.x + sin(a) * rx * 0.76, i.y + cos(a) * ry * 0.78),
                  with: .color(hex(0xCDEBFF, 0.4)), style: StrokeStyle(lineWidth: rx * 0.07, lineCap: .round))
    }
    // titreyen parıltılar
    eg.fill(ellipse(i.x - rx * 0.3 + shine * rx * 0.018, i.y - ry * 0.38, rx * 0.3 * (1 + 0.05 * shine2), ry * 0.28 * (1 + 0.04 * shine), rot: -20),
            with: .color(.white))
    eg.fill(ellipse(i.x + rx * 0.36, i.y + ry * 0.16 - shine * ry * 0.018, rx * 0.15 * (1 - 0.08 * shine2), ry * 0.14 * (1 - 0.08 * shine)),
            with: .color(.white.opacity(0.95)))
    eg.fill(ellipse(i.x + rx * 0.2, i.y - ry * 0.5, rx * 0.07, ry * 0.065), with: .color(.white.opacity(0.9)))
    eg.fill(ellipse(i.x - rx * 0.46, i.y + ry * 0.24, rx * 0.06, ry * 0.055), with: .color(.white.opacity(0.7)))
    if wet > 0.01 {                                                        // alt kapakta biriken yaş
        let y = c.y + ry * (1.02 - 0.46 * wet)
        var pool = Path()
        pool.move(to: pt(c.x - rx * 1.05, y - ry * 0.12 + shine * ry * 0.02))
        pool.addCurve(to: pt(c.x + rx * 1.05, y - ry * 0.12 - shine * ry * 0.02),
                      control1: pt(c.x - rx * 0.4, y + ry * (0.12 + 0.03 * shine2)), control2: pt(c.x + rx * 0.4, y + ry * (0.12 - 0.03 * shine2)))
        var body = pool
        body.addLine(to: pt(c.x + rx * 1.05, c.y + ry * 1.1)); body.addLine(to: pt(c.x - rx * 1.05, c.y + ry * 1.1)); body.closeSubpath()
        eg.fill(body, with: .color(hex(0xB5E0FF, 0.72)))
        eg.stroke(pool, with: .color(.white.opacity(0.95)), style: StrokeStyle(lineWidth: rx * 0.055, lineCap: .round))
    }
    // üst kenar kalın; dış köşede kısa kirpikler
    var top = Path()
    top.addArc(center: .zero, radius: 1, startAngle: .degrees(198), endAngle: .degrees(342), clockwise: false)
    g.stroke(top.applying(CGAffineTransform(a: rx * 1.04, b: 0, c: 0, d: ry * 1.03, tx: c.x, ty: c.y)), with: ink,
             style: StrokeStyle(lineWidth: rx * 0.13, lineCap: .round))
    let corner = pt(c.x + side * rx, c.y - ry * 0.3)
    for (dx, dy) in [(0.26, -0.2), (0.2, -0.38)] as [(CGFloat, CGFloat)] {
        g.stroke(line(corner.x, corner.y, corner.x + side * rx * dx, corner.y + ry * dy), with: ink,
                 style: StrokeStyle(lineWidth: rx * 0.085, lineCap: .round))
    }
}

/// Üzgün kaş: iç ucu yukarıda
func drawSadBrow(_ g: GraphicsContext, eye c: CGPoint, _ rx: CGFloat, _ ry: CGFloat, side: CGFloat, lift: CGFloat, color: UInt32) {
    var b = Path()
    b.move(to: pt(c.x - side * rx * 0.6, c.y - ry * (1.52 + lift)))
    b.addQuadCurve(to: pt(c.x + side * rx * 0.8, c.y - ry * 1.14), control: pt(c.x + side * rx * 0.02, c.y - ry * (1.34 + lift * 0.4)))
    g.stroke(b, with: .color(hex(color)), style: StrokeStyle(lineWidth: rx * 0.15, lineCap: .round))
}

// MARK: Karakterin yüzünde

/// Yüzde büyümüş gözlerin yeri ve boyu (SVG): göz çapalarından. Gözleri birbirine yakın karakterde dışa kayar, üst üste binmez
func sadEyes(_ cf: CharFX) -> (c: [CGPoint], rx: CGFloat, ry: CGFloat) {
    let e0 = cf.eyes[0], e1 = cf.eyes[1], span = e1.x - e0.x
    let rx = min(92, max(span * 0.44, (cf.steamX.1 - cf.steamX.0) / 2 * 0.42, 40)), half = max(span / 2, rx * 1.1)
    let mid = (e0.x + e1.x) / 2
    return ([pt(mid - half, e0.y), pt(mid + half, e1.y)], rx, rx * 1.12)
}

/// Üzgün yüz (`s.sad`): kocaman dolu gözler ve kalkık kaşlar karakterin gözlerinin üstünde; ağlamıyorsa yanaktan damla süzülür.
/// `g`: karakterin çizildiği bağlam (pencerenin sol üstü)
func drawSadFace(_ g: GraphicsContext, size: CGSize, t: Double, s: PetState) {
    guard s.sad > 0.01 else { return }
    let cf = charFX(s.charOverride ?? gChar)
    var g = g
    bodySpace(&g, size: size, t: t, s: s, headDY: s.headDY)
    g.opacity *= Double(min(1, s.sad * 5))
    let e = sadEyes(cf)
    let u = s.sad - 1, pop = 0.4 + 0.6 * (1 + 2.7 * u * u * u + 1.7 * u * u)   // hedefi biraz aşıp yerine oturur
    let ph = t.truncatingRemainder(dividingBy: 3.4)
    let blink = ph < 0.16 && s.sad > 0.95 ? max(0.1, abs(CGFloat(ph / 0.08) - 1)) : 1
    for (i, c) in e.c.enumerated() {
        let side: CGFloat = i == 0 ? -1 : 1
        var eg = g
        eg.scale(pop, pop * blink, around: c)
        drawGlossyEye(eg, c, e.rx, e.ry, side: side, look: s.look, t: t + Double(i) * 0.4, wet: s.sad)
        drawSadBrow(g, eye: c, e.rx * pop, e.ry * pop, side: side, lift: 0.1 + 0.04 * CGFloat(sin(t * 5)), color: mixHex(cf.hand.outline, Tear.ink, 0.45))
        if s.cry < 0.05 && s.sad > 0.9 {                                  // sırayla iki yanaktan süzülen damla
            let d = CGFloat((t * 0.55 + Double(i) * 0.5).truncatingRemainder(dividingBy: 1))
            let y = c.y + e.ry * (0.95 + 1.15 * d * d)
            drawTear(g, pt(c.x + side * e.rx * 0.3, y), e.rx * 0.2 * smooth01(d * 5), alpha: Double(1 - smooth01((d - 0.8) / 0.2)))
        }
    }
}

// MARK: Fışkıran gözyaşı

/// Karakterin gözünden (SVG) fışkıran yaşın havadaki yolu (ekran, y yukarı): gövdeyle döner, sonra yere ya da suya düşer
func tearJet(_ s: PetState, eye i: Int, flood: TearFlood?) -> [CGPoint] {
    let e = sadEyes(charFX(s.charOverride ?? gChar)), side: CGFloat = i == 0 ? -1 : 1, k = max(0.5, gSize)
    let deg = s.tilt + s.spin
    let pivot = pt(s.origin.x + s.slide + winSize().width / 2, s.origin.y + kFootPad + 50 * gSize)
    let from = spunPoint(petWorld(s, e.c[i].x + side * e.rx * 0.6, e.c[i].y + e.ry * 0.25 + s.headDY), pivot: pivot, deg: deg)
    let v = spunPoint(pt(side * 82 * k, 96 * k), pivot: .zero, deg: deg)
    var out = [from]
    for n in 1...40 {
        let u = CGFloat(n) * 0.03
        let p = pt(from.x + v.x * u, from.y + v.y * u - 230 * k * u * u)
        let ground = max(flood?.surface(p.x) ?? -.infinity, s.origin.y + kFootPad)
        if p.y <= ground { out.append(pt(p.x, ground)); break }
        out.append(p)
    }
    return out
}

/// İki gözden fışkıran yaş (`s.cry`): mavi şerit, içinde akan parlak çizgiler, düştüğü yerde halka ve sıçrayan damlalar
func drawTearJets(_ g: GraphicsContext, size: CGSize, t: Double, s: PetState, flood: TearFlood?, o: CGPoint) {
    guard s.cry > 0.02 else { return }
    let k = max(0.5, gSize)
    for i in 0..<2 {
        let pts = tearJet(s, eye: i, flood: flood).map { pt($0.x - o.x, size.height - ($0.y - o.y)) }
        guard pts.count > 1, let end = pts.last else { continue }
        var p = Path()
        p.addLines(pts)
        p = p.trimmedPath(from: 0, to: s.cry)
        let w = (6.5 + 0.8 * CGFloat(sin(t * 17 + Double(i)))) * k * (0.5 + 0.5 * s.cry)
        g.stroke(p, with: .color(hex(Tear.deep, 0.55)), style: StrokeStyle(lineWidth: w + 2.4 * k, lineCap: .round, lineJoin: .round))
        g.stroke(p, with: .color(hex(Tear.body)), style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
        g.stroke(p, with: .color(hex(Tear.light)), style: StrokeStyle(lineWidth: w * 0.42, lineCap: .round, lineJoin: .round, dash: [13 * k, 9 * k],
                                                                      dashPhase: -CGFloat(t.truncatingRemainder(dividingBy: 60)) * 190 * k))
        guard s.cry > 0.9 else { continue }
        for n in 0..<2 {                                                  // suya düştüğü yer
            let e = CGFloat((t * 2.1 + Double(n) * 0.5).truncatingRemainder(dividingBy: 1))
            g.stroke(ellipse(end.x, end.y, (4 + 15 * e) * k, (1.4 + 4.4 * e) * k), with: .color(hex(Tear.light, Double(1 - e))), lineWidth: 1.6 * k)
        }
        for n in 0..<3 {
            let e = CGFloat((t * 2.6 + Double(n) * 0.37 + Double(i) * 0.2).truncatingRemainder(dividingBy: 1)), dx = (CGFloat(n) - 1) * 17
            g.fill(ellipse(end.x + dx * e * k, end.y - 44 * e * (1 - e) * k, 1.9 * k, 2.3 * k), with: .color(hex(Tear.light, Double(1 - e * 0.6))))
        }
    }
}

// MARK: Su ve yağmur

/// Suyun bir katı: `front` karakterlerin önünde (bele kadar içindeler), öbürü arkalarında
func drawFlood(_ g: GraphicsContext, _ f: TearFlood, size: CGSize, o: CGPoint, front: Bool) {
    guard floodLevel(f.age) > 0.001 else { return }
    func y(_ x: CGFloat) -> CGFloat { size.height - (f.surface(x + o.x, back: !front) - o.y) }
    var crest = Path()
    var x: CGFloat = -8
    crest.move(to: pt(x, y(x)))
    while x < size.width + 8 { x += 8; crest.addLine(to: pt(x, y(x))) }
    var body = crest
    body.addLine(to: pt(x, size.height + 10)); body.addLine(to: pt(-8, size.height + 10)); body.closeSubpath()
    let top = size.height - (f.still - o.y) - 8
    let colors = front ? [hex(0x7DB9F5, 0.5), hex(0x4A8BDB, 0.62), hex(0x2B62B4, 0.74)] : [hex(0x8CC3F7, 0.42), hex(0x4F8FDD, 0.42)]
    g.fill(body, with: .linearGradient(Gradient(colors: colors), startPoint: pt(0, top), endPoint: pt(0, max(top + 30, size.height))))
    guard front else {
        g.stroke(crest, with: .color(hex(0xC7E3FF, 0.6)), lineWidth: 1.6)
        return
    }
    g.stroke(crest, with: .color(hex(0x3F7FD0, 0.35)), style: StrokeStyle(lineWidth: 7, lineCap: .round))
    g.stroke(crest, with: .color(hex(0xEAF6FF, 0.95)), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
    // suyun içinde süzülen kısa parıltı kavisleri
    let room = size.height - top
    for i in 0..<Int(size.width / 46) {
        let sx = (CGFloat(i) + seeded(i + 31)) * 46 + 14 * sin(CGFloat(f.age) * 0.8 + CGFloat(i)), dy = 15 + seeded(i + 77) * max(0, room - 26)
        guard dy < room - 6 else { continue }
        let l = 7 + 13 * seeded(i + 53), sy = y(sx) + dy
        var arc = Path()
        arc.move(to: pt(sx - l, sy)); arc.addQuadCurve(to: pt(sx + l, sy - 1), control: pt(sx, sy + l * 0.45))
        g.stroke(arc, with: .color(hex(0xDCEEFF, 0.32 + 0.3 * abs(sin(f.age * 1.3 + Double(i))))), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
    }
}

/// Bütün ekrana yağan gözyaşları; suya değen halka bırakır. Her damlanın yeri, hızı ve anı `age`'den çıkar
func drawTearRain(_ g: GraphicsContext, _ f: TearFlood, size: CGSize, o: CGPoint) {
    let n = min(140, Int(size.width / 12)), top: CGFloat = -40
    for i in 0..<n {
        let big = seeded(i + 11), r = 3.4 + 9 * big * big * big              // çoğu küçük, birkaçı iri ve hızlı
        let x = (CGFloat(i) + 0.1 + 0.8 * seeded(i + 200)) * size.width / CGFloat(n)
        let v = 460 + 40 * r
        let period = Double((size.height - top) / v) + 0.45 + 0.35 * Double(seeded(i + 400))
        let clock = f.age + period * Double(seeded(i + 600))
        let local = clock - (clock / period).rounded(.down) * period
        guard floodRain(f.age - local) > 0.06 + 0.9 * seeded(i + 800) else { continue }    // damla yağmur sürerken doğdu mu
        let water = min(size.height, size.height - (f.surface(x + o.x) - o.y)), y = top + v * CGFloat(local)
        if y < water {
            drawTear(g, pt(x, y), r, alpha: Double(0.62 + 0.38 * big))
        } else {
            let e = (CGFloat(local) - (water - top) / v) / 0.45
            guard e < 1, water < size.height - 2 else { continue }
            g.stroke(ellipse(x, water, r * (0.8 + 2.6 * e), r * (0.25 + 0.75 * e)), with: .color(hex(Tear.light, Double(1 - e))), lineWidth: 1.8)
            for d in [-1.0, 1.0] as [CGFloat] {
                g.fill(ellipse(x + d * r * 2 * e, water - r * 9 * e * (1 - e), r * 0.26, r * 0.32), with: .color(hex(Tear.light, Double(1 - e))))
            }
        }
    }
}

// MARK: Camdaki yağmur

/// Camdaki su damlası: altındakini ters gösteren mercek gibi üstü koyu, altı aydınlık; silik, her duvar kâğıdında seçilir.
/// `long`: süzülürken uzayan boyu
func drawGlassDrop(_ g: GraphicsContext, _ c: CGPoint, _ r: CGFloat, long: CGFloat = 1) {
    guard r > 2 else {                                                     // yüzlerce damlacık: bu boyda ayrıntı seçilmez, düz renk yeter
        g.fill(ellipse(c.x, c.y, r, r * 1.1), with: .color(hex(0x6E93BC, 0.36)))
        if r > 0.9 { g.fill(ellipse(c.x - r * 0.2, c.y + r * 0.3, r * 0.5, r * 0.45), with: .color(.white.opacity(0.5))) }
        return
    }
    var p = Path()
    p.move(to: pt(c.x, c.y - r * 1.25 * long))
    p.addCurve(to: pt(c.x + r, c.y + r * 0.1), control1: pt(c.x + r * 0.5, c.y - r * 1.2 * long), control2: pt(c.x + r, c.y - r * 0.6))
    p.addCurve(to: pt(c.x - r, c.y + r * 0.1), control1: pt(c.x + r, c.y + r * 1.35), control2: pt(c.x - r, c.y + r * 1.35))
    p.addCurve(to: pt(c.x, c.y - r * 1.25 * long), control1: pt(c.x - r, c.y - r * 0.6), control2: pt(c.x - r * 0.5, c.y - r * 1.2 * long))
    g.fill(p, with: .linearGradient(Gradient(colors: [hex(0x17304F, 0.34), hex(0x7FB0E2, 0.2), hex(0xF2F9FF, 0.5)]),
                                    startPoint: pt(c.x, c.y - r * 1.25 * long), endPoint: pt(c.x, c.y + r)))
    g.stroke(p, with: .color(hex(0x17304F, 0.26)), lineWidth: max(0.5, r * 0.1))
    g.fill(ellipse(c.x - r * 0.36, c.y - r * 0.34, r * 0.17, r * 0.32, rot: 18), with: .color(.white.opacity(0.85)))
    guard r > 3 else { return }
    var rim = Path()                                                       // alt kenarda toplanan ışık
    rim.addArc(center: pt(c.x, c.y + r * 0.08), radius: r * 0.76, startAngle: .degrees(20), endAngle: .degrees(125), clockwise: false)
    g.stroke(rim, with: .color(.white.opacity(0.6)), style: StrokeStyle(lineWidth: r * 0.15, lineCap: .round))
}

/// Camda duran ince damlacıklar, süzülen damlalar ve arkalarında bıraktıkları ıslak iz
func drawRainGlass(_ g: GraphicsContext, _ z: RainGlass, size: CGSize) {
    var g = g
    g.opacity *= Double(glassFade(z.age))
    // cama konup kalan damlacıklar: dağınık ızgarada, her biri kendi anında belirir
    let cell = max(64, (size.width * size.height / 300).squareRoot()), cols = Int(size.width / cell) + 1, rows = Int(size.height / cell) + 1
    for i in 0..<(cols * rows) where seeded(i + 907) > 0.3 {
        let e = CGFloat(z.age) - 3 * seeded(i + 1009)
        guard e > 0 else { continue }
        let c = pt((CGFloat(i % cols) + seeded(i + 1103)) * cell, (CGFloat(i / cols) + seeded(i + 1201)) * cell), s = seeded(i + 1301)
        drawGlassDrop(g, c, (0.9 + 3.6 * s * s * s) * smooth01(e / 0.25))
    }
    let n = glassDropCount(size)
    for i in 0..<n {
        guard let d = glassDrop(i, of: n, age: z.age, size: size) else { continue }
        let len = min(d.fall, kGlassTrail), long = 1 + 0.35 * smooth01(d.fall / 60), tip = d.y - d.r * 1.08 * long   // iz damlanın ucunda biter
        if len > 4 {                                                         // ıslak iz: yukarı doğru incelip silinir
            var l: [CGPoint] = [], r: [CGPoint] = []
            for k in 0...16 {
                let u = CGFloat(k) / 16, y = tip - len * (1 - u), x = d.path(y), w = d.r * (0.14 + 0.28 * u)
                l.append(pt(x - w, y)); r.append(pt(x + w, y))
            }
            var trail = Path()
            trail.addLines(l + r.reversed()); trail.closeSubpath()
            g.fill(trail, with: .linearGradient(Gradient(colors: [hex(0x9CC6F0, 0), hex(0x9CC6F0, 0.2)]), startPoint: pt(0, tip - len), endPoint: pt(0, tip)))
            var k = 1
            while true {                                                     // izde kalan damlacıklar: damla uzaklaştıkça kurur
                let y = d.top + (CGFloat(k) + 0.7 * seeded(i * 31 + k)) * 26, away = d.y - y
                guard away > d.r * 1.6 else { break }
                let dry = 1 - away / kGlassTrail
                if dry > 0 { drawGlassDrop(g, pt(d.path(y) + d.r * (seeded(i * 37 + k) - 0.5), y), d.r * (0.2 + 0.16 * seeded(i * 41 + k)) * smooth01(dry * 2)) }
                k += 1
            }
        }
        drawGlassDrop(g, pt(d.path(d.y), d.y), d.r, long: long)
    }
}
