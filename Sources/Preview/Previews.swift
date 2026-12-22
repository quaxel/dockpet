import Network
import SwiftUI

// MARK: - Önizleme (DockPet --render klasör)

struct PetStill: View {
    let state: PetState
    let t: Double
    var backdrop = false
    var dark = false
    var wall: (minX: CGFloat, maxX: CGFloat, front: Bool)?    // önizleme: başka uygulamanın penceresi (front: karakteri örter)
    var hands = HandRecorder()
    var body: some View {
        Canvas { g, size in renderScene(&g, size: size, t: t, s: state, hands: hands) }
            .frame(width: winSize().width, height: winSize().height)
            .overlay(alignment: .bottomLeading) { if let w = wall, w.front { fakeWindow(w) } }
            .background(alignment: .bottomLeading) { if let w = wall, !w.front { fakeWindow(w) } }
            .background(backdrop ? AnyView(DesktopBackdrop(dark: dark)) : AnyView(Color(white: 0.82)))
            .clipped()
    }
    func fakeWindow(_ w: (minX: CGFloat, maxX: CGFloat, front: Bool)) -> some View {
        RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color(white: 0.97))
            .overlay(alignment: .top) { Color(white: 0.86).frame(height: 24) }
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(.black.opacity(0.25), lineWidth: 1))
            .frame(width: w.maxX - w.minX, height: winSize().height * 0.9)
            .offset(x: w.minX, y: -kFootPad)
    }
}

/// Karakter önizleme sayfası: açık ve koyu masaüstünde, 1× boyutta zombinin yanında
struct BlobSheet: View {
    var kind: CharKind = .blob
    func st(_ setup: (PetState) -> Void = { _ in }) -> PetState {
        let s = PetState()
        s.charOverride = kind
        setup(s)
        return s
    }
    func zzz(_ s: PetState) {
        s.sleep = 1; s.mouth = 0.4
        for (i, (x, y)) in [(150.0, 140.0), (166.0, 162.0), (182.0, 186.0)].enumerated() {
            var q = Particle(kind: .zzz, p: pt(CGFloat(x), CGFloat(y)), v: .zero, life: 3, size: 13, color: 0xFFFFFF)
            q.age = 0.6 + CGFloat(i) * 0.8; q.seed = i == 1 ? 0.2 : 0.8
            s.particles.append(q)
        }
    }
    func row(dark: Bool) -> some View {
        HStack(alignment: .bottom, spacing: 8) {
            PetStill(state: st(), t: 1.0, backdrop: true, dark: dark)
            PetStill(state: st { $0.waving = true; $0.mouth = 1.12; $0.look = CGPoint(x: 0.5, y: -0.5) }, t: 1.3, backdrop: true, dark: dark)
            PetStill(state: st { zzz($0) }, t: 1.0, backdrop: true, dark: dark)
            VStack(spacing: 4) {
                Text("gerçek boyut").font(.system(size: 11, weight: .semibold, design: .rounded)).foregroundColor(.white.opacity(0.6))
                HStack(spacing: 0) {
                    PetStill(state: { let z = PetState(); z.charOverride = .zombie; return z }(), t: 1.0, backdrop: true, dark: dark)
                        .scaleEffect(0.5).frame(width: winSize().width / 2, height: winSize().height / 2)
                    PetStill(state: st(), t: 1.0, backdrop: true, dark: dark)
                        .scaleEffect(0.5).frame(width: winSize().width / 2, height: winSize().height / 2)
                }
            }
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(kind.title).font(.system(size: 17, weight: .heavy, design: .rounded)).foregroundColor(.white)
            row(dark: false)
            row(dark: true)
        }
        .padding(18)
        .background(Color(white: 0.11))
    }
}

/// Önizleme arka planı: duvar kâğıdı + Dock (saydamlığı görmek için)
struct DesktopBackdrop: View {
    var dark = false
    var body: some View {
        ZStack(alignment: .bottom) {
            if dark {
                LinearGradient(colors: [hex(0x0E1630), hex(0x1F2D5C), hex(0x3A2F6B)], startPoint: .top, endPoint: .bottom)
            } else {
                LinearGradient(colors: [hex(0xDDE9F7), hex(0xB9D3EE), hex(0xF3E3D3)], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
            HStack(spacing: 6) {
                ForEach([0x4C8DFF, 0xFF6B6B, 0x46D17A, 0xFFC24B, 0xA06BFF, 0x30C6E8], id: \.self) { c in
                    RoundedRectangle(cornerRadius: 7).fill(hex(UInt32(c))).frame(width: 30, height: 30)
                }
            }
            .padding(6)
            .background(RoundedRectangle(cornerRadius: 12).fill(dark ? .white.opacity(0.14) : .white.opacity(0.5)))
            .offset(y: 46)
        }
    }
}

// MARK: Önizleme yardımcıları (karakter dosyalarındaki pozlar da kullanır)

func demoParticles(_ s: PetState) {
    let cx = kWinW / 2
    let seeds: [(Particle.Kind, CGFloat, CGFloat, CGFloat, UInt32, Bool)] = [
        (.mote, cx - 70, 60, 3.5, 0xB8F04A, false), (.mote, cx + 64, 90, 4, 0xE6F55A, true),
        (.mote, cx - 40, 140, 3, 0x7FE36B, true), (.mote, cx + 90, 40, 2.6, 0xF76AA3, true),
        (.bubble, cx - 92, 110, 4.5, 0x9BE04A, true), (.bubble, cx + 30, 160, 3.5, 0x9BE04A, false),
        (.spark, cx - 20, 125, 5, 0xFFF3A0, true), (.drool, cx + 34, 30, 3.5, 0x9BE04A, true),
        (.dust, cx - 50, 6, 6, 0xB5C98A, true), (.dust, cx + 46, 8, 7, 0xB5C98A, true)]
    for (k, x, y, sz, c, f) in seeds {
        var q = Particle(kind: k, p: pt(x, y), v: CGVector(dx: 40, dy: -60), life: 2, size: sz, color: c)
        q.age = 0.6
        q.front = f
        s.particles.append(q)
    }
}
/// ragdoll önizlemesi: karakter SVG noktasından (sx, sy) tutulmuş, `hang` derece dönmüş, kollar `limb`'de
func hanging(_ k: CharKind, _ sx: CGFloat, _ sy: CGFloat, _ hang: CGFloat, _ limb: CGFloat) -> (PetState) -> Void {
    { s in
        gChar = k
        let w = winSize()
        s.dragging = true; s.airborne = true; s.mouth = 1.12; s.brainDY = -18
        s.grab = pt(w.width / 2 + (sx - kSvgFootX) * kScale, w.height - kFootPad - svgHeight(sy))
        s.grabAt = pt(w.width / 2, w.height * 0.4)
        s.hang = hang; s.hangLimb = limb
    }
}
/// Üzgün hareketin bir anı bütün ekranıyla (misafir solda): duruş ve su uygulamadakiyle aynı fonksiyonlardan
struct SadStill: View {
    let name: String, act: VisitAction, at: Double, guest: CharKind, host: CharKind
    var w: CGFloat = 900, h: CGFloat = 380, dark = false
    var body: some View {
        gSize = 1
        gRandom = PetRandom(name)
        let floor: CGFloat = 46, k = kWinW * 0.62                              // altta Dock payı
        let s = PetState(), gs = PetState()
        s.charOverride = host
        s.origin = pt(w * 0.55, floor)
        s.look = CGPoint(x: -0.9, y: 0.2)
        gs.charOverride = guest
        gs.origin = pt(w * 0.55 - k, floor)
        if act == .cry {
            setCry(gs, at: at, dir: -1)
            let p = cryPose(at), f = TearFlood(age: at, bottom: 0, floor: floor + kFootPad, depth: kCryDepth)
            gs.mouth = p.mouth
            gs.origin.y += f.lift(gs.origin.x + kWinW / 2, lying: p.lying, k: 1)
            s.flood = f
            s.bodyInFx = floodLevel(at) > 0.01
            s.sad = smooth01(CGFloat((at - 3.4) * 2.4)) * (1 - smooth01(CGFloat((at - kCryTime + 1) * 2.4)))
        } else {
            setPuppy(gs, at: at, face: 1)
            gs.mouth = kSadMouth
            s.gaze = puppyGaze(at: at, guest: gs, screen: CGRect(x: 0, y: 0, width: w, height: h))
            s.sad = smooth01(CGFloat((at - kGazeStart - 3.1) * 2.4)) * (1 - smooth01(CGFloat((at - kPuppyTime + 0.6) * 2.4)))
        }
        s.mouth = s.sad > 0 ? kSadMouth : 0.8
        s.guest = GuestDraw(s: gs, name: "Mustafa", text: "", showText: false)
        return ZStack(alignment: .bottomLeading) {
            Canvas { g, size in drawScreenFx(&g, size: size, t: at, s: s) }.frame(width: w, height: h)
            Canvas { g, size in renderScene(&g, size: size, t: at, s: s) }.frame(width: kWinW, height: kWinH).offset(x: s.origin.x, y: -s.origin.y)
        }.frame(width: w, height: h).background(DesktopBackdrop(dark: dark))
    }
}
func raiseHand(_ s: PetState, _ k: PetGesture) { s.gesture = k; s.gestureP = 0.16 }
let hugBoth: MoveSetup = { h, g in g.hug = 1; g.hugSide = 1; h.hug = 1; h.hugSide = -1; g.tilt = 6; h.tilt = -6; return (kHugReach, nil) }
// Erpiliç'in yumurtaları elinden çıkar: misafirin ortası ve elindeki nokta (guestEggToss / guestEggBarrage ile aynı)
let eggX = 900 * 0.55 - kWinW * 0.62 + kWinW / 2

/// Görünümü `dir/name.png` olarak yazar; `dir` nil ise yalnız bir kez çizer (önbelleği oturtan ilk geçiş). SwiftUI bir gradyanı
/// ilk iki çiziminde başka, sonra önbellekten çizer (kanal başına ±1, üst üste binen ışıltılarda ±5'e kadar); aynı ölçekte iki ön
/// çizim önizlemeyi hep önbellekli hâlde (canlı uygulamadaki gibi) çıkarır.
@MainActor
func savePNG<V: View>(_ v: V, scale: CGFloat, to dir: String?, _ name: String) {
    func renderer() -> ImageRenderer<V> { let r = ImageRenderer(content: v); r.scale = scale; return r }   // her çizim yeni çizici: eskisi sonucu saklar
    _ = renderer().cgImage
    guard let dir else { return }
    _ = renderer().cgImage
    if let img = renderer().nsImage, let tiff = img.tiffRepresentation,
       let rep = NSBitmapImageRep(data: tiff), let png = rep.representation(using: .png, properties: [:]) {
        try? png.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
    }
}

/// Tek karakterlik pozlar (dosya adı, kurulum): `--render` çizer, `--audit` ölçer
func posePreviews() -> [PosePreview] {
    var cases: [PosePreview] = [
        ("idle", { demoParticles($0) }),
        ("look", { $0.look = CGPoint(x: 0.9, y: 0.4) }),
        ("drag", { $0.dragging = true; $0.airborne = true; $0.tilt = 12; $0.mouth = 1.12; $0.brainDY = -18; $0.brainTilt = -8 }),
        ("land", { $0.squash = 0.18; $0.headDY = 16; $0.brainDY = -32; $0.brainTilt = 4 }),
        ("chomp", { $0.mouth = 0.4 }),
        ("walk", { $0.walking = true; $0.walkPhase = 1.2 }),
        ("menu", { $0.menuT = 1; $0.menuHover = 0; $0.look = CGPoint(x: 0, y: -0.8) }),
        ("menu_opening", { $0.menuT = 0.4 }),
        ("size_small", { _ in gSize = 0.4 }),
        ("brain_hover", { $0.brainHover = true; $0.clipCount = 7; $0.hint = "Pano geçmişi · 7" }),
        ("remind_water", { $0.hint = "Su içme vakti 💧"; $0.hintColor = 0x5EC8FF }),
        ("remind_stand", { $0.stretching = true; $0.hint = "Biraz kalk, esne 🙆"; $0.hintColor = 0xFFB547 }),
        ("remind_eyes", { $0.eyesRest = true; $0.hint = "Uzağa bak · 14 sn 👀"; $0.hintColor = 0xB49CFF }),
        ("waving", { $0.waving = true; $0.hint = "Claude izin bekliyor · char1"; $0.hintColor = 0xFFB547 }),
        ("drop_hover", { $0.dropHover = true; $0.mouth = 1.16; $0.look = CGPoint(x: 0, y: -0.9); $0.hint = "Bırak, yiyeyim!"; $0.hintColor = 0x9BE04A }),
        ("size_big", { $0.menuT = 1; gSize = 2 }),
        ("angry1_gicik", { $0.anger = 0.35; $0.mouth = 0.55; $0.look = CGPoint(x: 0.5, y: 0.2) }),
        ("angry2_sinirli", { $0.anger = 0.8; $0.stomping = true; $0.mouth = 0.5; $0.look = CGPoint(x: 0.3, y: 0.3) }),
        ("gesture_nah", { $0.anger = 0.75; $0.gesture = .nah; $0.gestureP = 0.5; $0.gestureSide = 1; $0.mouth = 1.15; $0.look = CGPoint(x: 0.8, y: 0.2) }),
        ("gesture_finger", { $0.anger = 0.75; $0.gesture = .finger; $0.gestureP = 0.5; $0.gestureSide = 1; $0.mouth = 1.15; $0.look = CGPoint(x: 0.8, y: 0.2) }),
        ("gesture_finger_left", { $0.anger = 0.75; $0.stomping = true; $0.gesture = .finger; $0.gestureP = 0.5; $0.gestureSide = -1; $0.mouth = 1.15; $0.look = CGPoint(x: -0.8, y: 0.2) }),
        ("gesture_fist", { $0.anger = 0.75; $0.gesture = .fist; $0.gestureP = 0.5; $0.gestureSide = 1; $0.mouth = 1.15; $0.look = CGPoint(x: 0.8, y: 0.2) }),
        ("angry3_patlama", { $0.anger = 1; $0.rage = 1; $0.mouth = 1.3; $0.brainDY = -40; $0.look = CGPoint(x: 0, y: 0) }),
        ("bored", { $0.bored = 1; $0.mouth = 0.78; $0.tapping = true; $0.look = CGPoint(x: -0.6, y: 0.5) }),
        ("yawn", { $0.bored = 1; $0.yawn = 1; $0.mouth = 1.3 }),
        ("sleep", { s in
            s.sleep = 1; s.mouth = 0.4
            for (i, (x, y)) in [(150.0, 150.0), (166.0, 172.0), (182.0, 196.0)].enumerated() {
                var q = Particle(kind: .zzz, p: pt(CGFloat(x), CGFloat(y)), v: .zero, life: 3, size: 13, color: 0xDCCBFF)
                q.age = 0.6 + CGFloat(i) * 0.8; q.seed = i == 1 ? 0.2 : 0.8
                s.particles.append(q)
            }
        }),
    ]
    cases += [("hang_head", hanging(.zombie, 455, 130, 22, 40)), ("hang_foot", hanging(.zombie, 500, 780, -172, -160)),
              ("hang_hand", hanging(.zombie, 652, 696, -139, -120))]
    cases += CharKind.allCases.flatMap(\.def.previews)        // karakterlerin kendi pozları (zombininki yukarıda, öneksiz)

    // 11. bölüm: her karakterin zorunlu poz önizlemeleri; elle yazılmamış olanları tamamla
    for k in CharKind.allCases where k != .zombie {
        let x = k.rawValue
        let std: [(String, (PetState) -> Void)] = [
            ("walk", { $0.walking = true; $0.walkPhase = 1.3; $0.look = CGPoint(x: 1, y: 0.1) }),
            ("land", { $0.squash = 0.18; $0.headDY = 16; $0.brainDY = -32; $0.brainTilt = 4 }),
            ("yawn", { $0.bored = 1; $0.yawn = 1; $0.mouth = 1.3 }),
            ("stretch", { $0.stretching = true }),
            ("typing", { $0.typing = 1 }),
            ("pose", { $0.posing = true; $0.mouth = 1.15 }),
            ("dizzy", { $0.dizzy = 1 }),
            ("finger", { $0.anger = 0.75; $0.gesture = .finger; $0.gestureP = 0.5; $0.gestureSide = -1; $0.mouth = 1.15 }),
        ]
        for (n, f) in std where !cases.contains(where: { $0.0 == "\(x)_\(n)" }) {
            cases.append(("\(x)_\(n)", { gChar = k; f($0) }))
        }
        if !cases.contains(where: { $0.0 == "\(x)_hang_head" }) {
            cases += [("\(x)_hang_head", hanging(k, 455, 130, 22, 40)), ("\(x)_hang_foot", hanging(k, 500, 780, -172, -160)),
                      ("\(x)_hang_hand", hanging(k, 652, 696, -139, -120))]
        }
    }

    // pencere oyunları (art bible 11): yaslanma, kenardan el sallama, itme, sürüklenen pencereyle devrilme
    for k in CharKind.allCases {
        let x = k == .zombie ? "" : k.rawValue + "_"
        cases += [
            ("\(x)win_lean", { gChar = k; $0.tilt = 9; $0.look = CGPoint(x: -0.6, y: 0.15); $0.mouth = 0.85 }),
            ("\(x)win_peek", { gChar = k; $0.waving = true; $0.mouth = 1.12; $0.look = CGPoint(x: 0.8, y: 0) }),
            ("\(x)win_push", { gChar = k; $0.tilt = 6; $0.pushing = true; $0.gesture = .open; $0.gestureP = 0.5; $0.gestureSide = 1; $0.look = CGPoint(x: 1, y: 0.1) }),
            ("\(x)win_knocked", { gChar = k; $0.airborne = true; $0.spin = 70; $0.mouth = 1.25; $0.brainDY = -18 }),
        ]
    }
    return cases
}

@MainActor
func renderPreviews(to dir: String) {
    let problems = registryProblems()
    guard problems.isEmpty else { problems.forEach { print("KAYIT HATASI:", $0) }; exit(1) }
    gRenderingPreviews = true
    let cases = posePreviews()
    let half = kWinW / 2
    let walls: [String: (minX: CGFloat, maxX: CGFloat, front: Bool)] = [
        "win_lean": (half + 46, kWinW + 20, false), "win_push": (half + 76, kWinW + 20, false), "win_peek": (-20, half - 19, true)]

    // İlk geçiş yalnız çizer: SwiftUI'nin çizim önbelleği ilk ~180 çizimde değişir ve o sırada aynı poz ±1–2 farklı çıkar.
    // Önbellek oturduktan sonra her önizleme, sırası ve kendinden önce ne çizildiği ne olursa olsun aynı çıkar.
    for (write, (name, setup)) in [false, true].flatMap({ w in cases.map { (w, $0) } }) {
        let s = PetState()
        gSize = 1
        gChar = .zombie
        gRandom = PetRandom(name)                                        // parçacık tohumları her çalıştırmada aynı
        setup(s)
        var wall = walls.first { name.hasSuffix($0.key) }?.value
        if name.hasSuffix("win_lean") { wall?.minX = half + gChar.def.bodyHalf * 0.85 }
        if name.hasSuffix("win_peek") { wall?.maxX = half - gChar.def.bodyHalf * 0.35 }
        if name.hasSuffix("win_push") {                                  // avuç kenara değsin: önce bir kez çizip avucun yerini bul
            let hands = HandRecorder()
            _ = ImageRenderer(content: PetStill(state: s, t: 1.0, hands: hands)).cgImage
            if let r = openPalmReach(hands.openPalms, dir: 1, center: half) { wall?.minX = half + r - 2 }
        }
        savePNG(PetStill(state: s, t: 1.0, backdrop: CharKind.allCases.contains { $0 != .zombie && name.hasPrefix($0.rawValue + "_") }, wall: wall),
                scale: 3, to: write ? dir : nil, name)
    }
    gSize = 1; gChar = .zombie
    do {
        // tam ekran katmanı: öfke nöbeti anı (sahte 900×360 ekran, zombi ortada)
        let s = PetState()
        let w: CGFloat = 900, h: CGFloat = 360
        s.wideOrigin = .zero
        s.anger = 1; s.rage = 1; s.mouth = 1.3
        s.origin = pt(w / 2 - kWinW / 2, 0)
        s.fx = [ScreenFx(kind: .vignette, p: .zero, age: 0.6, life: 2.4, size: 1, color: 0xFF2A1F)]
        gRandom = PetRandom("screen_rage")
        for i in 0..<40 {
            let a = CGFloat(i) / 40 * .pi
            var q = Particle(kind: .spark, p: pt(w / 2 + cos(a) * .random(in: 120...420, using: &gRandom), 30 + sin(a) * .random(in: 60...300, using: &gRandom)),
                             v: .zero, life: 1, size: .random(in: 4...7, using: &gRandom), color: [0xFF3B2F, 0xFF8A3D, 0xFFE36B].randomElement(using: &gRandom)!)
            q.age = 0.5; q.wide = true
            s.particles.append(q)
        }
        savePNG(ZStack(alignment: .bottomLeading) {
            Canvas { g, size in drawScreenFx(&g, size: size, t: 1, s: s) }.frame(width: w, height: h)
            Canvas { g, size in renderScene(&g, size: size, t: 1, s: s) }.frame(width: kWinW, height: kWinH).offset(x: w / 2 - kWinW / 2)
        }.frame(width: w, height: h).background(Color(white: 0.82)), scale: 2, to: dir, "screen_rage")
    }
    do {   // GIF seçici: anahtar yokken sorulan form
        let gp = GifPicker()
        gp.hasKey = false
        savePNG(GifPickerView(p: gp, onPick: { _ in }, onBack: {})
            .padding(16).frame(width: 296).background(Color(white: 0.12)).environment(\.colorScheme, .dark), scale: 2, to: dir, "gif_key_form")
    }
    do {   // Oyunlar paneli (radyal menü › Oyunlar), basketbol açıkken
        let gm = GamesModel()
        gm.shown = true
        gm.running = [.basketball]
        savePNG(GamesView(m: gm).frame(height: 360).background(Color(white: 0.82)), scale: 2, to: dir, "games_panel")
    }
    do {   // top sektirme: top penceresi (seri ve rekor, top yerdeyken kapatma düğmesi)
        let m = BasketModel()
        m.juggle = true; m.streak = 12; m.best = 34; m.close = 1; m.spin = 0.6
        let r = BasketGame.ballRig
        savePNG(BasketballView(m: m).frame(width: r.width, height: r.height).background(Color(white: 0.82)), scale: 3, to: dir, "juggle_ball")
    }
    do {   // balon patlatma: tam ekran katmanındaki balonlar ve gösterge (tur sürerken ve bitince)
        for (name, over) in [("balloons", false), ("balloons_over", true)] {
            let w: CGFloat = 520, h: CGFloat = 300
            let bs: [(CGFloat, CGFloat, CGFloat, UInt32, CGFloat)] = [(90, 150, 30, 0xFF5A5F, 0.3), (190, 90, 20, 0x5AC8FA, -0.6), (300, 170, 30, 0x9BE04A, 0.8),
                                                                       (400, 110, 30, 0xC57BFF, -0.2), (460, 210, 20, 0xFFB547, 0.5)]
            savePNG(Canvas { g, _ in
                for (x, y, r, c, sw) in bs { drawBalloon(g, at: pt(x, y), r: r, color: c, sway: sw) }
                drawBalloonHUD(g, at: pt(w / 2, 34), BalloonHUD(at: .zero, time: 42, score: over ? 23 : 17, best: 30, over: over,
                                                                closeAt: pt(182, 0), close: 1, closeHover: false))
            }.frame(width: w, height: h).background(Color(white: 0.82)), scale: 2, to: dir, name)
        }
    }
    do {   // hızlı yazma kartı: 23 sn hayatta kalmış, öndeki kelimenin iki harfi yazılmış; ve oyun bitince
        for (name, over) in [("typing_runner", false), ("typing_over", true)] {
            let defaults = UserDefaults(suiteName: "dockpet-render")!
            defaults.removePersistentDomain(forName: "dockpet-render")
            let r = TypeRunner(defaults: defaults)
            var n = 0
            r.random = { c in n += 1; return (n * 7) % c }
            r.start(now: 0)
            for i in 0..<(23 * 60) {                                        // takipçinin ~9 harf önünde yaz
                r.update(now: Double(i) / 60, dt: 1.0 / 60)
                while Double(r.pos) - r.pacer < 9 { r.type(String(r.text[r.pos]), now: 0) }
            }
            if over { while !r.over { r.update(now: 99, dt: 1.0 / 60) } }
            let m = TypingModel(runner: r)
            m.shown = true
            savePNG(TypingView(m: m).frame(height: 320).background(Color(white: 0.82)), scale: 2, to: dir, name)
            defaults.removePersistentDomain(forName: "dockpet-render")
        }
    }
    do {   // basketbol: üç pencere üst üste (pano · top ya da karakter · file, sayaç, kapatma düğmesi)
        let rig = BasketGame.rig, rim = basketPt(0, 0, k: 1)
        let pet = PetState()
        pet.airborne = true; pet.mouth = 1.15
        let chest = pt(kWinW / 2, kWinH - kFootPad - svgHeight(BasketGame.chestY))
        for (name, stuck) in [("basket_swish", false), ("basket_stuck", true)] {
            savePNG(ZStack(alignment: .topLeading) {
                Canvas { g, _ in drawHoopBack(g, k: 1) }.frame(width: rig.width, height: rig.height)
                Canvas { g, _ in if !stuck { drawBasketball(g, at: pt(rim.x + 3, rim.y + 26), k: 1, spin: 0.5) } }.frame(width: rig.width, height: rig.height)
                if stuck {
                    Canvas { g, size in renderScene(&g, size: size, t: 1, s: pet) }
                        .frame(width: kWinW, height: kWinH)
                        .offset(x: rim.x - chest.x, y: rim.y + 4 - chest.y)
                }
                Canvas { g, _ in drawHoopFront(g, k: 1, score: stuck ? 99 : 7, swish: stuck ? 0 : 0.6, t: 1, close: stuck ? 0 : 1, closeHover: false) }
                    .frame(width: rig.width, height: rig.height)
            }.frame(width: rig.width, height: rig.height, alignment: .topLeading).background(Color(white: 0.82)), scale: 3, to: dir, name)
        }
    }
    gChar = .zombie
    // ziyaret: misafir zombi (isim etiketi + mesaj balonu) ev sahibinin yanında
    for (name, act, kind) in [("visit_guest_nah", VisitAction.nah, CharKind.zombie), ("visit_guest_heart", .heart, .zombie),
                              ("visit_guest_aira_nah", .nah, .aira), ("visit_guest_blob_heart", .heart, .blob)]
        + CharKind.allCases.map({ ("visit_punch_\($0.rawValue)", VisitAction.fist, $0) }) {
        gSize = 1
        gRandom = PetRandom(name)
        let w: CGFloat = 900, h: CGFloat = 380
        let host = PetState()
        host.origin = pt(w * 0.55, 0)
        host.wideOrigin = .zero
        host.look = CGPoint(x: -0.9, y: 0.1)
        host.mouth = 0.7
        let gs = PetState()
        gs.charOverride = kind
        gs.origin = pt(w * 0.55 - (act == .fist ? kind.def.punchReach : kWinW * 0.62), 0)   // yumruk: vuruş anı
        if act == .fist {
            gs.anger = 0.75; gs.gesture = .fist; gs.gestureP = 0.257; gs.gestureSide = 1; gs.mouth = 1.15
        } else if act == .nah {
            gs.anger = 0.75; gs.gesture = .nah; gs.gestureP = 0.5; gs.gestureSide = 1; gs.mouth = 1.15
        } else {
            gs.mouth = 1.15
            for i in 0..<6 {
                var q = Particle(kind: .zzz, p: pt(gs.origin.x + kWinW / 2 + 30 + CGFloat(i) * 22, 90 + CGFloat(i % 3) * 18), v: .zero, life: 2, size: 16, color: 0xFF7CC0)
                q.glyph = "♥"; q.age = 0.5; q.wide = true
                host.particles.append(q)
            }
        }
        gs.look = CGPoint(x: 0.9, y: 0.1)
        host.guest = GuestDraw(s: gs, name: "Mustafa", text: "", showText: false)          // mesaj balonda gösterilmez (yapışkan not)
        let ox = host.origin.x
        savePNG(ZStack(alignment: .bottomLeading) {
            Canvas { g, size in drawScreenFx(&g, size: size, t: 1, s: host) }.frame(width: w, height: h)
            Canvas { g, size in renderScene(&g, size: size, t: 1, s: host) }.frame(width: kWinW, height: kWinH).offset(x: ox)
        }.frame(width: w, height: h).background(Color(white: 0.82)), scale: 2, to: dir, name)
    }
    // ortak ziyaret hareketleri: kilit an (misafir solda, ev sahibine bakar); izler her ev sahibi karakterinde
    var moves: [(String, CharKind, CharKind, MoveSetup)] = [
        ("visit_gift_scene", .komiser, .pati, { h, g in   // visit_gift: hediye paneli (aynı adı taşıyınca panel bunu eziyordu)
            h.look = CGPoint(x: -0.4, y: 0.8); g.look = CGPoint(x: 0.5, y: 0.8)
            let mid = 900 * 0.55 + kWinW / 2 - kWinW * 0.31
            var pr = VisitProp(kind: .gift, p: pt(mid, kFootPad)); pr.open = 0.5
            return (kWinW * 0.62, pr) }),
    ]
    moves += CharKind.allCases.flatMap { $0.def.visitPreviews.map { ($0.name, $0.guest, $0.host, $0.setup) } }
    moves.append(("visit_bomb_throw", .zombie, .blob, { _, g in
        raiseHand(g, .open); g.gestureSide = 1; g.mouth = 1.2
        return (kWinW * 0.62, VisitProp(kind: .bomb, p: pt(eggX + 230 * kScale, kFootPad + svgHeight(300)))) }))
    moves.append(("visit_bomb_boom", .zombie, .blob, { h, _ in
        h.fx = [ScreenFx(kind: .boom, p: petWorld(h, 455 - 230, 300), age: 0.3, life: 1.4, size: 120, color: 0)]
        h.markKind = .soot; h.mark = 1; h.tintColor = 0x4A4652; h.tint = 0.8
        return (kWinW * 0.62, nil) }))
    for hk in CharKind.allCases {
        moves.append(("visit_bomb_hold_\(hk.rawValue)", .zombie, hk, { h, g in
            h.bomb = (lift: 10, fuse: 0.3, side: -1); raiseHand(h, .open); h.gestureSide = -1; h.mouth = 1.3; h.look = CGPoint(x: -0.7, y: -0.5)
            g.mouth = 1.2; return (kWinW * 0.62, nil) }))
        moves.append(("visit_bomb_soot_\(hk.rawValue)", .zombie, hk, { h, _ in h.markKind = .soot; h.mark = 1; return (kWinW * 0.62, nil) }))
        moves.append(("visit_pie_\(hk.rawValue)", .zombie, hk, { h, g in h.pie = 0.55; g.mouth = 1.2; return (kWinW * 0.62, nil) }))
        moves.append(("visit_slap_\(hk.rawValue)", .aira, hk, { h, g in
            raiseHand(g, .open); g.gestureSide = 1; h.slapMark = 1; h.slapSide = -1; return (CharKind.aira.def.punchReach, nil) }))
        moves.append(("visit_bandage_\(hk.rawValue)", .zombie, hk, { h, g in      // baskından sonra: morluk ve yara bandı
            h.bandage = kRaidBandage; h.mouth = 0.7; g.mouth = 1.2; return (kWinW * 0.62, nil) }))
    }
    for gk in CharKind.allCases {                                              // her karakter en kısaya, en uzuna ve en genişe sarılır
        for hk in [CharKind.pati, .komiser, .blob] where hk != gk { moves.append(("visit_hug_\(gk.rawValue)_\(hk.rawValue)", gk, hk, hugBoth)) }
    }
    for (write, (name, gk, hk, setup)) in [false, true].flatMap({ w in moves.map { (w, $0) } }) {      // ilk geçiş: pozlardaki gibi
        gSize = 1
        gRandom = PetRandom(name)
        let w: CGFloat = 900, h: CGFloat = 380
        let host = PetState()
        host.charOverride = hk
        host.origin = pt(w * 0.55, 0)
        host.wideOrigin = .zero
        host.look = CGPoint(x: -0.9, y: 0.1)
        let gs = PetState()
        gs.charOverride = gk
        gs.look = CGPoint(x: 0.9, y: 0.1)
        gs.mouth = 1.12
        let (dist, prop) = setup(host, gs)
        if gs.hug > 0 && gs.embrace == 0 { gs.hugPartner = hk }           // guestHug gibi (sıkıca sarılmada yandaki verilmez)
        if host.hug > 0 { host.hugPartner = gk }
        gs.origin.x = w * 0.55 - dist
        var spect: [PetState] = []
        if let tt = gs.tantrumTime, let watchers = gk.def.moves.first(where: { !$0.spectators.isEmpty })?.spectators {
            let face: CGFloat = 1, hostX = w * 0.55, gx = w * 0.55 - dist
            for (i, kind) in watchers.filter { $0 != hk }.prefix(2).enumerated() {
                var pet = PetState(); pet.charOverride = kind
                let side: CGFloat = i == 0 ? -1 : 1
                let anchor = side == face ? hostX : gx
                let start = max(45 * gSize, min(w - 45 * gSize, anchor + side * 110 * gSize))
                let end = side < 0 ? -w : w * 2
                let progress = seg(tt, 0.62 + CGFloat(i) * 0.14, 3.38 + CGFloat(i) * 0.14)
                pet.origin = pt(start + (end - start) * progress, 0)
                pet.walking = progress > 0
                pet.walkPhase = tt * 23 + CGFloat(i) * 2
                pet.look = pt(pet.walking ? side : -side, -0.25)
                pet.tilt = pet.walking ? side * 10 : 0
                pet.mouth = 1.3
                spect.append(pet)
            }
        }
        host.guest = GuestDraw(s: gs, name: "Mustafa", text: gs.chibiTapTarget == nil ? "" : "ばか、ばか、ばか！",
                               showText: gs.chibiTapTarget != nil, prop: prop, spectators: spect)
        let ox = host.origin.x
        savePNG(ZStack(alignment: .bottomLeading) {
            Canvas { g, size in drawScreenFx(&g, size: size, t: 1, s: host) }.frame(width: w, height: h)
            Canvas { g, size in renderScene(&g, size: size, t: 1, s: host) }.frame(width: kWinW, height: kWinH).offset(x: ox)
        }.frame(width: w, height: h).background(Color(white: 0.82)), scale: 2, to: write ? dir : nil, name)
    }
    // üzgün hareketler: her karakter ağlayıp suyun üstünde yatarken ve yavru bakarken; `visit_cry`, `visit_puppy`: sahnenin öbür anları
    for gk in CharKind.allCases {
        let hk: CharKind = gk == .zombie ? .blob : .zombie
        savePNG(SadStill(name: "visit_cry_\(gk.rawValue)", act: .cry, at: 5, guest: gk, host: hk), scale: 2, to: dir, "visit_cry_\(gk.rawValue)")
        savePNG(SadStill(name: "visit_puppy_\(gk.rawValue)", act: .puppyEyes, at: kGazeStart + 3.2, guest: gk, host: hk, h: 640), scale: 1.5, to: dir, "visit_puppy_\(gk.rawValue)")
        savePNG(SadStill(name: "visit_sad_\(gk.rawValue)", act: .cry, at: 5, guest: .pati, host: gk), scale: 2, to: dir, "visit_sad_\(gk.rawValue)")
    }
    for (name, act, at) in [("visit_cry_wail", VisitAction.cry, 1.9), ("visit_cry_drain", .cry, 7.0), ("visit_puppy_closed", .puppyEyes, kGazeStart + 0.85),
                            ("visit_puppy_opening", .puppyEyes, kGazeStart + 1.3), ("visit_puppy_tears", .puppyEyes, kGazeStart + 4.1)] {
        for dark in [false, true] {
            let full = name + (dark ? "_dark" : "")
            savePNG(SadStill(name: full, act: act, at: at, guest: .pati, host: .fox, w: 1280, h: 760, dark: dark), scale: 1, to: dir, full)
        }
    }
    // lazer: her karakter misafirken ışın iki gözünden (göz çapaları) yazının ucuna gider; yazı yarıda, ev sahibi kaleme bakar
    for gk in CharKind.allCases {
        let name = "visit_laser_\(gk.rawValue)"
        gSize = 1
        gRandom = PetRandom(name)
        let w: CGFloat = 900, h: CGFloat = 380
        let host = PetState()
        host.charOverride = gk == .zombie ? .blob : .zombie
        host.origin = pt(w * 0.55, 0)
        host.wideOrigin = .zero
        host.mouth = 1.2
        let gs = PetState()
        gs.charOverride = gk
        gs.origin = pt(w * 0.55 - kWinW * 0.62, 0)
        gs.squint = 0.55
        gs.mouth = 1.08
        let lg = LaserGlyphs(kLaserDefault, fontSize: 64)
        let write = laserWriteTime(kLaserDefault), e = write * 0.6
        let lz = GuestLaser(glyphs: lg, origin: pt(40, h - lg.size.height - 6), write: write)
        let pen = lz.screenPoint(lg.pen(CGFloat(e / write)))
        func look(_ from: CGPoint) -> CGPoint {
            let d = max(1, hypot(pen.x - from.x, pen.y - from.y))
            return CGPoint(x: 0.9 * (pen.x - from.x) / d, y: -0.9 * (pen.y - from.y) / d)
        }
        let fx = charFX(gk)
        gs.look = look(petWorld(gs, (fx.eyes[0].x + fx.eyes[1].x) / 2, (fx.eyes[0].y + fx.eyes[1].y) / 2))
        host.look = look(petWorld(host, 455, 330))
        let eyes = fx.eyes.map { petWorld(gs, $0.x + gs.look.x * 10, $0.y + gs.look.y * 10) }
        host.guest = GuestDraw(s: gs, name: "Mustafa", text: "", showText: false, beam: LaserBeam(eyes: eyes, to: pen, power: 1))
        let ox = host.origin.x
        savePNG(ZStack(alignment: .bottomLeading) {
            Canvas { g, size in drawScreenFx(&g, size: size, t: 1, s: host) }.frame(width: w, height: h)
            Canvas { g, size in renderScene(&g, size: size, t: 1, s: host) }.frame(width: kWinW, height: kWinH).offset(x: ox)
            WritingView(.laser(lg), start: 0, write: write, fixed: e).offset(x: lz.origin.x, y: -lz.origin.y)
        }.frame(width: w, height: h).background(Color(white: 0.82)), scale: 2, to: dir, name)
    }
    do {
        // lazer yazıları açık ve koyu masaüstünde (en uzunu 20 harf, Türkçe harflerle); sağdaki yeni bitti, parlıyor
        let texts = [(kLaserDefault, 30.0), ("Toplantı başladı ağa", 30.0), (kLaserDefault, laserWriteTime(kLaserDefault) + 0.1)]
        func row(_ dark: Bool) -> some View {
            HStack(spacing: 0) {
                ForEach(texts.indices, id: \.self) { i in
                    WritingView(.laser(LaserGlyphs(texts[i].0, fontSize: 52)), start: 0, write: laserWriteTime(texts[i].0), fixed: texts[i].1)
                }
            }
            .padding(10)
            .background(DesktopBackdrop(dark: dark))
        }
        savePNG(VStack(spacing: 0) { row(false); row(true) }, scale: 2, to: dir, "visit_laser_text")
    }
    // makineli: her karakter misafirken silahı elinde (kabza avuçta), ev sahibine sıkıyor; izler uçuyor, bir mermi gövdeden
    // seker, kovan düşüyor. Yazı sol üstte bitmiş. `visit_gun`: yazarken (yazıya dönmüş, ev sahibi deliklere bakıyor).
    // `air`: söz yok, yazı da yok; mermiler ev sahibini havaya uçurmuş, takla atarken vurulmaya devam ediyor
    func gunScene(_ name: String, guest gk: CharKind, writing: Bool, air: Bool = false) {
        gSize = 1
        gRandom = PetRandom(name)
        let w: CGFloat = 900, h: CGFloat = 380
        let host = PetState()
        host.charOverride = gk == .zombie ? .blob : .zombie
        host.origin = pt(w * 0.55 + (air ? 60 : 0), air ? 130 : 0)
        host.wideOrigin = .zero
        if air { host.spin = 35; host.airborne = true }
        let gs = PetState()
        gs.charOverride = gk
        gs.origin = pt(w * 0.55 - kWinW * 0.62, 0)
        func onHost(_ x: CGFloat, _ y: CGFloat) -> CGPoint {                   // gövdedeki nokta, taklasıyla
            spunPoint(petWorld(host, x, y), pivot: pt(host.origin.x + kWinW / 2, host.origin.y + kFootPad + 50), deg: host.spin)
        }
        let bg = BulletGlyphs(writing ? "Toplantıya gel!" : kLaserDefault, fontSize: writing ? 56 : 44)
        let write = laserWriteTime(bg.words), e = writing ? write * 0.55 : 30
        let gun = GuestGun(glyphs: bg, origin: pt(writing ? 30 : 24, h - bg.size.height - 4), write: write)
        let hf = charFX(host.charOverride ?? .fallback)
        let face = onHost((hf.eyes[0].x + hf.eyes[1].x) / 2, (hf.eyes[0].y * 2 + hf.mouth.y) / 3)
        let next = gun.screenPoint(bg.holes[min(bg.holes.count - 1, bg.shown(e, write: write))].p)
        let side: CGFloat = writing ? -1 : 1
        let aim = writing ? next : face
        gs.facing = side
        gs.gesture = kGunGrip; gs.gestureSide = side; gs.gestureP = 0.16
        gs.mouth = 1.0
        let rel = CGPoint(x: aim.x - (gs.origin.x + kWinW / 2), y: aim.y - petWorld(gs, 455, 330).y)
        let d = max(1, hypot(rel.x, rel.y))
        gs.look = CGPoint(x: 0.9 * rel.x / d, y: -0.9 * rel.y / d)
        let grip = gunGrip(gk, side: side, p: 0.16)
        let hand = pt(gs.origin.x + grip.x, gs.origin.y + grip.y)
        let rot = gunAim(from: hand, to: aim)
        let muzzle = gunMuzzle(hand: hand, rot: rot, k: 1)
        func at(_ a: CGPoint, _ b: CGPoint, _ u: CGFloat) -> CGPoint { pt(a.x + (b.x - a.x) * u, a.y + (b.y - a.y) * u) }
        func tracer(to p: CGPoint, _ u: CGFloat) -> Particle {
            Particle(kind: .tracer, p: at(muzzle, p, u), v: CGVector(dx: (p.x - muzzle.x) / 0.15, dy: (p.y - muzzle.y) / 0.15),
                     age: 0.15 * u, life: 0.15, size: 1.6, color: 0xFF8A3D, wide: true)
        }
        if writing {
            let after = gun.screenPoint(bg.holes[min(bg.holes.count - 1, bg.shown(e, write: write) + 3)].p)
            host.look = CGPoint(x: -0.7, y: -0.7)
            host.mouth = 1.2
            host.particles = [tracer(to: next, 0.8), tracer(to: after, 0.35)]
        } else {
            let hit = onHost(455 - 120, air ? 420 : 300), hit2 = onHost(455 + 60, 470)
            host.look = CGPoint(x: -0.9, y: air ? -0.5 : 0.05)
            host.mouth = 1.4
            host.headDY = 3
            host.particles = [tracer(to: hit2, 0.7), tracer(to: hit, 0.3),
                              Particle(kind: .shot, p: pt(hit.x - 26, hit.y + 30), v: CGVector(dx: -300, dy: 420), age: 0.08, life: 0.6,
                                       size: 1, color: 0, sprite: .bullet),
                              Particle(kind: .shot, p: pt(hand.x - 20, hand.y + 30), v: CGVector(dx: -90, dy: 120), age: 0.2, life: 0.7,
                                       size: 1, color: 0, wide: true, sprite: .casing)]
                + (0..<5).map { i in
                    let a = CGFloat(i) * 1.25 + 0.4
                    return Particle(kind: .spark, p: pt(hit.x + cos(a) * 9, hit.y + sin(a) * 9), v: .zero, age: 0.1, life: 0.3, size: 2.4,
                                    color: [0xFFF3A0, 0xFFFFFF, 0xFFB547][i % 3])
                }
            var ting = Particle(kind: .zzz, p: pt(hit.x - 20, hit.y + 26), v: CGVector(dx: -50, dy: 60), age: 0.15, life: 0.7, size: 12,
                                color: 0xFFF3A0)
            ting.glyph = "Tıng!"
            host.particles.append(ting)
        }
        host.guest = GuestDraw(s: gs, name: "Mustafa", text: "", showText: false,
                               prop: VisitProp(kind: .gun, p: hand, rot: rot, open: 0.9))
        let ox = host.origin.x, oy = host.origin.y
        savePNG(ZStack(alignment: .bottomLeading) {
            Canvas { g, size in drawScreenFx(&g, size: size, t: 1, s: host) }.frame(width: w, height: h)
            Canvas { g, size in renderScene(&g, size: size, t: 1, s: host) }.frame(width: kWinW, height: kWinH).offset(x: ox, y: -oy)
            if !air { WritingView(.bullets(bg), start: 0, write: write, fixed: e).offset(x: gun.origin.x, y: -gun.origin.y) }
        }.frame(width: w, height: h).background(Color(white: 0.82)), scale: 2, to: dir, name)
    }
    for gk in CharKind.allCases { gunScene("visit_gun_\(gk.rawValue)", guest: gk, writing: false) }
    gunScene("visit_gun", guest: .fox, writing: true)
    gunScene("visit_gun_air", guest: .fox, writing: false, air: true)
    do {
        // lazer, söz yok: ışın ev sahibine kesik kesik vuruyor; ev sahibi havada takla atıyor, değdiği yerden kıvılcım, "Cız!"
        let name = "visit_laser_blast"
        gSize = 1
        gRandom = PetRandom(name)
        let w: CGFloat = 900, h: CGFloat = 380
        let host = PetState()
        host.charOverride = .zombie
        host.origin = pt(w * 0.55 + 50, 110)
        host.wideOrigin = .zero
        host.spin = 30; host.airborne = true
        host.mouth = 1.4
        host.headDY = 3
        let gs = PetState()
        gs.charOverride = .fox
        gs.origin = pt(w * 0.55 - kWinW * 0.62, 0)
        gs.squint = 0.55
        gs.mouth = 1.08
        let hit = spunPoint(petWorld(host, 455 - 60, 380), pivot: pt(host.origin.x + kWinW / 2, host.origin.y + kFootPad + 50), deg: host.spin)
        let fx = charFX(.fox)
        let mid = petWorld(gs, (fx.eyes[0].x + fx.eyes[1].x) / 2, (fx.eyes[0].y + fx.eyes[1].y) / 2)
        let d = max(1, hypot(hit.x - mid.x, hit.y - mid.y))
        gs.look = CGPoint(x: 0.9 * (hit.x - mid.x) / d, y: -0.9 * (hit.y - mid.y) / d)
        host.look = CGPoint(x: -0.9, y: -0.4)
        let eyes = fx.eyes.map { petWorld(gs, $0.x + gs.look.x * 10, $0.y + gs.look.y * 10) }
        host.particles = (0..<9).map { i in
            let a = CGFloat(i) * 0.7 + 0.3, r = CGFloat(6 + i * 2)
            return Particle(kind: .spark, p: pt(hit.x + cos(a) * r, hit.y + sin(a) * r), v: .zero, age: 0.1, life: 0.4, size: 2.8,
                            color: [0xFFF3A0, 0xFF3355, 0xFFFFFF][i % 3])
        }
        var cz = Particle(kind: .zzz, p: pt(hit.x + 10, hit.y + 34), v: CGVector(dx: 20, dy: 90), age: 0.15, life: 0.7, size: 17,
                          color: 0xFF3355)
        cz.glyph = "Cız!"
        host.particles.append(cz)
        host.guest = GuestDraw(s: gs, name: "Mustafa", text: "", showText: false, beam: LaserBeam(eyes: eyes, to: hit, power: 1))
        let ox = host.origin.x, oy = host.origin.y
        savePNG(ZStack(alignment: .bottomLeading) {
            Canvas { g, size in drawScreenFx(&g, size: size, t: 1, s: host) }.frame(width: w, height: h)
            Canvas { g, size in renderScene(&g, size: size, t: 1, s: host) }.frame(width: kWinW, height: kWinH).offset(x: ox, y: -oy)
        }.frame(width: w, height: h).background(Color(white: 0.82)), scale: 2, to: dir, name)
    }
    do {
        // kurşun deliği yazıları açık ve koyu masaüstünde (en uzunu 20 harf, Türkçe harflerle); sağdaki yazılıyor, son delik kıvılcımlı
        let texts = [(kLaserDefault, 30.0), ("Toplantı başladı ağa", 30.0), (kLaserDefault, laserWriteTime(kLaserDefault) * 0.6)]
        func row(_ dark: Bool) -> some View {
            HStack(spacing: 0) {
                ForEach(texts.indices, id: \.self) { i in
                    WritingView(.bullets(BulletGlyphs(texts[i].0, fontSize: 52)), start: 0, write: laserWriteTime(texts[i].0), fixed: texts[i].1)
                }
            }
            .padding(10)
            .background(DesktopBackdrop(dark: dark))
        }
        savePNG(VStack(spacing: 0) { row(false); row(true) }, scale: 2, to: dir, "visit_gun_text")
    }
    // baskın: ev sahibinin iki yanında dört baskıncı ve tabela. Savunmada: yumruk yüze iniyor, pasta uçuyor, lazer dağlıyor,
    // biri fırlatılmış uçuyor. Sonda: baskıncılar kollar havada sevinir, tabelada sonuç
    for (name, end) in [("visit_raid", false), ("visit_raid_end", true)] {
        gSize = 1
        gRandom = PetRandom(name)
        let w: CGFloat = 1500, h: CGFloat = 520
        let host = PetState()
        host.charOverride = .zombie
        let hx = w * 0.5
        host.origin = pt(hx - kWinW / 2, 0)
        host.wideOrigin = .zero
        host.mouth = end ? 0.6 : 1.25
        host.anger = end ? 0.6 : 0
        if !end { host.slapMark = 1; host.slapSide = 1 } else { host.bandage = kRaidBandage }   // sonuçla birlikte yara bandı
        let hfx = charFX(.zombie)
        let face = petWorld(host, (hfx.eyes[0].x + hfx.eyes[1].x) / 2, (hfx.eyes[0].y * 2 + hfx.mouth.y) / 3)
        func raider(_ k: CharKind, x: CGFloat, side: CGFloat, lift: CGFloat = 0) -> PetState {
            let s = PetState()
            s.charOverride = k
            s.facing = -side
            s.origin = pt(x - kWinW / 2, lift)
            s.mouth = 1.1
            s.look = CGPoint(x: -side * 0.9, y: 0.1)
            if end { s.rage = 0.7; s.mouth = 1.2 }
            return s
        }
        let fox = raider(.fox, x: hx + (end ? 0.62 * kWinW : CharKind.fox.def.punchReach), side: 1)
        let blob = raider(.blob, x: hx - 0.62 * kWinW, side: -1)
        let aira = raider(.aira, x: hx + 1.12 * kWinW, side: 1)
        let haydo = raider(.haydo, x: hx - 1.12 * kWinW - (end ? 0 : 150), side: -1, lift: end ? 0 : 170)
        var pie: VisitProp?, beam: LaserBeam?
        if !end {
            fox.gesture = .fist; fox.gestureSide = fox.facing; fox.gestureP = 0.257; fox.anger = 0.75
            blob.gesture = .open; blob.gestureSide = blob.facing; blob.gestureP = 0.16
            let hand = petWorld(blob, 455 + blob.facing * 230, 380)
            pie = VisitProp(kind: .pie, p: pt(hand.x + (face.x - hand.x) * 0.55, hand.y + (face.y - hand.y) * 0.55 + 55), rot: 140)
            aira.squint = 0.55
            let afx = charFX(.aira)
            let mid = petWorld(aira, (afx.eyes[0].x + afx.eyes[1].x) / 2, (afx.eyes[0].y + afx.eyes[1].y) / 2)
            let d = max(1, hypot(face.x - mid.x, face.y - mid.y))
            aira.look = CGPoint(x: 0.9 * (face.x - mid.x) / d, y: -0.9 * (face.y - mid.y) / d)
            beam = LaserBeam(eyes: afx.eyes.map { petWorld(aira, $0.x + aira.look.x * 10, $0.y + aira.look.y * 10) }, to: face, power: 1)
            haydo.tilt = -50; haydo.rage = 0.8; haydo.mouth = 1.3; haydo.airborne = true
        }
        host.raiders = [GuestDraw(s: fox, name: "Mustafa", text: "", showText: false),
                        GuestDraw(s: blob, name: "Zeynep", text: "", showText: false, prop: pie),
                        GuestDraw(s: aira, name: "Mert", text: "", showText: false, beam: beam),
                        GuestDraw(s: haydo, name: "Elif", text: "", showText: false)]
        var hud = RaidHUD(hits: end ? 14 : 7, flings: end ? 9 : 4, left: end ? 0 : 12, at: pt(w / 2, h - 12))
        if end { let v = raidVerdict(hits: 14, flings: 9, combo: 4); hud.title = v.title; hud.sub = v.sub }
        host.raidHUD = hud
        let ox = host.origin.x
        savePNG(ZStack(alignment: .bottomLeading) {
            Canvas { g, size in drawScreenFx(&g, size: size, t: 1, s: host) }.frame(width: w, height: h)
            Canvas { g, size in renderScene(&g, size: size, t: 1, s: host) }.frame(width: kWinW, height: kWinH).offset(x: ox)
        }.frame(width: w, height: h).background(Color(white: 0.82)), scale: 2, to: dir, name)
    }
    // baskında dayak: ev sahibi havada takla atıyor; yumrukçu zıplamış yüzüne vuruyor, pasta ve lazer yerden yukarı gidiyor,
    // biri altına koşuyor; başının üstünde kombo. Nakavt: son yumrukla ekranın öbür ucuna uçuyor, tabelada "K.O.!"
    for (name, ko) in [("visit_raid_air", false), ("visit_raid_ko", true)] {
        gSize = 1
        gRandom = PetRandom(name)
        let w: CGFloat = 1500, h: CGFloat = 640
        let host = PetState()
        host.charOverride = .zombie
        let hx = ko ? w * 0.74 : w * 0.5
        host.origin = pt(hx - kWinW / 2, ko ? 150 : 250)
        host.wideOrigin = .zero
        host.airborne = true
        host.spin = ko ? 130 : -38
        host.mouth = 1.3
        host.look = CGPoint(x: 0.3, y: -0.6)
        host.slapMark = ko ? 0 : 1; host.slapSide = 1
        let hfx = charFX(.zombie)
        let face = spunPoint(petWorld(host, (hfx.eyes[0].x + hfx.eyes[1].x) / 2, (hfx.eyes[0].y * 2 + hfx.mouth.y) / 3),
                             pivot: pt(host.origin.x + kWinW / 2, host.origin.y + kFootPad + 50), deg: host.spin)
        func raider(_ k: CharKind, x: CGFloat, lift: CGFloat = 0) -> PetState {
            let s = PetState()
            s.charOverride = k
            s.origin = pt(x - kWinW / 2, lift)
            s.facing = x > face.x ? -1 : 1
            s.mouth = 1.15
            s.anger = 0.75
            s.look = CGPoint(x: s.facing * 0.6, y: -0.7)
            return s
        }
        func handLift(_ s: PetState) -> CGFloat { face.y - (petWorld(s, 455, 380).y - s.origin.y) }
        var draws: [GuestDraw] = []
        if ko {
            let fox = raider(.fox, x: w * 0.38)
            fox.origin.y = handLift(fox) - 120
            fox.gesture = .fist; fox.gestureSide = 1; fox.gestureP = 0.257; fox.anger = 1; fox.facing = 1
            fox.look = CGPoint(x: 0.9, y: 0)
            draws.append(GuestDraw(s: fox, name: "Mustafa", text: "", showText: false))
            for (k, x, n) in [(CharKind.blob, w * 0.18, "Zeynep"), (.aira, w * 0.27, "Mert")] {
                let s = raider(k, x: x); s.rage = 0.6; s.anger = 0; s.look = CGPoint(x: 0.9, y: -0.2)
                draws.append(GuestDraw(s: s, name: n, text: "", showText: false))
            }
        } else {
            let fox = raider(.fox, x: face.x + CharKind.fox.def.punchReach)
            fox.origin.y = handLift(fox)                                    // zıplamış (havada panik pozu yok: yumruk görünür)
            fox.gesture = .fist; fox.gestureSide = -1; fox.gestureP = 0.257
            let blob = raider(.blob, x: hx - 1.2 * kWinW)
            blob.gesture = .open; blob.gestureSide = 1; blob.gestureP = 0.16; blob.look = CGPoint(x: 0.6, y: -0.8)
            let hand = petWorld(blob, 455 + 230, 380)
            let pie = VisitProp(kind: .pie, p: pt(hand.x + (face.x - hand.x) * 0.6, hand.y + (face.y - hand.y) * 0.6 + 60 * 4 * 0.24), rot: 200)
            let aira = raider(.aira, x: hx + 1.25 * kWinW)
            aira.squint = 0.55
            let afx = charFX(.aira)
            let mid = petWorld(aira, (afx.eyes[0].x + afx.eyes[1].x) / 2, (afx.eyes[0].y + afx.eyes[1].y) / 2)
            let d = max(1, hypot(face.x - mid.x, face.y - mid.y))
            aira.look = CGPoint(x: 0.9 * (face.x - mid.x) / d, y: -0.9 * (face.y - mid.y) / d)
            let beam = LaserBeam(eyes: afx.eyes.map { petWorld(aira, $0.x + aira.look.x * 10, $0.y + aira.look.y * 10) }, to: face, power: 1)
            let haydo = raider(.haydo, x: hx - 0.55 * kWinW)
            haydo.walking = true; haydo.walkPhase = 1.2; haydo.gesture = .point; haydo.gestureSide = 1; haydo.gestureP = 0.16
            draws = [GuestDraw(s: fox, name: "Mustafa", text: "", showText: false),
                     GuestDraw(s: blob, name: "Zeynep", text: "", showText: false, prop: pie),
                     GuestDraw(s: aira, name: "Mert", text: "", showText: false, beam: beam),
                     GuestDraw(s: haydo, name: "Elif", text: "", showText: false)]
        }
        host.raiders = draws
        func glyph(_ s: String, _ p: CGPoint, _ c: UInt32, _ size: CGFloat) {
            var q = Particle(kind: .zzz, p: p, v: .zero, life: 1.6, size: size, color: c)
            q.glyph = s; q.wide = true; q.age = 0.3
            host.particles.append(q)
        }
        if ko {
            glyph("K.O.!", pt(face.x, face.y + 140), 0xFF3B3B, 44)
        } else {
            glyph(raidComboText(3), pt(face.x, face.y + 120), 0xFFD23F, 19)
            glyph("⚔️+2", pt(face.x - 90, face.y + 60), 0xFF7A6A, 14)
        }
        var hud = RaidHUD(hits: ko ? 16 : 11, flings: ko ? 7 : 4, left: ko ? 0 : 9, at: pt(w / 2, h - 12))
        if ko { hud.title = "K.O.! 💥" }
        host.raidHUD = hud
        let ox = host.origin.x, oy = host.origin.y
        savePNG(ZStack(alignment: .bottomLeading) {
            Canvas { g, size in drawScreenFx(&g, size: size, t: 1, s: host) }.frame(width: w, height: h)
            Canvas { g, size in renderScene(&g, size: size, t: 1, s: host) }.frame(width: kWinW, height: kWinH).offset(x: ox, y: -oy)
        }.frame(width: w, height: h).background(Color(white: 0.82)), scale: 2, to: dir, name)
    }
    // izleme: katılanın köşedeki penceresi. Baskında kamera havadaki ev sahibini ve baskıncıları tutar; ziyarette misafir
    // lazerle yazıyor, ev sahibi kaleme bakıp söyleniyor. Hedefte sağ üstte "izliyor" rozeti
    for (name, raid) in [("watch_raid", true), ("watch_visit", false)] {
        gSize = 1
        gRandom = PetRandom(name)
        let scr = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let host = PetState()
        let ground = 74 - kFootPad                                          // ayaklar Dock'un üstünde (PetBody.ground)
        host.origin = pt(640, raid ? 260 : ground)
        host.mouth = 1.25
        var lasers: [WatchLaser] = []
        if raid {
            host.airborne = true; host.spin = -38; host.slapMark = 1; host.slapSide = 1
            host.look = CGPoint(x: 0.3, y: -0.6)
            func raider(_ k: CharKind, x: CGFloat, side: CGFloat, lift: CGFloat = 0) -> PetState {
                let s = PetState()
                s.charOverride = k
                s.origin = pt(x - kWinW / 2, ground + lift)
                s.facing = -side
                s.mouth = 1.15; s.anger = 0.75
                s.look = CGPoint(x: -side * 0.6, y: -0.7)
                return s
            }
            let fox = raider(.fox, x: 640 + kWinW / 2 + 150, side: 1, lift: 150)
            fox.gesture = .fist; fox.gestureSide = -1; fox.gestureP = 0.257
            let blob = raider(.blob, x: 640 + kWinW / 2 - 190, side: -1)
            blob.gesture = .open; blob.gestureSide = 1; blob.gestureP = 0.16
            let aira = raider(.aira, x: 640 + kWinW / 2 + 380, side: 1)
            aira.squint = 0.55
            let afx = charFX(.aira)
            let eyes = afx.eyes.map { petWorld(aira, $0.x + aira.look.x * 10, $0.y + aira.look.y * 10) }
            host.raiders = [GuestDraw(s: fox, name: "Mustafa", text: "", showText: false),
                            GuestDraw(s: blob, name: "Zeynep", text: "", showText: false),
                            GuestDraw(s: aira, name: "Mert", text: "", showText: false,
                                      beam: LaserBeam(eyes: eyes, to: pt(640 + kWinW / 2, 400), power: 1))]
            host.particles = (0..<10).map { i in
                Particle(kind: .spark, p: pt(760 + CGFloat(i % 5) * 18, 380 + CGFloat(i / 5) * 22), v: .zero, age: 0.2, life: 0.6,
                         size: 4, color: 0xFFB547, wide: true)
            }
            host.raidHUD = RaidHUD(hits: 11, flings: 4, left: 9, at: pt(756, 970))
        } else {
            let gs = PetState()
            gs.charOverride = .fox
            gs.origin = pt(640 - kWinW * 0.62, ground)
            gs.squint = 0.55; gs.mouth = 1.08; gs.facing = 1
            let lg = LaserGlyphs(kLaserDefault, fontSize: 64)
            let write = laserWriteTime(kLaserDefault), e = write * 0.6
            let lz = GuestLaser(glyphs: lg, origin: pt(380, 420), write: write)
            let pen = lz.screenPoint(lg.pen(CGFloat(e / write)))
            let fx = charFX(.fox)
            let mid = petWorld(gs, (fx.eyes[0].x + fx.eyes[1].x) / 2, (fx.eyes[0].y + fx.eyes[1].y) / 2)
            let d = max(1, hypot(pen.x - mid.x, pen.y - mid.y))
            gs.look = CGPoint(x: 0.9 * (pen.x - mid.x) / d, y: -0.9 * (pen.y - mid.y) / d)
            host.look = CGPoint(x: -0.6, y: -0.8)
            let eyes = fx.eyes.map { petWorld(gs, $0.x + gs.look.x * 10, $0.y + gs.look.y * 10) }
            host.guest = GuestDraw(s: gs, name: "Mustafa", text: "", showText: false, beam: LaserBeam(eyes: eyes, to: pen, power: 1))
            lasers = [WatchLaser(words: lg.words, font: lg.fontSize, origin: lz.origin, e: e, write: write)]
        }
        let f = WatchFrame(t: 1, size: 1, screen: scr, floor: 74, char: .zombie, away: false, pet: host, lasers: lasers,
                           hint: raid ? "Ay! 💥" : "Ekranıma yazı yazdı! 😤", hintColor: raid ? 0xFFB547 : 0xFF8A4A)
        let m = WatchModel()
        m.reset(title: "Ali'nin ekranı")
        m.push(f, now: 0)
        savePNG(WatchView(m: m).frame(width: 480, height: 300), scale: 2, to: dir, name)
    }
    do {
        // izleme, makineli: misafir ev sahibine sıkıyor (izler, seken mermi), kurşun deliği yazısı ekranda bitmiş
        gSize = 1
        gRandom = PetRandom("watch_gun")
        let scr = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let ground = 74 - kFootPad
        let host = PetState()
        host.origin = pt(640, ground)
        host.mouth = 1.4
        host.look = CGPoint(x: -0.9, y: 0.05)
        let gs = PetState()
        gs.charOverride = .fox
        gs.origin = pt(640 - kWinW * 0.62, ground)
        gs.facing = 1; gs.mouth = 1.0
        gs.gesture = kGunGrip; gs.gestureSide = 1; gs.gestureP = 0.16
        let face = petWorld(host, 455, 330)
        let grip = gunGrip(.fox, side: 1, p: 0.16)
        let hand = pt(gs.origin.x + grip.x, gs.origin.y + grip.y)
        let rot = gunAim(from: hand, to: face)
        let muzzle = gunMuzzle(hand: hand, rot: rot, k: 1)
        let hit = petWorld(host, 455 - 80, 320)
        host.guest = GuestDraw(s: gs, name: "Mustafa", text: "", showText: false, prop: VisitProp(kind: .gun, p: hand, rot: rot, open: 0.9))
        host.particles = [Particle(kind: .tracer, p: pt(muzzle.x + (hit.x - muzzle.x) * 0.6, muzzle.y + (hit.y - muzzle.y) * 0.6),
                                   v: CGVector(dx: (hit.x - muzzle.x) / 0.15, dy: (hit.y - muzzle.y) / 0.15), age: 0.09, life: 0.15,
                                   size: 1.6, color: 0xFF8A3D, wide: true),
                          Particle(kind: .shot, p: pt(hit.x - 30, hit.y + 34), v: CGVector(dx: -300, dy: 420), age: 0.08, life: 0.6,
                                   size: 1, color: 0, wide: true, sprite: .bullet)]
        let bg = BulletGlyphs(kLaserDefault, fontSize: 64)
        let lasers = [WatchLaser(words: bg.words, font: bg.fontSize, origin: pt(380, 420), e: 30, write: laserWriteTime(kLaserDefault), gun: true)]
        let f = WatchFrame(t: 1, size: 1, screen: scr, floor: 74, char: .zombie, away: false, pet: host, lasers: lasers,
                           hint: "Kurşun geçirmez miyim ben?! 😤", hintColor: 0xFF8A4A)
        let m = WatchModel()
        m.reset(title: "Ali'nin ekranı")
        m.push(f, now: 0)
        savePNG(WatchView(m: m).frame(width: 480, height: 300), scale: 2, to: dir, "watch_gun")
    }
    do {
        gRandom = PetRandom("watch_badge")
        let w: CGFloat = 520, h: CGFloat = 120
        let s = PetState()
        s.wideOrigin = .zero
        s.watchBadge = WatchBadge(n: 2, at: pt(w - 16, h - 12))
        let m = WatchModel()
        m.reset(title: "Ali'nin ekranı")
        savePNG(HStack(spacing: 0) {
            Canvas { g, size in drawScreenFx(&g, size: size, t: 1, s: s) }.frame(width: w, height: h).background(Color(white: 0.82))
            WatchView(m: m).frame(width: 192, height: 120)                                  // bağlanırken
        }, scale: 2, to: dir, "watch_badge")
    }
    do {
        // baskın: kurucunun planı (davetten önce), lobisi (davetlerden sonra) ve davetlinin kartı (katılmadan, katıldıktan sonra)
        let port = NWEndpoint.Port(rawValue: kVisitPort)!
        func peer(_ id: String, _ name: String, _ ip: String) -> VisitPeer {
            VisitPeer(id: id, name: name, endpoint: .hostPort(host: NWEndpoint.Host(ip), port: port), isSelf: false, manual: false, build: kVisitBuild)
        }
        let ali = peer("a", "Ali'nin MacBook Pro'su", "10.0.0.2"), zeynep = peer("b", "Zeynep MacBook Air", "10.0.0.3"), mert = peer("c", "Mert'in iMac'i", "10.0.0.4")
        let me = VisitPeer(id: "self", name: "Bu Mac (test)", endpoint: .hostPort(host: "127.0.0.1", port: port), isSelf: true, manual: false)
        for (name, lobby) in [("visit_raid_plan", false), ("visit_raid_lobby", true)] {
            let vm = VisitModel()
            vm.shown = true
            vm.peers = [ali, zeynep, mert, me]
            vm.selected = "a"
            var plan = RaidPlan(id: "r", target: ali)
            if lobby {
                plan.move = .laser
                vm.text = "Hahaha"
                plan.seats = [RaidSeat(id: "b", peerName: zeynep.name, endpoint: zeynep.endpoint, token: "1", state: .joined,
                                       member: RaidMember(name: "Zeynep", char: "fox", move: "slap")),
                              RaidSeat(id: "c", peerName: mert.name, endpoint: mert.endpoint, token: "2"),
                              RaidSeat(id: "self", peerName: "Mustafa'nın MacBook'u", endpoint: me.endpoint, token: "3", state: .declined)]
                vm.status = ("Davet gitti. Katılan olunca başlatabilirsin (davet 2 dk geçerli)", false)
            } else {
                plan.move = .pie
                plan.picked = ["b", "c"]
            }
            vm.raid = plan
            savePNG(VisitView(m: vm).frame(height: visitWindowSize().height).background(Color(white: 0.82)), scale: 2, to: dir, name)
        }
        let open = RaidInviteModel()
        open.organizer = "Mustafa"; open.target = "Ali'nin MacBook Pro'su"; open.move = .laser; open.text = "Hahaha"
        let joined = RaidInviteModel()
        joined.organizer = "Mustafa"; joined.target = "Ali'nin MacBook Pro'su"; joined.move = .slap; joined.joined = true
        joined.note = ("Katıldın! Mustafa başlatınca yola çıkacaksın", false)
        savePNG(HStack(alignment: .top, spacing: 0) { RaidInviteView(m: open); RaidInviteView(m: joined) }.background(Color(white: 0.82)),
                scale: 2, to: dir, "visit_raid_invite")
    }
    do {
        let vm = VisitModel()
        vm.shown = true
        let port = NWEndpoint.Port(rawValue: kVisitPort)!
        vm.peers = [VisitPeer(id: "a", name: "Ali'nin MacBook Pro'su", endpoint: .hostPort(host: "10.0.0.2", port: port), isSelf: false, manual: false, build: kVisitBuild),
                    VisitPeer(id: "b", name: "Zeynep MacBook Air", endpoint: .hostPort(host: "10.0.0.3", port: port), isSelf: false, manual: false),   // sürüm bildirmeyen eski DockPet: etiketi
                    VisitPeer(id: "ip:10.0.0.9", name: "10.0.0.9", endpoint: .hostPort(host: "10.0.0.9", port: port), isSelf: false, manual: true),
                    VisitPeer(id: "self", name: "Bu Mac (test)", endpoint: .hostPort(host: "127.0.0.1", port: port), isSelf: true, manual: false)]
        vm.selected = "a"
        vm.text = "Toplantıya gel!"
        vm.status = ("Yola çıktı: Ali'nin MacBook Pro'su 🏃", false)
        vm.recent = ["Ali", "Zeynep"]
        vm.blocked = ["Zeynep"]
        savePNG(VisitView(m: vm).frame(height: visitWindowSize().height).background(Color(white: 0.82)), scale: 2, to: dir, "visit_panel")
    }
    do {
        // ekli resimli ziyaret paneli + misafirin bıraktığı polaroid
        let pic = NSImage(size: NSSize(width: 320, height: 220), flipped: false) { r in
            NSGradient(colors: [NSColor(hex(0xFFB25C)), NSColor(hex(0x6B5CE7))])?.draw(in: r, angle: 35)
            NSColor.white.withAlphaComponent(0.85).setFill()
            NSBezierPath(ovalIn: NSRect(x: 110, y: 60, width: 100, height: 100)).fill()
            return true
        }
        guard let tiff = pic.tiffRepresentation, let im = try? VisitImage.prepare(tiff, name: "kedi-fotografi.png") else { return }
        let vm = VisitModel()
        vm.shown = true
        let port = NWEndpoint.Port(rawValue: kVisitPort)!
        vm.peers = [VisitPeer(id: "a", name: "Ali'nin MacBook Pro'su", endpoint: .hostPort(host: "10.0.0.2", port: port), isSelf: false, manual: false, build: kVisitBuild)]
        vm.selected = "a"
        vm.image = im
        for (name, v) in [("visit_image", AnyView(VisitView(m: vm).frame(height: visitWindowSize().height))),
                          ("visit_image_empty", AnyView(VisitView(m: { let e = VisitModel(); e.shown = true; e.dropTarget = true; return e }()).frame(height: visitWindowSize().height))),
                          ("visit_gift", AnyView(GiftView(gift: .image(im), from: "Ali", dl: GiftDownload(), onOpen: {}, onSave: {}, onClose: {}))),
                          ("visit_note", AnyView(NoteView(text: "Toplantıya gel!", from: "Ali", onClose: {}))),
                          ("visit_note_long", AnyView(NoteView(text: "Öğle yemeğine çıkıyoruz, sen de gel; aşağıda bekliyoruz 🍕", from: "Zeynep", onClose: {}))),
                          ("visit_file", AnyView(VisitView(m: { let e = VisitModel(); e.shown = true; e.peers = vm.peers; e.selected = "a"
                              e.file = VisitFile(name: "rapor.pdf", size: 48_000); return e }()).frame(height: visitWindowSize().height))),
                          ("visit_spotify", AnyView(VisitView(m: { let e = VisitModel(); e.shown = true; e.peers = vm.peers; e.selected = "a"
                              e.spotify = SpotifyLink(wire: "track/4cOdK2wGLETKBW3PvgPWqT"); e.spotify?.title = "Gece Yolu"; return e }())
                              .frame(height: visitWindowSize().height))),
                          ("visit_gift_file", AnyView(GiftView(gift: .file(VisitFile(name: "rapor.pdf", size: 48_000)), from: "Ali", dl: GiftDownload(),
                                                               onOpen: {}, onSave: {}, onClose: {}))),
                          ("visit_gift_txt", AnyView(GiftView(gift: .file(VisitFile(name: "notlar.txt", size: 1_200,
                              peek: "Toplantı notları\n- Yeni sürüm cuma çıkıyor\n- Ziyaret paneline dosya ve YouTube eklendi\n- Testler: 50 MB, 100 MB, txt önizleme")),
                              from: "Ali", dl: { let d = GiftDownload(); d.progress = 0.42; return d }(), onOpen: {}, onSave: {}, onClose: {})))] {
            let savedChar = gChar
            if name == "visit_image_empty" { gChar = .bidik }          // Mac seçilmemiş (sönük butonlar) + uzun özel hareket adları
            savePNG(v.background(Color(white: 0.82)), scale: 2, to: dir, name)
            gChar = savedChar
        }
    }
    do {
        // kalabalık ağ: liste kaydırılır, kart pencereye sığar
        let vm = VisitModel()
        vm.shown = true
        vm.previewNoScroll = true
        let port = NWEndpoint.Port(rawValue: kVisitPort)!
        vm.peers = ["Ali", "Zeynep", "Mert", "Elif", "Can", "Deniz", "Ece", "Burak", "Selin"].enumerated().map { i, n in
            VisitPeer(id: "p\(i)", name: "\(n)'in MacBook'u", endpoint: .hostPort(host: NWEndpoint.Host("10.0.0.\(i + 2)"), port: port), isSelf: false, manual: false, build: kVisitBuild)
        }
        vm.selected = "p0"
        vm.status = ("Yola çıktı: Ali'nin MacBook'u 🏃", false)
        vm.recent = ["Ali", "Zeynep", "Mert", "Elif", "Can"]
        vm.blocked = ["Mert", "Burak", "Selin", "Kaan", "Oğuz", "Ümit"]
        vm.showRecent = true
        vm.showBlocked = true
        vm.showIP = true
        savePNG(VisitView(m: vm).background(Color(white: 0.82)), scale: 2, to: dir, "visit_panel_many")
    }
    gSize = 1
    for kind in CharKind.allCases where kind != .zombie {
        savePNG(BlobSheet(kind: kind), scale: 2, to: dir, "\(kind.rawValue)_designs")
    }
    // sohbet paneli
    for (name, st) in [("chat_login", ClaudeStatus.loggedOut), ("chat_empty", .ready)] {
        let cm = ChatModel()
        cm.shown = true
        cm.status = st
        savePNG(ChatView(m: cm).background(Color(white: 0.82)), scale: 3, to: dir, name)
    }
    // dosya paneli
    func renderDrop(_ name: String, _ dm: DropModel) { savePNG(DropView(m: dm).background(Color(white: 0.82)), scale: 3, to: dir, name) }
    let d1 = DropModel()
    d1.reset([URL(fileURLWithPath: "/tmp/Rapor 2026.pdf")])
    d1.shown = true
    d1.resultTitle = "Özet"
    d1.resultText = "• Şirketin üçüncü çeyrek geliri %18 arttı.\n• Mobil oyunlar toplam gelirin yarısını oluşturuyor.\n• Yeni pazarlara açılma 2027'nin ilk yarısında planlanıyor.\n• Maliyetler sabit kalırken kâr marjı yükseldi."
    renderDrop("drop_pdf", d1)
    let d2 = DropModel()
    d2.reset([URL(fileURLWithPath: "/tmp/tatil.heic"), URL(fileURLWithPath: "/tmp/plaj.heic")])
    d2.shown = true
    d2.outputs = [DropOutput(url: URL(fileURLWithPath: "/tmp/tatil-kucuk.jpg"), size: 412_000, before: 3_800_000)]
    renderDrop("drop_image", d2)
    let dy = DropModel()
    dy.reset([URL(string: "https://www.youtube.com/watch?v=jNQXAC9IVRw")!])
    dy.shown = true
    dy.title = "Me at the zoo"
    dy.resultTitle = "Video özeti"
    dy.resultText = "YouTube'a yüklenen ilk video: Jawed Karim, San Diego Hayvanat Bahçesi'nde fillerin önünde konuşuyor.\n\n• **Tarihi önemi:** 23 Nisan 2005'te yüklenen ilk video.\n• **İçerik:** Fillerin çok uzun hortumları olduğundan bahsediyor.\n• **Süre:** 19 saniyelik, kurgusuz bir çekim."
    dy.note = "Gemini (Antigravity) · altyazı alınamadı; özet videonun sayfası ve web bilgisine dayanıyor. Gerçek içerikten özet için yt-dlp kur: brew install yt-dlp"
    renderDrop("drop_youtube", dy)
    let d3 = DropModel()
    d3.reset([URL(fileURLWithPath: "/tmp/demo.mov")])
    d3.shown = true
    d3.busy = "Videoyu küçültüyorum…"
    d3.progress = 0.42
    renderDrop("drop_video", d3)
    let d4 = DropModel()                                   // "Gönder": kime gideceği seçiliyor (kalabalık ağ: arama + kaydırma)
    d4.reset([URL(fileURLWithPath: "/tmp/sunum.key")])
    d4.shown = true
    d4.previewNoScroll = true
    d4.picking = true
    let port4 = NWEndpoint.Port(rawValue: kVisitPort)!
    d4.peers = ["Ali", "Zeynep", "Mert", "Elif", "Can", "Deniz"].enumerated().map { i, n in
        VisitPeer(id: "p\(i)", name: "\(n)'in MacBook'u", endpoint: .hostPort(host: NWEndpoint.Host("10.0.0.\(i + 2)"), port: port4), isSelf: false, manual: false, build: kVisitBuild)
    }
    renderDrop("drop_send", d4)
    let d5 = DropModel()                                   // bilinmeyen dosya: yalnız Gönder
    d5.reset([URL(fileURLWithPath: "/tmp/arsiv.zip")])
    d5.shown = true
    renderDrop("drop_other", d5)
    // pano paneli
    let cm = ClipModel()
    cm.shown = true
    cm.tailX = -20
    let now = Date()
    cm.items = [
        ClipItem(text: "https://www.youtube.com/watch?v=arj7oStGLkU", date: now.addingTimeInterval(-5),
                 title: "Inside the Mind of a Master Procrastinator | Tim Urban | TED", author: "TED"),
        ClipItem(text: "https://youtu.be/4PO0x-myitw", date: now.addingTimeInterval(-30)),
        ClipItem(text: "https://github.com/anthropics/claude-code/pull/1234", date: now.addingTimeInterval(-60)),
        ClipItem(text: "func brainHit(_ p: CGPoint, size: CGSize) -> Bool {\n    let k = kScale * gSize\n}", date: now.addingTimeInterval(-180)),
        ClipItem(text: "Toplantı yarın 10:30'da, Zoom linkini takvime ekledim.", date: now.addingTimeInterval(-3600)),
    ]
    cm.copiedID = cm.items[2].id
    savePNG(ClipboardView(m: cm).background(Color(white: 0.82)), scale: 3, to: dir, "clipboard")
    let ce = ClipModel()
    ce.shown = true
    savePNG(ClipboardView(m: ce).background(Color(white: 0.82)), scale: 2, to: dir, "clipboard_empty")
    // ayarlar paneli
    let m = SettingsModel()
    m.ytStatus = "Gemini · altyazıdan özet"
    m.size = 1.25
    m.claude = true
    m.claudeStatus = .ready
    m.remOn = [.water: true, .stand: true, .eyes: false]
    m.remMin = [.water: 60, .stand: 45, .eyes: 20]
    m.walk = true; m.effects = true; m.autostart = false; m.shown = true; m.tailX = 30
    m.waterToday = 3
    m.hotkeys = HotkeyAction.allCases.filter(\.active).map { HotkeyRowData(action: $0, label: $0.defaultCombo?.label, on: $0 != .fist, failed: $0 == .finger) }
    m.recording = .rage
    m.previewNoScroll = true
    m.hotkeyNote = ("“Öfke nöbeti” için tuşlara bas · Esc vazgeç · ⌫ sil", false)
    let savedTab = m.tab
    for t in SettingsTab.allCases {
        m.tab = t
        savePNG(SettingsView(m: m).background(Color(white: 0.82)), scale: 3, to: dir, "settings_\(t.rawValue)")
    }
    m.tab = savedTab
    m.picking = true
    m.character = .foster
    savePNG(SettingsView(m: m).background(Color(white: 0.82)), scale: 3, to: dir, "settings_characters")
    m.picking = false
    m.character = gChar
}
