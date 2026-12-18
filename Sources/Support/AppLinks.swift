import Foundation

/// 应用里所有对外的地址，集中一处，方便核对。
enum AppLinks {
    static let xProfile = "https://x.com/Qgg1688"
    static let site = "https://qinjiasu.github.io/GlobeLive/"
    static let privacy = "https://qinjiasu.github.io/GlobeLive/privacy-policy.html"
    static let support = "https://qinjiasu.github.io/GlobeLive/support.html"
    static let mail = "gegesuiyuan@gmail.com"

    static var mailto: URL? {
        URL(string: "mailto:\(mail)?subject=GlobeLive%20Feedback")
    }

    static var xURL: URL? { URL(string: xProfile) }
    static var siteURL: URL? { URL(string: site) }
    static var privacyURL: URL? { URL(string: privacy) }
    static var supportURL: URL? { URL(string: support) }
}

/// 推荐给朋友的固定文案：讲清 App 能做什么，附官网与作者的 𝕏。
/// 分享永远是自愿的：不分享也照旧能用全部功能，收藏额度与定时都不会因此变化。
enum Invite {
    static let message = """
    我用 GlobeLive 转动 3D 地球仪，随手点亮一座城市，听当地的公开电台，还能看实时公开摄像头和 NASA 卫星实景。一把钥匙就能逛遍全世界。

    iPhone 下载：\(AppLinks.site)
    作者 𝕏：@Qgg1688
    """

    static let postcardShareText = """
    我在 GlobeLive 听全世界：转一下地球仪，点亮一座城市，就能听见当地的公开电台。
    """
}
