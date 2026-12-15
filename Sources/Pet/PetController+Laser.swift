import SwiftUI

extension PetController {
    // MARK: Lazer (yazının şekli, çizimi ve ışın Laser.swift'te)

    /// Lazer: misafir gözlerini kısar, gözleri kızarır; ışın ekranın rastgele bir yerine sözü harf harf yazar (boşsa "Hahaha").
    /// Ev sahibi kalemi gözüyle izler, yazı bitince sinirlenir; misafir kıkırdar. Yazı tıklanana kadar ekranda kalır
    func guestLaser(_ gu: Guest, at: Double, dt: CGFloat, now: CFTimeInterval) {
        let gs = gu.s, k = max(0.6, gSize)
        if gu.laser == nil { gu.laser = planLaser(gu) }
        guard var lz = gu.laser else { return }
        let fire = at - kLaserWindUp                                            // yazmanın başından beri
        let power = smooth01(CGFloat(at / kLaserWindUp)) * (1 - smooth01(CGFloat((fire - lz.write) / 0.2)))
        gs.squint = 0.55 * power                                               // gözlerini kısar
        gu.mouthT = 1.08
        if gu.once(200, at > 0.05) {
            wideGlyph("Pıvvv!", at: petWorld(gs, 455, 80), color: 0xFF3355, size: 15 * k, v: CGVector(dx: 0, dy: 50), life: 1)
        }
        if lz.start == nil && fire >= 0 {
            lz.start = now - fire
            gu.laser = lz
            showLaserMark(lz)
        }
        let pen = lz.screenPoint(lz.glyphs.pen(CGFloat(max(0, min(1, fire / lz.write)))))
        let eyes = charFX(gs.charOverride ?? .fallback).eyes.map { petWorld(gs, $0.x + gs.look.x * 10, $0.y + gs.look.y * 10) }
        let n = CGFloat(max(1, eyes.count))
        let mid = eyes.reduce(CGPoint.zero) { pt($0.x + $1.x / n, $0.y + $1.y / n) }
        let d = max(1, hypot(pen.x - mid.x, pen.y - mid.y))
        gs.look = CGPoint(x: 0.9 * (pen.x - mid.x) / d, y: -0.9 * (pen.y - mid.y) / d)   // kalemin ucuna bakar (y+ aşağı)
        gu.beam = power > 0.01 ? LaserBeam(eyes: eyes, to: pen, power: power) : nil
        if fire >= 0 && fire < lz.write {
            burst(.spark, at: pen, count: 1, speed: 60...220, life: 0.2...0.45, size: 2...4, colors: [0xFFF3A0, 0xFF8A3D, 0xFFFFFF],
                  gravity: 380, wide: true)
            if outgoing == nil && !state.dragging {                             // ev sahibi kalemi gözüyle izler
                let face = hostFace(world(455, 330))
                let hd = max(1, hypot(pen.x - face.x, pen.y - face.y))
                reactLook = CGPoint(x: 0.9 * (pen.x - face.x) / hd, y: -0.9 * (pen.y - face.y) / hd)
                reactMouth = 1.2
                reactUntil = now + 0.2
            }
        }
        if gu.once(201, fire >= lz.write) {
            gu.sqV += 1
            if outgoing == nil && !state.dragging {
                sqV += 1; headV += 90
                addAnger(0.15, reason: .poke)
                flash = (["Ekranıma yazı yazdı! 😤", "Lazerle mi?! 😳", "Bunu kim silecek?! 😤"].randomElement()!, 0xFF8A4A, now + 2.4)
            }
        }
        if fire > lz.write + 0.2 { guestLaugh(gu, now: now) }
    }

    /// Yazının şekli ve yeri: misafirin geldiği ekranın görünür alanında, karakterlerin üstünde,
    /// öbür lazer yazılarına, notlara ve hediyeye binmeden
    func planLaser(_ gu: Guest) -> GuestLaser {
        let words = laserWords(gu.text)
        let area = NSScreen.screens.first { $0.frame == gu.screen }?.visibleFrame ?? gu.screen
        let glyphs = LaserGlyphs(fitting: words, width: area.width)
        let taken = (visits.laserPanels + visits.notePanels + [visits.giftPanel].compactMap { $0 }).map(\.frame)
        let floor = gu.ground + kFootPad + svgHeight(40) + 24
        let o = laserPlace(glyphs.size, area: area, floor: floor, taken: taken, random: { .random(in: 0...1) })
        return GuestLaser(glyphs: glyphs, origin: o, write: laserWriteTime(words))
    }

    /// Lazer yazısını ekrana koyar: kendi penceresinde yazılır, bir kez parlar ve tıklanana kadar kalır (en eskisi `kMaxLaserMarks`'ta kalkar)
    func showLaserMark(_ lz: GuestLaser) {
        guard let start = lz.start else { return }
        if visits.laserPanels.count >= kMaxLaserMarks { closeLaserMark(visits.laserPanels[0]) }   // ağdan sınırsız yazı gelip ekranı doldurmasın
        let frame = NSRect(origin: lz.origin, size: lz.glyphs.size)
        let np = KeyPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        np.isOpaque = false
        np.backgroundColor = .clear
        np.hasShadow = false
        np.level = .statusBar
        np.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        np.hidesOnDeactivate = false
        np.contentView = NSHostingView(rootView: LaserTextView(glyphs: lz.glyphs, start: start, write: lz.write,
                                                               onClose: { [weak self, weak np] in if let np { self?.closeLaserMark(np, erased: true) } }))
        np.onCancel = { [weak self, weak np] in if let np { self?.closeLaserMark(np) } }
        np.setFrame(frame, display: false)
        np.orderFrontRegardless()
        visits.laserPanels.append(np)
        visits.laserMarks[ObjectIdentifier(np)] = lz
    }

    /// `erased`: kullanıcı tıklayıp sildi (karakter sevinir)
    func closeLaserMark(_ np: NSPanel, erased: Bool = false) {
        np.orderOut(nil)
        np.contentView = nil
        visits.laserPanels.removeAll { $0 === np }
        visits.laserMarks[ObjectIdentifier(np)] = nil
        if erased && outgoing == nil && !state.dragging { flash = ("Tertemiz! 🧽", 0x8FD3FF, CACurrentMediaTime() + 1.6) }
    }
}
