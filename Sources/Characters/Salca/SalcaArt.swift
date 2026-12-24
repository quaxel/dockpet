import SwiftUI

// MARK: - Salca

// Salça: gözünde siyah kedi gözü gözlük, başında domates sapı, kolunda domates çanta, elinde buzlu kahve; asık suratlı, havalı, pofuduk ördek yavrusu.
// Uyarlama: oranlar, tereyağı sarısı pelüş tüy, siyah gözlük, asık gaga, domates çanta ve pembe poşetli soygun kılığı kullanıcının verdiği referans görsellerden (art bible §1).
// Tuhaflıklar: Buzlu kahve (5,0 sn; %20 pipet gagada, %20-62 yudumlar, %80 bardak iner), Havalı bakış (4,4 sn; %26-34 gözlüğü indirir,
// %44-54 göz kırpar, %62-70 geri iter, %72-86 parıltı), Soygun provası (6,0 sn; %16 kılık tamam, %42, %52, %62 tabanca teper, %88-98 toplanır).
enum SalcaArt {
    // Palet
    static let furLight: UInt32 = 0xFFEBB0, fur: UInt32 = 0xFBD274, furLow: UInt32 = 0xF0B04A, furEdge: UInt32 = 0xD9973A
    static let sun: UInt32 = 0xFFF6D6, fringe: UInt32 = 0xF6BE5E, warmShade: UInt32 = 0xD98E2E, deep: UInt32 = 0x9A5A0A, glow: UInt32 = 0xFFA800
    static let beakTop: UInt32 = 0xFFA63C, beakLow: UInt32 = 0xF07F1E, beakEdge: UInt32 = 0xC25A12, beakLine: UInt32 = 0xB9500F, lipTop: UInt32 = 0xE8741A, lipLow: UInt32 = 0xD8641A
    static let footTop: UInt32 = 0xFFA040, footLow: UInt32 = 0xEE7A1E, footEdge: UInt32 = 0xC25A12
    static let gum: UInt32 = 0x8E1F2B, gumDeep: UInt32 = 0x4E0E18, tongue: UInt32 = 0xFF7D86
    static let blush: UInt32 = 0xFF7D86, fury: UInt32 = 0xFF3B30
    static let eyeBlack: UInt32 = 0x0C0A10, eyeTop: UInt32 = 0x1B1722, eyeGlow: UInt32 = 0x3C4A60, lash: UInt32 = 0x3A2416, browTone: UInt32 = 0x6E3F14
    static let frameBlack: UInt32 = 0x17151C, frameSheen: UInt32 = 0x5A5666, lensTop: UInt32 = 0x26222A, lensLow: UInt32 = 0x7E6A5E, lightArc: UInt32 = 0xFFF1D0
    static let leafTop: UInt32 = 0x8FAF4C, leafLow: UInt32 = 0x55752C, leafEdge: UInt32 = 0x3F5A20, leafCut: UInt32 = 0xC9DC94
    static let bagTop: UInt32 = 0xFF4A3C, bagLow: UInt32 = 0xC81E1E, bagEdge: UInt32 = 0x961A1A, handleRed: UInt32 = 0xD42A2C, gold: UInt32 = 0xF4BE45, goldEdge: UInt32 = 0xA96A12
    static let coffeeTop: UInt32 = 0x5A2E17, coffeeLow: UInt32 = 0x2A130A, coffeeAmber: UInt32 = 0xC07A3A
    static let cupGlass: UInt32 = 0xFBF4EC, cupEdge: UInt32 = 0xCBBFB5, lidEdge: UInt32 = 0xD9D2CC, iceCube: UInt32 = 0xF3DEC6
    static let plastic: UInt32 = 0xFF8DB8, plasticDeep: UInt32 = 0xE8558F, plasticRim: UInt32 = 0xFFB4D2
    static let foldPink: UInt32 = 0xC23A74, mauve: UInt32 = 0xA8628F, mauveEdge: UInt32 = 0x7C3F68
    static let candy: UInt32 = 0xFF9CC4, candyLow: UInt32 = 0xEE74A8, candyEdge: UInt32 = 0xCF4F88, heartDark: UInt32 = 0x2A0F1A, heartDarkTop: UInt32 = 0x4A2032
    static let toyLow: UInt32 = 0xE8699E, toyDeep: UInt32 = 0xC94A84, toyHole: UInt32 = 0x9E2B62

    /// Kapalı, düzgün bir çizginin boyunca n küçük tüy (bir kez hesaplanır, static let'lerde)
    static func fuzzy(_ p: Path, _ n: Int, _ amp: CGFloat) -> Path {
        let c = pt(p.boundingRect.midX, p.boundingRect.midY)
        let q: [CGPoint] = (0..<n).map { p.trimmedPath(from: 0, to: max(0.0005, CGFloat($0) / CGFloat(n))).currentPoint ?? c }
        var r = Path()
        r.move(to: q[0])
        for i in 0..<n {
            let a = q[i], b = q[(i + 1) % n]
            let uneven: CGFloat = CGFloat((i * 7) % 5) / 4
            let h: CGFloat = amp * (0.65 + 0.35 * uneven)
            let dx: CGFloat = b.x - a.x, dy: CGFloat = b.y - a.y
            let len: CGFloat = max(1, hypot(dx, dy))
            var nx: CGFloat = dy / len, ny: CGFloat = -dx / len
            let outward: CGFloat = (a.x - c.x) * nx + (a.y - c.y) * ny
            if outward < 0 { nx = -nx; ny = -ny }
            let tip = pt(a.x + dx * 0.7 + nx * h, a.y + dy * 0.7 + ny * h)
            let rise = pt(a.x + dx * 0.3 + nx * h * 0.9, a.y + dy * 0.3 + ny * h * 0.9)
            let fall = pt(a.x + dx * 0.92 + nx * h * 0.15, a.y + dy * 0.92 + ny * h * 0.15)
            r.addQuadCurve(to: tip, control: rise)
            r.addQuadCurve(to: b, control: fall)
        }
        r.closeSubpath()
        return r
    }

    // Gövde ve kafa. Çift parçalar sağda (x > 455) tanımlı, sol taraf x = 455'ten aynalanır.
    static let headBase = svgPath("M455 126 C572 126 652 212 660 322 C668 424 588 470 455 470 C322 470 242 424 250 322 C258 212 338 126 455 126 Z")
    static let bodyBase = svgPath("M455 418 C560 418 606 486 628 556 C648 612 652 640 648 668 C640 738 566 774 455 774 C344 774 270 738 262 668 C258 640 262 612 282 556 C304 486 350 418 455 418 Z")
    static let head = fuzzy(headBase, 92, 3.5)
    static let body = fuzzy(bodyBase, 84, 3.5)
    static let foot = svgPath("M505 752 C515 742 551 742 561 752 C574 758 586 764 586 775 C586 790 556 794 551 781 C549 792 517 792 515 781 C510 794 480 790 480 775 C480 764 492 758 505 752 Z")

    // Kanat uzayı: orijin omuz, kanat aşağı sarkar (+y); avuç ortası (0, armLength). Parmaklı elin bileği de budur: uç, avucun altında biter.
    static let armLength: CGFloat = 120
    static let wing = fuzzy(svgPath("M0 -44 C28 -44 44 -22 44 8 C44 50 40 84 28 112 C18 134 -18 134 -28 112 C-40 84 -44 50 -44 8 C-44 -22 -28 -44 0 -44 Z"), 30, 3)
    static let wingFur = svgPath("M-19 82 Q-14 97 -4 103 M8 80 Q12 94 21 98")

    // Domates sapı (tıklanan obje): kökü (455, 128), altı ince yaprak
    static let leafBack = svgPath("M449 124 C462 110 482 103 498 104 C506 104 511 102 515 97 C515 110 505 115 496 115 C482 116 472 124 461 137 Z")
    static let leafSide = svgPath("M450 122 C478 117 508 124 528 137 C540 143 549 138 555 121 C557 142 543 155 526 150 C504 140 478 135 450 138 Z")
    static let leafFront = svgPath("M460 125 C475 138 481 156 488 168 C494 178 502 181 513 179 C506 190 489 190 480 177 C472 162 462 148 449 136 Z")
    static let stalk = svgPath("M445 136 C446 124 447 114 450 104 C452 97 462 96 468 99 C474 102 473 108 470 114 C467 122 466 128 466 136 C462 142 449 142 445 136 Z")

    // Güneş gözlüğünün sağ çerçevesi ve camı (orijin cam ortası): yumuşak badem, dış ucu ortadan az yukarıda
    static let frame = svgPath("M-62 0 C-62 -27 -38 -43 -6 -43 C28 -43 56 -36 78 -26 C86 -22 86 -14 80 -9 C66 8 46 43 2 43 C-34 43 -62 27 -62 0 Z")
    static let lensHole = svgPath("M-51 0 C-51 -20 -32 -32 -6 -32 C24 -32 46 -27 66 -18 C56 -4 38 32 2 32 C-28 32 -51 20 -51 0 Z")
    static let frameRing: Path = { var ring = frame; ring.addPath(lensHole); return ring }()
    static let star = svgPath("M0 -46 C5 -12 12 -5 46 0 C12 5 5 12 0 46 C-5 12 -12 5 -46 0 C-12 -5 -5 -12 0 -46 Z")
    static let smirk = svgPath("M516 373 Q532 369 532 352")

    // Domates çanta: top (666, 662); uzun ince askılar kafanın altında kaybolur
    static let bagBall = ellipse(666, 662, 84, 84)
    static let bagSeam = svgPath("M617 604 Q584 664 623 728")
    static let bagLeaf = svgPath("M-8 0 C-12 14 -8 30 0 44 C8 30 12 14 8 0 Z")
    static let strapBack = svgPath("M716 594 C710 530 676 460 600 398")
    static let strapFront = svgPath("M604 608 C580 566 576 500 594 400")

    // Buzlu kahve (orijin bardağın ortası, y -75...75; pipetin ucu (14, -137))
    static let glassCup = svgPath("M-55 -62 L55 -62 C54 -20 48 40 43 64 C42 72 36 75 28 75 L-28 75 C-36 75 -42 72 -43 64 C-48 40 -54 -20 -55 -62 Z")

    // Soygun: poşet bone, buruşuk düğümler, kalp gözlük (kalp çerçevesiyle 118 x 106)
    static let bonnet = svgPath("M455 82 C592 82 670 196 674 322 C679 392 650 440 592 466 C580 473 564 475 561 465 C559 457 566 451 574 446 C612 424 627 386 627 340 C627 268 554 212 455 212 C356 212 283 268 283 340 C283 386 298 424 336 446 C344 451 351 457 349 465 C346 475 330 473 318 466 C260 440 231 392 236 322 C240 196 318 82 455 82 Z")
    static let bonnetRim = svgPath("M574 446 C612 424 627 386 627 340 C627 268 554 212 455 212 C356 212 283 268 283 340 C283 386 298 424 336 446")
    static let folds = svgPath("M602 172 Q562 168 526 192 M608 182 Q592 214 602 248 M620 186 Q642 236 644 306 M628 184 Q654 222 660 276")
    static let slivers = svgPath("M554 136 L580 142 L593 157 L574 151 Z M647 234 L659 260 L658 286 L650 262 Z M643 338 L648 372 L633 400 L637 368 Z M600 198 L614 213 L617 233 L604 220 Z M354 130 L328 141 L313 160 L334 151 Z M260 230 L250 258 L253 284 L261 258 Z M268 348 L265 382 L281 410 L277 378 Z M320 194 L302 210 L297 230 L311 217 Z")
    static let knotFan = svgPath("M-13 2 C-17 -24 -32 -44 -48 -66 L-44 -76 L-38 -64 L-30 -83 L-22 -67 L-13 -86 L-6 -69 L3 -81 L10 -66 L19 -85 L26 -67 L35 -78 L39 -62 L48 -70 C34 -46 18 -24 13 2 C6 6 -6 6 -13 2 Z")
    static let knotFolds = svgPath("M-9 -20 Q-17 -40 -32 -57 M-5 -22 Q-9 -42 -14 -62 M0 -24 Q2 -42 2 -61 M5 -22 Q12 -40 19 -60 M10 -20 Q19 -36 34 -55")
    static let heartLens = svgPath("M0 -17 C-7 -36 -41 -39 -41 -9 C-41 13 -15 27 0 39 C15 27 41 13 41 -9 C41 -39 7 -36 0 -17 Z")
    static let catTip = svgPath("M18 -48 C36 -49 48 -49 60 -52 C68 -54 72 -49 69 -42 C66 -30 62 -16 56 0 Z")
    static let windowPane = svgPath("M9 -22 L17 -25 L19 -8 L11 -5 Z M22 -26 L30 -24 L31 -12 L24 -9 Z")

    /// Oyuncak tabancanın namlu ucu (aim = +1, tam poz, SVG): kanat ucu (759.5, 490) + tabancada (114, -54)
    static let muzzle = pt(874, 436)

    // MARK: ortak boya yardımcıları

    /// Önce kenar, sonra dolgu: kenarın yalnız dış yarısı kalır, parça çıkartma gibi durmaz
    static func tone(_ c: GraphicsContext, _ shape: Path, _ top: UInt32, _ bottom: UInt32, rim: UInt32, _ alpha: Double = 1) {
        trim(c, shape, rim, alpha)
        c.fill(shape, with: grad(shape, [(0, top), (1, bottom)]))
    }

    static func trim(_ c: GraphicsContext, _ shape: Path, _ color: UInt32, _ alpha: Double = 1) {
        c.stroke(shape, with: .color(hex(color, alpha)), style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round))
    }

    /// İnce tüy kenarı: dışa doğru eriyen iki saçak, üstüne ince kenar; dolgudan önce çizilir
    static func furRim(_ c: GraphicsContext, _ shape: Path) {
        brush(c, shape, fringe, 0.22, 24)
        brush(c, shape, fringe, 0.30, 15)
        trim(c, shape, furEdge, 0.5)
    }

    static func furFill(_ c: GraphicsContext, _ shape: Path) {
        c.fill(shape, with: grad(shape, [(0, furLight), (0.48, fur), (1, furLow)]))
    }

    static func brush(_ c: GraphicsContext, _ strokes: Path, _ color: UInt32, _ alpha: Double, _ width: CGFloat = 8) {
        c.stroke(strokes, with: .color(hex(color, alpha)), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    /// Kenarı eriyen elips (ışık, allık, gölge): bulanıklık filtresi yerine radyal gradyan
    static func soft(_ c: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat,
                     _ color: UInt32, _ alpha: Double, core: CGFloat = 0.3) {
        var e = c
        e.translateBy(x: x, y: y)
        e.scaleBy(x: 1, y: ry / rx)
        let fade = Gradient(stops: [
            .init(color: hex(color, alpha), location: 0),
            .init(color: hex(color, alpha * 0.85), location: core),
            .init(color: hex(color, 0), location: 1)
        ])
        e.fill(ellipse(0, 0, rx, rx), with: .radialGradient(fade, center: pt(0, 0), startRadius: 0, endRadius: rx))
    }

    /// Pelüş hacim: ışık noktasından uzaklaştıkça koyulaşan kenar
    static func volume(_ c: GraphicsContext, _ shape: Path, _ color: UInt32, _ alpha: Double, at light: CGPoint, from r0: CGFloat, to r1: CGFloat) {
        let shade = Gradient(colors: [hex(color, 0), hex(color, alpha)])
        c.fill(shape, with: .radialGradient(shade, center: light, startRadius: r0, endRadius: r1))
    }

    // MARK: parçalar

    static func paintWing(_ c: GraphicsContext) {
        furRim(c, wing)
        furFill(c, wing)
        volume(c, wing, warmShade, 0.35, at: pt(-14, 6), from: 45, to: 150)
        soft(c, -12, -6, 26, 32, sun, 0.7)
        brush(c, wingFur, furEdge, 0.42)
    }

    static func paintCalyx(_ c: GraphicsContext) {
        for leaf in [leafBack, leafSide, leafFront] {
            for side in [-1, 1] as [CGFloat] {
                var half = c
                half.scale(side, 1, around: pt(455, 0))
                tone(half, leaf, leafTop, leafLow, rim: leafEdge)
            }
        }
        c.fill(ellipse(455, 131, 15, 9), with: .color(hex(0x7C9C40)))       // yaprak diplerinin birleştiği göbek
        tone(c, stalk, 0xA3C05C, 0x5E7F30, rim: leafEdge)
        c.fill(ellipse(462, 104, 7, 4.5, rot: 14), with: .color(hex(leafCut)))   // sapın kesik ucu
    }

    static func strap(_ c: GraphicsContext, _ loop: Path) {
        brush(c, loop, bagEdge, 1, 20)
        brush(c, loop, handleRed, 1, 12)
    }

    /// Çantanın kanadın arkasında kalan kısmı: arka askı ve domates top
    static func paintBagBack(_ c: GraphicsContext) {
        strap(c, strapBack)
        tone(c, bagBall, bagTop, bagLow, rim: bagEdge)
        volume(c, bagBall, 0x8E1212, 0.5, at: pt(646, 638), from: 46, to: 122)
        brush(c, bagSeam, bagEdge, 0.5)
        soft(c, 644, 676, 34, 40, 0xFFFFFF, 0.6, core: 0.2)
        soft(c, 729, 690, 15, 25, 0xFFB0A0, 0.4)
        var star = c
        star.translateBy(x: 682, y: 628)
        star.scaleBy(x: 1, y: 0.86)
        let turns: [CGFloat] = [0, 60, 120, 180, 240, 300]
        for turn in turns {
            var l = star
            l.rotate(by: .degrees(Double(turn + 12)))
            trim(l, bagLeaf, leafEdge)
        }
        for turn in turns {
            var l = star
            l.rotate(by: .degrees(Double(turn + 12)))
            l.fill(bagLeaf, with: grad(bagLeaf, [(0, leafTop), (1, 0x67883A)]))
        }
        star.fill(ellipse(0, 0, 9, 9), with: .color(hex(leafCut)))
    }

    /// Kanadın önünden geçen askı ve ucundaki altın halka
    static func paintBagFront(_ c: GraphicsContext) {
        strap(c, strapFront)
        c.stroke(ellipse(604, 608, 8, 8), with: .color(hex(goldEdge)), lineWidth: 13)
        c.stroke(ellipse(604, 608, 8, 8), with: .color(hex(gold)), lineWidth: 8)
    }

    static func paintStraw(_ c: GraphicsContext) {
        brush(c, line(-2, 40, 14, -137), frameBlack, 1, 14)
        brush(c, line(1, -84, 12, -136), frameSheen, 0.45)
    }

    /// Bardak, pipetsiz (pipet gaganın altına girebilsin diye ayrı: paintStraw önce çizilir)
    static func paintCup(_ c: GraphicsContext, level: CGFloat) {
        trim(c, glassCup, cupEdge)
        c.fill(glassCup, with: .color(hex(cupGlass, 0.45)))
        var inside = c
        inside.clip(to: glassCup)
        let top: CGFloat = 75 - 137 * min(1, max(0, level))
        let pool = Path(CGRect(x: -60, y: top, width: 120, height: 80 - top))
        inside.fill(pool, with: grad(pool, [(0, coffeeTop), (1, coffeeLow)]))
        var swirl = inside
        swirl.clip(to: pool)
        for (x, bend, alpha) in [(-31, 7, 0.36), (-10, -8, 0.28), (13, 8, 0.4), (32, -5, 0.26)] as [(CGFloat, CGFloat, Double)] {
            var streak = Path()
            streak.move(to: pt(x, top + 4))
            streak.addQuadCurve(to: pt(x * 0.8, 66), control: pt(x + bend, (top + 66) / 2))
            brush(swirl, streak, coffeeAmber, alpha, 11)
        }
        inside.fill(ellipse(0, top, 58, 8), with: .color(hex(0x8A5228)))
        let block = Path(roundedRect: CGRect(x: -16, y: -16, width: 32, height: 32), cornerRadius: 9)
        for (x, dy, turn) in [(-20, 3, -14), (19, 12, 17)] as [(CGFloat, CGFloat, CGFloat)] {
            var cube = inside
            cube.translateBy(x: x, y: top + dy)
            cube.rotate(by: .degrees(Double(turn)))
            cube.stroke(block, with: .color(hex(cupEdge, 0.3)), lineWidth: 8)
            cube.fill(block, with: .color(hex(iceCube, 0.55)))
        }
        brush(c, line(40, -44, 36, 16), 0xFFFFFF, 0.55)
        let lid = Path(roundedRect: CGRect(x: -64, y: -75, width: 128, height: 18), cornerRadius: 9)
        trim(c, lid, lidEdge)
        c.fill(lid, with: .color(.white.opacity(0.55)))
    }

    /// Sol kanadın bardağı saran üç küçük tüy parmağı (bardak uzayında)
    static func paintGrip(_ c: GraphicsContext) {
        for (x, y) in [(-49, 47), (-53, 28), (-54, 8)] as [(CGFloat, CGFloat)] {
            let finger = ellipse(x, y, 18, 11, rot: -8)
            tone(c, finger, furLight, fur, rim: furEdge, 0.65)
        }
    }

    /// Gözlük uzayından tek camın uzayı (dışa aynalı); tilt: öfkede içe yatma, derece
    static func lensSpace(_ c: GraphicsContext, side: CGFloat, tilt: CGFloat) -> GraphicsContext {
        var l = c
        l.translateBy(x: side * 92, y: 0)
        l.rotate(by: .degrees(Double(-side * tilt)))
        l.scaleBy(x: side, y: 1)
        return l
    }

    /// Siyah güneş gözlüğü; orijin iki camın ortası, cam merkezleri x = ±92. Cam yarı saydam: arkasındaki göz görünür.
    static func paintShades(_ c: GraphicsContext, tilt: CGFloat = 0) {
        var bridge = Path()
        bridge.move(to: pt(-35, -8))
        bridge.addQuadCurve(to: pt(35, -8), control: pt(0, -25))
        brush(c, bridge, frameBlack, 1, 12)
        let tint = Gradient(colors: [hex(lensTop, 0.92), hex(lensLow, 0.80)])
        for side in [-1, 1] as [CGFloat] {
            let l = lensSpace(c, side: side, tilt: tilt)
            l.fill(lensHole, with: .linearGradient(tint, startPoint: pt(0, -38), endPoint: pt(0, 32)))
            l.fill(frameRing, with: grad(frame, [(0, frameSheen), (0.17, 0x35323D), (0.32, frameBlack), (1, frameBlack)]), style: FillStyle(eoFill: true))
        }
    }

    /// Kalın pembe kalp gözlük; orijin iki gözün ortası, cam merkezleri x = ±half
    static func paintHeartGlasses(_ c: GraphicsContext, half: CGFloat) {
        let bridge = line(-half + 46, -9, half - 46, -9)
        brush(c, bridge, candyEdge, 1, 26)
        brush(c, bridge, candy, 1, 18)
        for side in [-1, 1] as [CGFloat] {
            var f = c
            f.translateBy(x: side * half, y: 0)
            var corner = f
            corner.scaleBy(x: side, y: 1)
            trim(corner, catTip, candyEdge)
            brush(f, heartLens, candyEdge, 1, 44)
            corner.fill(catTip, with: grad(catTip, [(0, 0xFFB3D3), (1, candy)]))
            f.stroke(heartLens, with: grad(heartLens, [(0, candy), (1, candyLow)]), style: StrokeStyle(lineWidth: 36, lineCap: .round, lineJoin: .round))
            f.fill(heartLens, with: grad(heartLens, [(0, heartDarkTop), (1, heartDark)]))
            f.fill(windowPane, with: .color(hex(0xFFE3EE, 0.8)))
            var gloss = Path()
            gloss.move(to: pt(-50, -13))
            gloss.addQuadCurve(to: pt(-24, -41), control: pt(-48, -38))
            brush(f, gloss, 0xFFFFFF, 0.7)
            brush(f, line(17, 37, 27, 29), 0xFFFFFF, 0.4)
        }
    }

    /// Yüzü açıkta bırakan, kabarık, yarı saydam poşet bone (kafa koordinatında); alpha: soygun zarfı
    static func paintBonnet(_ c: GraphicsContext, alpha: CGFloat) {
        let a = Double(alpha)
        var film = c
        film.opacity = a * 0.54
        film.fill(bonnet, with: grad(bonnet, [(0, 0xFF9CC4), (0.5, plastic), (1, 0xFF78A9)]))
        var detail = c
        detail.opacity = a
        volume(detail, bonnet, plasticDeep, 0.38, at: pt(410, 250), from: 170, to: 320)
        for side in [-1, 1] as [CGFloat] {
            var half = detail
            half.scale(side, 1, around: pt(455, 0))
            brush(half, folds, plasticDeep, 0.36, 9)
        }
        detail.fill(slivers, with: .color(.white.opacity(0.8)))
        brush(detail, bonnetRim, plasticRim, 0.55, 12)
        trim(detail, bonnet, plasticDeep, 0.45)
        for side in [-1, 1] as [CGFloat] {
            var knot = detail
            knot.scale(side, 1, around: pt(455, 0))
            knot.translateBy(x: 617, y: 160)
            knot.rotate(by: .degrees(32))
            tone(knot, knotFan, plastic, plasticDeep, rim: foldPink, 0.55)
            brush(knot, knotFolds, foldPink, 0.5)
            tone(knot, ellipse(0, 2, 17, 10), 0xC98AB2, mauve, rim: mauveEdge, 0.8)
        }
    }

    /// Düz şeker pembesi oyuncak tabanca; orijin kabzanın ortası (yumruk buraya gelir), namlu +x'e bakar
    static func paintPistol(_ c: GraphicsContext) {
        var grip = c
        grip.rotate(by: .degrees(9))
        tone(grip, Path(roundedRect: CGRect(x: -22, y: -46, width: 44, height: 94), cornerRadius: 18), 0xF585B3, toyLow, rim: toyDeep)
        c.stroke(ellipse(38, -17, 19, 17), with: .color(hex(toyDeep)), lineWidth: 16)
        c.stroke(ellipse(38, -17, 19, 17), with: .color(hex(toyLow)), lineWidth: 9)
        tone(c, Path(roundedRect: CGRect(x: -34, y: -50, width: 112, height: 32), cornerRadius: 14), 0xF07DAD, toyLow, rim: toyDeep)
        tone(c, Path(roundedRect: CGRect(x: -46, y: -80, width: 160, height: 50), cornerRadius: 21), candy, toyLow, rim: toyDeep)
        for x in [-28, -13, 2] as [CGFloat] { brush(c, line(x, -65, x - 3, -46), toyDeep, 0.75) }
        let decal = heartLens.applying(CGAffineTransform(translationX: 48, y: -56).scaledBy(x: 0.41, y: 0.41))
        c.fill(decal, with: .color(.white))
        c.fill(ellipse(103, -54, 7, 11), with: .color(hex(toyHole)))
        brush(c, line(-26, -72, 84, -72), 0xFFFFFF, 0.5)
    }
}

func drawSalca(_ g: inout GraphicsContext, size: CGSize, t: Double, s: PetState) {
    typealias A = SalcaArt
    let sleep = s.sleep, panic = s.airborne || s.dragging
    let slow = Double(sleep)
    let breathWave: Double = sin(t * 2.4) * (1 - slow) + sin(t * 1.4) * slow      // art bible §12: iki sabit frekans karışır
    let breath: CGFloat = CGFloat(breathWave) * (0.011 + sleep * 0.008)
    let step: CGFloat = s.walking ? sin(s.walkPhase) : 0
    let p = s.actP

    // Buzlu kahve
    var sip: CGFloat = 0, drunk: CGFloat = 0, joy: CGFloat = 0
    if !panic && s.act == .salcaCoffee {
        sip = smooth01(seg(p, 0, 0.20)) * (1 - smooth01(seg(p, 0.62, 0.80)))
        drunk = seg(p, 0.20, 0.62) - smooth01(seg(p, 0.86, 0.98))      // sonda bardak kendiliğinden dolar: bitince seviye sıçramasın
        joy = sin(.pi * seg(p, 0.80, 0.98))
    }
    let level: CGFloat = 0.85 - 0.5 * drunk
    let puff: CGFloat = sip * (0.5 + 0.5 * CGFloat(sin(t * 7)))

    // Havalı bakış: gözlüğü indirir, üstünden bakar, göz kırpar, geri iter
    var touch: CGFloat = 0, pull: CGFloat = 0, browUp: CGFloat = 0, swagger: CGFloat = 0, twinkle: CGFloat = 0
    var wink = false
    if !panic && s.act == .salcaCool {
        touch = smooth01(seg(p, 0.12, 0.26)) * (1 - smooth01(seg(p, 0.86, 1)))
        pull = smooth01(seg(p, 0.26, 0.34)) * (1 - smooth01(seg(p, 0.62, 0.70)))
        browUp = smooth01(seg(p, 0.34, 0.40)) * (1 - smooth01(seg(p, 0.58, 0.64)))
        swagger = smooth01(seg(p, 0.69, 0.74)) * (1 - smooth01(seg(p, 0.86, 0.96)))
        twinkle = sin(.pi * seg(p, 0.72, 0.86))
        wink = p > 0.44 && p < 0.54
    } else if s.posing && !panic {
        twinkle = 0.8 + 0.2 * CGFloat(sin(t * 3))
    }
    let poseFace: CGFloat = s.posing && !panic ? 1 : 0
    let waving = s.waving && !panic && s.rage <= 0.05

    // Soygun provası
    let aim: CGFloat = s.aimSide != 0 ? s.aimSide : 1
    var heist: CGFloat = 0, recoil: CGFloat = 0
    if !panic && s.act == .salcaHeist {
        heist = smooth01(seg(p, 0.04, 0.16)) * (1 - smooth01(seg(p, 0.88, 0.98)))
        for shot in [0.42, 0.52, 0.62] as [CGFloat] { recoil += sin(.pi * seg(p, shot, shot + 0.04)) }
    }
    let sneak: CGFloat = heist * CGFloat(sin(t * 2.6)) * 2                 // parmak ucunda sinsice sallanır

    // 1. İskelet (art bible §6); bundan sonrası SVG birimi
    skeleton(&g, size: size, t: t, s: s, squash: (1 + s.squash * 0.9 - breath, 1 - s.squash + breath),
             tilt: s.tilt + s.spin + step * 4 + sneak, lift: abs(step) * 2.5)
    func fill(_ c: GraphicsContext, _ shape: Path, _ top: UInt32, _ bottom: UInt32) {
        c.fill(shape, with: grad(shape, [(0, top), (1, bottom)]))
    }

    // Kafa dönüşümü baştan kurulur: kafanın kenarı gövdeden önce çizilir
    var head = g
    head.translateBy(x: 0, y: s.headDY + sleep * 17 + s.bored * 8 - joy * 9)
    let lag: CGFloat = s.grab == nil ? 0 : max(-24, min(24, (s.hangLimb - s.hang) * 0.5))
    let nod: CGFloat = s.music * CGFloat(sin(t * 8)) * 6
    let sway: CGFloat = CGFloat(sin(t)) * 1.4 * (1 - sip)                  // yudumlarken kafa sabit: pipet gagadan kaymasın
    let headTurn: CGFloat = step * 3 + sleep * 7 + nod + lag + sway + browUp * 4 + swagger * 5
    head.rotate(headTurn, around: pt(455, 480))
    var skull = head
    skull.scale(1 + 0.024 * puff, 1 + 0.008 * puff, around: pt(455, 430))  // yudumda yanaklar şişer

    // 2. Işıltı
    if !s.noGlow {
        for (radius, alpha) in [(55.0, 0.46), (14.0, 0.28)] {
            var glow = g
            glow.addFilter(.blur(radius: radius)); glow.opacity = alpha
            glow.fill(A.bodyBase, with: .color(hex(A.glow)))
            glow.fill(A.headBase, with: .color(hex(A.glow)))
        }
    }
    // 3. Yer gölgesi
    if !s.airborne {
        g.fill(ellipse(455, 792, 168, 18), with: .radialGradient(Gradient(colors: [hex(A.deep, 0.32), hex(A.deep, 0)]),
                                                                  center: pt(455, 792), startRadius: 0, endRadius: 168))
    }

    // 4. Ayaklar: yürürken, tempo tutarken ve tepinirken ayrı ayrı kalkar
    for side in [-1, 1] as [CGFloat] {
        var foot = g
        let kick: CGFloat = panic ? CGFloat(sin(t * 10 + Double(side))) * 14 : 0
        let stamp: CGFloat = side > 0 && (s.tapping || s.stomping) ? max(0, sin(CGFloat(t) * 12)) * 20 : 0
        let stomp: CGFloat = s.rage * max(0, side * CGFloat(sin(t * 21))) * 22
        let stride: CGFloat = max(0, step * side) * 24
        foot.translateBy(x: 0, y: kick - stride - stamp - stomp)
        foot.scale(side, 1, around: pt(455, 0))
        A.tone(foot, A.foot, A.footTop, A.footLow, rim: A.footEdge)
        A.brush(foot, line(551, 780, 547, 767), A.footEdge, 0.55)
        A.brush(foot, line(515, 780, 519, 767), A.footEdge, 0.55)
        foot.fill(ellipse(569, 769, 8, 4, rot: 20), with: .color(.white.opacity(0.5)))
    }

    // 5. Gövde ve kafa tek pofuduk kütle: önce iki silüetin kenarı, sonra dolgular; aralarında çizgi değil yumuşak kıvrım kalır.
    // Kafanın üst kenarı kanatlardan sonra çizilir ki havaya kalkan kanat kafayla karışmasın.
    A.furRim(g, A.body)
    var chinEdge = skull
    chinEdge.clip(to: Path(CGRect(x: 0, y: 432, width: 910, height: 120)))
    A.furRim(chinEdge, A.head)
    A.furFill(g, A.body)
    A.volume(g, A.body, A.warmShade, 0.42, at: pt(405, 560), from: 120, to: 290)
    var under = g
    under.clip(to: A.body)
    A.soft(under, 440, 580, 120, 110, A.sun, 0.75, core: 0.25)
    A.soft(under, 455, 480, 178, 46, A.warmShade, 0.35, core: 0.5)         // çenenin altındaki yumuşak gölge

    // Domates çanta omuza asılı, yürürken sallanır: arka askı → top → kanat → ön askı → kafa
    var bag = g
    var bagSwing: CGFloat = step * 6 + CGFloat(sin(t * 1.6)) * 1.2
    if panic { bagSwing += CGFloat(sin(t * 9)) * 8 }
    bag.rotate(bagSwing, around: pt(604, 430))
    A.paintBagBack(bag)

    // 6. Kanatlar omuzdan döner: 0 sarkık, 90 yatay, 180 yukarı. Parmaklı eller, bardak ve tabanca en sonda çizilir.
    var hands: [(GraphicsContext, PetGesture)] = []
    var cup: GraphicsContext?
    var gun: GraphicsContext?
    var raisedWing: GraphicsContext?                                       // gözlüğe uzanan kanat kafanın önünde
    for side in [-1, 1] as [CGFloat] {
        let shoulder = pt(455 + side * 150, 512)
        let wave = waving && side > 0
        let ge: CGFloat = !panic && s.gesture != nil && side == s.gestureSide ? gestureEnv(s.gestureP) : 0
        let hg: CGFloat = hugArm(s, side: side, panic: panic)
        let hp = hugPose(s, side: side)
        let armed: CGFloat = side * aim > 0 ? heist : 0

        // Dinlenme: sol kanat bardağı arkadan sarar, sağ kanat topun sol üstünde, ön askının arkasında aşağı ve içe sarkar (ucu 552, 612)
        var angle: CGFloat = side < 0 ? 46.5 - 74.5 * s.typing : -28
        var reach: CGFloat = side < 0 ? 0.654 + 0.226 * s.typing : 0.88
        let swing: CGFloat = side < 0 ? 8 : 14                             // bardaklı kanat az sallanır, kahve dökülmesin
        angle += step * side * swing
        angle += CGFloat(sin(t * 2.3)) * 3
        if panic {
            angle = s.grab == nil ? 80 + CGFloat(sin(t * 12 + Double(side))) * 22 : side * s.hangLimb
            reach = 1.1
        } else if s.rage > 0.05 {
            angle = 148 + CGFloat(sin(t * 10 + Double(side))) * 8          // iki yumruk kafanın iki yanında: (726, 319)
            reach = 1.9
        } else if s.stomping && side > 0 {
            angle = 118 + CGFloat(sin(t * 15)) * 10
            reach = 1.4
        } else if wave {
            angle = 150                                                    // avuç (701, 346): yanağın yanında, göz-ağız hizasında
            reach = 1.6
        } else if s.posing {
            angle = 112 + CGFloat(sin(t * 3)) * 3                          // omuzlar alçak: V için 96° yerine 112°
            reach = side < 0 ? 1.15 : 1.25
        } else if s.stretching {
            angle = 126 + CGFloat(sin(t * 2.2)) * 14
            reach = 1.5
        } else {
            let tap: CGFloat = max(0, CGFloat(sin(t * 17 + (side > 0 ? .pi : 0))))
            angle += s.yawn * (side < 0 ? 30 : 100)
            reach += s.yawn * (side < 0 ? 0.2 : 0.3)
            angle += s.typing * (30 + 34 * tap)
            angle += sleep * (side < 0 ? -12 : 8)
            if side < 0 {
                angle += (-67.3 - angle) * sip                             // kanat ucu (372, 540): pipetin ucu gagada (436, 356)
                reach += (0.605 - reach) * sip
            } else {
                let grabAngle: CGFloat = 175 - 2 * pull                    // kanat ucu çerçevenin dış alt köşesinde (622, 322), onunla iner
                let grabReach: CGFloat = 1.59 - 0.45 * pull
                angle += (grabAngle - angle) * touch
                reach += (grabReach - reach) * touch
            }
            angle += (98 - angle) * armed                                  // tabanca kolu dışa, yatay
            reach += (1.3 - reach) * armed
            reach -= 0.117 * recoil * armed                                // tepme: 14 birim geri
        }
        let gestureAngle: CGFloat = s.pushing ? 92 : 130                   // el (770, 373): yüz hizası; pencere iterken göğüs hizası
        angle += (gestureAngle - angle) * ge
        reach += (1.8 - reach) * ge
        angle += (hp.deg - angle) * hg
        reach += (hp.reach - reach) * hg

        var kind: PetGesture? = nil
        if ge > 0.28 { kind = s.gesture }
        else if wave || hg > 0.3 { kind = .open }
        else if armed > 0.3 || s.rage > 0.05 || (s.stomping && side > 0) { kind = .fist }

        let len: CGFloat = A.armLength * reach
        var arm = g
        arm.translateBy(x: shoulder.x, y: shoulder.y); arm.scaleBy(x: side, y: 1)
        arm.rotate(by: .degrees(Double(-angle)))
        var limb = arm
        limb.scaleBy(x: 1, y: reach)                                       // yalnız boyuna uzar
        if side > 0 && touch > 0.02 { raisedWing = limb } else { A.paintWing(limb) }

        // Bardak: kanat açısı ne olursa olsun dik durur; el başka iş yaparken kaybolur
        if side < 0 && !panic && !s.stretching && !s.pushing {
            var hold: CGFloat = 1 - seg(s.typing, 0, 0.05)
            hold *= 1 - seg(s.rage, 0, 0.05)
            hold *= 1 - seg(ge, 0, 0.12)
            hold *= 1 - seg(hg, 0, 0.05)
            hold *= 1 - seg(armed, 0, 0.2)
            if hold > 0.01 {
                let rad: CGFloat = angle * .pi / 180
                let tipX: CGFloat = shoulder.x + side * len * sin(rad)
                let tipY: CGFloat = shoulder.y + len * cos(rad)
                let offX: CGFloat = 54 - 36.8 * sip - 24 * poseFace        // dinlenmede bardağın ortası (302, 536), yudumda (389, 485)
                let offY: CGFloat = -30 - 24.5 * sip - 4 * poseFace
                let lean: CGFloat = 14 * sip + (1 - sip) * (step * 4 + CGFloat(sin(t * 1.7)) * 1.2)
                var c = g
                c.translateBy(x: tipX + offX, y: tipY + offY)
                c.rotate(by: .degrees(Double(lean)))
                c.opacity = Double(hold)
                cup = c
            }
        }
        if armed > 0.01 {
            let grow: CGFloat = 0.6 + 0.4 * armed
            var q = arm
            q.translateBy(x: 0, y: len)
            q.rotate(by: .degrees(Double(angle - 8 * recoil)))             // yatay; her atışta namlu 8° kalkar
            q.scaleBy(x: grow, y: grow)
            q.opacity = Double(armed)
            gun = q
        }
        if let kind {
            let wrist: CGFloat = wave ? CGFloat(sin(t * 9)) * 14 : 0
            var hand = arm
            hand.translateBy(x: 0, y: len)
            hand.rotate(by: .degrees(Double(angle + wrist)))
            hand.scaleBy(x: 0.85, y: 0.85)
            hands.append((hand, kind))
        }
    }
    A.paintBagFront(bag)

    // 7. Kafa: yüz, gaga, gözlük, bone ve sap aynı dönüşümle oynar
    var crownEdge = skull
    crownEdge.clip(to: Path(CGRect(x: 0, y: -100, width: 910, height: 532)))
    A.furRim(crownEdge, A.head)
    A.furFill(skull, A.head)
    A.volume(skull, A.head, A.warmShade, 0.42, at: pt(385, 235), from: 165, to: 325)
    var lit = skull
    lit.clip(to: A.head)
    A.soft(lit, 368, 226, 155, 132, A.sun, 0.8, core: 0.2)
    if s.anger > 0.01 {
        let hot0 = Double(angerTintAlpha(140, anger: s.anger, rage: s.rage))
        let hot1 = Double(angerTintAlpha(270, anger: s.anger, rage: s.rage))
        let hot2 = Double(angerTintAlpha(460, anger: s.anger, rage: s.rage))
        let tint = Gradient(stops: [
            .init(color: hex(A.fury, hot0), location: 0),
            .init(color: hex(A.fury, hot1), location: 0.4),
            .init(color: hex(A.fury, hot2), location: 1)
        ])
        skull.fill(A.head, with: .linearGradient(tint, startPoint: pt(455, 120), endPoint: pt(455, 472)))
    }
    for side in [-1, 1] as [CGFloat] {
        let cheek: CGFloat = 1 + 0.08 * puff
        A.soft(head, 455 + side * 128, 372, 66 * cheek, 48 * cheek, A.blush, 0.85 + 0.12 * Double(sip), core: 0.2)
    }

    // Gözlüğün yeri: gözde; sıkılınca ve havalı bakışta aşağıda; uykuda, esnerken ve göz dinlendirirken alında; panikte havada
    var perch: CGFloat = 0
    if !panic {
        perch = max(smooth01(seg(sleep, 0.3, 0.6)), smooth01(seg(s.yawn, 0.15, 0.5)))
        if s.eyesRest { perch = 1 }
    }
    let slip: CGFloat = max(pull, smooth01(seg(s.bored, 0.3, 0.6)))
    let shadesY: CGFloat = 54 * slip * (1 - perch) - 96 * perch
    let shadesShow: CGFloat = (1 - heist) * (1 - seg(s.sad, 0, 0.3))       // büyüyen dolu gözler ve kalp gözlük siyah çerçeveyle çakışmasın
    let shadesTilt: CGFloat = 9 * min(1, s.anger)
    let worn = !panic && abs(shadesY) < 30 && shadesShow > 0.5
    var rims = head
    if panic {
        rims.translateBy(x: 455, y: 58 + CGFloat(sin(t * 11)) * 8)
        rims.rotate(by: .degrees(14))
    } else {
        rims.translateBy(x: 455 + s.look.x * 4, y: 298 + shadesY + s.look.y * 4)
        rims.rotate(by: .degrees(Double(4 * (1 - min(1, s.anger)))))         // umursamaz, hafif yamuk durur; öfkede düzelir
        rims.scaleBy(x: 1 - 0.06 * perch, y: 1 - 0.06 * perch)
    }
    rims.opacity = Double(shadesShow)

    // Gözler camın arkasında: parlak siyah ovaller; bakışla bütün göz kayar
    let blinkClock = CGFloat(t.truncatingRemainder(dividingBy: 4.2))
    let blink: CGFloat = min(1, abs(blinkClock - 0.09) / 0.09)
    let shut = s.eyesRest || sleep > 0.5
    let merry = sip > 0.55 && !shut                                        // yudumda ^ ^
    let squeeze: CGFloat = max(s.squint, s.yawn)
    let clenched = !panic && !shut && !merry && squeeze > 0.7              // esneme ve kısma: ezik oval yerine temiz kapalı göz
    let archUp = merry || (clenched && s.squint > s.yawn)                  // kısınca ^ ^, esnerken uykudaki kavis
    let cover: CGFloat = panic ? 0 : s.bored * 0.42                        // sıkılınca düz kapak
    let ey: CGFloat = 298
    var openEyes: [(GraphicsContext, CGFloat)] = []
    var lensArcs = Path()                                                  // camın üstünde görünsün diye açık renkli kavisler
    func shine(_ c: GraphicsContext, _ ex: CGFloat) {
        let hx: CGFloat = ex - 10 + s.look.x * 2
        let hy: CGFloat = ey - 13 + s.look.y * 2 + cover * 40
        c.fill(ellipse(hx, hy, 8.5, 9.5), with: .color(.white))
        c.fill(ellipse(ex + 11, ey + 15, 4.5, 5), with: .color(.white.opacity(0.9)))
    }
    var face = head
    face.opacity = Double(1 - heist)
    if heist < 0.97 {
        for side in [-1, 1] as [CGFloat] {
            let ex: CGFloat = 455 + side * 92
            let winks = wink && side > 0
            if shut || merry || clenched || winks {
                let up = archUp || winks
                let ax: CGFloat = clenched ? ex + s.look.x * 10 : ex
                let ay: CGFloat = clenched ? ey + s.look.y * 9 : ey
                let endY: CGFloat = up ? ay + 10 : ay - 2
                let midY: CGFloat = up ? ay - 34 : ay + 32
                var arc = Path()
                arc.move(to: pt(ax - 31, endY))
                arc.addQuadCurve(to: pt(ax + 31, endY), control: pt(ax, midY))
                if worn { lensArcs.addPath(arc) } else { A.brush(face, arc, A.lash, 1, 11) }
            } else {
                let oval = ellipse(ex, ey, 31, 35)
                let droop: CGFloat = 0.6 * min(1, squeeze / 0.7)           // 0...0,7 → açıklık 1...0,4; üstünde kavis çizilir
                let open: CGFloat = panic ? 1 : max(0.1, blink * (1 - droop))
                let big: CGFloat = panic ? 1.15 : 1
                var eye = face
                eye.translateBy(x: s.look.x * 10, y: s.look.y * 9)
                eye.scale(big, big * open, around: pt(ex, ey))
                let lidY: CGFloat = ey - 35 + 70 * cover
                var lash = eye
                if cover > 0.01 {                                          // kapak: göz bu çizginin altında çizilir, üstünde tüy görünür
                    lash.clip(to: ellipse(ex, ey, 33.5, 37.5))
                    eye.clip(to: Path(CGRect(x: ex - 60, y: lidY, width: 120, height: 120)))
                }
                fill(eye, oval, A.eyeTop, A.eyeBlack)
                var wet = eye
                wet.clip(to: oval)
                wet.fill(ellipse(ex, ey + 25, 20, 10), with: .color(hex(A.eyeGlow, 0.85)))
                if cover > 0.01 { lash.stroke(line(ex - 60, lidY, ex + 60, lidY), with: .color(hex(A.lash)), lineWidth: 9) }
                shine(eye, ex)
                openEyes.append((eye, side))
            }
        }
    }

    // Gaga: küçük, dolgun, asık. 1,05'e kadar kapalı (0,4'te küçük aralık), üstünde alt gaga iner; 1,3 bağırma
    var voice: CGFloat = s.mouth
    if panic { voice = max(voice, 1.2) }
    voice += max(0, 1.3 - voice) * min(1, s.yawn)
    voice += max(0, 1.2 - voice) * min(1, s.rage)
    voice = max(voice, 1 + 0.26 * recoil)                                  // soygunda her atışta kısa bir bağırış
    voice += (0.8 - voice) * sip
    let slot: CGFloat = 1 - seg(voice, 0.4, 0.7)
    let shout: CGFloat = seg(voice, 1.05, 1.3)
    let gap: CGFloat = 16 * slot + 72 * shout
    var smile: CGFloat = max(poseFace, joy)
    smile = max(smile, sip * 0.8)
    smile = max(smile, swagger * 0.6)
    if waving { smile = max(smile, 0.8) }
    let perk: CGFloat = 12 * smile                                         // asık: yanlar sarkık (520, 372); gülerken yanlar kalkar, orta iner
    let sag: CGFloat = 3 * smile
    let lipLow: CGFloat = 405 + 0.7 * gap                                  // alt gaganın dibi: 405 kapalı, 455 bağırırken
    let lipSide: CGFloat = 398 + 0.74 * gap
    var lip = Path()
    lip.move(to: pt(412, 380))
    lip.addCurve(to: pt(455, 371), control1: pt(428, 374), control2: pt(442, 371))
    lip.addCurve(to: pt(498, 380), control1: pt(468, 371), control2: pt(482, 374))
    lip.addCurve(to: pt(455, lipLow), control1: pt(490 + 10 * shout, lipSide), control2: pt(472 + 10 * shout, lipLow))
    lip.addCurve(to: pt(412, 380), control1: pt(438 - 10 * shout, lipLow), control2: pt(420 - 10 * shout, lipSide))
    lip.closeSubpath()
    var beak = head
    beak.translateBy(x: swagger * 4, y: 0)
    beak.rotate(-swagger * 6, around: pt(455, 370))                        // yandan, kendinden memnun gülüş
    A.tone(beak, lip, A.lipTop, A.lipLow, rim: A.beakEdge)
    if gap > 1 {
        let half: CGFloat = 34 + 6 * shout, floor: CGFloat = 375 + gap     // düz üst kenarı üst gaganın arkasında (366), oradan aşağı açılır
        var throat = Path()
        throat.move(to: pt(455 - half, 366))
        throat.addLine(to: pt(455 + half, 366))
        throat.addCurve(to: pt(455, floor), control1: pt(455 + half + 2, floor - 3), control2: pt(455 + half * 0.7, floor))
        throat.addCurve(to: pt(455 - half, 366), control1: pt(455 - half * 0.7, floor), control2: pt(455 - half - 2, floor - 3))
        throat.closeSubpath()
        fill(beak, throat, A.gumDeep, A.gum)
        var inner = beak
        inner.clip(to: throat)
        inner.fill(ellipse(455, floor + 3, 25, 4 + gap * 0.3), with: .color(hex(A.tongue)))
    }
    if let cup { A.paintStraw(cup) }                                       // pipet alt gaganın önünde, üst gaganın altında kalır
    var upper = beak
    upper.translateBy(x: 0, y: -6 * shout)
    func billEdge(_ m: inout Path) {                                        // üst gaganın alt kenarı, sağdan sola: ağız çizgisi de budur
        m.addCurve(to: pt(487, 383 - 0.35 * perk), control1: pt(520, 384 - 1.15 * perk), control2: pt(502, 387 - 0.8 * perk))
        m.addCurve(to: pt(455, 375 + sag), control1: pt(475, 379), control2: pt(466, 375 + sag))
        m.addCurve(to: pt(423, 383 - 0.35 * perk), control1: pt(444, 375 + sag), control2: pt(435, 379))
        m.addCurve(to: pt(390, 372 - perk), control1: pt(408, 387 - 0.8 * perk), control2: pt(390, 384 - 1.15 * perk))
    }
    var bill = Path()
    bill.move(to: pt(455, 314))
    bill.addCurve(to: pt(492, 344), control1: pt(474, 314), control2: pt(482, 330))
    bill.addCurve(to: pt(520, 372 - perk), control1: pt(502, 356 - 0.5 * perk), control2: pt(520, 360 - perk))
    billEdge(&bill)
    bill.addCurve(to: pt(418, 344), control1: pt(390, 360 - perk), control2: pt(408, 356 - 0.5 * perk))
    bill.addCurve(to: pt(455, 314), control1: pt(428, 330), control2: pt(436, 314))
    bill.closeSubpath()
    A.tone(upper, bill, A.beakTop, A.beakLow, rim: A.beakEdge)
    A.soft(upper, 443, 338, 24, 15, 0xFFF0CC, 0.8, core: 0.25)
    var pout = Path()
    pout.move(to: pt(520, 372 - perk))
    billEdge(&pout)
    A.brush(upper, pout, A.beakLine, 0.8)
    if swagger > 0.02 { A.brush(beak, A.smirk, A.beakLine, Double(swagger), 9) }

    // Gözlük gözlerin önünde; parlamalar camın üstünde yeniden çizilir ki parlak kalsın
    if !panic && shadesShow > 0.01 {
        A.paintShades(rims, tilt: shadesTilt)
        for (eye, side) in openEyes {
            var over = A.lensSpace(rims, side: side, tilt: shadesTilt)
            over.clip(to: A.lensHole)
            over.transform = eye.transform
            let ex: CGFloat = 455 + side * 92
            if cover <= 0.01 {
                over.fill(ellipse(ex, ey, 31, 35), with: .color(hex(A.eyeBlack, 0.4)))
                over.fill(ellipse(ex, ey + 25, 18, 7), with: .color(hex(A.eyeGlow, 0.55)))
            }
            shine(over, ex)
        }
        if worn { A.brush(face, lensArcs, A.lightArc, 1, 10) }
    }

    // Kaşlar çerçevenin üstünde: öfkede içe iner, havalı bakışta sol kaş kalkar, yudumda ikisi keyifle kalkar
    for side in [-1, 1] as [CGFloat] {
        let angry: CGFloat = seg(s.anger, 0.08, 0.3)
        let raised: CGFloat = side < 0 ? browUp : 0
        let show: CGFloat = max(angry, max(raised, sip * 0.9)) * (1 - heist)
        if show > 0.01 {
            let ex: CGFloat = 455 + side * 92
            var brow = head
            brow.opacity = Double(show)
            brow.translateBy(x: 0, y: s.anger * 8 - raised * 14 - sip * 4)
            brow.rotate(-side * (7 + 13 * s.anger) * angry, around: pt(ex, 232))
            let lift: CGFloat = 8 + 10 * (1 - angry)
            var arch = Path()
            arch.move(to: pt(ex - 31, 234))
            arch.addQuadCurve(to: pt(ex + 31, 234), control: pt(ex, 234 - lift))
            A.brush(brow, arch, A.browTone, 1, 12)
        }
    }
    if twinkle > 0.01 {
        var spark = head
        spark.translateBy(x: 628, y: 272)
        spark.rotate(by: .degrees(Double(p * 60)))
        spark.scaleBy(x: twinkle, y: twinkle)
        A.brush(spark, A.star, 0xE9B84C, 1, 9)
        spark.fill(A.star, with: .color(.white))
    }

    drawAngerVein(head, at: pt(584, 188), t: t, anger: s.anger)

    // Domates sapı (tıklanan obje): kökünden yaylanır
    A.soft(lit, 455, 152, 104, 36, A.deep, 0.26)
    var brain = head
    brain.translateBy(x: 0, y: s.brainDY)
    brain.rotate(s.brainTilt + CGFloat(sin(t * 2.1)) * 1.2, around: pt(455, 145))
    if s.brainHover {
        brain.scale(1.05, 1.05, around: pt(455, 145))
        var halo = brain
        halo.addFilter(.blur(radius: 14))
        halo.fill(ellipse(455, 148, 130, 56), with: .color(hex(0xE4FF7A, 0.95)))
    }
    A.paintCalyx(brain)
    // Soygun: poşet bone (sapın yeşili naylonun altından görünür) ve kalp gözlük
    if heist > 0.01 {
        let grow: CGFloat = 0.6 + 0.4 * heist
        var disguise = head
        disguise.scale(grow, grow, around: pt(455, 320))
        A.paintBonnet(disguise, alpha: heist)
        disguise.translateBy(x: 455, y: 290)
        disguise.opacity = Double(heist)
        A.paintHeartGlasses(disguise, half: 86)
    }
    if panic && shadesShow > 0.01 { A.paintShades(rims) }                  // gözlük fırladı: sapın üstünde

    // 8. En öndekiler: gözlüğe uzanan kanat ve önündeki çanta, bardak ve onu saran tüyler, tabanca, en son parmaklı eller
    if let raisedWing {
        A.paintWing(raisedWing)
        var strapLow = bag                                                 // kanat kalkarken askı arkasında kalır (yumuşak geçiş)
        strapLow.opacity = Double(1 - seg(touch, 0.02, 0.4))
        strapLow.clip(to: Path(CGRect(x: 520, y: 474, width: 160, height: 170)))
        A.paintBagFront(strapLow)
    }
    if let cup {
        A.paintCup(cup, level: level)
        A.paintGrip(cup)
    }
    if let gun { A.paintPistol(gun) }
    for (hand, kind) in hands { drawHand(hand, kind: kind, pal: .salca) }
}

// MARK: - Salca: el paleti ve çapa noktaları

extension HandPal {
    static let salca = HandPal(skin: (0xFBD274, 0xF0B04A), light: (0xFFEBB0, 0xFBD274), outline: 0xD9973A, nail: 0xFFF0C8, tip: 0xFFF6D6)
}

extension CharFX {
    static let salca = CharFX(motes: [0xFBC34A, 0xFF5A48, 0x8FAF4C], accent: 0xFF4A3C, drool: [0xBFE6FF, 0x8CC8F0], dust: 0xD6A650, sigh: 0xFFF2CC,
                  mouthY: 378, brain: pt(455, 140), brainX: 365...545, brainYs: 96...190, zY: 150,
                  eyes: [pt(363, 298), pt(547, 298)], mouth: pt(455, 378), steamX: (252, 658), steamY: 270...330, top: 92, hand: .salca,
                  hugRest: pt(622, 532), hugPivot: pt(605, 512), hugHand: pt(605, 632), faceH: 120)
}
