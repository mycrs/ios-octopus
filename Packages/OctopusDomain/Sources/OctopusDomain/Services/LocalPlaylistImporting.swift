import Foundation

/// Kullanıcının Dosyalar uygulamasından seçtiği M3U listesini içe aktarır.
///
/// Seçilen dosya uygulamanın dışında yaşar (iCloud Drive, başka bir uygulama,
/// harici disk) ve erişim izni yalnızca seçim anında geçerlidir. Bu yüzden
/// içerik uygulamanın kendi alanına **kopyalanır**; kaynak kaydı yalnızca
/// kopyanın dosya adını (`Playlist.Kind.m3uLocalFile`) taşır.
public protocol LocalPlaylistImporting: Sendable {

    /// Dosyayı kopyalar ve kaynağın saklayacağı dosya adını döndürür.
    ///
    /// - Throws: Dosya okunamazsa veya boşsa. Kısmi kopya bırakılmaz.
    func importPlaylist(from source: URL) async throws -> String

    /// İçe aktarılmış kopyayı siler. Dosya yoksa sessizce döner.
    func removeImportedPlaylist(named fileName: String) async
}
