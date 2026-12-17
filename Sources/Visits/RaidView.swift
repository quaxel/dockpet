import SwiftUI

// MARK: - Baskın kartları: kurucunun planı (ziyaret panelinin içinde) ve davetlinin daveti (karakterin tepesinde)

/// Kartlardaki bölüm başlığı (ziyaret panelindekiyle aynı)
func raidSection(_ s: String) -> some View {
    Text(s.uppercased(with: Locale(identifier: "tr_TR")))
        .font(.system(size: 9.5, weight: .heavy, design: .rounded))
        .foregroundStyle(.white.opacity(0.4))
        .padding(.leading, 3)
}

/// Baskın hareketleri: seçili olan renkli çerçeveli
struct RaidMoveGrid: View {
    let selected: VisitAction
    var columns = 3
    var disabled = false
    let onPick: (VisitAction) -> Void
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: columns), spacing: 6) {
            ForEach(kRaidMoves, id: \.self) { a in
                let on = a == selected
                Button { onPick(a) } label: {
                    VStack(spacing: 3) {
                        Image(systemName: a.icon).font(.system(size: 13, weight: .bold))
                        Text(a.title).font(.system(size: 9.5, weight: .semibold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.85)
                    }
                    .foregroundStyle(on ? hex(a.color) : .white.opacity(0.6))
                    .frame(maxWidth: .infinity)
                    .frame(height: 42)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(.white.opacity(on ? 0.1 : 0.04)))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(on ? hex(a.color, 0.8) : .clear, lineWidth: 1.5))
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                .disabled(disabled)
            }
        }
    }
}

/// Kartın ana düğmesi (dolu yeşil); kapalıyken sönük
func raidPrimary(_ title: String, icon: String, off: Bool, color: Color = zGreen, action: @escaping () -> Void) -> some View {
    Button(action: action) {
        Label(title, systemImage: icon)
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .foregroundStyle(hex(0x1E1A2E))
            .frame(maxWidth: .infinity)
            .frame(height: 32)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(color))
            .opacity(off ? 0.4 : 1)
    }
    .buttonStyle(PressStyle())
    .disabled(off)
}

/// Durum satırı (hata kırmızı ünlemle)
func raidNote(_ n: (text: String, bad: Bool)) -> some View {
    HStack(alignment: .top, spacing: 6) {
        Image(systemName: n.bad ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(n.bad ? zRed : zGreen)
        Text(n.text)
            .font(.system(size: 11, weight: .medium, design: .rounded))
            .foregroundStyle(.white.opacity(0.8))
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Kurucunun baskın planı: hedef, kimlerin çağrılacağı, kendi hareketi; davetler gidince cevaplar ve "Başlat"
struct RaidPlanView: View {
    @ObservedObject var m: VisitModel
    let plan: RaidPlan

    var candidates: [VisitPeer] { m.peers.filter { ($0.id != plan.target.id || $0.isSelf) && $0.buildProblem == nil } }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Button(action: m.onRaidBack) {
                    Image(systemName: "chevron.left").font(.system(size: 11, weight: .bold)).foregroundStyle(.white.opacity(0.75))
                        .frame(width: 24, height: 24).background(Circle().fill(.white.opacity(0.08)))
                }
                .buttonStyle(PressStyle())
                .help(plan.seats.isEmpty ? "Geri" : "Baskından vazgeç (davet edilenlere haber gider)")
                Image(systemName: "flag.2.crossed.fill").font(.system(size: 12, weight: .bold)).foregroundStyle(hex(0xFF8A4A))
                VStack(alignment: .leading, spacing: 1) {
                    Text("Baskın").font(.system(size: 13, weight: .bold, design: .rounded)).foregroundStyle(.white)
                    Text("Hedef: \(plan.targetName)").font(.system(size: 10.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.6)).lineLimit(1).truncationMode(.middle)
                }
            }
            if plan.seats.isEmpty { pickList } else { seatList }
            raidSection("Senin hareketin")
            RaidMoveGrid(selected: plan.move, disabled: plan.starting, onPick: m.onRaidMove)
            if plan.move.writes {
                raidSection("\(plan.move.writeWith) yazılacak (en çok \(kLaserMaxLetters) harf, boşsa yazmadan vurur)")
                ZField(placeholder: "Ör. Toplantıya gel!", text: $m.text)
                    .onChange(of: m.text) { _, v in if v.count > 60 { m.text = String(v.prefix(60)) } }
            }
            if plan.seats.isEmpty {
                raidPrimary(plan.picked.isEmpty ? "Davet gönder" : "Davet gönder (\(plan.picked.count))", icon: "paperplane.fill",
                            off: plan.picked.isEmpty || m.sending, action: m.onRaidInvite)
            } else {
                let n = plan.joined.count + 1
                raidPrimary(plan.starting ? "Başlıyor…" : "Baskını başlat (\(n) kişi)", icon: "flag.2.crossed.fill", off: !plan.canStart,
                            color: hex(0xFF8A4A), action: m.onRaidStart)
                if !plan.canStart && !plan.starting {
                    Text("En az biri katılınca başlatabilirsin (sen dahil \(kRaidMin) kişi)")
                        .font(.system(size: 10.5, weight: .medium, design: .rounded)).foregroundStyle(.white.opacity(0.5))
                }
            }
            if let st = m.status { raidNote(st).id("status") }
        }
    }

    var pickList: some View {
        VStack(alignment: .leading, spacing: 4) {
            raidSection("Kimler gelsin? (en çok \(kRaidMax - 1))")
            if candidates.isEmpty {
                Text("Ağda başka DockPet yok. Tek başına denemek için hedef olarak Bu Mac (test)'i seç")
                    .font(.system(size: 11, weight: .medium, design: .rounded)).foregroundStyle(.white.opacity(0.6))
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(candidates) { p in
                let on = plan.picked.contains(p.id)
                Button { m.onRaidPick(p.id) } label: {
                    HStack(spacing: 8) {
                        Image(systemName: on ? "checkmark.square.fill" : "square")
                            .font(.system(size: 12, weight: .semibold)).foregroundStyle(on ? zGreen : .white.opacity(0.5)).frame(width: 16)
                        Text(p.name).font(.system(size: 12, weight: .semibold, design: .rounded)).foregroundStyle(.white.opacity(0.92)).lineLimit(1)
                        Spacer()
                        if p.isSelf { Chip(title: "deneme", color: .white.opacity(0.6)) }
                    }
                    .padding(.horizontal, 9)
                    .frame(height: 28)
                    .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(on ? zGreen.opacity(0.16) : Color.white.opacity(0.05)))
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
            }
        }
    }

    var seatList: some View {
        VStack(alignment: .leading, spacing: 4) {
            raidSection("Davet edilenler")
            ForEach(plan.seats) { s in
                HStack(spacing: 8) {
                    Image(systemName: icon(s.state)).font(.system(size: 11, weight: .bold)).foregroundStyle(color(s.state)).frame(width: 16)
                    Text(s.member?.name ?? s.peerName).font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.92)).lineLimit(1).truncationMode(.middle)
                    Spacer(minLength: 4)
                    Chip(title: label(s), color: color(s.state))
                }
                .padding(.horizontal, 9)
                .frame(height: 28)
                .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.white.opacity(0.05)))
                .help(s.reason ?? "")
            }
        }
    }

    func label(_ s: RaidSeat) -> String {
        switch s.state {
        case .waiting: return "Bekleniyor…"
        case .joined: return s.member.flatMap { VisitAction(rawValue: $0.move)?.title } ?? "Katıldı"
        case .declined: return "Gelmiyor"
        case .failed: return "Ulaşılamadı"
        }
    }
    func icon(_ s: RaidSeat.State) -> String {
        switch s {
        case .waiting: return "hourglass"
        case .joined: return "checkmark.circle.fill"
        case .declined: return "xmark.circle.fill"
        case .failed: return "wifi.exclamationmark"
        }
    }
    func color(_ s: RaidSeat.State) -> Color {
        switch s {
        case .waiting: return .white.opacity(0.6)
        case .joined: return zGreen
        case .declined, .failed: return hex(0xFFB547)
        }
    }
}

/// Davetlinin kartı: kim çağırıyor, hedef; hareket seçilir, "Katıl" ya da "Gelmem". Katılınca kurucunun başlatması beklenir
struct RaidInviteView: View {
    @ObservedObject var m: RaidInviteModel
    @State private var shown = false

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 7) {
                Image(systemName: "flag.2.crossed.fill").font(.system(size: 12, weight: .bold)).foregroundStyle(hex(0xFF8A4A))
                Text("Baskın daveti").font(.system(size: 14, weight: .bold, design: .rounded)).foregroundStyle(.white)
            }
            Text("\(m.organizer) seni baskına çağırıyor")
                .font(.system(size: 12.5, weight: .semibold, design: .rounded)).foregroundStyle(.white.opacity(0.92))
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 5) {
                Text("Hedef:").foregroundStyle(.white.opacity(0.55))
                Text(m.target).foregroundStyle(.white.opacity(0.92)).lineLimit(1).truncationMode(.middle)
            }
            .font(.system(size: 11.5, weight: .semibold, design: .rounded))
            if m.joined {
                HStack(spacing: 6) {
                    Image(systemName: m.move.icon).foregroundStyle(hex(m.move.color))
                    Text("Hareketin: \(m.move.title)").foregroundStyle(.white.opacity(0.85))
                }
                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                if let n = m.note { raidNote(n) }
                ChipButton(title: "Vazgeç", icon: "xmark", color: hex(0xFFB547), action: m.onDecline)
            } else {
                raidSection("Hareketin")
                RaidMoveGrid(selected: m.move, disabled: m.sending, onPick: { m.move = $0 })
                if m.move.writes {
                    ZField(placeholder: "\(m.move.writeWith) yazılacak (boşsa yazmadan vurur)", text: $m.text)
                        .onChange(of: m.text) { _, v in if v.count > 60 { m.text = String(v.prefix(60)) } }
                }
                if let n = m.note { raidNote(n) }
                HStack(spacing: 6) {
                    Button(action: m.onDecline) {
                        Text("Gelmem").font(.system(size: 12, weight: .bold, design: .rounded)).foregroundStyle(.white.opacity(0.85))
                            .frame(maxWidth: .infinity).frame(height: 32)
                            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(.white.opacity(0.08)))
                    }
                    .buttonStyle(PressStyle())
                    raidPrimary(m.sending ? "Katılıyor…" : "Katıl", icon: "flag.2.crossed.fill", off: m.sending, color: hex(0xFF8A4A), action: m.onJoin)
                }
                Text("Davet 2 dakika geçerli")
                    .font(.system(size: 10, weight: .medium, design: .rounded)).foregroundStyle(.white.opacity(0.4))
            }
        }
        .padding(14)
        .frame(width: 262, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(LinearGradient(colors: [hex(0x3A2338), hex(0x1E1A2E)], startPoint: .top, endPoint: .bottom))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(LinearGradient(colors: [hex(0xFF8A4A, 0.7), hex(0xFF8A4A, 0.15)], startPoint: .top, endPoint: .bottom), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.45), radius: 12, x: 0, y: 5)
        .environment(\.colorScheme, .dark)
        .padding(18)
        .scaleEffect(shown || gRenderingPreviews ? 1 : 0.4, anchor: .bottom)
        .opacity(shown || gRenderingPreviews ? 1 : 0)
        .onAppear { withAnimation(.spring(response: 0.42, dampingFraction: 0.62)) { shown = true } }
    }
}
