import Foundation

private class BundleToken {}

func L(_ key: String) -> String {
    // 优先使用 main bundle 的本地化资源（App 运行时）
    let bundle = Bundle.main
    let localized = NSLocalizedString(key, tableName: "Localizable", bundle: bundle, comment: "")
    // 如果找到了翻译（返回的字符串不等于 key），直接返回
    if localized != key {
        return localized
    }
    // 否则 fallback 到 module bundle
    #if SWIFT_PACKAGE
    return NSLocalizedString(key, tableName: "Localizable", bundle: Bundle.module, comment: "")
    #else
    return NSLocalizedString(key, tableName: "Localizable", bundle: Bundle(for: BundleToken.self), comment: "")
    #endif
}
