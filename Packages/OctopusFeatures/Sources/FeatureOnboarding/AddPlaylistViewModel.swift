import Foundation
import Combine
import OctopusDomain
import OctopusDesignSystem   // AppError.userMessage sunum uzantısı

/// Kaynak ekleme akışı: form → doğrulama → kayıt → ilk senkronizasyon.
///
/// ⚠️ Sıra bilinçli: **önce doğrula, sonra kaydet.** Tersi olsaydı hatalı
/// bilgiyle kaynak kaydedilir, kullanıcı onu silmek zorunda kalırdı.
@MainActor
public final class AddPlaylistViewModel: ObservableObject {

    public enum SourceKind: String, CaseIterable, Identifiable, Sendable {
        /// ⚠️ Sıra ekrandaki seçicinin sırasıdır (`allCases`).
        case xtream
        case m3u
        /// Dosyalar uygulamasından seçilen M3U listesi.
        case file

        public var id: String { rawValue }

        public var title: String {
            switch self {
            case .xtream: return "Xtream"
            case .m3u: return "M3U"
            case .file: return "Dosya"
            }
        }
    }

    /// Seçilebilecek kaynak türleri.
    ///
    /// Dosya içe aktarma yalnızca kopyalayıcı bağlıysa sunulur; bağlı
    /// olmayan bir seçenek ekranda görünüp çalışmamazlık yapmamalı.
    public var availableSourceKinds: [SourceKind] {
        dependencies.localFiles == nil
            ? [.xtream, .m3u]
            : SourceKind.allCases
    }

    /// Seçili tür sunulmuyorsa varsayılana (.xtream) döner.
    public func reconcileSourceKind() {
        guard !availableSourceKinds.contains(sourceKind) else { return }
        sourceKind = .xtream
    }

    /// Akışın hangi adımda olduğu.
    public enum Step: Equatable {
        case form
        case validating
        case syncing(SyncStage)
        case done

        public var isBusy: Bool {
            switch self {
            case .form, .done: return false
            case .validating, .syncing: return true
            }
        }
    }

    // MARK: - Form alanları

    @Published public var sourceKind: SourceKind = .xtream
    @Published public var name = ""
    @Published public var host = ""
    @Published public var username = ""
    @Published public var password = ""
    @Published public var m3uURL = ""
    @Published public var epgURL = ""
    /// Dosyalar uygulamasından seçilen liste; henüz kopyalanmadı.
    @Published public private(set) var selectedFile: URL?

    /// Seçilen dosyanın kullanıcıya gösterilecek adı.
    public var selectedFileName: String? { selectedFile?.lastPathComponent }

    // MARK: - Durum

    @Published public private(set) var step: Step = .form
    @Published public private(set) var errorMessage: String?
    /// İlk kurulum boyunca tamamlanan katalogların gerçek öğe adetleri.
    @Published public private(set) var syncCounts = SyncContentCounts.empty
    /// Doğrulama başarılıysa hesap bilgisi (abonelik bitişi vb.).
    @Published public private(set) var account: ProviderAccount?

    /// Kaydet butonunun etkin olup olmadığı — ağ isteği yapmadan, anında.
    public var canSubmit: Bool {
        guard !step.isBusy else { return false }
        switch sourceKind {
        case .file:
            return selectedFile != nil
        case .xtream:
            return !host.trimmed.isEmpty
                && !username.trimmed.isEmpty
                && !password.isEmpty
        case .m3u:
            return !m3uURL.trimmed.isEmpty
        }
    }

    private let dependencies: OnboardingDependencies
    private let makeID: () -> Playlist.ID
    private let now: () -> Date
    private let completionDelayNanoseconds: UInt64
    private var progressTask: Task<Void, Never>?

    public init(
        dependencies: OnboardingDependencies,
        makeID: @escaping () -> Playlist.ID = { Playlist.ID(UUID().uuidString) },
        now: @escaping () -> Date = Date.init,
        completionDelayNanoseconds: UInt64 = 1_600_000_000
    ) {
        self.dependencies = dependencies
        self.makeID = makeID
        self.now = now
        self.completionDelayNanoseconds = completionDelayNanoseconds
    }

    deinit {
        progressTask?.cancel()
    }

    // MARK: - Akış

    /// Dosyalar uygulamasından bir liste seçildi.
    public func selectFile(_ url: URL) {
        selectedFile = url
        errorMessage = nil
        if name.trimmed.isEmpty {
            name = url.deletingPathExtension().lastPathComponent
        }
    }

    /// Dosya seçici hata döndürdü (izin, iptal dışı sistem hatası).
    public func fileSelectionFailed() {
        errorMessage = "Dosya seçilemedi. Tekrar dene."
    }

    public func submit() async {
        guard !step.isBusy else { return }
        errorMessage = nil
        step = .validating

        // 1. Erişim bilgilerini hazırla (dosya seçildiyse uygulama alanına kopyala).
        guard let resolved = await resolveSource() else {
            step = .form
            return
        }
        // Doğrulama başka bir biçimde tutabilir; liste değişebilir olmalı.
        var playlist = resolved.playlist
        let password = resolved.password

        // 2. Sunucu/dosya doğrulaması — kaydetmeden önce.
        do {
            account = try await dependencies.validator.validate(playlist, password: password)
        } catch {
            let validationError = AppError.wrap(error)
            // A provider's explicit subscription denial must survive M3U fallback.
            if case .subscriptionUnavailable = validationError {
                await discardImportedFile(resolved.importedFileName)
                step = .form
                errorMessage = validationError.userMessage
                return
            }

            // M3U bağlantısı Xtream'e çevrilmişti ama sağlayıcı kabul etmedi:
            // düz M3U olarak yeniden denenir.
            //
            // ⚠️ Bazı sağlayıcılar `get.php` ile listeyi verir, `player_api.php`
            // ucunu kapatır. Dönüştürmeyi tek yol saymak, çalışan bir
            // kaynağı kurulamaz hâle getiriyordu — kullanıcı "M3U
            // çalışmıyor" diyor, oysa M3U hiç denenmiyordu.
            if sourceKind == .m3u, case .xtream = playlist.kind,
               let fallback = await validateAsPlainM3U() {
                playlist = fallback.0
                account = fallback.1
            } else {
                await discardImportedFile(resolved.importedFileName)
                step = .form
                errorMessage = sourceKind == .file
                    ? "Dosya bir M3U listesi olarak okunamadı."
                    : validationError.userMessage
                return
            }
        }

        // Persist the validated account before activation; the first catalog
        // sync can fail without losing an already-known subscription deadline.
        playlist.expiresAt = account?.expiresAt
        playlist.subscriptionStatus = account?.subscriptionStatus

        // 3. Kayıt ve etkinleştirme.
        do {
            try await dependencies.playlists.add(playlist, password: password)
            do {
                try await dependencies.activatePlaylist(playlist.id)
            } catch {
                // Etkinleştirilemeyen kaynak listede yarım kalmasın.
                try? await dependencies.playlists.delete(id: playlist.id)
                throw error
            }
        } catch {
            await discardImportedFile(resolved.importedFileName)
            step = .form
            errorMessage = AppError.wrap(error).userMessage
            return
        }

        // 4. İlk senkronizasyon.
        await runInitialSync(playlistID: playlist.id)
    }

    private func runInitialSync(playlistID: Playlist.ID) async {
        syncCounts = .empty
        step = .syncing(.idle)
        observeProgress(playlistID: playlistID)

        do {
            try await dependencies.sync.sync(playlistID: playlistID)
            // Son adetlerin animasyonla yerleşmesi ve kullanıcının sonucu
            // okuyabilmesi için başarı yüzeyi kısa süre ekranda kalır.
            step = .syncing(.finished(at: now(), counts: syncCounts))
            try? await Task.sleep(nanoseconds: completionDelayNanoseconds)
            progressTask?.cancel()
            step = .done
        } catch {
            progressTask?.cancel()
            // Kaynak kaydedildi ama içerik çekilemedi. Kullanıcı ana ekrana
            // geçebilmeli; yenileme daha sonra tekrar denenir.
            step = .done
            errorMessage = AppError.wrap(error).userMessage
        }
    }

    private func observeProgress(playlistID: Playlist.ID) {
        progressTask?.cancel()
        progressTask = Task { [weak self, dependencies] in
            for await stage in dependencies.sync.observeProgress(playlistID: playlistID) {
                guard let self, !Task.isCancelled else { return }
                self.syncCounts.record(stage)
                // Bitiş ve hata ayrı ele alınır; burada yalnızca ara aşamalar.
                if case .syncing = self.step {
                    self.step = .syncing(stage)
                }
            }
        }
    }

    public func cancelSync() {
        progressTask?.cancel()
        step = .form
    }

    /// Kaynak türüne göre erişim bilgilerini hazırlar.
    ///
    /// - Returns: Başarısızsa `nil` — hata mesajı zaten ayarlanmış olur.
    /// Xtream'e çevrilmiş M3U bağlantısını **düz M3U olarak** dener.
    ///
    /// `nil` dönerse ikisi de olmadı demektir; çağıran asıl (Xtream)
    /// hatasını gösterir — kullanıcıya "M3U de denedim" ayrıntısı
    /// yardımcı olmaz, adresin kendisi yanlıştır.
    private func validateAsPlainM3U() async -> (Playlist, ProviderAccount)? {
        guard
            let plain = try? makeDraft().build(
                id: makeID(),
                createdAt: now(),
                convertingXtreamLinks: false
            )
        else { return nil }

        guard let account = try? await dependencies.validator.validate(
            plain.playlist,
            password: plain.password
        ) else { return nil }

        return (plain.playlist, account)
    }

    private struct ResolvedSource {
        let playlist: Playlist
        let password: String?
        /// Dosya içe aktarıldıysa kopyanın adı; vazgeçilirse silinir.
        let importedFileName: String?
    }

    private func resolveSource() async -> ResolvedSource? {
        switch sourceKind {
        case .file:
            guard let source = selectedFile, let localFiles = dependencies.localFiles else {
                errorMessage = "Bir M3U dosyası seç."
                return nil
            }
            do {
                let fileName = try await localFiles.importPlaylist(from: source)
                let typedName = name.trimmed
                let playlist = Playlist(
                    id: makeID(),
                    name: typedName.isEmpty
                        ? source.deletingPathExtension().lastPathComponent
                        : typedName,
                    kind: .m3uLocalFile(fileName: fileName),
                    createdAt: now()
                )
                return ResolvedSource(playlist: playlist, password: nil, importedFileName: fileName)
            } catch {
                errorMessage = "Dosya içe aktarılamadı. Dosyanın bir M3U listesi olduğundan emin ol."
                return nil
            }

        case .xtream, .m3u:
            // Form doğrulaması ağa çıkmadan yapılır.
            do {
                let resolved = try makeDraft().build(id: makeID(), createdAt: now())
                return ResolvedSource(playlist: resolved.0, password: resolved.1, importedFileName: nil)
            } catch let error as PlaylistDraftError {
                errorMessage = error.userMessage
                return nil
            } catch {
                errorMessage = AppError.wrap(error).userMessage
                return nil
            }
        }
    }

    private func discardImportedFile(_ fileName: String?) async {
        guard let fileName, let localFiles = dependencies.localFiles else { return }
        await localFiles.removeImportedPlaylist(named: fileName)
    }

    private func makeDraft() -> PlaylistDraft {
        switch sourceKind {
        case .xtream, .file:
            return PlaylistDraft(
                name: name,
                kind: .xtream(
                    host: host,
                    username: username,
                    password: password
                )
            )
        case .m3u:
            return PlaylistDraft(
                name: name,
                kind: .m3u(url: m3uURL, epgURL: epgURL)
            )
        }
    }
}

// MARK: - Hata metinleri

extension PlaylistDraftError {
    /// Form hataları kullanıcının düzeltebileceği eksikliklerdir;
    /// teknik hata gibi sunulmamalı.
    var userMessage: String {
        switch self {
        case .emptyUsername: return "Kullanıcı adını gir."
        case .emptyPassword: return "Parolayı gir."
        case .invalidHost: return "Sunucu adresi geçersiz. Örnek: example.com:8080"
        case .invalidURL: return "Bağlantı geçersiz. Örnek: http://example.com/liste.m3u"
        }
    }
}

private extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
