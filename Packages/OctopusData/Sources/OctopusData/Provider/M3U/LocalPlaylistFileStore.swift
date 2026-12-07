import Foundation
import OctopusCore
import OctopusDomain

/// Dosyalar uygulamasından içe aktarılan M3U listelerinin uygulama içi kopyaları.
///
/// Kopyalar `Application Support/Octopus/ImportedPlaylists` altında durur:
/// Dosyalar uygulamasında görünmez, kaynak silinince birlikte silinir.
/// Seçilen dosya iCloud Drive'da indirilmemiş olabilir; okuma
/// `NSFileCoordinator` ile yapılır ki sistem dosyayı önce hazırlasın.
public struct LocalPlaylistFileStore: LocalPlaylistImporting {

    private let directoryOverride: URL?

    /// - Parameter directory: Testler için geçici klasör; `nil` ise uygulama alanı.
    public init(directory: URL? = nil) {
        self.directoryOverride = directory
    }

    /// Kayıtlı dosya adının tam yolu.
    ///
    /// ⚠️ Ad yalnızca tek bir yol bileşeni olabilir: veritabanındaki değer
    /// klasör dışına (`../`) işaret edemez.
    public func url(forFileNamed fileName: String) throws -> URL {
        guard !fileName.isEmpty, fileName != ".", fileName != "..",
              (fileName as NSString).lastPathComponent == fileName
        else {
            throw AppError.storage(reason: "Geçersiz yerel liste adı")
        }
        return try directory().appendingPathComponent(fileName, isDirectory: false)
    }

    public func importPlaylist(from source: URL) async throws -> String {
        let store = self
        // Büyük listelerin kopyası ana iş parçacığını bekletmemeli.
        return try await Task.detached(priority: .userInitiated) {
            try store.copy(from: source)
        }.value
    }

    public func removeImportedPlaylist(named fileName: String) async {
        guard let url = try? url(forFileNamed: fileName) else { return }
        try? FileManager.default.removeItem(at: url)
    }

    // MARK: - Yardımcılar

    private func directory() throws -> URL {
        let folder: URL
        if let directoryOverride {
            folder = directoryOverride
        } else {
            folder = try FileManager.default.url(
                for: .applicationSupportDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
            .appendingPathComponent("Octopus", isDirectory: true)
            .appendingPathComponent("ImportedPlaylists", isDirectory: true)
        }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private func copy(from source: URL) throws -> String {
        // Dosya seçicinin verdiği adres yalnızca bu kapsam içinde okunabilir.
        let isScoped = source.startAccessingSecurityScopedResource()
        defer { if isScoped { source.stopAccessingSecurityScopedResource() } }

        let pathExtension = source.pathExtension.lowercased() == "m3u8" ? "m3u8" : "m3u"
        let fileName = "\(UUID().uuidString).\(pathExtension)"
        let destination = try url(forFileNamed: fileName)

        var coordinationError: NSError?
        var copyError: Error?
        NSFileCoordinator().coordinate(
            readingItemAt: source,
            options: [.withoutChanges],
            error: &coordinationError
        ) { readableURL in
            do {
                try FileManager.default.copyItem(at: readableURL, to: destination)
            } catch {
                copyError = error
            }
        }

        if let failure = coordinationError ?? copyError {
            try? FileManager.default.removeItem(at: destination)
            Log.database.error("Yerel liste kopyalanamadı: code=\((failure as NSError).code)")
            throw AppError.storage(reason: "Dosya içe aktarılamadı")
        }

        let size = (try? destination.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        guard size > 0 else {
            try? FileManager.default.removeItem(at: destination)
            throw AppError.invalidResponse(reason: "Seçilen dosya boş")
        }
        removeIfOwnInboxCopy(source)
        return fileName
    }

    /// "Octopus ile Aç" sistemin `Documents/Inbox` altına bıraktığı geçici
    /// kopyayla gelir. Kopyalandıktan sonra orada ikinci bir liste bırakılmaz.
    /// Uygulama dışındaki (Dosyalar, iCloud Drive) özgün dosyaya dokunulmaz.
    private func removeIfOwnInboxCopy(_ source: URL) {
        guard let documents = try? FileManager.default.url(
            for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: false
        ) else { return }
        let inbox = documents.appendingPathComponent("Inbox", isDirectory: true)
            .standardizedFileURL.path
        let path = source.standardizedFileURL.path
        guard path.hasPrefix(inbox + "/") else { return }
        try? FileManager.default.removeItem(at: source)
    }
}
