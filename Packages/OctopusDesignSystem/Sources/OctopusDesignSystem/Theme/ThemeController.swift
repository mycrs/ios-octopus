import SwiftUI
import Combine

/// Uygulamanın vurgu rengini yönetir.
///
/// Kullanıcı mavi ailesindeki bir vurgu tonunu seçebilir. Ürün kimliği
/// (ad, logo, renk) uygulamaya gömülüdür; uzaktan değiştirilmez.
@MainActor
public final class ThemeController: ObservableObject {

    /// Kullanıcının Ayarlar'dan seçtiği renk.
    @Published public private(set) var selection: Theme.BrandColor

    private let store: UserDefaults
    private static let selectionKey = "theme.brandColor"

    public init(store: UserDefaults = .standard) {
        self.store = store
        let raw = store.string(forKey: Self.selectionKey) ?? Theme.BrandColor.default.rawValue
        self.selection = Theme.BrandColor(rawValue: raw) ?? .default
    }

    /// Uygulanacak vurgu rengi.
    public var accent: Color {
        if selection != .default { return selection.color }
        return Theme.Palette.accent
    }

    /// Kullanıcı Ayarlar'dan renk seçti.
    public func select(_ color: Theme.BrandColor) {
        selection = color
        store.set(color.rawValue, forKey: Self.selectionKey)
    }
}

// MARK: - Ortam değeri
//
// Doğrudan `Theme.Palette.accent` yerine bu değeri kullanan görünümler
// seçilen mavi vurgu tonuna uyum sağlar. `tint` mirası çoğu kontrolü zaten kapsar;
// bu değer ikon ve çizim gibi tint almayan yerler içindir.

private struct BrandColorKey: EnvironmentKey {
    static let defaultValue = Theme.Palette.accent
}

extension EnvironmentValues {
    public var brandColor: Color {
        get { self[BrandColorKey.self] }
        set { self[BrandColorKey.self] = newValue }
    }
}
