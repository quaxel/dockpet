import SwiftUI

// MARK: - Puf

// Uyarlama: kullanıcının verdiği referans görseldeki, beyaz ışıktan yapılmış minik hayalet; beyaz gövde, ucu sağa kıvrılan kukuleta, siyah iri gözler ve oranlar ondan alındı (art bible §1).
// Puf: a tiny, very shy lantern ghost made of white light; the star that dangles from its hood is everybody's night light.
// Quirks: pufFade (5.0 s: 0-18 % blushes, 18-34 % flippers over the mouth and fades, 34-66 % only the eyes look left and right,
// 66-82 % comes back, then peeks), pufFlicker (4.8 s: 0-30 % the lamp flickers, 30-52 % dark, 52-60 % puffs its cheeks,
// 60 % pops back on, then ^ ^), pufFloat (6.0 s: 0-18 % squash and lift-off, 18-80 % floats on a ghost wisp, then lands).
// Visit only: pufThrough (turns transparent while it glides through the host).
enum PufArt {
    // Palette: milky white light, cool shades; the silhouette ends in a soft light rim, parts are separated by shade, not lines
    static let white: UInt32 = 0xFFFFFF, pearl: UInt32 = 0xF4F1FF, low: UInt32 = 0xDAD5FC
    static let blue: UInt32 = 0xCDEBFF, lilac: UInt32 = 0xC9B8FF, peach: UInt32 = 0xFFDDBF
    static let edge: UInt32 = 0x9384EC, rimLight: UInt32 = 0xB9AEFF, shade: UInt32 = 0xB3A8F2, veil: UInt32 = 0xC9BEFF
    static let collarLow: UInt32 = 0xE3DEFD, mittTip: UInt32 = 0xDDD5FD
    static let glow: UInt32 = 0x6F4DFF, ground: UInt32 = 0x3F2F9E
    static let night: UInt32 = 0x483E8A, faceNight: UInt32 = 0x8D86C4       // lamp out: white falls to about 0x5A5196, the face stays lighter
    static let galaxy: UInt32 = 0x8E7BEF, galaxyMid: UInt32 = 0xBDB0F8
    static let bandTop: UInt32 = 0xCFCBF6, bandLow: UInt32 = 0xE4ECFF
    static let face: UInt32 = 0xFAF8FF, faceLow: UInt32 = 0xE4E0FB, chin: UInt32 = 0xD3ECFF
    static let eye: UInt32 = 0x0A0712, eyeGlow: UInt32 = 0x3A2C6E
    static let lidEdge: UInt32 = 0x8E80E6
    static let lip: UInt32 = 0x5A4E8C, mouthLine: UInt32 = 0x4A3F7A, mouthIn: UInt32 = 0x4B2A7E, mouthDeep: UInt32 = 0x35195F
    static let tongue: UInt32 = 0xFF9CC4, blush: UInt32 = 0xF3B6E6, heat: UInt32 = 0xFF3B30
    static let starTop: UInt32 = 0xFFF3A8, starShade: UInt32 = 0xFFB733, starEdge: UInt32 = 0xE08A12, thread: UInt32 = 0xE8B04A
    static let dullTop: UInt32 = 0xB3ADD6, dull: UInt32 = 0x8D86B8, dullEdge: UInt32 = 0x6B649C   // the lamp when it is out
    static let halo: UInt32 = 0xFFC02E, hoverHalo: UInt32 = 0xFFE36B, ray: UInt32 = 0xFFC83D

    // Hood: a drop, x 226...684, widest at y 392, tucked in to x 305...605 at y 497; the tip hooks over to the right.
    // The hook is a round finger about 34 thick, its end near (606, 118).
    static let hood = svgPath("M552 94 C578 94 604 98 612 108 C620 119 614 134 600 136 C590 137 582 138 577 145 C571 153 571 162 575 174 C583 200 632 234 660 290 C678 327 684 360 684 392 C684 440 660 478 605 497 C560 522 350 522 305 497 C250 478 226 440 226 392 C226 296 296 214 376 164 C436 126 492 94 552 94 Z")
    // Hover: the same hood with its hook 7 % bigger around hookRoot; hookEnd moves by hookShift and takes the star along.
    static let hoodHover = svgPath("M556 89 C584 89 612 93 620 104 C629 115 623 131 608 134 C597 135 588 136 583 143 C577 152 577 161 579 174 C586 200 632 234 660 290 C678 327 684 360 684 392 C684 440 660 478 605 497 C560 522 350 522 305 497 C250 478 226 440 226 392 C226 296 296 214 376 164 C436 126 492 89 556 89 Z")
    static let hookRoot = pt(490, 170), hookShift = pt(8, -3)
    // The hood 5 % bigger (its edge included): a raised arm is drawn again inside it, in front of the head.
    static let hoodOver = hood.applying(CGAffineTransform(translationX: 455, y: 300).scaledBy(x: 1.05, y: 1.05).translatedBy(x: -455, y: -300))
    // Opening: a wide soft triangle, widest (x 279...631) at cheek height, its lower ends tucked in to x 315...595.
    static let opening = svgPath("M440 206 C458 206 478 214 504 230 C582 278 631 338 631 402 C631 448 618 482 595 500 C560 516 350 516 315 500 C292 482 279 448 279 402 C279 336 326 272 388 232 C405 221 422 206 440 206 Z")
    static let faceShape = ellipse(455, 368, 152, 118)
    // Drooping collar: follows the hood's bottom, 41 high in the middle, a round lobe 52 high hangs at each end.
    static let collar = svgPath("M287 518 C287 502 299 492 314 495 C360 506 408 507 455 507 C502 507 550 506 596 495 C611 492 623 502 623 518 C623 536 612 547 597 546 C580 545 566 540 550 541 C520 543 490 548 455 548 C420 548 390 543 360 541 C344 540 330 545 313 546 C298 547 287 536 287 518 Z")
    static let pleats = svgPath("M438 508 Q429 528 435 546 M472 508 Q481 528 475 546")

    // Translucent veil behind the body: left lobe near (300, 725), the right one drifts to (690, 712).
    static let drape = svgPath("M370 505 C330 570 300 640 290 700 C287 722 296 734 316 733 C380 730 420 720 455 716 C520 722 610 742 664 736 C692 733 700 716 690 698 C664 640 600 560 545 505 Z")
    static let drapeSpecks: Path = {
        var p = Path()
        p.addPath(PufArt.twinkle(673, 694, 9))
        p.addPath(PufArt.twinkle(622, 702, 8))
        p.addPath(ellipse(648, 710, 4, 4))
        p.addPath(ellipse(606, 722, 4, 4))
        p.addPath(ellipse(668, 722, 4, 4))
        p.addPath(ellipse(638, 727, 4, 4))
        return p
    }()

    // Body: a bell that melts into a curled wisp (pufFloat). Both outlines have the same 28 points: start, then nine curves.
    static let bellRest: [CGPoint] = [
        pt(365, 480),
        pt(345, 500), pt(336, 520), pt(333, 540),
        pt(326, 590), pt(313, 630), pt(313, 684),                           // widest: half-width 142
        pt(313, 704), pt(318, 718), pt(324, 734),                           // tapers in; the legs carry the line on
        pt(362, 742), pt(410, 746), pt(455, 746),
        pt(480, 746), pt(505, 745), pt(530, 743),
        pt(552, 741), pt(570, 738), pt(586, 734),
        pt(592, 718), pt(597, 704), pt(597, 684),
        pt(597, 630), pt(584, 590), pt(577, 540),
        pt(574, 520), pt(565, 500), pt(545, 480)
    ]
    static let bellWisp: [CGPoint] = [
        pt(365, 480),
        pt(345, 500), pt(336, 520), pt(333, 540),
        pt(328, 590), pt(316, 632), pt(319, 668),
        pt(323, 706), pt(350, 732), pt(384, 748),
        pt(424, 766), pt(446, 780), pt(470, 800),
        pt(486, 813), pt(520, 824), pt(532, 806),
        pt(542, 790), pt(518, 786), pt(524, 770),
        pt(530, 752), pt(592, 730), pt(593, 668),
        pt(594, 632), pt(582, 590), pt(577, 540),
        pt(574, 520), pt(565, 500), pt(545, 480)
    ]
    static func bell(_ m: CGFloat, _ wave: CGFloat) -> Path {      // m: 0 bell, 1 wisp; wave: sideways drift of the wisp's end
        func at(_ i: Int) -> CGPoint {
            let a = bellRest[i], b = bellWisp[i]
            let drift: CGFloat = i >= 11 && i <= 19 ? wave * m : 0
            return pt(a.x + (b.x - a.x) * m + drift, a.y + (b.y - a.y) * m)
        }
        var p = Path()
        p.move(to: at(0))
        for k in stride(from: 1, to: 26, by: 3) {
            p.addCurve(to: at(k + 2), control1: at(k), control2: at(k + 1))
        }
        p.closeSubpath()
        return p
    }
    static let body = PufArt.bell(0, 0)
    // Right leg, a round stub; the left one is mirrored. Together they leave an arch about 60 wide and 43 high.
    static let leg = svgPath("M455 690 L455 746 C476 746 486 760 490 774 C493 785 502 789 514 789 L540 789 C566 789 576 774 582 752 C590 728 597 712 597 690 Z")
    // Shape of the glow at rest: its arch is much wider than the one between the legs, so no violet block shows there.
    static let glowBody = svgPath("M365 480 C345 500 336 520 333 540 C326 590 313 630 313 684 C313 716 322 736 330 758 C336 778 350 789 370 789 L396 789 C402 696 508 696 514 789 L540 789 C560 789 574 778 580 758 C588 736 597 716 597 684 C597 630 584 590 577 540 C574 520 565 500 545 480 Z")

    // Arm space: origin at the shoulder, hanging down (+y). `end`: length to the round tip, which keeps its shape when the arm stretches.
    static let shoulderX: CGFloat = 120, shoulderY: CGFloat = 560, armLength: CGFloat = 100, armEnd: CGFloat = 124
    static func flipper(_ end: CGFloat, _ w: CGFloat) -> Path {             // the end is a round mitten of radius w
        let cap: CGFloat = end - w, mid: CGFloat = (end - w) * 0.45, round: CGFloat = w * 0.55
        var p = Path()
        p.move(to: pt(-24, -12))
        p.addCurve(to: pt(0, -32), control1: pt(-24, -24), control2: pt(-13, -32))
        p.addCurve(to: pt(24, -12), control1: pt(13, -32), control2: pt(24, -24))
        p.addCurve(to: pt(w, cap), control1: pt(25, mid * 0.5), control2: pt(w, mid))
        p.addCurve(to: pt(0, end), control1: pt(w, cap + round), control2: pt(round, end))
        p.addCurve(to: pt(-w, cap), control1: pt(-round, end), control2: pt(-w, cap + round))
        p.addCurve(to: pt(-24, -12), control1: pt(-w, mid), control2: pt(-25, mid * 0.5))
        p.closeSubpath()
        return p
    }
    static let arm = PufArt.flipper(124, 34)

    // Star-lantern: ten rounded corners, radius about 30 with its edge; dangles from the end of the hook.
    static let hookEnd = pt(606, 126), starC = pt(625, 184)
    static let star: Path = {
        var v: [CGPoint] = []
        for i in 0..<10 {
            let a: CGFloat = CGFloat(i) * CGFloat.pi / 5 - CGFloat.pi / 2
            let r: CGFloat = i % 2 == 0 ? 35 : 18.5
            v.append(pt(625 + r * cos(a), 184 + r * sin(a)))
        }
        var p = Path()
        p.move(to: pt(v[0].x * 0.3 + v[9].x * 0.7, v[0].y * 0.3 + v[9].y * 0.7))
        for i in 0..<10 {
            let r: CGFloat = i % 2 == 0 ? 7 : 6
            p.addArc(tangent1End: v[i], tangent2End: v[(i + 1) % 10], radius: r)
        }
        p.closeSubpath()
        return p
    }()

    // Tiny stars inside the see-through hook
    static func twinkle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
        let k: CGFloat = r * 0.28
        var p = Path()
        p.move(to: pt(x, y - r))
        p.addQuadCurve(to: pt(x + r, y), control: pt(x + k, y - k))
        p.addQuadCurve(to: pt(x, y + r), control: pt(x + k, y + k))
        p.addQuadCurve(to: pt(x - r, y), control: pt(x - k, y + k))
        p.addQuadCurve(to: pt(x, y - r), control: pt(x - k, y - k))
        p.closeSubpath()
        return p
    }
    static let specks: Path = {
        var p = Path()
        p.addPath(PufArt.twinkle(580, 113, 10))
        p.addPath(PufArt.twinkle(541, 126, 10))
        p.addPath(PufArt.twinkle(502, 121, 8))
        p.addPath(PufArt.twinkle(552, 152, 8))
        p.addPath(ellipse(599, 120, 4, 4))
        p.addPath(ellipse(566, 128, 4, 4))
        p.addPath(ellipse(557, 105, 4, 4))
        p.addPath(ellipse(527, 109, 4, 4))
        p.addPath(ellipse(519, 139, 4, 4))
        p.addPath(ellipse(482, 129, 4, 4))
        return p
    }()

    // pufFlicker: brightness of the lamp until this progress, then out until 60 %.
    static let flicker: [(until: CGFloat, light: CGFloat)] = [
        (0.04, 1), (0.07, 0.3), (0.12, 1), (0.145, 0.3), (0.17, 0.85), (0.20, 0.3),
        (0.245, 1), (0.27, 0.3), (0.285, 0.7), (0.30, 0.3), (0.60, 0)
    ]
}

func drawPuf(_ g: inout GraphicsContext, size: CGSize, t: Double, s: PetState) {
    typealias A = PufArt
    let sleep = s.sleep, panic = s.airborne || s.dragging, p = s.actP
    let pi = CGFloat.pi
    let dayBreath: Double = sin(t * 2.4) * (1 - Double(sleep))              // two constant frequencies mixed by sleep (§12)
    let nightBreath: Double = sin(t * 1.4) * Double(sleep)
    let breath: CGFloat = CGFloat(dayBreath + nightBreath) * (0.011 + sleep * 0.008)
    let step: CGFloat = s.walking ? sin(s.walkPhase) : 0

    // Quirk envelopes: 0, rises between a and b, holds, falls between c and d.
    func hold(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> CGFloat {
        smooth01(seg(p, a, b)) * (1 - smooth01(seg(p, c, d)))
    }
    let fading = s.act == .pufFade, flickering = s.act == .pufFlicker, floating = s.act == .pufFloat
    // pufFade
    let shy: CGFloat = fading ? hold(0.02, 0.15, 0.88, 1) : 0
    let cover: CGFloat = fading ? hold(0.16, 0.28, 0.82, 0.95) : 0
    let vanish: CGFloat = fading ? hold(0.22, 0.34, 0.66, 0.82) : 0
    let wander: CGFloat = fading ? hold(0.34, 0.38, 0.63, 0.68) : 0
    let peek: CGFloat = fading ? hold(0.80, 0.87, 0.94, 1) : 0
    let through: CGFloat = s.act == .pufThrough ? sin(pi * p) : 0
    let ghost: CGFloat = max(0.1, 1 - 0.86 * vanish - 0.72 * through)       // opacity of the whole body
    // pufFlicker
    var light: CGFloat = 1 - 0.55 * sleep                                   // lamp: 1 awake, 0.45 as a night light
    var pop: CGFloat = 0
    if flickering {
        if p < 0.60 {
            light = A.flicker.first(where: { p < $0.until })?.light ?? 0
        } else {
            pop = smooth01(seg(p, 0.60, 0.625)) * (1 - smooth01(seg(p, 0.67, 0.78)))
            light = smooth01(seg(p, 0.60, 0.62)) + 0.5 * pop                // overshoots to 1.5
        }
    }
    let lit: CGFloat = min(1, light)
    let dim: CGFloat = flickering ? 1 - lit : 0                             // darkness on the body and on the aura
    let scared: CGFloat = flickering ? hold(0.29, 0.33, 0.58, 0.62) : 0
    let handsUp: CGFloat = flickering ? hold(0.31, 0.38, 0.50, 0.56) : 0
    let puff: CGFloat = flickering ? hold(0.51, 0.54, 0.585, 0.61) : 0
    let relief: CGFloat = flickering ? hold(0.66, 0.70, 0.94, 0.99) : 0
    let hop: CGFloat = flickering ? sin(pi * seg(p, 0.60, 0.70)) * 3 : 0    // pt
    // pufFloat
    let fl: CGFloat = floating ? hold(0.10, 0.26, 0.80, 0.93) : 0
    let crouch: CGFloat = floating ? sin(pi * seg(p, 0, 0.16)) + sin(pi * seg(p, 0.90, 1)) : 0
    let bliss = floating && p > 0.35 && p < 0.60
    let sway: CGFloat = fl * CGFloat(sin(t * 1.9)) * 5
    let floatUp: CGFloat = fl * (62 + CGFloat(sin(t * 2.6)) * 5)            // SVG units

    // 1. Skeleton (§6)
    let shake: CGFloat = puff * CGFloat(sin(t * 41)) * 2.4 + scared * CGFloat(sin(t * 33)) * 0.8
    let tilt: CGFloat = s.tilt + s.spin + step * 4 + sway + shake
    let lift: CGFloat = abs(step) * 2.5 + floatUp * kScale + hop
    let stretch: (x: CGFloat, y: CGFloat) = (x: 1 + 0.07 * crouch, y: 1 - 0.07 * crouch)
    skeleton(&g, size: size, t: t, s: s, squash: (1 + s.squash * 0.9 - breath, 1 - s.squash + breath),
             stretch: stretch, tilt: tilt, lift: lift)                      // SVG units from here on
    let veil: Double = g.opacity
    g.opacity = veil * Double(ghost)                                        // every copy of g inherits the ghost opacity

    // Colour helpers; while the lamp is out the white body falls to dark indigo (k: how far a part falls).
    func tone(_ c: UInt32, _ k: CGFloat = 0.9) -> UInt32 { dim > 0.001 ? mixHex(c, A.night, k * dim) : c }
    func faceTone(_ c: UInt32) -> UInt32 { dim > 0.001 ? mixHex(c, A.faceNight, 0.94 * dim) : c }   // lighter: the black eyes stay readable
    func bloom(_ c: GraphicsContext, _ shape: Path, _ color: UInt32, _ alpha: CGFloat, at o: CGPoint, _ r: CGFloat, k: CGFloat = 0.9) {   // soft light in the shape
        let v = tone(color, k)
        let colors = Gradient(colors: [hex(v, Double(alpha)), hex(v, 0)])
        c.fill(shape, with: .radialGradient(colors, center: o, startRadius: 0, endRadius: r))
    }
    func vignette(_ c: GraphicsContext, _ shape: Path, _ color: UInt32, _ alpha: CGFloat, at o: CGPoint, _ r0: CGFloat, _ r1: CGFloat) {   // soft shade at the rim
        let v = tone(color)
        let colors = Gradient(colors: [hex(v, 0), hex(v, Double(alpha))])
        c.fill(shape, with: .radialGradient(colors, center: o, startRadius: r0, endRadius: r1))
    }
    func contour(_ c: GraphicsContext, _ shape: Path, _ width: CGFloat, _ color: UInt32) {   // the fills that follow hide its inner half
        c.stroke(shape, with: .color(hex(tone(color, 0.4))), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }
    // Separates white from white without a line: a slightly larger copy of the shape, 5 units lower, painted before it
    func softShade(_ c: GraphicsContext, _ shape: Path, around o: CGPoint, _ sx: CGFloat, _ sy: CGFloat) {
        var d = c
        d.translateBy(x: 0, y: 5)
        d.scale(sx, sy, around: o)
        d.fill(shape, with: .color(hex(tone(A.shade, 0.6), 0.28)))
    }

    // Transforms of the moving parts, each built on the context it is given.
    let nod: CGFloat = s.music * CGFloat(sin(t * 8)) * 6
    let lag: CGFloat = s.grab == nil ? 0 : max(-24, min(24, (s.hangLimb - s.hang) * 0.5))
    var headDrop: CGFloat = s.headDY + sleep * 15 + s.bored * 8
    headDrop += cover * 8 + scared * 6 - peek * 7
    var headTurn: CGFloat = step * 3 + sleep * 7 + nod + lag
    headTurn += CGFloat(sin(t)) * 1.4 - shy * 4 + peek * 7
    func headSpace(_ base: GraphicsContext) -> GraphicsContext {
        var c = base
        c.translateBy(x: 0, y: headDrop)
        c.rotate(headTurn, around: pt(455, 505))
        return c
    }
    func neckSpace(_ base: GraphicsContext) -> GraphicsContext {            // the collar follows the head a little
        var c = base
        c.translateBy(x: 0, y: headDrop * 0.6)
        c.rotate(headTurn * 0.4, around: pt(455, 515))
        return c
    }
    // Star-lantern: springs with brainDY and swings around the hook's end; it hangs, so it gives way to the head's turn
    var swing: CGFloat = s.brainTilt + CGFloat(sin(t * 1.3)) * 4 + nod * 1.2
    swing -= step * 4 + headTurn * 0.6
    let lampDY: CGFloat = s.brainDY + CGFloat(sin(t * 1.7)) * 2
    let lampSize: CGFloat = (s.brainHover ? 1.06 : 1) * (1 + 0.15 * pop)
    let hood: Path = s.brainHover ? A.hoodHover : A.hood                    // hover: hook and star grow together
    let hookShift: CGPoint = s.brainHover ? A.hookShift : .zero
    func lampSpace(_ head: GraphicsContext) -> GraphicsContext {
        var c = head
        c.opacity = veil * Double(max(0.45, ghost))
        c.translateBy(x: hookShift.x, y: hookShift.y + lampDY)
        c.rotate(swing, around: A.hookEnd)
        c.scale(lampSize, lampSize, around: A.starC)
        return c
    }
    func legSpace(_ base: GraphicsContext, _ side: CGFloat) -> GraphicsContext {
        var c = base
        let kick: CGFloat = panic ? CGFloat(sin(t * 10 + Double(side))) * 14 : 0
        let stamp: CGFloat = side > 0 && (s.tapping || s.stomping) ? max(0, CGFloat(sin(t * 12))) * 20 : 0
        let stomp: CGFloat = s.rage * max(0, side * CGFloat(sin(t * 21))) * 22
        let walk: CGFloat = max(0, step * side) * 24
        c.translateBy(x: 0, y: kick - walk - stamp - stomp)
        c.scale(side, 1, around: pt(455, 0))
        if fl > 0.01 { c.scale(1 - 0.8 * fl, 1 - 0.8 * fl, around: pt(527, 700)) }   // melts into the wisp
        return c
    }
    let torso: Path = fl > 0.01 ? A.bell(fl, CGFloat(sin(t * 3.1)) * 12) : A.body

    // Arms: angle from hanging down (90 horizontal, 180 up, negative inwards across the chest) and reach
    typealias Limb = (side: CGFloat, angle: CGFloat, reach: CGFloat, shape: Path, kind: PetGesture?, salute: Bool)
    var arms: [Limb] = []
    for side in [-1, 1] as [CGFloat] {
        var angle: CGFloat = 25 + step * side * 14 + CGFloat(sin(t * 2.3)) * 3
        var reach: CGFloat = 1
        let salute = s.waving && side > 0 && !panic
        let shakeFist = s.stomping && side > 0
        if panic {
            if s.grab == nil {
                angle = 98 + CGFloat(sin(t * 12 + Double(side))) * 24; reach = 1.15   // flails
            } else {
                angle = side * s.hangLimb                                   // hangs to the ground
            }
        } else if s.rage > 0.05 {
            angle = 146 + CGFloat(sin(t * 10 + Double(side))) * 8; reach = 2.05     // fists beside the head: (690, 390)
        } else if shakeFist {
            angle = 126 + CGFloat(sin(t * 15)) * 10; reach = 1.6
        } else if salute {
            angle = 135; reach = 1.95                                       // palm (713, 422): beside the face, eye to mouth height
        } else if s.posing {
            angle = 122 + CGFloat(sin(t * 3)) * 3; reach = 1.24             // V; the shoulders sit low, so above 96
        } else if s.stretching {
            angle = 130 + CGFloat(sin(t * 2.2)) * 16; reach = 1.28
        } else {
            angle += s.yawn * 85
            reach += s.yawn * 0.15
            let tapWave: CGFloat = CGFloat(sin(t * 17 + (side > 0 ? Double.pi : 0)))
            angle += s.typing * (26 + 26 * max(0, tapWave))
            angle -= sleep * 8
            // pufFade: the flippers come up in front of the chest, their tips meet over the mouth at (455, 398)
            angle += (-143.7 - angle) * cover
            reach += (1.62 - reach) * cover
            reach *= 1 - 0.22 * sin(pi * cover)
            // pufFlicker: flippers on the cheeks, mitten centre (455 +-143, 444)
            angle += (168.8 - angle) * handsUp
            reach += (1.23 - reach) * handsUp
            angle += relief * 26
            // pufFloat: spread and waving gently
            let glide: CGFloat = 74 + CGFloat(sin(t * 2.4 + Double(side))) * 9
            angle += (glide - angle) * fl
            reach += 0.12 * fl
        }
        let ge: CGFloat = !panic && s.gesture != nil && side == s.gestureSide ? gestureEnv(s.gestureP) : 0
        let hg = hugArm(s, side: side, panic: panic)
        let hp = hugPose(s, side: side)
        let gestureAngle: CGFloat = s.pushing ? 96 : 128                    // palm (729, 440), face height; chest height while pushing
        angle += (gestureAngle - angle) * ge
        reach += (1.95 - reach) * ge
        angle += (hp.deg - angle) * hg
        reach += (hp.reach - reach) * hg
        let kind: PetGesture? = ge > 0.28 ? s.gesture : (salute || hg > 0.3 ? .open : (s.rage > 0.05 || shakeFist ? .fist : nil))
        var shape = A.arm
        if kind != nil {
            shape = A.flipper(A.armLength * reach - 12, 28)                 // ends under the fingered hand
        } else if reach != 1 {
            shape = A.flipper(A.armEnd * reach, 34)
        }
        arms.append((side: side, angle: angle, reach: reach, shape: shape, kind: kind, salute: salute))
    }
    func armSpace(_ base: GraphicsContext, _ a: Limb) -> GraphicsContext {
        var c = base
        c.translateBy(x: 455 + a.side * A.shoulderX, y: A.shoulderY)
        c.scaleBy(x: a.side, y: 1)
        c.rotate(by: .degrees(Double(-a.angle)))
        return c
    }
    // `base` is in body coordinates and already clipped to what lies behind the arm (body, or the hood when it is raised)
    func shadeLimb(_ base: GraphicsContext, _ a: Limb) {
        var down = base
        down.translateBy(x: 0, y: 5)
        var c = armSpace(down, a)
        c.scaleBy(x: 1.12, y: 1.04)
        c.fill(a.shape, with: .color(hex(tone(A.shade, 0.6), 0.28)))
    }
    func paintLimb(_ base: GraphicsContext, _ a: Limb) {
        let colors = Gradient(stops: [.init(color: hex(tone(A.white)), location: 0),
                                      .init(color: hex(tone(A.white)), location: 0.6),
                                      .init(color: hex(tone(A.mittTip)), location: 1)])
        let c = armSpace(base, a)
        c.fill(a.shape, with: .linearGradient(colors, startPoint: pt(0, -30), endPoint: pt(0, A.armEnd * a.reach)))
    }

    // 2. Glow (§4.4) and the warm halo of the star; both off with noGlow
    if !s.noGlow {
        let aura: Double = veil * Double(ghost * (1 - dim))
        for (radius, alpha) in [(55.0, 0.55), (14.0, 0.40)] {
            var low = g
            low.addFilter(.blur(radius: radius)); low.opacity = alpha * aura
            low.fill(fl > 0.01 ? torso : A.glowBody, with: .color(hex(A.glow)))
            var high = headSpace(g)
            high.addFilter(.blur(radius: radius)); high.opacity = alpha * aura
            high.fill(A.hood, with: .color(hex(A.glow)))
        }
        if light > 0.01 {
            let wide: CGFloat = 1 + 0.4 * pop + CGFloat(sin(t * 2.1)) * 0.03
            var halo = lampSpace(headSpace(g))
            halo.scale(wide, wide, around: A.starC)
            halo.addFilter(.blur(radius: 20))
            halo.fill(ellipse(A.starC.x, A.starC.y, 50, 50), with: .color(hex(A.halo, Double(min(1, 0.8 * light)))))
        }
    }
    // 3. Soft ground shadow (§4.7): undoes the float's sway and lift, so it stays on the ground and shrinks
    if !s.airborne {
        var ground = g
        ground.rotate(-sway, around: pt(455, 792 + floatUp - 50 / kScale))
        ground.translateBy(x: 0, y: floatUp)
        ground.scale(1 - 0.32 * fl, 1, around: pt(455, 792))
        bloom(ground, ellipse(455, 792, 165, 18), A.ground, 0.30 * (1 - 0.5 * fl), at: pt(455, 792), 165, k: 0)
    }

    // Steps 4-10 are one local function: a see-through Puf draws its body parts into one layer (no outline shows through
    // another) and then its eyes and star on top. `g` in here is the context it is given, not the inout one.
    func paintAll(_ g: GraphicsContext, parts: Bool, eyes: Bool, star: Bool) {
        let head = headSpace(g), lamp = lampSpace(head)
        let sides: [CGFloat] = parts ? [-1, 1] : []                         // paired body parts; none in the eyes-and-star pass

        // Pearl shading in fixed coordinates: body and legs meet without a seam
        func pearl(_ c: GraphicsContext, _ shape: Path) {
            let milk = Gradient(stops: [.init(color: hex(tone(A.white)), location: 0),
                                        .init(color: hex(tone(A.pearl)), location: 0.55),
                                        .init(color: hex(tone(A.low)), location: 1)])
            c.fill(shape, with: .linearGradient(milk, startPoint: pt(455, 500), endPoint: pt(455, 792)))
            vignette(c, shape, A.low, 0.75, at: pt(455, 640), 92, 160)
            let core = Gradient(stops: [.init(color: hex(tone(A.white)), location: 0),      // pure white to 60 % of the half-width
                                        .init(color: hex(tone(A.white)), location: 0.58),
                                        .init(color: hex(tone(A.white), 0), location: 1)])
            c.fill(shape, with: .radialGradient(core, center: pt(455, 632), startRadius: 0, endRadius: 148))
            bloom(c, shape, A.blue, 0.75, at: pt(455, 812), 120)
        }

        if parts {
            // 4. Veil: translucent, behind everything; flutters with walking, panic and floating
            var wind: CGFloat = CGFloat(sin(t * 1.7)) * 0.03 + abs(step) * 0.05 + fl * 0.14
            if panic { wind += 0.12 + CGFloat(sin(t * 11)) * 0.06 }
            var drape = g
            drape.rotate(CGFloat(sin(t * 1.4)) * 1.3 - step * 3, around: pt(455, 505))
            drape.scale(1 + wind, 1 - wind * 0.3, around: pt(455, 505))
            let gauze = Gradient(colors: [hex(tone(A.veil), 0.5), hex(tone(A.veil), 0.2)])
            drape.fill(A.drape, with: .linearGradient(gauze, startPoint: pt(455, 540), endPoint: pt(455, 734)))
            drape.stroke(A.drape, with: .color(hex(tone(A.edge, 0.4), 0.3)), style: StrokeStyle(lineWidth: 8, lineJoin: .round))
            drape.fill(A.drapeSpecks, with: .color(hex(tone(A.white, 0.4), 0.9)))

            if s.brainHover {                                               // bright halo behind hook and star
                var shine = head
                shine.addFilter(.blur(radius: 12))
                shine.fill(ellipse(566, 116, 76, 44, rot: 10), with: .color(hex(A.hoverHalo, 0.85)))
                shine.fill(ellipse(A.starC.x + hookShift.x, A.starC.y + hookShift.y, 46, 46), with: .color(hex(A.hoverHalo, 0.95)))
            }

            // 5. The silhouette's rim: two soft light bands, then a faint edge. Each goes into a layer, so overlapping parts
            //    share one line; the fills below hide its inner half.
            for (width, color, alpha) in [(22.0, A.rimLight, 0.28), (14.0, A.rimLight, 0.35), (8.0, A.edge, 0.42)] {
                let w = CGFloat(width)
                var outline = g
                outline.opacity = g.opacity * alpha
                outline.drawLayer { o in
                    o.opacity = 1
                    contour(legSpace(o, -1), A.leg, w, color)
                    contour(legSpace(o, 1), A.leg, w, color)
                    contour(o, torso, w, color)
                    for a in arms { contour(armSpace(o, a), a.shape, w, color) }
                    contour(neckSpace(o), A.collar, w, color)
                    contour(headSpace(o), hood, w, color)
                }
            }

            // 6. Legs, body, arms (over the body, under collar and hood)
            pearl(legSpace(g, -1), A.leg)
            pearl(legSpace(g, 1), A.leg)
            pearl(g, torso)
            bloom(g, torso, A.shade, 0.42, at: pt(455, 540), 92)            // shade under the collar
            var behindArm = g
            behindArm.clip(to: torso)
            for a in arms {
                shadeLimb(behindArm, a)
                paintLimb(g, a)
            }

            // 7. Hood: white, from x 470 on ever deeper into a see-through violet galaxy, up to the hook's end. The gradient's
            //    centre lies above the hook, so the violet follows the hook and leaves the right shoulder white.
            let mist = Gradient(stops: [.init(color: hex(tone(A.galaxy), 0.75), location: 0),
                                        .init(color: hex(tone(A.galaxyMid), 0.88), location: 0.45),
                                        .init(color: hex(tone(A.white)), location: 1)])
            head.fill(hood, with: .radialGradient(mist, center: pt(606, 64), startRadius: 46, endRadius: 148))
            let dusk = Gradient(stops: [.init(color: hex(tone(A.pearl), 0), location: 0),
                                        .init(color: hex(tone(A.pearl), 0.75), location: 0.5),
                                        .init(color: hex(tone(A.low), 0.92), location: 1)])
            head.fill(hood, with: .linearGradient(dusk, startPoint: pt(455, 190), endPoint: pt(455, 510)))
            vignette(head, hood, A.low, 0.6, at: pt(520, 260), 190, 345)    // the tip stays outside this shade
            bloom(head, hood, A.white, 0.9, at: pt(338, 268), 104)          // the light falls from the top left
            bloom(head, hood, A.lilac, 0.42, at: pt(246, 452), 130)
            bloom(head, hood, A.blue, 0.8, at: pt(680, 386), 134)
            bloom(head, hood, A.peach, 0.85 * lit, at: A.starC, 96)         // the star's warmth on the cloth
            var sky = head
            if s.brainHover { sky.scale(1.07, 1.07, around: A.hookRoot) }
            sky.fill(A.specks, with: .color(hex(tone(A.white, 0.4), 0.95)))

            // 8. Opening: a soft shade outside, the hood's inside with its bright rim, and the face melting into it
            softShade(head, A.opening, around: pt(455, 370), 1.05, 1.03)
            let inside = Gradient(colors: [hex(tone(A.bandTop)), hex(tone(A.bandLow))])
            head.fill(A.opening, with: .linearGradient(inside, startPoint: pt(455, 212), endPoint: pt(455, 496)))
            head.stroke(A.opening, with: .color(hex(tone(A.white), 0.9)), style: StrokeStyle(lineWidth: 10, lineJoin: .round))
            let warmRim = Gradient(colors: [hex(tone(A.peach), 0.75), hex(tone(A.peach), 0)])
            head.stroke(A.opening, with: .radialGradient(warmRim, center: pt(634, 432), startRadius: 24, endRadius: 114),
                        style: StrokeStyle(lineWidth: 10, lineJoin: .round))
            let skin = faceTone(A.face)
            let melt = Gradient(stops: [.init(color: hex(skin), location: 0),
                                        .init(color: hex(skin), location: 0.74),
                                        .init(color: hex(skin, 0.6), location: 0.89),
                                        .init(color: hex(skin, 0), location: 1)])
            var oval = head
            oval.translateBy(x: 455, y: 368)
            oval.scaleBy(x: 152.0 / 118.0, y: 1)
            oval.fill(ellipse(0, 0, 118, 118), with: .radialGradient(melt, center: pt(0, 0), startRadius: 0, endRadius: 118))
            bloom(head, A.faceShape, faceTone(A.faceLow), 0.7, at: pt(455, 502), 104, k: 0)
            bloom(head, A.faceShape, faceTone(A.chin), 0.75, at: pt(455, 496), 88, k: 0)
            if s.anger > 0.01 {                                             // anger turns only the face red (§7)
                let a0 = Double(angerTintAlpha(256, anger: s.anger, rage: s.rage))
                let a1 = Double(angerTintAlpha(366, anger: s.anger, rage: s.rage))
                let a2 = Double(angerTintAlpha(476, anger: s.anger, rage: s.rage))
                let reds = Gradient(colors: [hex(A.heat, a0), hex(A.heat, a1), hex(A.heat, a2)])
                head.fill(A.opening, with: .linearGradient(reds, startPoint: pt(455, 256), endPoint: pt(455, 476)))   // up to the hood's rim: no hard egg on the melting face
                head.stroke(A.opening, with: .color(hex(tone(A.white), 0.9)), style: StrokeStyle(lineWidth: 10, lineJoin: .round))
            }
        }
        // Cheeks: a very faint blush, stronger when shy; puffed ones bulge out of the face
        let blushSize: CGFloat = 1 + 0.6 * shy + 0.3 * puff + 0.15 * relief
        let blushAlpha = Double(0.35 + 0.42 * max(shy, puff) + 0.15 * relief)
        for side in sides {
            if puff > 0.02 {
                let cheek = ellipse(455 + side * 116, 426, 44 * puff, 37 * puff)
                softShade(head, cheek, around: pt(455 + side * 116, 426), 1.1, 1.1)
                head.fill(cheek, with: .color(hex(faceTone(A.face))))
            }
            var ch = head
            if puff < 0.02 { ch.clip(to: A.faceShape) }
            ch.translateBy(x: 455 + side * 114, y: 420)
            ch.scaleBy(x: 1.6 * blushSize, y: blushSize)
            let pinks = Gradient(stops: [.init(color: hex(A.blush, blushAlpha), location: 0),
                                         .init(color: hex(A.blush, blushAlpha), location: 0.55),
                                         .init(color: hex(A.blush, 0), location: 1)])
            ch.fill(ellipse(0, 0, 20, 20), with: .radialGradient(pinks, center: pt(0, 0), startRadius: 0, endRadius: 20))
        }

        // Eyes (§6): solid black ovals, the whole eye moves with the look; they stay fully visible while the body fades
        var eyesG = head
        eyesG.opacity = veil
        let upLook: CGFloat = flickering ? hold(0.03, 0.08, 0.28, 0.33) : 0     // watches its lamp flicker
        let wanderX: CGFloat = -1 + 2 * smooth01(seg(p, 0.48, 0.53))        // left, then right
        var lookX: CGFloat = s.look.x
        lookX += (wanderX - lookX) * wander
        lookX += (0.6 - lookX) * upLook                                     // the lamp hangs up right
        if panic { lookX += CGFloat(sin(t * 31)) * 0.2 }
        var lookY: CGFloat = s.look.y * (1 - wander)
        lookY += (-1 - lookY) * upLook
        let blink: CGFloat = min(1, abs(CGFloat(t.truncatingRemainder(dividingBy: 4.2)) - 0.09) / 0.09)
        let lids: CGFloat = max(s.squint, s.yawn)
        let open: CGFloat = panic ? 1 : blink * (1 - lids * 0.87)
        let grow: CGFloat = panic ? 1.15 : 1 + 0.18 * scared + 0.05 * shy
        let shut = !panic && (s.eyesRest || sleep > 0.5)
        let happy = relief > 0.5 || bliss
        let cross: CGFloat = panic ? 0 : min(1, s.anger * 1.8)
        let worry: CGFloat = panic ? 1 : scared
        let arcStyle = StrokeStyle(lineWidth: 11, lineCap: .round)
        for side in [-1, 1] as [CGFloat] {
            let homeX: CGFloat = 455 + side * 88
            let x: CGFloat = homeX + lookX * 10
            let y: CGFloat = 372 + lookY * 11
            if !eyes {
                // the body layer leaves the eyes to the pass on top of it; only the brows below belong to the body
            } else if shut || (open < 0.24 && !happy) {                     // asleep, resting, blinking, yawning
                var arc = Path()
                arc.move(to: pt(homeX - 31, 374))
                arc.addQuadCurve(to: pt(homeX + 31, 374), control: pt(homeX, 408))
                eyesG.stroke(arc, with: .color(hex(A.eye)), style: arcStyle)
            } else if happy || (s.posing && side > 0) {                     // ^ ^, or a wink for the photo
                var arc = Path()
                arc.move(to: pt(homeX - 31, 386))
                arc.addQuadCurve(to: pt(homeX + 31, 386), control: pt(homeX, 334))
                eyesG.stroke(arc, with: .color(hex(A.eye)), style: arcStyle)
            } else {
                var eye = eyesG
                eye.scale(grow, grow * open, around: pt(x, y))
                let ball = ellipse(x, y, 36, 40)
                // Lids cut the eye instead of covering it, so no patch shows on the melting face
                let droop: CGFloat = panic ? 0 : s.bored * 0.5
                let lidY: CGFloat = y - 40 + 80 * droop
                var lash = eye
                lash.clip(to: ellipse(x, y, 39, 43))
                if droop > 0.02 { eye.clip(to: Path(CGRect(x: x - 60, y: lidY, width: 120, height: 120))) }   // heavy lid when bored
                if cross > 0.02 {                                           // anger cuts the eye from the inner top
                    var below = Path()
                    below.move(to: pt(x - side * 60, y - 36 + 28 * cross))
                    below.addLine(to: pt(x + side * 60, y - 50))
                    below.addLine(to: pt(x + side * 60, y + 80))
                    below.addLine(to: pt(x - side * 60, y + 80))
                    below.closeSubpath()
                    eye.clip(to: below)
                }
                if ghost < 0.99 {                                           // pale ring: the eyes still read on a dark desktop
                    eye.stroke(ball, with: .color(hex(A.pearl, Double(1 - ghost) * 0.9)), lineWidth: 12)
                }
                eye.fill(ball, with: .color(hex(A.eye)))
                bloom(eye, ball, A.eyeGlow, 0.35, at: pt(x, y + 38), 36, k: 0)
                let glint = Gradient(stops: [.init(color: hex(A.white, 0.88), location: 0),
                                             .init(color: hex(A.white, 0.82), location: 0.68),
                                             .init(color: hex(A.white, 0), location: 1)])
                let gx: CGFloat = x - side * 11, gy: CGFloat = y - 16
                eye.fill(ellipse(gx, gy, 12.5, 12.5), with: .radialGradient(glint, center: pt(gx, gy), startRadius: 0, endRadius: 12.5))
                if droop > 0.02 { lash.stroke(line(x - 42, lidY, x + 42, lidY), with: .color(hex(A.lidEdge)), lineWidth: 9) }
            }
            // Brows exist only as an expression: crossed in anger, raised and worried in fear
            let browStyle = StrokeStyle(lineWidth: 11, lineCap: .round)
            if parts && cross > 0.02 {
                var brow = Path()
                brow.move(to: pt(x - side * 33, y - 48 + 28 * cross))
                brow.addQuadCurve(to: pt(x + side * 33, y - 54), control: pt(x + side * 4, y - 51 + 7 * cross))
                head.stroke(brow, with: .color(hex(A.mouthLine, Double(min(1, cross * 1.6)))), style: browStyle)
            } else if parts && worry > 0.02 {
                var brow = Path()
                brow.move(to: pt(homeX - side * 24, 304))
                brow.addQuadCurve(to: pt(homeX + side * 22, 317), control: pt(homeX + side * 4, 303))
                head.stroke(brow, with: .color(hex(A.mouthLine, Double(worry))), style: browStyle)
            }
        }

        // Mouth (§6): the tiny squiggle is the upper lip. It flattens as soon as the mouth opens downwards from it.
        let bawl: CGFloat = max(seg(s.mouth, 1.02, 1.3), s.yawn)
        let fright: CGFloat = max(panic ? 0.85 : 0, s.rage * 0.9)
        let smile: CGFloat = max(s.posing ? 0.42 : 0, relief * 0.4)
        let gape: CGFloat = max(bawl, max(fright, smile))
        let nap: CGFloat = 1 - seg(s.mouth, 0.4, 1)                         // 0.4 (asleep): a small open slot
        let pout: CGFloat = smooth01(seg(s.anger, 0.18, 0.5))
        let lipY: CGFloat = 405 - 6 * gape
        let half: CGFloat = 19 + 8 * gape
        let depth: CGFloat = max(60 * gape, 20 * nap)
        if parts && depth > 4 {
            let low: CGFloat = lipY + depth, mid: CGFloat = lipY + depth * 0.55
            var mouth = Path()
            mouth.move(to: pt(455 - half, lipY))
            mouth.addLine(to: pt(455 + half, lipY))
            mouth.addCurve(to: pt(455, low), control1: pt(455 + half + 6, mid), control2: pt(455 + half * 0.72, low))
            mouth.addCurve(to: pt(455 - half, lipY), control1: pt(455 - half * 0.72, low), control2: pt(455 - half - 6, mid))
            mouth.closeSubpath()
            head.fill(mouth, with: grad(mouth, [(0, A.mouthDeep), (1, A.mouthIn)]))
            if gape > 0.15 {
                var inside = head
                inside.clip(to: mouth)
                inside.fill(ellipse(455, lipY + depth * 0.92, half * 0.76, depth * 0.36), with: .color(hex(A.tongue)))
            }
            head.stroke(mouth, with: .color(hex(A.mouthLine)), style: StrokeStyle(lineWidth: 8, lineJoin: .round))
        }
        if parts {
            let flat: CGFloat = (1 - seg(gape, 0, 0.25)) * (1 - 0.9 * nap) * (1 - 0.8 * puff) * (1 - 0.4 * s.bored)
            let curl: CGFloat = (14 - 30 * pout) * flat                     // flat "w", 7 high, at rest, turned over into a pout when angry
            var lip = Path()
            lip.move(to: pt(455 - half, lipY))
            lip.addQuadCurve(to: pt(455, lipY), control: pt(455 - half * 0.5, lipY + curl))
            lip.addQuadCurve(to: pt(455 + half, lipY), control: pt(455 + half * 0.5, lipY + curl))
            let lipColor: UInt32 = mixHex(A.lip, A.mouthDeep, dim)          // darker while the lamp is out, so it still reads
            head.stroke(lip, with: .color(hex(lipColor, 0.75)), style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round))
            drawAngerVein(head, at: pt(562, 278), t: t, anger: s.anger)
        }

        // 9. Star-lantern on its thread, clickable together with the hook (§3); hover makes both brighter
        if star {
            let warmth: CGFloat = min(1, light * 1.7)                       // the night light stays warm, 0 is dull lilac
            let rim: UInt32 = mixHex(A.dullEdge, A.starEdge, warmth)
            if s.brainHover {
                var tip = head
                tip.opacity = lamp.opacity
                bloom(tip, hood, A.white, 0.5, at: pt(590, 108), 96, k: 0)
            }
            // The thread runs from the hook's end to the star's top (621, 158), wherever it has swung to
            let turn: CGFloat = swing * pi / 180
            let fromX: CGFloat = A.hookEnd.x + hookShift.x, fromY: CGFloat = A.hookEnd.y + hookShift.y
            let endX: CGFloat = fromX + 15 * cos(turn) - 32 * sin(turn)
            let endY: CGFloat = fromY + 15 * sin(turn) + 32 * cos(turn) + lampDY
            let midX: CGFloat = (fromX + endX) / 2 + 5, midY: CGFloat = (fromY + endY) / 2 - 5
            var thread = Path()
            thread.move(to: pt(fromX, fromY))
            thread.addQuadCurve(to: pt(endX, endY), control: pt(midX, midY))
            var cord = head
            cord.opacity = lamp.opacity
            let cordColor: UInt32 = mixHex(A.dullEdge, A.thread, warmth)
            cord.stroke(thread, with: .color(hex(cordColor, 0.7)), style: StrokeStyle(lineWidth: 8, lineCap: .round))

            lamp.fill(A.star, with: grad(A.star, [(0, mixHex(A.dullTop, A.starTop, warmth)), (1, mixHex(A.dull, A.starShade, warmth))]))
            bloom(lamp, A.star, A.white, 0.6 * lit, at: pt(621, 177), 22, k: 0)
            lamp.stroke(A.star, with: .color(hex(rim, 0.7)), style: StrokeStyle(lineWidth: 8, lineJoin: .round))
            lamp.fill(ellipse(617, 176, 4.5, 6, rot: 38), with: .color(hex(A.white, 0.9)))
            if pop > 0.02 {                                                 // short rays when the light pops back on
                for i in 0..<7 {
                    let a: CGFloat = (-174 + CGFloat(i) * 28) * pi / 180
                    let r0: CGFloat = 44, r1: CGFloat = 47 + 16 * pop
                    let dx: CGFloat = cos(a), dy: CGFloat = sin(a)
                    let ray = line(625 + r0 * dx, 184 + r0 * dy, 625 + r1 * dx, 184 + r1 * dy)
                    lamp.stroke(ray, with: .color(hex(A.ray, Double(pop))), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                }
            }
        }

        guard parts else { return }                                         // only body parts from here on
        // Raised arms in front of the head: the hood is the clip, the arm keeps its own transform
        for a in arms where abs(a.angle) > 60 {
            var over = head
            over.clip(to: A.hoodOver)
            over.transform = g.transform
            shadeLimb(over, a)
            paintLimb(over, a)
        }
        // Soft drooping collar over hood, body and arms, with two pleats under the chin
        let neck = neckSpace(g)
        softShade(neck, A.collar, around: pt(455, 521), 1.02, 1.08)
        let roll = Gradient(colors: [hex(tone(A.white)), hex(tone(A.white)), hex(tone(A.collarLow))])
        neck.fill(A.collar, with: .linearGradient(roll, startPoint: pt(455, 494), endPoint: pt(455, 550)))
        neck.stroke(A.pleats, with: .color(hex(tone(A.shade, 0.6), 0.35)), style: StrokeStyle(lineWidth: 8, lineCap: .round))

        // 10. Fingered hands last (§5, §8)
        for a in arms {
            guard let kind = a.kind else { continue }
            var hand = armSpace(g, a)
            hand.translateBy(x: 0, y: A.armLength * a.reach)
            let flutter: CGFloat = a.salute ? CGFloat(sin(t * 9)) * 14 : 0  // waving from the wrist
            hand.rotate(by: .degrees(Double(a.angle + flutter)))            // fingers up again
            hand.scaleBy(x: 0.78, y: 0.78)
            drawHand(hand, kind: kind, pal: .puf)
        }
    }

    if ghost >= 0.99 {
        paintAll(g, parts: true, eyes: true, star: true)
    } else {
        let group = g                                                       // opacity veil * ghost, for the layer as a whole
        group.drawLayer { layer in
            layer.opacity = 1
            paintAll(layer, parts: true, eyes: false, star: false)
        }
        paintAll(g, parts: false, eyes: true, star: true)                   // eyes at veil, star at veil * max(0.45, ghost)
    }
}

// MARK: - Puf: el paleti ve çapa noktaları

extension HandPal {
    static let puf = HandPal(skin: (0xFFFFFF, 0xDED8FC), light: (0xFFFFFF, 0xEDE9FF), outline: 0x8E80E6, nail: 0xDCD3FF, tip: 0xF4EFFF)
}

extension CharFX {
    static let puf = CharFX(motes: [0xFFC83D, 0xD9D2FF, 0x8E7BEF, 0xBFE3FF], accent: 0x6F4DFF, drool: [0xCFE8FF, 0xA9C4FF],
                  dust: 0xB9B2E6, sigh: 0xEDE9FF, mouthY: 408, brain: pt(600, 152), brainX: 490...655,
                  brainYs: 98...212, zY: 130, eyes: [pt(367, 372), pt(543, 372)], mouth: pt(455, 408), steamX: (222, 690), steamY: 330...392, top: 86, hand: .puf,
                  hugRest: pt(612, 580), hugPivot: pt(575, 560), hugHand: pt(575, 660), faceH: 76)
}
