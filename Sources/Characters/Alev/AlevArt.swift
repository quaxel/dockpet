import SwiftUI

// MARK: - Alev

// Alev: a tiny chubby tabby kitten in a fluffy pink plush dragon onesie; only little hearts come out when it breathes fire.
// Uyarlama: oranlar (geniş peluş kapüşon, göğsünde duran beyaz patiler), pembe–turkuaz–mercan renkler ve balık pulu yamaları kullanıcının referans görselinden alındı.
// Quirks: alevFire (4.6 s; 0-32 % deep breath, 36-66 % heart flame, from 80 % proud ^ ^),
// alevTail (4.2 s; growing swings, 50 % overbalances, 55-82 % spiral eyes, then shakes its head),
// alevRoar (3.8 s; 0-25 % crouch, 25-70 % claws up and roar, 76-94 % hides its mouth, shy).
enum AlevArt {
    // Plush onesie
    static let pinkTop: UInt32 = 0xFFDCE4, pinkMain: UInt32 = 0xFAB8C8, pinkLow: UInt32 = 0xEE94AC, pinkEdge: UInt32 = 0xD8748F
    static let pinkLight: UInt32 = 0xFFF3F6, pinkShade: UInt32 = 0xC9627E, fringe: UInt32 = 0xFBC0CE
    static let trimTop: UInt32 = 0xFFE6EC, trimLow: UInt32 = 0xF7BCCB, innerTop: UInt32 = 0xFFF4F7, innerLow: UInt32 = 0xFBD0DB, pomPink: UInt32 = 0xFBA3B4
    static let tealTop: UInt32 = 0xBFE6D8, tealLow: UInt32 = 0x86C6B4, tealLine: UInt32 = 0x5E9C90, nostril: UInt32 = 0x4A857A
    static let scaleMint: UInt32 = 0xB9E3D6, scaleLow: UInt32 = 0xA4D8C9, scalePink: UInt32 = 0xF9B3C3, scaleCream: UInt32 = 0xFBE6C4
    static let coralTop: UInt32 = 0xFF9A92, coralLow: UInt32 = 0xF0636E, coralEdge: UInt32 = 0xC94C5E
    static let hornTop: UInt32 = 0xFCEAC6, hornLow: UInt32 = 0xE8C084, hornEdge: UInt32 = 0xD3AA70
    // Kitten
    static let furTop: UInt32 = 0xE3C7A8, furLow: UInt32 = 0xC49C79, stripe: UInt32 = 0x8C664C, browTone: UInt32 = 0x6E4A36, lidFur: UInt32 = 0xD8B898
    static let whiteTop: UInt32 = 0xFFFBF5, whiteLow: UInt32 = 0xF7E6D6, whiteEdge: UInt32 = 0xE2C3AE, toeLine: UInt32 = 0xCDA890, bellyRim: UInt32 = 0xDFA699
    static let nosePink: UInt32 = 0xF78FA0, noseLow: UInt32 = 0xE0697F, blush: UInt32 = 0xFF8F8F
    static let mouthLine: UInt32 = 0x9A6458, mouthTop: UInt32 = 0x8E2440, mouthLow: UInt32 = 0x6E1A34, tongue: UInt32 = 0xFF8FA0
    static let eyeRim: UInt32 = 0x2A1834, irisTop: UInt32 = 0x1E1236, irisMid: UInt32 = 0x56378A, irisLow: UInt32 = 0xE79BCB, pupil: UInt32 = 0x120A24
    static let glintBlue: UInt32 = 0x9CC4FF, glintPink: UInt32 = 0xFFD0EC
    static let toyEyeTop: UInt32 = 0x46355A, toyEyeLow: UInt32 = 0x120C1C
    // Effects
    static let glow: UInt32 = 0xFF5C93, glare: UInt32 = 0xFFE36B, shadow: UInt32 = 0x7A2C46, angry: UInt32 = 0xFF3B30, faceShade: UInt32 = 0x9A5A56
    static let flameOuter: UInt32 = 0xFF6F91, flameMid: UInt32 = 0xFFA3B8, flameCore: UInt32 = 0xFFE3EA, flameEdge: UInt32 = 0xD94A70

    // n small tufts along a closed smooth outline; a negative amp turns them inwards
    static func fuzzy(_ p: Path, _ n: Int, _ amp: CGFloat) -> Path {
        let c = pt(p.boundingRect.midX, p.boundingRect.midY)
        let q: [CGPoint] = (0..<n).map { p.trimmedPath(from: 0, to: max(0.0005, CGFloat($0) / CGFloat(n))).currentPoint ?? c }
        var r = Path()
        r.move(to: q[0])
        for i in 0..<n {
            let a = q[i], b = q[(i + 1) % n]
            let vary: CGFloat = CGFloat((i * 7) % 5) / 4
            let h: CGFloat = amp * (0.65 + 0.35 * vary)
            let dx: CGFloat = b.x - a.x, dy: CGFloat = b.y - a.y
            let len: CGFloat = max(1, hypot(dx, dy))
            var nx: CGFloat = dy / len, ny: CGFloat = -dx / len
            if (a.x - c.x) * nx + (a.y - c.y) * ny < 0 { nx = -nx; ny = -ny }
            let tip = pt(a.x + dx * 0.7 + nx * h, a.y + dy * 0.7 + ny * h)
            let rise = pt(a.x + dx * 0.3 + nx * h * 0.9, a.y + dy * 0.3 + ny * h * 0.9)
            let fall = pt(a.x + dx * 0.92 + nx * h * 0.15, a.y + dy * 0.92 + ny * h * 0.15)
            r.addQuadCurve(to: tip, control: rise)
            r.addQuadCurve(to: b, control: fall)
        }
        r.closeSubpath()
        return r
    }

    // SVG units: feet centre (455, 792). Paired parts are drawn on the right (x > 455) and mirrored around x = 455.
    static let hoodShape = svgPath("M455 136 C581 136 673 212 673 318 C673 425 583 503 455 503 C327 503 237 425 237 318 C237 212 329 136 455 136 Z")
    static let hood = fuzzy(hoodShape, 92, 3.5)
    static let bodyShape = svgPath("M455 478 C540 478 590 505 605 560 C618 606 643 638 643 690 C643 746 602 778 540 778 L370 778 C308 778 267 746 267 690 C267 638 292 606 305 560 C320 505 370 478 455 478 Z")
    static let body = fuzzy(bodyShape, 84, 3.5)
    static let belly = ellipse(455, 640, 95, 134)

    // Small curved ticks: the pile of the plush
    static func ticks(_ spots: [CGPoint]) -> Path {
        var p = Path()
        for c in spots {
            for side in [-1, 1] as [CGFloat] {
                let x: CGFloat = 455 + side * c.x
                p.move(to: pt(x - 9, c.y))
                p.addQuadCurve(to: pt(x + 9, c.y - 2), control: pt(x, c.y + 10))
            }
        }
        return p
    }
    static let hoodPile = ticks([pt(141, 204), pt(166, 236), pt(138, 240), pt(196, 300)])
    static let bodyPile = ticks([pt(136, 622), pt(112, 642)])

    // Fish scales: 34 wide cells in staggered rows, `pitch` apart. Full fields (crown, tail) or loose clusters (hips, sleeves).
    typealias ScaleSet = (mint: Path, pink: Path, cream: Path, lines: Path)
    static func scaleArc(_ x: CGFloat, _ y: CGFloat) -> Path {
        var p = Path()
        p.move(to: pt(x - 17, y))
        p.addCurve(to: pt(x + 17, y), control1: pt(x - 17, y + 23), control2: pt(x + 17, y + 23))
        return p
    }
    static func scaleCell(_ x: CGFloat, _ y: CGFloat, _ pitch: CGFloat = 28) -> Path {
        var p = scaleArc(x, y)
        let side: CGFloat = y - pitch + 17.5, peak: CGFloat = y - pitch
        p.addLine(to: pt(x + 17, side))
        p.addCurve(to: pt(x, peak), control1: pt(x + 8, side - 1), control2: pt(x + 1, peak + 11))
        p.addCurve(to: pt(x - 17, side), control1: pt(x - 1, peak + 11), control2: pt(x - 8, side - 1))
        p.closeSubpath()
        return p
    }
    static func scales(_ x0: CGFloat, _ y0: CGFloat, cols: Int, rows: Int, pitch: CGFloat = 28, seed: Int) -> ScaleSet {
        var out: ScaleSet = (mint: Path(), pink: Path(), cream: Path(), lines: Path())
        for row in 0..<rows {
            let y: CGFloat = y0 + pitch * CGFloat(row)
            let shift: CGFloat = row % 2 == 0 ? 0 : 17
            for col in 0..<cols {
                let x: CGFloat = x0 + shift + 34 * CGFloat(col)
                let pick = (row * 3 + col * 2 + seed) % 7
                if pick == 2 { out.pink.addPath(scaleCell(x, y, pitch)) }
                if pick == 5 { out.cream.addPath(scaleCell(x, y, pitch)) }
                out.lines.addPath(scaleArc(x, y))
            }
        }
        return out
    }
    // Loose cells sewn on the plush: the pink stays visible around and between them
    static func cluster(mint: [CGPoint], pink: [CGPoint], cream: [CGPoint]) -> ScaleSet {
        var out: ScaleSet = (mint: Path(), pink: Path(), cream: Path(), lines: Path())
        for c in mint { out.mint.addPath(scaleCell(c.x, c.y)) }
        for c in pink { out.pink.addPath(scaleCell(c.x, c.y)) }
        for c in cream { out.cream.addPath(scaleCell(c.x, c.y)) }
        for c in mint + pink + cream { out.lines.addPath(scaleCell(c.x, c.y)) }
        return out
    }
    static let hipCells = cluster(mint: [pt(570, 656), pt(638, 656), pt(587, 684), pt(655, 684), pt(621, 740), pt(587, 740)],
                                  pink: [pt(621, 684), pt(570, 712)], cream: [pt(604, 656), pt(638, 712)])
    static let sleeveCells = cluster(mint: [pt(0, -26), pt(34, -26), pt(-17, 2)], pink: [pt(17, 2)], cream: [pt(34, 30)])   // arm space
    static let crown = svgPath("M407 196 C401 172 402 152 411 141 Q455 131 499 141 C508 152 509 172 503 196 Z")
    static let crownScales = scales(387, 134, cols: 5, rows: 4, pitch: 18, seed: 3)
    static let tailScales = scales(600, 608, cols: 7, rows: 7, seed: 4)

    // Fluffy trim: two layers and puffs around the face opening, no lines; the opening's own pile falls inwards
    static let trim = fuzzy(ellipse(455, 370, 202, 160), 64, 5)
    static let trimInner = fuzzy(ellipse(455, 370, 184, 143), 56, 5)
    static let face = fuzzy(ellipse(455, 370, 169, 129), 60, -4)
    static let trimPuffs: Path = {                                 // uneven soft puffs: the curls of the trim
        let turns: [CGFloat] = [8, 27, 49, 73, 94, 118, 139, 162, 184, 203, 224, 243, 297, 315, 337, 352]
        let sizes: [CGFloat] = [15, 13, 17, 14, 16]
        let shifts: [CGFloat] = [-3, 7, 1, 5]
        var p = Path()
        for (i, deg) in turns.enumerated() {
            let a: CGFloat = deg * .pi / 180
            let d: CGFloat = shifts[i % 4], r: CGFloat = sizes[i % 5]
            p.addPath(ellipse(455 + cos(a) * (184 + d), 370 + sin(a) * (143 + d), r, r))
        }
        return p
    }()

    // Soft rounded spike, base on x = 0, tip at x = 32
    static let spike = svgPath("M-18 -25 C0 -25 14 -20 23 -12 C35 -4 35 4 23 12 C14 20 0 25 -18 25 Z")
    static func spikeAt(_ x: CGFloat, _ y: CGFloat, _ deg: CGFloat, _ k: CGFloat) -> Path {
        let m = CGAffineTransform(translationX: x, y: y).rotated(by: deg * .pi / 180).scaledBy(x: k, y: k)
        return spike.applying(m)
    }
    static let creamSpikes: [Path] = [spikeAt(629, 204, -43, 1), spikeAt(663, 259, -22, 1)]
    static let coralSpikes: [Path] = [spikeAt(675, 319, 0, 1), spikeAt(663, 380, 22, 1), spikeAt(629, 434, 43, 1)]

    // Dragon face on the hood (clickable)
    static let horn = svgPath("M541 204 C539 180 538 162 533 146 C525 130 523 114 533 109 C543 105 548 116 552 126 C552 108 557 92 569 92 C581 92 583 108 578 128 C585 118 597 112 602 121 C607 132 595 148 585 158 C579 168 577 182 577 204 Z")
    static let backFin = svgPath("M443 122 C438 104 444 85 455 85 C466 85 472 104 467 122 Z")
    static let frontFin = svgPath("M437 138 C430 118 440 94 455 94 C470 94 480 118 473 138 Q455 145 437 138 Z")
    static let snout = svgPath("M455 184 C482 178 512 181 527 197 C553 220 526 247 455 247 C384 247 357 220 383 197 C398 181 428 178 455 184 Z")
    static let gum = svgPath("M371 215 C374 243 412 255 455 255 C498 255 536 243 539 215 C522 234 492 244 455 244 C418 244 388 234 371 215 Z")
    static let toyFang = svgPath("M506 237 L528 237 Q528 254 520 262 Q517 265 514 262 Q506 254 506 237 Z")

    // Kitten face
    static let midStripe = svgPath("M455 236 C467 254 464 282 456 298 Q455 300 454 298 C446 282 443 254 455 236 Z")
    static let sideStripe = svgPath("M482 240 C498 252 500 276 489 293 Q487 296 485 293 C476 276 474 254 482 240 Z")
    static let cheekStripes = svgPath("M632 330 C608 334 594 342 585 353 Q584 357 589 356 C604 354 618 350 632 346 Z M634 360 C612 362 599 367 591 375 Q590 379 595 378 C608 378 620 376 634 373 Z")
    static let whiskers = svgPath("M574 398 Q606 391 640 392 M572 414 Q604 416 636 425")
    static let nose = svgPath("M444 373 Q455 367 466 373 Q468 379 459 385 Q455 388 451 385 Q442 379 444 373 Z")
    static let lips = svgPath("M433 393 C435 404 452 404 455 393 C458 404 475 404 477 393")
    // Mouth opening: flat top edge at y 397, a round chin that drops by `depth`
    static func mouth(_ half: CGFloat, _ depth: CGFloat) -> Path {
        let y: CGFloat = 397
        var p = Path()
        p.move(to: pt(455 - half, y))
        p.addLine(to: pt(455 + half, y))
        p.addCurve(to: pt(455, y + depth), control1: pt(455 + half + 3, y + depth * 0.66), control2: pt(455 + half * 0.7, y + depth))
        p.addCurve(to: pt(455 - half, y), control1: pt(455 - half * 0.7, y + depth), control2: pt(455 - half - 3, y + depth * 0.66))
        p.closeSubpath()
        return p
    }
    static func fang(_ x: CGFloat) -> Path {
        var p = Path()
        p.move(to: pt(x - 7, 397))
        p.addLine(to: pt(x + 7, 397))
        p.addQuadCurve(to: pt(x, 414), control: pt(x + 4, 413))
        p.addQuadCurve(to: pt(x - 7, 397), control: pt(x - 4, 413))
        p.closeSubpath()
        return p
    }
    static let swirl: Path = {
        var p = Path()
        for i in 0...40 {
            let k: CGFloat = CGFloat(i) / 40
            let a: CGFloat = k * 1.6 * 2 * .pi
            let r: CGFloat = 4 + 27 * k
            let c = pt(cos(a) * r, sin(a) * r)
            if i == 0 { p.move(to: c) } else { p.addLine(to: c) }
        }
        return p
    }()

    static let pompom = fuzzy(ellipse(455, 512, 21.5, 21), 28, 2.5)

    // Feet: flat base x 322...588 (outer edges 300...610)
    static let foot = svgPath("M510 788 C492 788 488 772 492 760 C498 742 522 736 549 736 C576 736 600 742 606 760 C610 772 606 788 588 788 Z")
    static let footCuff = fuzzy(ellipse(549, 736, 62, 21), 34, 3)
    static let toes: Path = {
        var p = Path()
        for x in [526, 549, 572] as [CGFloat] { p.addPath(line(x, 765, x, 777)) }
        return p
    }()

    // Tail (right side, behind the body); wags around (610, 730)
    static let tail = smoothClosed([pt(608, 668), pt(663, 684), pt(704, 681), pt(736, 659), pt(755, 601),
                                    pt(789, 599), pt(784, 682), pt(738, 744), pt(660, 766), pt(572, 744)])
    static let tailUnder = svgPath("M572 750 C655 790 784 768 790 599")
    static let tailSpikes: [Path] = [spikeAt(669, 686, -91, 0.62), spikeAt(697, 684, -112, 0.64), spikeAt(718, 677, -133, 0.64),
                                     spikeAt(737, 660, -154, 0.64), spikeAt(751, 632, -172, 0.6)]
    static let finPetals: [Path] = [ellipse(747, 563, 25, 42, rot: -24), ellipse(803, 563, 25, 42, rot: 24), ellipse(775, 560, 26, 45)]   // the middle one in front
    static let fin: Path = {
        var p = Path()
        for petal in finPetals { p.addPath(petal) }
        return p
    }()

    // Arm space: shoulder at the origin, hanging down (+y), palm centre at (0, armLength x reach)
    static let armLength: CGFloat = 134
    static let sleeveBase = fuzzy(svgPath("M-46 0 C-46 -58 46 -58 46 0 C49 30 47 62 42 86 Q0 102 -42 86 C-47 62 -49 30 -46 0 Z"), 44, 3)
    // The sleeve for an arm l long: only the part below the shoulder stretches, the round cap keeps its size
    static func sleeve(_ l: CGFloat) -> Path {
        let k: CGFloat = l / 100
        func at(_ q: CGPoint) -> CGPoint { pt(q.x, q.y > 0 ? q.y * k : q.y) }
        var r = Path()
        sleeveBase.forEach { part in
            switch part {
            case .move(let to): r.move(to: at(to))
            case .line(let to): r.addLine(to: at(to))
            case .quadCurve(let to, let control): r.addQuadCurve(to: at(to), control: at(control))
            case .curve(let to, let control1, let control2): r.addCurve(to: at(to), control1: at(control1), control2: at(control2))
            case .closeSubpath: r.closeSubpath()
            }
        }
        return r
    }
    static let cuff = fuzzy(ellipse(0, 0, 48, 19), 32, 3)
    static let paw = ellipse(0, 0, 45, 41)
    static let pawToes: Path = {
        var p = Path()
        for x in [-15, 0, 15] as [CGFloat] { p.addPath(line(x, 16, x, x == 0 ? 29 : 26)) }
        return p
    }()

    // Heart flame, 150 wide, drawn from (455, 466); the draw function moves it up to the mouth
    static let flame = svgPath("M455 466 C474 490 528 516 530 562 C531 584 520 600 506 606 Q498 608 497 598 C496 590 493 586 488 584 C486 604 474 618 459 628 Q455 631 451 628 C436 618 424 604 422 584 C417 586 414 590 413 598 Q412 608 404 606 C390 600 379 584 380 562 C382 516 436 490 455 466 Z")
    static let heart = svgPath("M0 20 C-28 2 -28 -21 -12 -21 C-5 -21 0 -15 0 -9 C0 -15 5 -21 12 -21 C28 -21 28 2 0 20 Z")
    static let heartSpots: [CGPoint] = [pt(374, 642), pt(455, 678), pt(538, 646)]

    static let aura: Path = {
        var p = Path()
        p.addPath(hoodShape)
        p.addPath(bodyShape)
        return p
    }()
    static let tailAura: Path = {                                  // at rest; the glow turns it with the tail
        var p = Path()
        p.addPath(tail)
        p.addPath(fin)
        return p
    }()
}

func drawAlev(_ g: inout GraphicsContext, size: CGSize, t: Double, s: PetState) {
    typealias A = AlevArt
    typealias ArmPose = (side: CGFloat, angle: CGFloat, reach: CGFloat, rest: CGFloat, kind: PetGesture?, wave: Bool)
    let sleep = s.sleep, panic = s.airborne || s.dragging
    let p = s.actP
    let breathWave: Double = sin(t * 2.4) * (1 - Double(sleep)) + sin(t * 1.4) * Double(sleep)
    let breath: CGFloat = CGFloat(breathWave) * (0.011 + sleep * 0.008)
    let step: CGFloat = s.walking ? sin(s.walkPhase) : 0

    // Quirk envelopes: rise a...b, fall c...d
    func env(_ on: Bool, _ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> CGFloat {
        guard on else { return 0 }
        return smooth01(seg(p, a, b)) * (1 - smooth01(seg(p, c, d)))
    }
    let fireOn = s.act == .alevFire
    let inhale = env(fireOn, 0.02, 0.22, 0.36, 0.41)
    let tension = env(fireOn, 0.29, 0.32, 0.36, 0.38)
    let blow = env(fireOn, 0.36, 0.42, 0.62, 0.67)
    let surprised = fireOn && p >= 0.66 && p < 0.80
    let proud = fireOn && p >= 0.80

    let tailOn = s.act == .alevTail
    let watchTail = env(tailOn, 0, 0.08, 0.45, 0.51)
    let swingAmp = env(tailOn, 0, 0.28, 0.51, 0.61)
    let swing: CGFloat = cos(p * 10 * .pi)                         // up at 10, 30 and 50 %
    let tip = env(tailOn, 0.42, 0.49, 0.53, 0.62)
    let dizzy = env(tailOn, 0.54, 0.58, 0.80, 0.85)
    let shake: CGFloat = env(tailOn, 0.82, 0.86, 0.94, 1) * sin((p - 0.82) * 105) * 11

    let roarOn = s.act == .alevRoar
    let crouch = env(roarOn, 0, 0.14, 0.24, 0.32)
    let rise = env(roarOn, 0.26, 0.36, 0.66, 0.75)
    let shy = env(roarOn, 0.75, 0.84, 0.94, 1)

    // 1. Skeleton (§6)
    let stretchX: CGFloat = 1 + 0.06 * crouch - 0.03 * rise - 0.01 * inhale + 0.03 * blow + 0.04 * dizzy
    let stretchY: CGFloat = 1 - 0.08 * crouch + 0.05 * rise + 0.02 * inhale - 0.03 * blow - 0.05 * dizzy
    let sway: CGFloat = dizzy * CGFloat(sin(t * 3)) * 1.5
    let tilt: CGFloat = s.tilt + s.spin + step * 4 + tip * 16 + sway
    let lift: CGFloat = abs(step) * 2.5 + tip * 3
    let tremble: CGFloat = tension * CGFloat(sin(t * 55)) * 0.31   // 2 units, in pt
    skeleton(&g, size: size, t: t, s: s,
             squash: (1 + s.squash * 0.9 - breath, 1 - s.squash + breath),
             stretch: (x: stretchX, y: stretchY), tilt: tilt, lift: lift) { c in c.translateBy(x: tremble, y: 0) }
    let base = g                                                   // SVG units from here on

    func fill(_ c: GraphicsContext, _ shape: Path, _ top: UInt32, _ bottom: UInt32) {
        c.fill(shape, with: grad(shape, [(0, top), (1, bottom)]))
    }
    func plush(_ c: GraphicsContext, _ shape: Path) {              // the onesie's three-stop pink
        c.fill(shape, with: grad(shape, [(0, A.pinkTop), (0.5, A.pinkMain), (1, A.pinkLow)]))
    }
    func edge(_ c: GraphicsContext, _ shape: Path, _ color: UInt32, _ width: CGFloat = 8, _ alpha: Double = 1) {
        c.stroke(shape, with: .color(hex(color, alpha)), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }
    func fur(_ c: GraphicsContext, _ shape: Path) {                // soft fringe and thin edge of a furry silhouette; the fill comes after
        edge(c, shape, A.fringe, 24, 0.25)
        edge(c, shape, A.fringe, 15, 0.32)
        edge(c, shape, A.pinkEdge, 8, 0.5)
    }
    func fade(_ c: GraphicsContext, _ shape: Path, _ color: UInt32, _ from: Double, _ to: Double) {   // stripe that melts away downwards
        let box = shape.boundingRect
        c.fill(shape, with: .linearGradient(Gradient(colors: [hex(color, from), hex(color, to)]),
                                            startPoint: pt(box.midX, box.minY), endPoint: pt(box.midX, box.maxY)))
    }
    func shine(_ c: GraphicsContext, _ shape: Path, _ alpha: Double) {
        c.fill(shape, with: .color(.white.opacity(alpha)))
    }
    // Soft oval without a blur pass: solid up to `solid` of its radius, then fading to nothing
    func soft(_ c: GraphicsContext, _ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat,
              _ color: UInt32, _ alpha: Double, solid: CGFloat = 0) {
        var q = c
        q.translateBy(x: cx, y: cy)
        q.scaleBy(x: 1, y: ry / rx)
        let stops: [Gradient.Stop] = [Gradient.Stop(color: hex(color, alpha), location: 0),
                                      Gradient.Stop(color: hex(color, alpha), location: solid),
                                      Gradient.Stop(color: hex(color, 0), location: 1)]
        q.fill(ellipse(0, 0, rx, rx), with: .radialGradient(Gradient(stops: stops), center: pt(0, 0), startRadius: 0, endRadius: rx))
    }
    // The opposite of soft: clear inside, shaded towards the rim of the oval
    func rimShade(_ c: GraphicsContext, _ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat,
                  _ color: UInt32, _ alpha: Double, from: CGFloat) {
        var q = c
        q.translateBy(x: cx, y: cy)
        q.scaleBy(x: 1, y: ry / rx)
        let stops: [Gradient.Stop] = [Gradient.Stop(color: hex(color, 0), location: 0),
                                      Gradient.Stop(color: hex(color, 0), location: from),
                                      Gradient.Stop(color: hex(color, alpha), location: 1)]
        q.fill(ellipse(0, 0, rx, rx), with: .radialGradient(Gradient(stops: stops), center: pt(0, 0), startRadius: 0, endRadius: rx))
    }
    func paintCells(_ c: GraphicsContext, _ cells: A.ScaleSet) {
        c.fill(cells.mint, with: .color(hex(A.scaleMint)))
        c.fill(cells.pink, with: .color(hex(A.scalePink)))
        c.fill(cells.cream, with: .color(hex(A.scaleCream)))
        edge(c, cells.lines, A.tealLine, 8, 0.55)
    }
    func paintScales(_ c: GraphicsContext, _ field: Path, _ cells: A.ScaleSet) {
        fill(c, field, A.scaleMint, A.scaleLow)
        var q = c
        q.clip(to: field)
        paintCells(q, cells)
    }

    // Tail angle around (610, 730): the glow and the tail share it
    var wag: CGFloat = CGFloat(sin(t * 2.1)) * 6 * (1 - 0.6 * sleep)
    if panic { wag = CGFloat(sin(t * 11)) * 12 }
    wag = wag * (1 - swingAmp) + swingAmp * (28 * swing - 8)

    // 2. Glow (§4.4): one path per pass, so the overlap of tail and body is not brighter
    if !s.noGlow {
        let turn = CGAffineTransform(translationX: 610, y: 730).rotated(by: wag * .pi / 180).translatedBy(x: -610, y: -730)
        var aura = A.aura
        aura.addPath(A.tailAura.applying(turn))
        for (radius, alpha) in [(55.0, 0.46), (14.0, 0.28)] {
            var glow = base
            glow.addFilter(.blur(radius: radius))
            glow.opacity = alpha
            glow.fill(aura, with: .color(hex(A.glow)))
        }
    }
    // 3. Soft ground shadow (§4.7)
    if !s.airborne {
        base.fill(ellipse(455, 792, 168, 18), with: .radialGradient(Gradient(colors: [hex(A.shadow, 0.30), hex(A.shadow, 0)]),
                                                                    center: pt(455, 792), startRadius: 0, endRadius: 168))
    }

    // 4. Tail: hangs on the right hip, wags on its own
    var tail = base
    tail.rotate(wag, around: pt(610, 730))
    for spike in A.tailSpikes {
        fill(tail, spike, A.coralTop, A.coralLow)
        edge(tail, spike, A.coralEdge, 8, 0.6)
    }
    paintScales(tail, A.tail, A.tailScales)
    var tailIn = tail
    tailIn.clip(to: A.tail)
    edge(tailIn, A.tailUnder, A.tealLine, 46, 0.35)                // cream underside with a thin soft seam
    edge(tailIn, A.tailUnder, A.hornTop, 34)
    edge(tail, A.tail, A.tealLine, 8, 0.6)
    for petal in A.finPetals {
        fill(tail, petal, A.coralTop, A.coralLow)
        edge(tail, petal, A.coralEdge, 8, 0.6)
    }
    soft(tail, 768, 540, 17, 24, 0xFFD2C8, 0.7)
    soft(tail, 741, 546, 12, 18, 0xFFD2C8, 0.55)

    // 5. Body: pink plush pear, loose scale cells on the hips, big white belly
    fur(base, A.body)
    plush(base, A.body)
    var bodyIn = base
    bodyIn.clip(to: A.body)
    bodyIn.fill(A.bodyShape, with: .linearGradient(Gradient(colors: [hex(A.pinkShade, 0), hex(A.pinkShade, 0.34)]),
                                                   startPoint: pt(455, 680), endPoint: pt(455, 782)))
    edge(bodyIn, A.bodyPile, A.pinkEdge, 8, 0.4)
    for side in [-1, 1] as [CGFloat] {
        var half = bodyIn
        half.scale(side, 1, around: pt(455, 0))
        paintCells(half, A.hipCells)
    }
    fill(base, A.belly, A.whiteTop, A.whiteLow)
    rimShade(base, 455, 640, 95, 134, A.bellyRim, 0.55, from: 0.7)  // no line: the rim itself turns pink-brown
    soft(bodyIn, 455, 512, 186, 62, A.pinkShade, 0.42, solid: 0.3)   // the big head's shadow on the chest

    // 6. Feet: plump white paws in front of the body, each half lifts on its own
    for side in [-1, 1] as [CGFloat] {
        var foot = base
        let kick: CGFloat = panic ? CGFloat(sin(t * 10 + Double(side))) * 14 : 0
        let stamp: CGFloat = side > 0 && (s.tapping || s.stomping) ? max(0, CGFloat(sin(t * 12))) * 20 : 0
        let stomp: CGFloat = s.rage * max(0, side * CGFloat(sin(t * 21))) * 22
        let walk: CGFloat = max(0, step * side) * 24
        foot.translateBy(x: 0, y: kick - walk - stamp - stomp)
        foot.scale(side, 1, around: pt(455, 0))
        fur(foot, A.footCuff)
        fill(foot, A.footCuff, A.trimTop, A.trimLow)
        fill(foot, A.foot, A.whiteTop, A.whiteLow)
        edge(foot, A.toes, A.toeLine, 8, 0.6)
        edge(foot, A.foot, A.whiteEdge, 8, 0.85)
    }

    // 7. Arm poses. Angle from hanging down: 0 hangs, 90 horizontal, 180 up, negative = towards the chest.
    //    At rest both paws are held up in front of the chest: angle -57.5, reach 0.584 puts them at (455 +- 74, 588).
    let rageUp: CGFloat = smooth01(seg(s.rage, 0.02, 0.3))
    var arms: [ArmPose] = []
    for side in [-1, 1] as [CGFloat] {
        let phase = Double(side)
        let wave = s.waving && side > 0
        var angle: CGFloat = -57.5 + CGFloat(sin(t * 2.3)) * 2
        angle += step * side * 8 + sleep * 7.8                     // asleep the paws sink 14 units
        var reach: CGFloat = 0.584 + sleep * 0.062
        var rest: CGFloat = 1                                      // 1 = toes point down the screen, 0 = along the arm
        func move(_ toAngle: CGFloat, _ toReach: CGFloat, _ k: CGFloat, keepRest: Bool = false) {
            angle += (toAngle - angle) * k
            reach += (toReach - reach) * k
            if !keepRest { rest *= 1 - k }
        }
        if panic {
            if s.grab == nil {
                move(88 + CGFloat(sin(t * 12 + phase)) * 22, 1.15, 1)
            } else {
                move(side * s.hangLimb, 1, 1)
            }
        } else {
            if s.stomping && side > 0 {
                move(118 + CGFloat(sin(t * 15)) * 10, 1.15, 1)
            } else if wave {
                move(141, 1.47, 1)                                 // palm beside the face, at eye to mouth height
            } else if s.posing {
                move(122 + CGFloat(sin(t * 3)) * 3, 1.15, 1)       // low shoulders: 122 makes the V
            } else if s.stretching {
                move(116 + CGFloat(sin(t * 2.2)) * 14, 1.2, 1)
            } else {
                let tapWave: Double = sin(t * 17 + (side > 0 ? Double.pi : 0))
                let tap: CGFloat = max(0, CGFloat(tapWave))
                move(-8 + 14 * tap, 0.96 - 0.36 * tap, s.typing, keepRest: true)   // paws hit the keys in turn
                angle += s.music * CGFloat(sin(t * 8 + phase)) * 6
                move(70, 1.05, s.yawn)
                // alevFire: arms open with the breath, then brace while blowing
                move(-4, 0.84, inhale)
                move(48, 0.95, blow)
                // alevTail: flails while it tips over
                move(96 + CGFloat(sin(t * 13 + phase)) * 20, 1.15, tip)
                // alevRoar: paws under the chin, claws up, then one paw over the mouth
                move(-72, 0.6, crouch, keepRest: true)
                move(140 + CGFloat(sin(t * 9 + phase)) * 3, 1.25, rise)
                if side > 0 { move(-135.6, 1.4, shy) }             // palm centre lands on (464, 412)
            }
            move(142 + CGFloat(sin(t * 10 + phase)) * 8, 1.22, rageUp)
        }
        let ge: CGFloat = !panic && s.gesture != nil && side == s.gestureSide ? gestureEnv(s.gestureP) : 0
        let gestureAngle: CGFloat = s.pushing ? 92 : 128           // pushing a window: flat palm at chest height
        let gestureReach: CGFloat = s.pushing ? 1.24 : 1.57
        move(gestureAngle, gestureReach, ge)
        let hg = hugArm(s, side: side, panic: panic)
        let hp = hugPose(s, side: side)
        move(hp.deg, hp.reach, hg)                                 // exactly hp.reach at a full hug

        var kind: PetGesture? = nil
        if ge > 0.28 {
            kind = s.gesture
        } else if hg > 0.3 || rise > 0.35 || (wave && rageUp < 0.4) {
            kind = .open
        } else if rageUp >= 0.4 || (s.stomping && side > 0) {
            kind = .fist
        }
        arms.append((side: side, angle: angle, reach: reach, rest: rest, kind: kind, wave: wave))
    }

    var hands: [(GraphicsContext, PetGesture)] = []                // fingered hands are drawn last (§5)
    func paintArm(_ pose: ArmPose) {
        let l: CGFloat = A.armLength * pose.reach
        var arm = base
        arm.translateBy(x: 455 + pose.side * 140, y: 546)
        arm.scaleBy(x: pose.side, y: 1)
        arm.rotate(by: .degrees(Double(-pose.angle)))
        let sleeve = A.sleeve(l)
        fur(arm, sleeve)
        plush(arm, sleeve)
        var sleeveIn = arm
        sleeveIn.clip(to: sleeve)
        paintCells(sleeveIn, A.sleeveCells)
        if pose.rest < 0.98 {                                      // the fluffy cuff only shows on a stretched arm, not at rest
            var wrist = arm
            wrist.opacity = Double(1 - pose.rest)
            wrist.translateBy(x: 0, y: l - 36)
            fur(wrist, A.cuff)
            fill(wrist, A.cuff, A.trimTop, A.trimLow)
        }
        var end = arm
        end.translateBy(x: 0, y: l)
        if let kind = pose.kind {
            let flutter: CGFloat = pose.wave ? CGFloat(sin(t * 9)) * 14 : 0
            end.rotate(by: .degrees(Double(pose.angle + flutter)))
            end.scaleBy(x: 0.9, y: 0.9)
            hands.append((end, kind))
        } else {
            end.rotate(by: .degrees(Double(pose.angle * pose.rest)))
            soft(end, 0, 8, 57, 52, A.shadow, 0.24 * Double(pose.rest), solid: 0.7)   // lifts the paw off the white belly
            fill(end, A.paw, A.whiteTop, A.whiteLow)
            edge(end, A.pawToes, A.toeLine, 8, 0.6)
            edge(end, A.paw, A.whiteEdge, 8, 0.85)
        }
    }
    // Raised arms go in front of the hood, resting arms tuck under its trim. The switch happens near horizontal,
    // where the arm does not touch the head, so nothing pops.
    func inFront(_ pose: ArmPose) -> Bool { abs(pose.angle) > 96 || (shy > 0.01 && pose.side > 0) }
    for pose in arms where !inFront(pose) { paintArm(pose) }

    // 8. Head group: hood, trim, face and dragon face share one transform
    var head = base
    let headDrop: CGFloat = s.headDY + sleep * 17 + s.bored * 8
    let headAct: CGFloat = blow * 12 - inhale * 10 + crouch * 10 + shy * 6
    head.translateBy(x: shake, y: headDrop + headAct)
    let lag: CGFloat = s.grab == nil ? 0 : max(-24, min(24, (s.hangLimb - s.hang) * 0.5))
    var nod: CGFloat = step * 3 + sleep * 7 + lag
    nod += s.music * CGFloat(sin(t * 8)) * 6
    nod += CGFloat(sin(t)) * 1.4
    nod += shy * 5 - inhale * 4
    head.rotate(nod, around: pt(455, 505))

    var dragon = head                                              // the clickable object: springs on the hood, which continues under it
    dragon.translateBy(x: 0, y: s.brainDY * 0.5)
    dragon.rotate(s.brainTilt, around: pt(455, 260))
    if s.brainHover { dragon.scale(1.05, 1.05, around: pt(455, 230)) }

    for side in [-1, 1] as [CGFloat] {
        var half = head
        half.scale(side, 1, around: pt(455, 0))
        for spike in A.creamSpikes {
            fill(half, spike, A.hornTop, A.hornLow)
            edge(half, spike, A.hornEdge, 8, 0.6)
        }
        for spike in A.coralSpikes {
            fill(half, spike, A.coralTop, A.coralLow)
            edge(half, spike, A.coralEdge, 8, 0.6)
        }
    }
    if s.brainHover {
        var halo = dragon
        halo.scale(1.1, 1.1, around: pt(455, 170))
        halo.addFilter(.blur(radius: 14))
        for side in [-1, 1] as [CGFloat] {
            var half = halo
            half.scale(side, 1, around: pt(455, 0))
            half.fill(A.horn, with: .color(hex(A.glare, 0.95)))
        }
        halo.fill(A.backFin, with: .color(hex(A.glare, 0.95)))
    }
    for side in [-1, 1] as [CGFloat] {
        var half = dragon
        half.scale(side, 1, around: pt(455, 0))
        fill(half, A.horn, A.hornTop, A.hornLow)
        edge(half, A.horn, A.hornEdge, 8, 0.8)
        shine(half, ellipse(566, 110, 5, 9, rot: 8), 0.7)
    }

    // Hood: wide plush ball, light from the upper left
    fur(head, A.hood)
    plush(head, A.hood)
    var hoodIn = head
    hoodIn.clip(to: A.hood)
    hoodIn.fill(A.hood, with: .radialGradient(Gradient(colors: [hex(A.pinkShade, 0), hex(A.pinkShade, 0.36)]),
                                              center: pt(400, 246), startRadius: 170, endRadius: 330))
    soft(hoodIn, 346, 214, 150, 112, A.pinkLight, 0.9)
    edge(hoodIn, A.hoodPile, A.pinkEdge, 8, 0.32)
    var trimShade = hoodIn
    trimShade.translateBy(x: 0, y: 9)
    trimShade.fill(A.trim, with: .color(hex(A.pinkShade, 0.24)))

    // Fluffy trim: two soft layers and curly puffs, no lines; then the face opening on top of it
    fill(head, A.trim, A.trimTop, A.trimLow)
    fill(head, A.trimInner, A.innerTop, A.innerLow)
    var puffShade = head
    puffShade.translateBy(x: 1, y: 4)
    puffShade.fill(A.trimPuffs, with: .color(hex(A.pinkLow, 0.14)))
    head.fill(A.trimPuffs, with: .color(hex(A.pinkLight, 0.24)))

    // Mouth opening 0 ... 1: 0.4 = small slot, 1 = closed "w", 1.3 = scream
    let blowing = blow > 0.4
    var open: CGFloat = max(seg(s.mouth, 1.02, 1.3), 0.3 * (1 - seg(s.mouth, 0.42, 0.62)))
    open = max(open, s.yawn, s.rage * 0.95)
    open = max(open, rise, dizzy * 0.3)
    if panic { open = max(open, 0.62) }
    if surprised { open = max(open, 0.3) }
    if proud { open = max(open, 0.24) }
    if s.posing { open = max(open, 0.42) }

    fill(head, A.face, A.furTop, A.furLow)
    var faceIn = head
    faceIn.clip(to: A.face)
    func paintMuzzle(_ color: UInt32, _ alpha: Double) {           // heart-like: two wide lobes and a narrow blaze, all soft
        for side in [-1, 1] as [CGFloat] {
            soft(faceIn, 455 + side * 50, 442, 116, 86, color, alpha, solid: 0.72)
        }
        soft(faceIn, 455, 356, 24, 64, color, alpha, solid: 0.35)
    }
    paintMuzzle(A.whiteTop, 1)
    soft(faceIn, 455, 502, 130, 44, 0xEFC4B4, 0.6)
    let blushGrow: CGFloat = 1 + 0.5 * inhale + 0.4 * shy
    let blushAlpha: Double = min(0.9, 0.6 * Double(blushGrow))
    for side in [-1, 1] as [CGFloat] {
        soft(faceIn, 455 + side * 112, 398, 41 * blushGrow, 29 * blushGrow, A.blush, blushAlpha, solid: 0.3)
    }
    // The trim's soft shade on the forehead and temples
    faceIn.fill(A.face, with: .radialGradient(Gradient(colors: [hex(A.faceShade, 0), hex(A.faceShade, 0.35)]),
                                              center: pt(455, 432), startRadius: 130, endRadius: 190))
    let heat: CGFloat = angerTintAlpha(370, anger: s.anger, rage: s.rage)
    if heat > 0.01 {                                               // anger colours only the kitten's face; the muzzle stays readable
        faceIn.fill(A.face, with: .color(hex(A.angry, Double(heat))))
        paintMuzzle(0xFFD9C8, Double(heat) * 0.34)
    }
    let stripeTone = mixHex(A.stripe, 0x9A2A24, heat)
    fade(faceIn, A.midStripe, stripeTone, 0.62, 0.3)
    for side in [-1, 1] as [CGFloat] {
        var half = faceIn
        half.scale(side, 1, around: pt(455, 0))
        fade(half, A.sideStripe, stripeTone, 0.62, 0.3)
        half.fill(A.cheekStripes, with: .color(hex(stripeTone, 0.45)))
    }
    for side in [-1, 1] as [CGFloat] {
        var half = head
        half.scale(side, 1, around: pt(455, 0))
        edge(half, A.whiskers, 0xFFFFFF, 8, 0.35)
    }

    // Neck pompom: sewn to the trim, so it moves with the head
    edge(head, A.pompom, A.pomPink, 12, 0.35)
    head.fill(A.pompom, with: .color(hex(A.pomPink)))
    rimShade(head, 455, 512, 22, 21.5, A.pinkEdge, 0.4, from: 0.45)
    soft(head, 449, 504, 13, 11, 0xFFE3E9, 0.8)

    if inhale > 0.02 {                                             // alevFire: cheeks full of air push over the trim
        for side in [-1, 1] as [CGFloat] {
            let cx: CGFloat = 455 + side * 114
            var puff = head
            puff.scale(inhale, inhale, around: pt(cx, 418))
            let cheek = ellipse(cx, 418, 48, 40)
            fill(puff, cheek, A.whiteTop, A.whiteLow)
            edge(puff, cheek, A.whiteEdge, 8, 0.8)
            soft(puff, cx, 422, 40, 28, A.blush, 0.85, solid: 0.3)
            shine(puff, ellipse(cx - 18, 398, 9, 5, rot: -30), 0.8)
        }
    }

    // Eyes: big round starry eyes
    let blinkPhase = CGFloat(t.truncatingRemainder(dividingBy: 4.2))
    let blink: CGFloat = max(0.1, min(1, abs(blinkPhase - 0.09) / 0.09))
    let fierce: CGFloat = max(s.anger, s.rage, max(rise * 0.75, blow * 0.6))
    var look = s.look
    look.x += (0.95 - look.x) * watchTail
    look.y += (0.75 - look.y) * watchTail
    look.x += (-0.8 - look.x) * shy
    look.y += (0.6 - look.y) * shy
    let squeezed = (fireOn && p > 0.05 && p < 0.39) || s.squint > 0.7
    let asleep = s.eyesRest || sleep > 0.5 || s.yawn > 0.6
    let swirly = dizzy > 0.3
    var lidDrop: CGFloat = s.bored * 0.46 + max(s.squint, s.yawn) * 0.8
    lidDrop = min(0.8, lidDrop + fierce * 0.17 + shy * 0.12)
    let lidTone = mixHex(A.lidFur, A.angry, heat)

    func openEye(_ side: CGFloat) {
        let x: CGFloat = 455 + side * 74, y: CGFloat = 346
        var e = head
        e.translateBy(x: look.x * 9, y: look.y * 9)
        e.scale(1, panic || surprised ? 1 : blink, around: pt(x, y))
        if panic {                                                 // scared: a white ring around a smaller iris
            let white = ellipse(x, y, 44, 48)
            shine(e, white, 1)
            edge(e, white, A.eyeRim)
        }
        let grow: CGFloat = panic ? 0.8 : (surprised ? 1.13 : (s.posing ? 1.05 : 1))
        e.scale(grow, grow, around: pt(x, y))
        // Rim under the iris: only its outer half shows
        let iris = ellipse(x, y, 35.5, 38.5)
        edge(e, iris, A.eyeRim, 8, 0.75)
        e.fill(iris, with: grad(iris, [(0, A.irisTop), (0.5, A.irisMid), (1, A.irisLow)]))
        var inner = e
        inner.clip(to: iris)
        soft(inner, x, y + 33, 34, 21, 0xFFC4EA, 0.8, solid: 0.15)
        inner.fill(ellipse(x, y - 3, 19, 21), with: .color(hex(A.pupil, 0.78)))
        shine(inner, ellipse(x + 12, y - 16, 11.5, 13.5), 1)
        shine(inner, ellipse(x - 16, y + 12, 5.5, 6), 0.95)
        inner.fill(ellipse(x - 6, y + 25, 3.8, 3.8), with: .color(hex(A.glintBlue)))
        inner.fill(ellipse(x + 8, y + 29, 3.4, 3.4), with: .color(hex(A.glintPink)))
        inner.fill(ellipse(x + 20, y + 15, 3.4, 3.4), with: .color(hex(A.glintBlue)))
        if panic || lidDrop <= 0.02 { return }
        let ly: CGFloat = y - 42 + 84 * lidDrop
        let slant: CGFloat = 10 * fierce * side                    // angry: the inner corner is cut lower
        let left = pt(x - 48, ly + slant), right = pt(x + 48, ly - slant)
        var lid = Path()
        lid.move(to: pt(x - 48, y - 62))
        lid.addLine(to: pt(x + 48, y - 62))
        lid.addLine(to: right)
        lid.addQuadCurve(to: left, control: pt(x, ly + 8))
        lid.closeSubpath()
        var lidIn = e                                              // a little wider than the eye, so no dark ring stays above the lid
        lidIn.clip(to: ellipse(x, y, 41, 44))
        lidIn.fill(lid, with: .color(hex(lidTone)))
        var rim = Path()
        rim.move(to: left)
        rim.addQuadCurve(to: right, control: pt(x, ly + 8))
        edge(lidIn, rim, A.eyeRim, 9)
    }
    for side in [-1, 1] as [CGFloat] {
        let x: CGFloat = 455 + side * 74, y: CGFloat = 346
        if panic {
            openEye(side)
        } else if swirly {
            var spin = head
            spin.translateBy(x: x, y: y)
            spin.scaleBy(x: side, y: 1)
            spin.rotate(by: .degrees(t.truncatingRemainder(dividingBy: 2) * 180))
            edge(spin, A.swirl, A.eyeRim, 9)
        } else if asleep {
            var arc = Path()
            arc.move(to: pt(x - 30, y + 2))
            arc.addQuadCurve(to: pt(x + 30, y + 2), control: pt(x, y + 32))
            edge(head, arc, A.eyeRim, 10)
        } else if squeezed {                                       // > <
            var wedge = Path()
            wedge.move(to: pt(x + side * 23, y - 20))
            wedge.addLine(to: pt(x - side * 21, y))
            wedge.addLine(to: pt(x + side * 23, y + 20))
            edge(head, wedge, A.eyeRim, 10)
        } else if proud || (s.posing && side > 0) {                // ^ ^, or a wink in the photo
            var arc = Path()
            arc.move(to: pt(x - 30, y + 12))
            arc.addQuadCurve(to: pt(x + 30, y + 12), control: pt(x, y - 32))
            edge(head, arc, A.eyeRim, 10)
        } else {
            openEye(side)
        }
        let worried = panic || surprised || tip > 0.4 || shy > 0.4
        if fierce > 0.04 || worried {
            let by: CGFloat = worried ? 281 : 289 + fierce * 15
            var brow = head
            brow.rotate(worried ? side * 12 : -side * fierce * 22, around: pt(x, by))
            var arch = Path()
            arch.move(to: pt(x - 24, by))
            arch.addQuadCurve(to: pt(x + 24, by), control: pt(x, by - 9))
            edge(brow, arch, A.browTone, 11, worried ? 1 : min(1, Double(fierce) * 3))
        }
    }

    // Mouth: opening under the "w", which stays on top as the upper lip
    if blowing {
        let o = ellipse(455, 410, 22, 17)
        fill(head, o, A.mouthTop, A.mouthLow)
        edge(head, o, A.mouthLine)
    } else {
        if open > 0.01 {
            let small: CGFloat = min(1, open / 0.2)
            let wide: CGFloat = max(0, (open - 0.2) / 0.8)
            let depth: CGFloat = 26 * small + 46 * wide
            let half: CGFloat = 21 + 12 * open
            let hole = A.mouth(half, depth)
            fill(head, hole, A.mouthTop, A.mouthLow)
            var throat = head
            throat.clip(to: hole)
            throat.fill(ellipse(455, 397 + depth * 0.92, half * 0.68, depth * 0.36), with: .color(hex(A.tongue)))
            if open > 0.38 {
                shine(throat, A.fang(455 - half + 12), 1)
                shine(throat, A.fang(455 + half - 12), 1)
            }
        }
        edge(head, A.lips, A.mouthLine, 8, 0.8)
    }
    fill(head, A.nose, A.nosePink, A.noseLow)
    shine(head, ellipse(449, 374, 5, 3, rot: -12), 0.75)
    drawAngerVein(head, at: pt(604, 222), t: t, anger: s.anger)    // on the light temple of the hood, clear of the dragon face

    // Dragon face on the hood
    if s.brainHover {
        var halo = dragon
        halo.addFilter(.blur(radius: 14))
        halo.fill(ellipse(455, 206, 156, 58), with: .color(hex(A.glare, 0.85)))
    }
    paintScales(dragon, A.crown, A.crownScales)
    var crest = dragon
    crest.scale(1, 1 + 0.15 * rise, around: pt(455, 140))
    fill(crest, A.backFin, A.coralTop, A.coralLow)
    edge(crest, A.backFin, A.coralEdge, 8, 0.6)
    fill(crest, A.frontFin, A.coralTop, A.coralLow)
    edge(crest, A.frontFin, A.coralEdge, 8, 0.6)
    soft(crest, 449, 110, 10, 12, 0xFFE0D8, 0.8)
    for side in [-1, 1] as [CGFloat] {
        let x: CGFloat = 455 + side * 84
        soft(dragon, 455 + side * 124, 216, 18, 17, 0xFF86A2, 0.85, solid: 0.55)
        if rise > 0.05 { soft(dragon, x, 186, 42, 42, A.glare, Double(rise), solid: 0.4) }
        let toyEye = ellipse(x, 186, 20, 20)
        fill(dragon, toyEye, mixHex(A.toyEyeTop, 0xFFF3B0, rise), mixHex(A.toyEyeLow, A.glare, rise))
        if rise > 0.05 { edge(dragon, toyEye, A.hornEdge, 8, 0.8 * Double(rise)) }
        shine(dragon, ellipse(x + 6, 178, 6, 7), 0.95)
        shine(dragon, ellipse(x - 7, 194, 3.2, 3.2), 0.75)
    }
    fill(dragon, A.gum, A.coralTop, A.coralLow)
    edge(dragon, A.gum, A.coralEdge, 8, 0.35)
    for side in [-1, 1] as [CGFloat] {                             // fangs in front of gum and trim; the edge lies under the white
        var half = dragon
        half.scale(side, 1, around: pt(455, 0))
        edge(half, A.toyFang, A.toeLine, 8, 0.7)
        half.fill(A.toyFang, with: .color(.white))
    }
    fill(dragon, A.snout, A.tealTop, A.tealLow)
    edge(dragon, A.snout, A.tealLine, 8, 0.6)
    soft(dragon, 430, 201, 46, 14, 0xF2FFFA, 0.75)
    for side in [-1, 1] as [CGFloat] {
        dragon.fill(ellipse(455 + side * 24, 211, 9, 6.5, rot: side * 18), with: .color(hex(A.nostril)))
    }

    // 9. Raised arms in front of the hood
    for pose in arms where inFront(pose) { paintArm(pose) }

    // 10. alevFire: a soft flame out of the mouth whose tip breaks up into three hearts.
    //     On a visit it turns around the mouth towards the host (aimSide -1 left, 1 right; 0 = straight down).
    if fireOn && p > 0.37 && p < 0.80 {
        let aim: CGFloat = -62 * s.aimSide
        var breathOut = head
        if s.aimSide != 0 { breathOut.rotate(aim, around: pt(455, 410)) }
        breathOut.translateBy(x: 0, y: -60)                        // flame paths start at y 466, the mouth is at y 406
        let grown: CGFloat = smooth01(seg(p, 0.37, 0.46))
        let fade: CGFloat = 1 - smooth01(seg(p, 0.60, 0.67))
        if fade > 0.01 && grown > 0.01 {
            var fire = breathOut
            fire.opacity = Double(fade)
            let flickX: CGFloat = grown * (1 + CGFloat(sin(t * 14)) * 0.03)
            let flickY: CGFloat = grown * (1 + CGFloat(sin(t * 11)) * 0.03)
            fire.scale(flickX, flickY, around: pt(455, 470))
            if !s.noGlow {
                var warm = fire
                warm.addFilter(.blur(radius: 14))
                warm.fill(A.flame, with: .color(hex(A.flameOuter, 0.6)))
            }
            fire.fill(A.flame, with: .color(hex(A.flameOuter)))
            edge(fire, A.flame, A.flameEdge)
            var mid = fire
            mid.scale(0.7, 0.72, around: pt(455, 494))
            mid.fill(A.flame, with: .color(hex(A.flameMid)))
            var core = fire
            core.scale(0.4, 0.44, around: pt(455, 508))
            core.fill(A.flame, with: .color(hex(A.flameCore)))
        }
        let travel: CGFloat = smooth01(seg(p, 0.42, 0.54))
        let heartFade: CGFloat = 1 - smooth01(seg(p, 0.68, 0.79))
        if travel > 0.01 && heartFade > 0.01 {
            let drift: CGFloat = seg(p, 0.54, 0.80) * 14
            for (i, spot) in A.heartSpots.enumerated() {
                let hx: CGFloat = 455 + (spot.x - 455) * travel
                let hy: CGFloat = 596 + (spot.y - 596) * travel + drift
                let grow: CGFloat = (0.35 + 0.65 * travel) * (i == 1 ? 1.2 : 1)
                let rock: Double = sin(t * 5 + Double(i) * 2) * 8
                var heart = breathOut
                heart.opacity = Double(heartFade)
                heart.translateBy(x: hx, y: hy)
                heart.rotate(by: .degrees(rock - Double(aim)))     // hearts stay upright
                heart.scaleBy(x: grow, y: grow)
                fill(heart, A.heart, A.flameMid, A.flameOuter)
                edge(heart, A.heart, A.flameEdge)
                shine(heart, ellipse(-10, -10, 5, 4, rot: -35), 0.9)
            }
        }
    }

    // 11. Fingered hands last, on top of everything (§5, §8)
    for (hand, kind) in hands { drawHand(hand, kind: kind, pal: .alev) }
}

// MARK: - Alev: el paleti ve çapa noktaları

extension HandPal {
    static let alev = HandPal(skin: (0xFFF8F0, 0xF6E1D2), light: (0xFFFDF9, 0xFCEDE2), outline: 0xC08A7C, nail: 0xF2A0AE, tip: 0xFFCBD3)
}

extension CharFX {
    static let alev = CharFX(motes: [0xFF7FA6, 0xFAB8C8, 0x74BBA9, 0xFFD36B], accent: 0xFF5C93, drool: [0xFFD0DC, 0xFF8FA0],
                  dust: 0xC98A9A, sigh: 0xFFE3EA, mouthY: 398, brain: pt(455, 174), brainX: 320...590,
                  brainYs: 98...246, zY: 122, eyes: [pt(381, 346), pt(529, 346)], mouth: pt(455, 398), steamX: (236, 674), steamY: 270...330, top: 82, hand: .alev,
                  hugRest: pt(618, 570), hugPivot: pt(595, 546), hugHand: pt(595, 680))
}
