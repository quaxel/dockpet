import SwiftUI

// MARK: İzleme: hedefte kare ve rozet, izleyende köşedeki pencere (ağ ve biletler WatchHub'da)

extension PetController: WatchHost {
    /// Ekrandaki sahne: misafirin ya da baskının ekranı; kişisel durum `PetState.watchSkipped`'te kalır
    func watchFrame() -> WatchFrame? {
        let now = CACurrentMediaTime()
        let scr = visits.guest?.screen ?? visits.raid?.raiders.first?.gu.screen ?? body.currentScreen(for: petFrame).frame
        let vis = body.screens().first { $0.frame == scr }?.visible ?? scr
        var lasers: [WatchLaser] = []
        for np in visits.laserPanels where np.frame.intersects(scr) {
            guard let lz = visits.laserMarks[ObjectIdentifier(np)], let start = lz.start else { continue }
            lasers.append(WatchLaser(words: lz.glyphs.words, font: lz.glyphs.fontSize, origin: np.frame.origin, e: now - start, write: lz.write))
        }
        // balon: yalnız karakterin kendi sözü (hatırlatıcı, Claude Code, pano ipuçları gitmez)
        var hint: String?
        if let f = flash, now < f.until, reminders.active == nil {
            let said = !flashInfo ? gChar.def.speech?(f.text) ?? f.text : f.text
            if state.hint == said { hint = said }
        }
        return WatchFrame(t: Date().timeIntervalSinceReferenceDate, size: gSize, screen: scr, floor: vis.minY, char: gChar,
                          away: petHidden || !panel.isVisible, pet: state, lasers: lasers, hint: hint, hintColor: hint == nil ? nil : state.hintColor)
    }

    func watchCue(_ c: WatchCue) {
        switch c {
        case .viewers(let n):
            if n > 0 {
                let vis = body.currentScreen(for: panel.frame).visible
                state.watchBadge = WatchBadge(n: n, at: CGPoint(x: vis.maxX - 16, y: vis.maxY - 12))
                showFxLayer()
            } else {
                state.watchBadge = nil
            }
        case .open(let title): openWatchWindow(title)
        case .frame(let f): watchModel.push(f, now: Date().timeIntervalSinceReferenceDate)
        case .ended(let why): watchEnded(why)
        }
    }

    /// Sağ üst köşede, en-boy oranı sabit, büyütülüp taşınabilen pencere; ✕ izlemeyi bırakır
    func openWatchWindow(_ title: String) {
        watchCloseWork?.cancel()
        watchModel.reset(title: title)
        let p: NSPanel
        if let e = watchPanel { p = e } else {
            let vis = (NSScreen.main ?? NSScreen.screens[0]).visibleFrame
            let size = NSSize(width: 420, height: 420 / kWatchAspect)
            p = NSPanel(contentRect: NSRect(x: vis.maxX - size.width - 16, y: vis.maxY - size.height - 40, width: size.width, height: size.height),
                        styleMask: [.titled, .closable, .resizable, .utilityWindow, .hudWindow, .nonactivatingPanel], backing: .buffered, defer: false)
            p.level = .floating
            p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            p.hidesOnDeactivate = false
            p.isReleasedWhenClosed = false
            p.contentAspectRatio = NSSize(width: kWatchAspect, height: 1)
            p.contentMinSize = NSSize(width: 260, height: 260 / kWatchAspect)
            p.contentView = NSHostingView(rootView: WatchView(m: watchModel))
            p.delegate = watchCloser
            watchCloser.onClose = { [weak self] in self?.closeWatch(user: true) }
            watchPanel = p
        }
        p.title = "📺 " + title + " · canlı"
        p.orderFrontRegardless()
        Analytics.track("watch_open", [:])
    }

    /// Akış bitti: sonucu birkaç saniye gösterir, sonra kapanır
    func watchEnded(_ why: String?) {
        guard let p = watchPanel, p.isVisible else { return }
        watchModel.end(why)
        p.title = "📺 " + watchModel.title + (why == nil ? " · bitti" : "")
        let w = DispatchWorkItem { [weak self] in self?.closeWatch(user: false) }
        watchCloseWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + (why == nil ? 2.5 : 3.5), execute: w)
    }

    func closeWatch(user: Bool) {
        watchCloseWork?.cancel()
        watchCloseWork = nil
        watch.stopViewing()
        watchModel.reset(title: "")
        watchPanel?.orderOut(nil)
    }
}

/// Pencerenin ✕'i: kapanmak yerine gizlenir (tekrar açılırken aynı pencere)
final class WatchCloser: NSObject, NSWindowDelegate {
    var onClose: () -> Void = {}
    func windowShouldClose(_ sender: NSWindow) -> Bool { onClose(); return false }
}

/// İzleme penceresinin durumu: son iki karenin pozu (aradaki karelerde konumlar kayar), kamera, durum yazısı
final class WatchModel: ObservableObject {
    @Published private(set) var status: String?
    private(set) var title = ""
    private var cur: (f: WatchFrame, at: Double, pose: WatchPose)?
    private var prev: (at: Double, pose: WatchPose)?
    private var cam: CGRect?
    private var lastDraw: Double?
    private var glyphs: [String: LaserGlyphs] = [:]

    func reset(title: String) {
        self.title = title
        cur = nil; prev = nil; cam = nil; lastDraw = nil
        glyphs.removeAll()
        status = title.isEmpty ? nil : "Bağlanıyor…"
    }

    func push(_ f: WatchFrame, now: Double) {
        if let c = cur { prev = (c.at, c.pose) }
        cur = (f, now, WatchPose(f))
        if status != nil { status = nil }
    }

    func end(_ why: String?) { status = why ?? (cur == nil ? "Bitti" : nil) }

    func glyph(_ l: WatchLaser) -> LaserGlyphs {
        let key = "\(l.font)|\(l.words)"
        if let g = glyphs[key] { return g }
        let g = LaserGlyphs(l.words, fontSize: min(64, max(12, l.font)))
        glyphs[key] = g
        return g
    }

    func draw(_ g: inout GraphicsContext, size: CGSize, now: Double) {
        guard var f = cur?.f, let c = cur else { return }
        if let p = prev {
            let span = min(0.25, max(0.02, c.at - p.at))
            f.t = WatchPose.apply(from: p.pose, to: c.pose, k: min(1, (now - c.at) / span), on: f)
        }
        let target = watchCamera(focus: watchFocus(f, laserSizes: f.lasers.map { glyph($0).size }), screen: f.screen,
                                 aspect: size.width / max(1, size.height), minWidth: kWinW * max(1, f.size) * 3.2)
        let dt = min(0.1, now - (lastDraw ?? now))
        lastDraw = now
        if let c0 = cam {
            let k = CGFloat(min(1, dt * 4))
            cam = CGRect(x: c0.minX + (target.minX - c0.minX) * k, y: c0.minY + (target.minY - c0.minY) * k,
                         width: c0.width + (target.width - c0.width) * k, height: c0.height + (target.height - c0.height) * k)
        } else {
            cam = target
        }
        drawWatch(&g, size: size, f: f, cam: cam ?? target, glyphs: glyph)
    }
}

/// Bir karedeki gövdelerin konumu, eğimi ve dönüşü: iki kare arasında doğrusal kaydırılır
struct WatchPose {
    struct Body { var origin: CGPoint, tilt: CGFloat, spin: CGFloat, squash: CGFloat }
    var t: Double
    var bodies: [Body]

    init(_ f: WatchFrame) {
        t = f.t
        bodies = Self.states(f).map { Body(origin: $0.origin, tilt: $0.tilt, spin: $0.spin, squash: $0.squash) }
    }

    /// Ev sahibi, misafir, baskıncılar: sıra her karede aynı
    static func states(_ f: WatchFrame) -> [PetState] {
        [f.pet] + (f.pet.guest.map { [$0.s] } ?? []) + f.pet.raiders.map(\.s)
    }

    /// `k` (0 … 1) oranında `a`'dan `b`'ye: gövdeleri yerinde değiştirir, çizim saatini döner. Sayı değiştiyse (biri girdi
    /// ya da çıktı) yalnız saat kayar
    static func apply(from a: WatchPose, to b: WatchPose, k: Double, on f: WatchFrame) -> Double {
        let t = a.t + (b.t - a.t) * k
        guard a.bodies.count == b.bodies.count else { return t }
        let c = CGFloat(k)
        for (s, (x, y)) in zip(states(f), zip(a.bodies, b.bodies)) {
            s.origin = CGPoint(x: x.origin.x + (y.origin.x - x.origin.x) * c, y: x.origin.y + (y.origin.y - x.origin.y) * c)
            s.tilt = x.tilt + (y.tilt - x.tilt) * c
            s.spin = x.spin + (y.spin - x.spin) * c
            s.squash = x.squash + (y.squash - x.squash) * c
        }
        return t
    }
}

struct WatchView: View {
    @ObservedObject var m: WatchModel

    var body: some View {
        ZStack {
            // saat TimelineView'den okunur: Canvas girdisi değişmezse yeniden çizilmez
            TimelineView(.animation(minimumInterval: 1.0 / 60)) { tl in
                let now = tl.date.timeIntervalSinceReferenceDate
                Canvas { g, size in
                    var g = g
                    m.draw(&g, size: size, now: now)
                }
            }
            if let s = m.status {
                Text(s)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14).padding(.vertical, 7)
                    .background(Capsule().fill(.black.opacity(0.55)))
            }
        }
        .background(hex(0x161B2E))
    }
}
