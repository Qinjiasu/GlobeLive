import Foundation

/// 一座城市的一家公开电台。
struct Station: Identifiable, Hashable {
    let id: String
    let name: String
    let city: String
    let cityEn: String
    let country: String
    let countryEn: String
    let cc: String
    let lat: Double
    let lng: Double
    let tz: String
    let genreZh: String
    let genreEn: String
    let url: String
    let kbps: Int

    var cityName: String {
        L10n.isChinese ? city : (cityEn.isEmpty ? city : cityEn)
    }

    var countryName: String {
        L10n.isChinese ? country : (countryEn.isEmpty ? country : countryEn)
    }

    var genreName: String {
        L10n.isChinese ? genreZh : genreEn
    }

    var streamURL: URL? { URL(string: url) }
}

/// 一路公开实景摄像头（或 NASA 卫星实景所在的城市）。
struct Camera: Identifiable, Hashable {
    let id: String
    let city: String
    let cityEn: String
    let labelZh: String
    let labelEn: String
    let lat: Double
    let lng: Double
    let url: String

    var label: String { L10n.isChinese ? labelZh : labelEn }

    var cityName: String {
        L10n.isChinese ? city : (cityEn.isEmpty ? city : cityEn)
    }
}

/// Radio Browser 全球热播榜里的一家电臺（没有固定坐标，不属于地球仪上的城市）。
struct TopStation: Identifiable, Hashable {
    let name: String
    let country: String
    let cc: String
    let genre: String
    let url: String

    var id: String { url }
}

/// 现在选中的是在地球仪上的城市电台，还是热播榜里的电臺。
enum NowPlayingSource: Equatable {
    case station(Station)
    case top(TopStation)

    var playURL: URL? {
        switch self {
        case .station(let station): return station.streamURL
        case .top(let top): return URL(string: top.url)
        }
    }

    var station: Station? {
        if case .station(let station) = self { return station }
        return nil
    }

    var top: TopStation? {
        if case .top(let top) = self { return top }
        return nil
    }

    var stationID: String? { station?.id }

    /// 卡片上第一行大标题：城市名或热播榜电臺名。
    var title: String {
        switch self {
        case .station(let station): return station.cityName
        case .top(let top): return top.name
        }
    }

    /// 标题右侧的小字：国家名或热播榜电臺的国家。
    var subtitle: String {
        switch self {
        case .station(let station): return station.countryName
        case .top(let top): return top.country
        }
    }

    /// 卡片第二行：电臺名，或 Radio Browser 来源。
    var line: String {
        switch self {
        case .station(let station): return station.name
        case .top: return "Radio Browser"
        }
    }

    var genreTag: String? {
        switch self {
        case .station(let station): return station.genreName
        case .top(let top): return top.genre.isEmpty ? nil : top.genre
        }
    }

    var kbpsTag: String? {
        switch self {
        case .station(let station): return "\(station.kbps) kbps"
        case .top: return nil
        }
    }

    /// 电台所在地的当地时间；热播榜电臺没有坐标与时区，返回 nil。
    var localTimeText: String? {
        guard let station = station else { return nil }
        return Clock.localTime(timeZoneID: station.tz)
    }

    var coordinate: (lat: Double, lng: Double)? {
        if let station = station { return (station.lat, station.lng) }
        return nil
    }
}

/// 探索面板的地区筛选。
enum Region: String, CaseIterable, Identifiable {
    case all
    case asia
    case europe
    case americas
    case africa
    case oceania

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return L10n.t("All")
        case .asia: return L10n.t("Asia")
        case .europe: return L10n.t("Europe")
        case .americas: return L10n.t("Americas")
        case .africa: return L10n.t("Africa")
        case .oceania: return L10n.t("Oceania")
        }
    }
}
