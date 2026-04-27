import Foundation

private class BundleToken {}

func L(_ key: String) -> String {
    #if SWIFT_PACKAGE
    return NSLocalizedString(key, bundle: Bundle.module, comment: "")
    #else
    return NSLocalizedString(key, bundle: Bundle(for: BundleToken.self), comment: "")
    #endif
}
