import SwiftUI
import UIKit

/// 1080×1350 / 720×900 明信片：逻辑尺寸 360×450，用 `ImageRenderer.scale` 放大到目标像素。
struct PostcardCard: View {
    let selection: NowPlayingSource
    let isPro: Bool
    let isNight: Bool
    let earth: UIImage?
    let localTime: String

    private let width: CGFloat = 360
    private let height: CGFloat = 450

    private var bg0: Color { Color(hex: isNight ? "05070D" : "F2ECE0") }
    private var bg1: Color { Color(hex: isNight ? "0E1A2B" : "DFE8EA") }
    private var ink: Color { Color(hex: isNight ? "F4ECDA" : "17212E") }
    private var dim: Color { isNight ? Color(hex: "F4ECDA", alpha: 0.62) : Color(hex: "17212E", alpha: 0.60) }
    private var accent: Color { Color(hex: isNight ? "F2B45F" : "B3522A") }

    private var line2: String {
        switch selection {
        case .station(let station):
            return "\(station.name) · \(station.genreName)"
        case .top(let top):
            return top.country.isEmpty ? "Radio Browser" : top.country
        }
    }

    private var localLine: String {
        var value = ""
        if case .station = selection {
            value = localTime.isEmpty ? "" : "\(localTime) · "
        }
        return value + L10n.t("local time")
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [bg1, bg0], startPoint: .topLeading, endPoint: .bottomTrailing)
                .frame(width: width, height: height)

            if let earth {
                Image(uiImage: earth)
                    .resizable()
                    .frame(width: 360, height: 360)
                    .position(x: width * 0.5, y: height * 0.335)
            }

            // 城市中心针脚
            Circle()
                .stroke(accent.opacity(0.35), lineWidth: 2)
                .frame(width: width * 0.056, height: width * 0.056)
                .position(x: width * 0.5, y: height * 0.335)
            Circle()
                .fill(accent)
                .frame(width: width * 0.020, height: width * 0.020)
                .position(x: width * 0.5, y: height * 0.335)

            // 文字块
            Text(L10n.t("listening in"))
                .font(.system(size: width * 0.028, weight: .semibold))
                .foregroundStyle(accent)
                .offset(x: width * 0.085, y: height * 0.674)

            Text(selection.title)
                .font(.system(size: width * 0.085, weight: .bold))
                .foregroundStyle(ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(width: width * 0.83, alignment: .leading)
                .offset(x: width * 0.085, y: height * 0.704)

            Text(line2)
                .font(.system(size: width * 0.033))
                .foregroundStyle(dim)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(width: width * 0.83, alignment: .leading)
                .offset(x: width * 0.085, y: height * 0.804)

            Text(localLine)
                .font(.system(size: width * 0.030, weight: .medium, design: .monospaced))
                .foregroundStyle(accent)
                .offset(x: width * 0.085, y: height * 0.868)

            // 落款
            Text("GlobeLive")
                .font(.system(size: width * 0.030, weight: .bold))
                .foregroundStyle(ink)
                .frame(width: width * 0.83, alignment: .trailing)
                .offset(x: width * 0.085, y: height * 0.934)

            if !isPro {
                Text("@Qgg1688")
                    .font(.system(size: width * 0.024, weight: .medium, design: .monospaced))
                    .foregroundStyle(dim)
                    .offset(x: width * 0.085, y: height * 0.936)
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
        .clipped()
    }
}

/// 用 SwiftUI `ImageRenderer` 把明信片渲染成精确像素尺寸的 PNG。
@MainActor
enum PostcardRenderer {
    static func makeCard(selection: NowPlayingSource, isPro: Bool, isNight: Bool) -> UIImage? {
        let lat: Double
        let lng: Double
        let localTime: String
        switch selection {
        case .station(let station):
            lat = station.lat
            lng = station.lng
            localTime = Clock.localTime(timeZoneID: station.tz)
        case .top:
            lat = 0
            lng = 0
            localTime = ""
        }
        let scale: CGFloat = isPro ? 3 : 2
        let earth = GlobePainter.earthImage(lat: lat, lng: lng, diameter: 360, scale: scale, night: isNight)
        let card = PostcardCard(selection: selection,
                                isPro: isPro,
                                isNight: isNight,
                                earth: earth,
                                localTime: localTime)
        let renderer = ImageRenderer(content: card)
        renderer.scale = scale
        renderer.isOpaque = true
        return renderer.uiImage
    }
}
