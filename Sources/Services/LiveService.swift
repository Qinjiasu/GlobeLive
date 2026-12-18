import Foundation
import UIKit

/// 公开实景、卫星图与 Radio Browser 热播榜：全部是原生直连的公开接口。
final class LiveService {
    static let shared = LiveService()

    private let satCache = NSCache<NSString, UIImage>()
    private var cachedTop: [TopStation] = []
    private var topFetchedAt: Date?

    private let userAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

    // MARK: - Radio Browser top voted

    func topStations(force: Bool = false) async -> [TopStation] {
        if !force, let at = topFetchedAt, Date().timeIntervalSince(at) < 1800, !cachedTop.isEmpty {
            return cachedTop
        }
        guard let url = URL(string: "https://de1.api.radio-browser.info/json/stations/topvote/80?hidebroken=true") else {
            return cachedTop
        }
        guard let data = try? await fetchData(url, timeout: 8) else {
            return cachedTop
        }
        guard let raw = try? JSONSerialization.jsonObject(with: data), let list = raw as? [[String: Any]] else {
            return cachedTop
        }

        var out: [TopStation] = []
        for item in list {
            guard let stream = item["url_resolved"] as? String, stream.hasPrefix("https://") else { continue }
            if stream.contains(".m3u8") || stream.contains("playlist") { continue }
            if let port = URL(string: stream)?.port, port != 443 { continue }
            let name = String(((item["name"] as? String) ?? "").prefix(40))
            let country = (item["country"] as? String) ?? ""
            let cc = ((item["countrycode"] as? String) ?? "").uppercased()
            let tags = (item["tags"] as? String) ?? ""
            let firstTag = tags.split(separator: ",").first.map { String($0) } ?? ""
            let genre = String(firstTag.prefix(18))
            out.append(TopStation(name: name, country: country, cc: cc, genre: genre, url: stream))
            if out.count >= 14 { break }
        }
        if !out.isEmpty {
            cachedTop = out
            topFetchedAt = Date()
        }
        return out.isEmpty ? cachedTop : out
    }

    // MARK: - NASA GIBS satellite

    func satellite(for station: Station) async -> UIImage? {
        let key = station.id as NSString
        if let cached = satCache.object(forKey: key) {
            return cached
        }
        let lat = station.lat
        let lng = station.lng
        let dlat = 2.4
        let dlng = 2.9
        let bbox = String(format: "%.4f,%.4f,%.4f,%.4f", lat - dlat, lng - dlng, lat + dlat, lng + dlng)
        let base = "https://gibs.earthdata.nasa.gov/wms/epsg4326/best/wms.cgi?SERVICE=WMS&REQUEST=GetMap&VERSION=1.3.0&CRS=EPSG:4326&FORMAT=image/jpeg&WIDTH=640&HEIGHT=640&BBOX=\(bbox)&LAYERS="
        let layers = ["VIIRS_SNPP_CorrectedReflectance_TrueColor", "BlueMarble_ShadedRelief_Bathymetry"]
        for layer in layers {
            guard let url = URL(string: base + layer) else { continue }
            guard let data = try? await fetchData(url, timeout: 12), let image = UIImage(data: data) else { continue }
            if layer.hasPrefix("VIIRS") && averageBrightness(image) < 7 { continue }
            satCache.setObject(image, forKey: key)
            return image
        }
        return nil
    }

    // MARK: - Public webcams

    func cameraImage(_ camera: Camera) async -> UIImage? {
        guard let url = URL(string: camera.url) else { return nil }
        guard let data = try? await fetchData(url, timeout: 12, reload: true) else { return nil }
        return UIImage(data: data)
    }

    /// 城市附近没有内置摄像头时，按坐标去公开数据源找两路。
    func nearbyCameras(lat: Double, lng: Double) async -> [Camera] {
        var found: [Camera] = []

        // 新加坡 LTA 实时路况摄像头
        if lat >= 0.8 && lat <= 1.8 && lng >= 103.3 && lng <= 104.3 {
            if let url = URL(string: "https://api.data.gov.sg/v1/transport/traffic-images"),
               let data = try? await fetchData(url, timeout: 8),
               let raw = try? JSONSerialization.jsonObject(with: data),
               let obj = raw as? [String: Any],
               let items = obj["items"] as? [[String: Any]],
               let first = items.first,
               let cams = first["cameras"] as? [[String: Any]] {
                for item in cams.prefix(2) {
                    guard let image = item["image"] as? String, image.hasPrefix("https://") else { continue }
                    let cid = "sg_" + String(describing: item["camera_id"] ?? found.count)
                    let loc = item["location"] as? [String: Any] ?? [:]
                    let clat = (loc["latitude"] as? Double) ?? lat
                    let clng = (loc["longitude"] as? Double) ?? lng
                    found.append(Camera(id: cid,
                                        city: L10n.t("Singapore"),
                                        cityEn: "Singapore",
                                        labelZh: "新加坡路况 · LTA",
                                        labelEn: "Singapore · LTA Live",
                                        lat: clat,
                                        lng: clng,
                                        url: image))
                }
            }
            if !found.isEmpty { return found }
        }

        // Datumfeed 公开摄像头（北美 / 英国 / 加拿大等）
        let bbox = String(format: "%.3f,%.3f,%.3f,%.3f", lng - 0.35, lat - 0.35, lng + 0.35, lat + 0.35)
        if let url = URL(string: "https://datumfeed.com/api/cameras?bbox=\(bbox)&verificationStatus=auto_checked&limit=2"),
           let data = try? await fetchData(url, timeout: 8),
           let raw = try? JSONSerialization.jsonObject(with: data),
           let obj = raw as? [String: Any],
           let cams = obj["cameras"] as? [[String: Any]] {
            for item in cams.prefix(2) {
                guard let feed = item["feedUrl"] as? String, feed.hasPrefix("https://") else { continue }
                let rawID = String(describing: item["id"] ?? found.count).replacingOccurrences(of: "/", with: "_")
                let name = String(((item["name"] as? String) ?? "Public Cam").prefix(36))
                let clat = (item["lat"] as? Double) ?? lat
                let clng = (item["lon"] as? Double) ?? lng
                found.append(Camera(id: "df_" + rawID,
                                    city: "",
                                    cityEn: "",
                                    labelZh: name,
                                    labelEn: name,
                                    lat: clat,
                                    lng: clng,
                                    url: feed))
            }
        }
        return found
    }

    // MARK: - Helpers

    private func fetchData(_ url: URL, timeout: TimeInterval, reload: Bool = false) async throws -> Data {
        var request = URLRequest(url: url,
                                 cachePolicy: reload ? .reloadIgnoringLocalCacheData : .useProtocolCachePolicy,
                                 timeoutInterval: timeout)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("*/*", forHTTPHeaderField: "Accept")
        let (data, _) = try await URLSession.shared.data(for: request)
        return data
    }

    private func averageBrightness(_ image: UIImage) -> Double {
        guard let cg = image.cgImage else { return 255 }
        let pixel = UnsafeMutablePointer<UInt8>.allocate(capacity: 4)
        defer { pixel.deallocate() }
        pixel.initialize(repeating: 0, count: 4)
        let space = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(data: pixel,
                                  width: 1,
                                  height: 1,
                                  bitsPerComponent: 8,
                                  bytesPerRow: 4,
                                  space: space,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return 255
        }
        ctx.interpolationQuality = .medium
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return (Double(pixel[0]) + Double(pixel[1]) + Double(pixel[2])) / 3.0
    }
}
