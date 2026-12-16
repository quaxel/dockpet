import SwiftUI
import WebKit

// MARK: - Spotify: ziyaretle giden şarkı, albüm, çalma listesi ya da podcast

let kSpotifyGreen = hex(0x1DB954)

/// Spotify bağlantısı. Ağdan yalnız `wire` gider ("track/" + 22 karakterlik kimlik); başlık ve kapak gönderenin ek satırı için
struct SpotifyLink: Equatable {
    let kind: String
    let id: String
    var title: String? = nil
    var cover: URL? = nil

    static let kinds = ["track", "album", "playlist", "episode", "show", "artist"]

    /// Ağdan gelen değer: bilinen tür + 22 harf ya da rakam; başka hiçbir şey kabul edilmez
    init?(wire: String) {
        let p = wire.split(separator: "/", omittingEmptySubsequences: false)
        guard p.count == 2, Self.kinds.contains(String(p[0])),
              p[1].count == 22, p[1].allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) }) else { return nil }
        kind = String(p[0])
        id = String(p[1])
    }
    var wire: String { kind + "/" + id }

    var webURL: URL { URL(string: "https://open.spotify.com/\(wire)")! }
    var appURL: URL { URL(string: "spotify:\(kind):\(id)")! }
    var embedURL: URL { URL(string: "https://open.spotify.com/embed/\(wire)")! }

    /// Ek satırında ve bildirimde adı
    var noun: String {
        ["track": "Şarkı", "album": "Albüm", "playlist": "Çalma listesi", "episode": "Podcast bölümü", "show": "Podcast", "artist": "Sanatçı"][kind] ?? "Spotify"
    }
    var sendTitle: String {
        ["track": "Şarkıyı götür", "album": "Albümü götür", "playlist": "Listeyi götür", "episode": "Bölümü götür",
         "show": "Podcast'i götür", "artist": "Sanatçıyı götür"][kind] ?? "Götür"
    }

    /// Metindeki ilk Spotify bağlantısı: open.spotify.com/…/tür/kimlik (intl-tr/, embed/, ?si= olabilir) ya da spotify:tür:kimlik
    static func find(in text: String) -> SpotifyLink? {
        for u in links(text) where u.host?.lowercased() == "open.spotify.com" {
            let parts = u.pathComponents.filter { $0 != "/" }
            for i in parts.indices.dropLast() where kinds.contains(parts[i]) {
                if let l = SpotifyLink(wire: parts[i] + "/" + parts[i + 1]) { return l }
            }
        }
        let uri = #"spotify:([a-z]+):([A-Za-z0-9]{22})(?![A-Za-z0-9])"#
        guard let re = try? NSRegularExpression(pattern: uri),
              let m = re.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let k = Range(m.range(at: 1), in: text), let id = Range(m.range(at: 2), in: text) else { return nil }
        return SpotifyLink(wire: "\(text[k])/\(text[id])")
    }

    /// Telefondan paylaşılan kısa bağlantı (spotify.link): asıl adresi `resolve` yönlendirmeden öğrenir
    static func shortLink(in text: String) -> URL? {
        links(text).first { $0.scheme == "https" && ["spotify.link", "spotify.app.link"].contains($0.host?.lowercased() ?? "") }
    }

    static func resolve(_ short: URL) async -> SpotifyLink? {
        var req = URLRequest(url: short, timeoutInterval: 8)
        req.setValue("DockPet", forHTTPHeaderField: "User-Agent")
        guard let (_, r) = try? await URLSession.shared.data(for: req), let u = r.url else { return nil }
        return find(in: u.absoluteString)
    }

    /// Başlık ve kapak (Spotify'ın herkese açık oEmbed servisi; anahtar istemez, sanatçıyı vermez)
    static func info(_ l: SpotifyLink) async -> (title: String, cover: URL?)? {
        var c = URLComponents(string: "https://open.spotify.com/oembed")!
        c.queryItems = [URLQueryItem(name: "url", value: l.webURL.absoluteString)]
        guard let api = c.url, let (d, _) = try? await URLSession.shared.data(from: api),
              let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any], let t = o["title"] as? String else { return nil }
        return (VisitNames.cap(t, 120), (o["thumbnail_url"] as? String).flatMap(URL.init(string:)))
    }

    /// Spotify uygulaması kuruluysa onda, yoksa tarayıcıda açar
    func open() {
        let ws = NSWorkspace.shared
        ws.open(ws.urlForApplication(toOpen: appURL) != nil ? appURL : webURL)
    }

    private static func links(_ text: String) -> [URL] {
        guard let det = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else { return [] }
        return det.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap(\.url)
    }
}

/// Spotify'ın gömülü oynatıcısı (kapak, ad, sanatçı, oynat). Uygulamada Spotify oturumu yok: 30 sn önizleme çalar
struct SpotifyEmbed: NSViewRepresentable {
    let link: SpotifyLink
    func makeNSView(context: Context) -> WKWebView {
        let v = WKWebView()
        v.setValue(false, forKey: "drawsBackground")
        let html = """
        <html><body style="margin:0;background:transparent"><iframe style="position:fixed;inset:0;width:100%;height:100%;border:0;border-radius:12px" \
        src="\(link.embedURL.absoluteString)" allow="autoplay; clipboard-write; encrypted-media; fullscreen; picture-in-picture"></iframe></body></html>
        """
        v.loadHTMLString(html, baseURL: URL(string: "https://dockpet.app/"))
        return v
    }
    func updateNSView(_ v: WKWebView, context: Context) {}
}
