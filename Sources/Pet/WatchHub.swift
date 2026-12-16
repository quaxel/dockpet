import Foundation
import Network
import QuartzCore

/// İzlemenin ağı: hedefte bilete gelen bağlantıları tutar ve karelerini akıtır, izleyende karşıya bağlanıp kareleri okur
protocol WatchLink: AnyObject {
    /// Gelen izleme isteği: bilet geçerliyse true (bağlantı açık kalır, kareler akar)
    var onWatch: (String) -> Bool { get set }
    /// Bu bileti izleyenlere paketi gönderir; yetişemeyen izleyenin karesi atlanır. Kaç izleyene gitti
    @discardableResult func broadcast(_ packet: Data, ticket: String) -> Int
    func viewers(_ ticket: String) -> Int
    /// Biletin bağlantılarını kapatır (izleyende "Bitti")
    func endWatch(_ ticket: String)
    /// Karşının ekranını izlemeye başlar: her paketin içi `onFrame`'e; reddedilir, kopar ya da biterse bir kez `onEnd`
    func watch(_ ep: NWEndpoint, ticket: String, onFrame: @escaping (Data) -> Void, onEnd: @escaping (String?) -> Void) -> WatchStream
}

protocol WatchStream: AnyObject {
    func cancel()
}

/// İzlemenin görünür anları
enum WatchCue {
    case viewers(Int)                     // hedef: kaç kişi izliyor (rozet; 0 kalkar)
    case open(title: String)              // izleyen: pencere açılır, bağlanıyor
    case frame(WatchFrame)                // izleyen: yeni kare
    case ended(String?)                   // izleyen: bitti ya da bağlanamadı (neden)
}

protocol WatchHost: AnyObject {
    /// Hedef: ekrandaki sahnenin karesi
    func watchFrame() -> WatchFrame?
    func watchCue(_ c: WatchCue)
}

/// Ziyareti ya da baskını kendi Mac'inden izleme. Hedef ziyareti ya da baskını kabul edince bir bilet verir
/// (`issue`; ayar kapalıysa vermez), bileti getiren bağlantıya bilet süresince saniyede `kWatchFPS` kare akıtır.
/// İzleyen (ziyaretçi, kurucu, baskıncı) bileti alınca karşıya bağlanır (`view`; ayar kapalıysa bağlanmaz)
final class WatchHub {
    weak var host: WatchHost?
    let link: WatchLink
    let defaults: UserDefaults
    let clock: () -> CFTimeInterval
    /// Bilet → son geçerlilik anı
    private(set) var tickets: [String: CFTimeInterval] = [:]
    private var nextFrame: CFTimeInterval = 0
    private(set) var viewerCount = 0
    private var stream: WatchStream?
    /// İzlenen bilet
    private(set) var viewing: String?

    init(link: WatchLink, defaults: UserDefaults = .standard, clock: @escaping () -> CFTimeInterval = CACurrentMediaTime) {
        self.link = link
        self.defaults = defaults
        self.clock = clock
        link.onWatch = { [weak self] t in self?.accepts(t) ?? false }
    }

    /// Hedef: ziyaretim ve baskınım izlenebilir (Ayarlar; varsayılan açık)
    var allowed: Bool {
        get { defaults.object(forKey: "watchAllow") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "watchAllow") }
    }

    /// İzleyen: ziyarete gidince ya da baskında pencere kendiliğinden açılır (Ayarlar; varsayılan açık)
    var autoOpen: Bool {
        get { defaults.object(forKey: "watchAuto") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "watchAuto") }
    }

    // MARK: Hedef

    /// Ziyareti ya da baskını kabul ederken: `until`'e kadar geçerli bilet (ayar kapalıysa nil)
    func issue(until: CFTimeInterval) -> String? {
        guard allowed else { return nil }
        let id = UUID().uuidString
        tickets[id] = until
        return id
    }

    /// Bilet en geç `at`'te kapanır (ziyaret ya da baskın erken bitti)
    func finish(_ ticket: String, at: CFTimeInterval) {
        if let u = tickets[ticket] { tickets[ticket] = min(u, at) }
    }

    func accepts(_ ticket: String) -> Bool {
        guard allowed, let until = tickets[ticket], clock() < until else { return false }
        return link.viewers(ticket) < kWatchMaxViewers
    }

    /// Her kare: süresi dolan biletin bağlantıları kapanır; izleyen varsa `kWatchFPS` hızında kare gider; rozet
    func update(now: CFTimeInterval) {
        for (t, until) in tickets where now >= until || !allowed {
            tickets[t] = nil
            link.endWatch(t)
        }
        let live = tickets.keys.filter { link.viewers($0) > 0 }
        // 4 ms pay: ekran yenilemesindeki küçük oynamada kare bir sonraki tura kayıp aralık 33'ten 50 ms'ye çıkmasın
        if !live.isEmpty && now >= nextFrame - 0.004 {
            nextFrame = max(nextFrame + 1 / kWatchFPS, now + 0.5 / kWatchFPS)   // geride kaldıysa birikmiş kare yollamaz
            if let f = host?.watchFrame(), let p = packWatchFrame(f) {
                for t in live { link.broadcast(p, ticket: t) }
            }
        }
        let n = tickets.keys.reduce(0) { $0 + link.viewers($1) }
        if n != viewerCount {
            viewerCount = n
            host?.watchCue(.viewers(n))
        }
    }

    // MARK: İzleyen

    /// Bileti alınca: pencereyi açar ve karşıya bağlanır (öncekini bırakır)
    func view(_ ep: NWEndpoint, ticket: String, title: String) {
        guard autoOpen, (1...64).contains(ticket.count), viewing != ticket else { return }
        stream?.cancel()
        viewing = ticket
        host?.watchCue(.open(title: title))
        stream = link.watch(ep, ticket: ticket, onFrame: { [weak self] d in
            guard let self, self.viewing == ticket, let f = unpackWatchFrame(d) else { return }
            self.host?.watchCue(.frame(f))
        }, onEnd: { [weak self] why in
            guard let self, self.viewing == ticket else { return }
            self.viewing = nil
            self.stream = nil
            self.host?.watchCue(.ended(why))
        })
    }

    /// İzleyen pencereyi kapattı
    func stopViewing() {
        stream?.cancel()
        stream = nil
        viewing = nil
    }
}
