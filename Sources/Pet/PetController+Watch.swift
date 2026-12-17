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
            guard let m = visits.laserMarks[ObjectIdentifier(np)] else { continue }
            lasers.append(WatchLaser(words: m.shape.words, font: m.shape.fontSize, origin: np.frame.origin, e: now - m.start, write: m.write,
                                     gun: m.shape.isBullets ? true : nil))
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

    /// Sağ üst köşede, en-boy oranı sabit, büyütülüp taşınabilen pencere. Başlık çubuğu saydam: sahne pencerenin tamamını
    /// kaplar, üstünde yalnız kapatma düğmesi (izlemeyi bırakır) ve kimin ekranı olduğu
    func openWatchWindow(_ title: String) {
        watchCloseWork?.cancel()
        watchModel.reset(title: title)
        let p: NSPanel
        if let e = watchPanel { p = e } else {
            let vis = (NSScreen.main ?? NSScreen.screens[0]).visibleFrame
            let size = NSSize(width: 400, height: 400 / kWatchAspect)
            p = NSPanel(contentRect: NSRect(x: vis.maxX - size.width - 16, y: vis.maxY - size.height - 16, width: size.width, height: size.height),
                        styleMask: [.titled, .closable, .resizable, .fullSizeContentView, .utilityWindow, .hudWindow, .nonactivatingPanel],
                        backing: .buffered, defer: false)
            p.titlebarAppearsTransparent = true
            p.titleVisibility = .hidden
            p.isMovableByWindowBackground = true
            p.level = .floating
            p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            p.hidesOnDeactivate = false
            p.isReleasedWhenClosed = false
            p.animationBehavior = .none          // kapanış animasyonu takılınca pencere gizlenmiş sayılıp son kareyle ekranda kalıyordu
            p.contentAspectRatio = NSSize(width: kWatchAspect, height: 1)
            p.contentMinSize = NSSize(width: 240, height: 240 / kWatchAspect)
            p.contentView = NSHostingView(rootView: WatchView(m: watchModel))
            p.delegate = watchCloser
            watchCloser.onClose = { [weak self] in self?.closeWatch(user: true) }
            watchPanel = p
        }
        p.title = title + " · canlı"                                // görünmez; Görev Denetimi ve erişilebilirlik için
        p.orderFrontRegardless()
        Analytics.track("watch_open", [:])
    }

    /// Akış bitti: sonucu birkaç saniye gösterir, sonra kapanır
    func watchEnded(_ why: String?) {
        guard let p = watchPanel, p.isVisible else { return }
        watchModel.end(why)
        p.title = watchModel.title + (why == nil ? " · bitti" : "")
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

/// İzleme penceresinin durumu: kareler `WatchPlayback`'ten, kamera yumuşakça izler; durum yazısı ve canlı etiketi
final class WatchModel: ObservableObject {
    enum Phase { case connecting, live, over }
    @Published private(set) var status: String?
    @Published private(set) var phase = Phase.connecting
    private(set) var title = ""
    private var playback = WatchPlayback()
    private var cam: CGRect?
    private var lastDraw: Double?
    private var shapes: [String: ScreenWriting] = [:]

    func reset(title: String) {
        self.title = title
        playback = WatchPlayback()
        cam = nil; lastDraw = nil
        shapes.removeAll()
        phase = .connecting
        status = title.isEmpty ? nil : "Bağlanıyor…"
    }

    func push(_ f: WatchFrame, now: Double) {
        playback.push(f, now: now)
        if status != nil { status = nil }
        if phase != .live { phase = .live }
    }

    func end(_ why: String?) {
        status = why ?? (phase == .live ? nil : "Bitti")
        phase = .over
    }

    func shape(_ l: WatchLaser) -> ScreenWriting {
        let gun = l.gun == true, key = "\(gun)|\(l.font)|\(l.words)"
        if let s = shapes[key] { return s }
        let size = min(64, max(12, l.font))
        let s: ScreenWriting = gun ? .bullets(BulletGlyphs(l.words, fontSize: size)) : .laser(LaserGlyphs(l.words, fontSize: size))
        shapes[key] = s
        return s
    }

    func draw(_ g: inout GraphicsContext, size: CGSize, now: Double) {
        guard let f = playback.frame(now: now) else { return }
        let target = watchCamera(focus: watchFocus(f, laserSizes: f.lasers.map { shape($0).size }), screen: f.screen,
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
        drawWatch(&g, size: size, f: f, cam: cam ?? target, shapes: shape)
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
            if m.phase != .connecting {
                GeometryReader { geo in                              // dar pencerede ad düşer: baskın tabelasıyla çakışmasın
                    WatchLabel(title: m.title, live: m.phase == .live, compact: geo.size.width < 380)
                        .padding(.top, 7).padding(.trailing, 8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                }
            }
            if let s = m.status {
                Text(s)
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14).padding(.vertical, 7)
                    .background(Capsule().fill(.black.opacity(0.5)))
            }
        }
        .background(hex(0x141829))
        .ignoresSafeArea()
    }
}

/// Sağ üstte "● CANLI · Ali'nin ekranı"; bitince gri nokta, "BİTTİ"
struct WatchLabel: View {
    let title: String
    let live: Bool
    var compact = false

    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(live ? hex(0xFF4D4D) : .white.opacity(0.4)).frame(width: 6, height: 6)
            Text(live ? "CANLI" : "BİTTİ")
                .font(.system(size: 9.5, weight: .heavy, design: .rounded))
                .tracking(0.6)
                .foregroundStyle(live ? .white : .white.opacity(0.6))
            if !compact {
                Text(title)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.8))
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
        }
        .padding(.horizontal, 9).padding(.vertical, 4)
        .background(Capsule().fill(.black.opacity(0.42)))
        .overlay(Capsule().strokeBorder(.white.opacity(0.08), lineWidth: 1))
        .frame(maxWidth: 240, alignment: .trailing)
    }
}
