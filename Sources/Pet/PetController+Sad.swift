import SwiftUI

extension PetController {
    // MARK: Üzgün hareketler (zaman çizelgesi, su ve çizimler Sad.swift'te)

    /// Ağla: gözleri kocaman olup dolar, yaş iki yana fışkırır, kendini sırtüstü bırakır. Ekrana gözyaşı yağar, altı bele kadar
    /// dolar; misafir suyun üstünde yatar, ev sahibi içinde sallanır, dayanamayıp onun da gözleri dolar. Sonra su çekilir, misafir kalkar
    func guestCry(_ gu: Guest, at: Double, now: CFTimeInterval) {
        let gs = gu.s, k = max(0.6, gSize), p = cryPose(at)
        let flood = TearFlood(age: at, bottom: gu.screen.minY, floor: gu.ground + kFootPad, depth: kCryDepth * gSize)
        let level = floodLevel(at)
        state.flood = level > 0 || at < kCryCalm ? flood : nil
        setCry(gs, at: at, dir: gu.dir)
        gu.float = flood.lift(gu.x, lying: p.lying, k: gSize)
        gu.mouthT = p.mouth + (p.cry > 0.5 ? 0.1 * CGFloat(sin(at * 15)) : 0)
        hostInFlood(level > 0.01, level: level, at: at)

        if p.cry > 0.4 && now > gu.nextGlyph {                                // hıçkırır
            gu.nextGlyph = now + 0.55
            gu.sqV += 1.1; gu.headV -= 60
            let say = ["Üüüü!", "Böhüü!", "Hıçk!", "Üühü!"].randomElement()!
            wideGlyph((gs.charOverride ?? .fallback).def.speech?(say) ?? say, at: pt(gu.x + .random(in: -20...20) * k, gu.ground + kFootPad + gu.float + 116 * gSize),
                      color: 0x8FD3FF, size: .random(in: 13...17) * k, v: CGVector(dx: gu.dir * .random(in: 5...35), dy: .random(in: 40...60)), life: 1.2)
        }
        if gu.once(220, at > 0.3) {
            wideGlyph("Hık…", at: petWorld(gs, 455, 90), color: 0x8FD3FF, size: 13 * k, v: CGVector(dx: 0, dy: 40), life: 1)
        }
        if gu.once(221, at > kCryFall + 0.4) {                                // sırtüstü suya düştü
            gu.sqV += 2.2
            burst(.sweat, at: pt(gu.x, max(flood.surface(gu.x), flood.floor)), count: 16, speed: 90...260, life: 0.6...1, size: 2.4...4.4,
                  colors: [Tear.light, Tear.body], up: true, gravity: 520, spread: 34, wide: true)
        }
        if gu.once(222, at > kCryUp + 0.45) { gu.sqV += 1.6 }                 // kalkınca silkelenir

        guard outgoing == nil else { return }
        if gu.once(223, at > 1.3) {
            headV -= 90
            beginReaction(look: CGPoint(x: gu.dir * 0.9, y: 0.25), mouth: kSadMouth, for: kCryTime - at)
            flash = (["Ağlama yaa 🥺", "N'oldu sana? 😢", "Kim üzdü seni? 🥺"].randomElement()!, 0x8FD3FF, now + 2)
        }
        if at > 3.4 && at < kCryTime - 1 { sadUntil = now + 0.15 }            // onun da gözleri dolar
        if gu.once(224, at > 3.5) {
            flash = (["Ben de ağlayacağım şimdi 🥹", "Dayanamıyorum 😭", "Ekran su doldu! 😭"].randomElement()!, 0x8FD3FF, now + 2.4)
        }
        if gu.once(225, at > kCryCalm + 0.4) {
            soothe(0.6)
            flash = (["Geçti geçti 💙", "Tamam, barıştık 💙", "Gel, üzülme artık 💙"].randomElement()!, 0x8FD3FF, now + 2.6)
        }
        if at > kCryCalm + 0.4 && at < kCryTime - 0.5 && now > hostHeart {    // teselli: mavi kalpler misafire
            hostHeart = now + 0.22
            wideGlyph("♥", at: world(455, 260), color: [0x7CC4FF, 0xA9DBFF, 0xFF9EE0].randomElement()!, size: .random(in: 12...17) * k,
                      v: CGVector(dx: gu.dir * .random(in: 70...130), dy: .random(in: 35...80)), life: 1.3)
        }
    }

    /// Ev sahibi suyun içindeyken gövdesi tam ekran katmanında çizilir: önündeki su onu da örter, pencere kenarında dikiş olmaz.
    /// Sürüklenirken katmanı sürükleme yönetir; elinde bomba varken (o yalnız pet penceresinde çizilir) su arkasında kalır
    func hostInFlood(_ on: Bool, level: CGFloat = 0, at: Double = 0) {
        guard state.grab == nil else { return }
        let sink = on && outgoing == nil && fxShown && state.bomb == nil
        if state.bodyInFx != sink { state.bodyInFx = sink }
        if sink && !state.dragging && !state.airborne { state.tilt = CGFloat(sin(at * 2.6 + 1)) * 3.5 * level }
    }

    /// Yavru bakış: misafirin gözleri yüzünde büyür, sonra yüzü ekranın ortasında kocaman belirir: kapalı gözler açılır, dolar,
    /// iki damla düşer. Ev sahibi erir
    func guestPuppyEyes(_ gu: Guest, at: Double, now: CFTimeInterval) {
        let gs = gu.s, k = max(0.6, gSize)
        setPuppy(gs, at: at, face: gu.face)
        gu.mouthT = kSadMouth
        state.gaze = puppyGaze(at: at, guest: gs, screen: gu.screen)
        let z = at - kGazeStart                                               // ekrandaki yüzün başından beri
        if gu.once(230, at > 0.12) { gu.sqV -= 0.9; gu.headV -= 60 }          // gözler "pıt" diye büyür
        guard outgoing == nil else { return }
        if gu.once(231, z > 1.1) {
            beginReaction(look: CGPoint(x: gu.dir * 0.3, y: -0.9), mouth: 1.15, for: 2.1)                     // yukarıdaki yüze bakakalır
            flash = (["O nasıl bakış öyle?! 😳", "Öyle bakma yaa 🥺"].randomElement()!, 0x8FD3FF, now + 2)
        }
        if z > 3.1 && at < kPuppyTime - 0.6 { sadUntil = now + 0.15 }
        if gu.once(232, z > 3.2) {
            soothe(0.8)
            sqV += 1.2
            beginReaction(look: CGPoint(x: gu.dir * 0.9, y: 0.1), mouth: 0.8, for: kPuppyTime - at)
            flash = (["Tamam, ne istersen 🥹", "Kıyamam sana 🥹", "Eridim, bittim 🥹"].randomElement()!, 0xFF9EE0, now + 2.8)
        }
        if z > 3.2 && at < kPuppyTime - 0.4 && now > hostHeart {
            hostHeart = now + 0.2
            wideGlyph("♥", at: world(455 + .random(in: -90...90), 240), color: [0xFF7CC0, 0xFF9EE0, 0xFF5A8A].randomElement()!, size: .random(in: 12...18) * k,
                      v: CGVector(dx: gu.dir * .random(in: 0...70), dy: .random(in: 45...90)), life: 1.4)
        }
    }

    /// Hareket bitti ya da misafir gitti: su, ekrandaki yüz ve ev sahibinin katmanı toplanır
    func endSadAct() {
        state.flood = nil
        state.gaze = nil
        hostInFlood(false)
    }
}
