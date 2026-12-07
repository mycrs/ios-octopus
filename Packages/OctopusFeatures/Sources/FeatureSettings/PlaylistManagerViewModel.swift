import Foundation
import Combine
import OctopusDomain
import OctopusDesignSystem

/// Kayıtlı kaynakların yönetimi: listeleme, etkinleştirme, yenileme, silme.
@MainActor
public final class PlaylistManagerViewModel: ObservableObject {

    /// Bir kaynağın ekranda gösterilecek hâli.
    public struct Row: Identifiable, Equatable {
        public let id: Playlist.ID
        public let name: String
        public let detail: String
        public let isActive: Bool
        public let isProtected: Bool
        public let lastSyncedText: String?
    }

    @Published public private(set) var rows: [Row] = []
    @Published public private(set) var isLoading = false
    @Published public private(set) var errorMessage: String?
    /// Yenilenmekte olan kaynak — satırda gösterge için.
    @Published public private(set) var syncingID: Playlist.ID?
    /// Korumalı kaynağa geçiş için PIN bekleyen kimlik.
    @Published public private(set) var pendingUnlockID: Playlist.ID?
    /// Liste PIN'i ekranındaki doğrulama hatası (formun içinde gösterilir).
    @Published public private(set) var pinErrorMessage: String?

    private let dependencies: SettingsDependencies
    private let now: () -> Date
    private var activationGeneration = 0
    private var loadGeneration = 0

    public init(dependencies: SettingsDependencies, now: @escaping () -> Date = Date.init) {
        self.dependencies = dependencies
        self.now = now
    }

    // MARK: - Yükleme

    public func load() async {
        loadGeneration &+= 1
        let generation = loadGeneration
        isLoading = rows.isEmpty
        defer { if generation == loadGeneration { isLoading = false } }

        do {
            let playlists = try await dependencies.playlists.all()
            var resolvedRows: [Row] = []
            for playlist in playlists {
                resolvedRows.append(
                    makeRow(
                        playlist,
                        isProtected: await dependencies.playlistAccess.isProtected(playlist.id)
                    )
                )
            }
            guard generation == loadGeneration else { return }
            rows = resolvedRows
            errorMessage = nil
        } catch {
            guard generation == loadGeneration else { return }
            errorMessage = AppError.wrap(error).userMessage
        }
    }

    // MARK: - Eylemler

    public func activate(_ id: Playlist.ID, pin: String? = nil) async {
        activationGeneration &+= 1
        let generation = activationGeneration
        do {
            let didActivate = try await dependencies.activatePlaylist(id, pin)
            guard generation == activationGeneration else { return }
            guard didActivate else {
                pendingUnlockID = id
                if pin != nil { errorMessage = "Liste PIN'i hatalı." }
                return
            }
            pendingUnlockID = nil
            await load()
            await dependencies.notifyPlaylistChanged()
        } catch {
            guard generation == activationGeneration, !(error is CancellationError) else { return }
            errorMessage = AppError.wrap(error).userMessage
        }
    }

    public func cancelUnlock() {
        pendingUnlockID = nil
    }

    // MARK: - Liste PIN'i

    /// Kaynağa 4 haneli liste PIN'i koyar.
    ///
    /// PIN Keychain'de tuzlu özet olarak saklanır. PIN'i belirleyen kişi
    /// zaten yetkili olduğundan liste bu oturumda açık kalır; uygulama arka
    /// plana geçtiğinde kilitlenir ve tekrar açılışta PIN sorulur.
    @discardableResult
    public func setPIN(_ pin: String, confirmation: String, for id: Playlist.ID) async -> Bool {
        guard let normalized = PlaylistAccessPIN.normalize(pin) else {
            pinErrorMessage = "PIN tam 4 rakam olmalı."
            return false
        }
        guard PlaylistAccessPIN.normalize(confirmation) == normalized else {
            pinErrorMessage = "PIN'ler eşleşmiyor."
            return false
        }
        do {
            try await dependencies.playlistAccess.configure(id, pin: normalized)
            await dependencies.playlistAccess.unlock(id, with: normalized)
        } catch {
            pinErrorMessage = "Liste PIN'i kaydedilemedi. Tekrar dene."
            return false
        }
        pinErrorMessage = nil
        await load()
        await dependencies.notifyPlaylistChanged()
        return true
    }

    /// Mevcut PIN doğrulanırsa liste kilidini kaldırır.
    @discardableResult
    public func removePIN(currentPIN: String, for id: Playlist.ID) async -> Bool {
        guard await dependencies.playlistAccess.unlock(id, with: currentPIN) else {
            pinErrorMessage = "Liste PIN'i hatalı."
            return false
        }
        await dependencies.playlistAccess.remove(id)
        pinErrorMessage = nil
        await load()
        await dependencies.notifyPlaylistChanged()
        return true
    }

    public func clearPINError() {
        pinErrorMessage = nil
    }

    public func resync(_ id: Playlist.ID) async {
        guard syncingID == nil else { return }
        syncingID = id
        defer { syncingID = nil }

        do {
            try await dependencies.sync.sync(playlistID: id)
            await load()
            errorMessage = nil
        } catch {
            guard !(error is CancellationError) else { return }
            errorMessage = AppError.wrap(error).userMessage
        }
    }

    /// Kaynağı ve ona ait tüm içeriği siler.
    ///
    /// Favoriler ve izleme ilerlemesi **korunur**: kullanıcı aynı kaynağı
    /// yeniden eklerse verisi yerinde bulunur.
    public func delete(_ id: Playlist.ID) async {
        do {
            await dependencies.sync.cancel(playlistID: id)
            try await dependencies.playlists.delete(id: id)
            await dependencies.removePlaylistLock(id)
            await load()

            // Silinen kaynak aktifse, kalanlardan biri etkinleştirilir —
            // aksi halde uygulama içeriksiz bir durumda kalırdı.
            if rows.allSatisfy({ !$0.isActive }), let first = rows.first {
                try await dependencies.playlists.setActive(id: first.id)
                await load()
            }
            await dependencies.notifyPlaylistChanged()
        } catch {
            errorMessage = AppError.wrap(error).userMessage
        }
    }

    // MARK: - Sunum

    private func makeRow(_ playlist: Playlist, isProtected: Bool) -> Row {
        Row(
            id: playlist.id,
            name: playlist.name,
            detail: Self.detailText(for: playlist.kind),
            isActive: playlist.isActive,
            isProtected: isProtected,
            lastSyncedText: lastSyncedText(playlist.lastSyncedAt)
        )
    }

    static func detailText(for kind: Playlist.Kind) -> String {
        switch kind {
        case .xtream(_, let username):
            return username.isEmpty ? "Hesap bağlantısı" : username
        case .m3u:
            return "M3U listesi"
        case .m3uLocalFile:
            // Saklanan ad uygulama içi kopyanın teknik adıdır; kullanıcıya
            // anlamlı değildir. Kaynağın adı zaten satır başlığında.
            return "İçe aktarılan M3U dosyası"
        case .sampleLibrary:
            return "Örnek kütüphane"
        }
    }

    /// "3 saat önce güncellendi" gibi kısa bir ifade.
    func lastSyncedText(_ date: Date?) -> String? {
        guard let date else { return "Henüz güncellenmedi" }

        let elapsed = now().timeIntervalSince(date)
        guard elapsed >= 0 else { return "Az önce güncellendi" }

        let minutes = Int(elapsed / 60)
        if minutes < 1 { return "Az önce güncellendi" }
        if minutes < 60 { return "\(minutes) dakika önce güncellendi" }

        let hours = minutes / 60
        if hours < 24 { return "\(hours) saat önce güncellendi" }

        let days = hours / 24
        return "\(days) gün önce güncellendi"
    }
}
