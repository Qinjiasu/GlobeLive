import Foundation

/// 单个入口处理所有用户可见文案。
///
/// 英文原文同时就是 `Localizable.strings` 里的键：中文放在 `zh-Hans.lproj`，英文放在 `en.lproj`。
/// 没有翻译的键会回退到可读的英文，而不是空白标签。
enum L10n {
    /// 当前界面语言是否是中文（跟随系统 / iOS 设置里的「语言」）。
    static var isChinese: Bool {
        let preferred = Bundle.main.preferredLocalizations.first
            ?? Locale.preferredLanguages.first
            ?? "zh-Hans"
        return preferred.lowercased().hasPrefix("zh")
    }

    static func t(_ key: String) -> String {
        NSLocalizedString(key, tableName: nil, bundle: .main, value: key, comment: "")
    }

    static func f(_ key: String, _ args: CVarArg...) -> String {
        String(format: t(key), arguments: args)
    }
}
