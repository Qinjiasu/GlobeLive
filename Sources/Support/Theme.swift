import SwiftUI

/// GlobeLive 的配色：夜里的墨色书房配黄铜暖光，白天是同一间屋子拉开窗帘。
/// 与 Mini-App 预览同一套色值，全部写成只读计算属性，跟着系统深浅色走。
enum Theme {
    // 背景
    static var bg0: Color { .adaptive(light: "EFE9DC", dark: "05070D") }
    static var bg1: Color { .adaptive(light: "DDE6E9", dark: "0B1421") }

    // 墨水
    static var ink: Color { .adaptive(light: "17212E", dark: "F4ECDA") }
    static var ink2: Color { .adaptive(light: "2B3A4A", dark: "D6CCB8") }
    static var dim: Color { .adaptive(light: "17212E", dark: "F4ECDA", alpha: 0.62) }
    static var faint: Color { .adaptive(light: "17212E", dark: "F4ECDA", alpha: 0.38) }
    static var line: Color { .adaptive(light: "17212E", dark: "F4ECDA", alpha: 0.14) }

    // 主色：黄铜橙
    static var accent: Color { .adaptive(light: "B3522A", dark: "F2B45F") }
    static var accent2: Color { .adaptive(light: "C2703C", dark: "FF8F5E") }
    static var accentOn: Color { Color(hex: "1A1206") }
    static var accentLine: Color { accent.opacity(0.48) }
    static var glow: Color { accent.opacity(0.30) }
    static var tint: Color { accent.opacity(0.16) }
    static var good: Color { .adaptive(light: "3D8A58", dark: "8ED6A4") }

    // 卡片
    static var card: Color { .adaptive(light: "FFFDF8", dark: "0E1622", alpha: 0.92) }
    static var card2: Color { .adaptive(light: "FFFDF8", dark: "141E2D", alpha: 0.98) }
    static var card3: Color { .adaptive(light: "F5F0E5", dark: "1A2637") }
    /// 底部弹出面板的纸面：夜里比主背景略亮一层。
    static var sheet: Color { .adaptive(light: "FBF7EF", dark: "121B2A") }
    static var hover: Color { .adaptive(light: "17212E", dark: "F4ECDA", alpha: 0.08) }

    // Pro 卡（夜色黄铜）
    static var proTop: Color { Color(hex: "3A2B15") }
    static var proMid: Color { Color(hex: "241A0D") }
    static var proBottom: Color { Color(hex: "140F08") }
    static var proText: Color { Color(hex: "F7EEDD") }
    static var proGold: Color { Color(hex: "F2B45F") }
    static var proGoldSoft: Color { Color(hex: "FFD79A") }

    static let corner: CGFloat = 24

    static func display(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight)
    }

    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    static var accentGradient: LinearGradient {
        LinearGradient(colors: [Theme.accent, Theme.accent2], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static var proGradient: LinearGradient {
        LinearGradient(colors: [Theme.proTop, Theme.proMid, Theme.proBottom],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static var goldGradient: LinearGradient {
        LinearGradient(colors: [Theme.proGoldSoft, Theme.proGold], startPoint: .top, endPoint: .bottom)
    }
}
