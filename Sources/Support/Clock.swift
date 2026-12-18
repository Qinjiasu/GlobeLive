import Foundation

/// 把时间换算成某个城市当地的时间，并做一点格式化。
enum Clock {
    /// `HH:mm`（24 小时制），按 IANA 时区标识。
    static func localTime(timeZoneID: String, date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm"
        formatter.timeZone = TimeZone(identifier: timeZoneID) ?? .current
        return formatter.string(from: date)
    }

    /// 当前时间 `HH:mm:ss`，摄像头快照刷新时间用。
    static func nowTime(date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: date)
    }

    /// 倒计时 `m:ss`。
    static func countdown(_ seconds: Int) -> String {
        let left = max(0, seconds)
        return String(format: "%d:%02d", left / 60, left % 60)
    }
}

/// 两点之间的球面距离（公里）。
enum Geo {
    static func haversineKm(lat1: Double, lng1: Double, lat2: Double, lng2: Double) -> Double {
        let r = Double.pi / 180
        let radius = 6371.0
        let dLat = (lat2 - lat1) * r
        let dLng = (lng2 - lng1) * r
        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(lat1 * r) * cos(lat2 * r) * sin(dLng / 2) * sin(dLng / 2)
        return 2 * radius * asin(min(1, sqrt(a)))
    }
}
