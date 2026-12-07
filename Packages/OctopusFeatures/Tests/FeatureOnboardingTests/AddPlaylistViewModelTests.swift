import XCTest
import OctopusDomain
@testable import FeatureOnboarding

/// Kaynak ekleme akışı: form doğrulaması, sunucu doğrulaması, kayıt sırası.
@MainActor
final class AddPlaylistViewModelTests: XCTestCase {

    private var playlists: SpyPlaylistRepository!
    private var validator: StubValidator!
    private var localFiles: StubLocalFiles!
    private var sync: SpySync!

    override func setUp() async throws {
        playlists = SpyPlaylistRepository()
        validator = StubValidator()
        localFiles = StubLocalFiles()
        sync = SpySync()
    }

    private func makeViewModel(withFileImport: Bool = true) -> AddPlaylistViewModel {
        AddPlaylistViewModel(
            dependencies: OnboardingDependencies(
                playlists: playlists,
                validator: validator,
                sync: sync,
                localFiles: withFileImport ? localFiles : nil
            ),
            makeID: { "p1" },
            now: { Date(timeIntervalSince1970: 0) },
            completionDelayNanoseconds: 0
        )
    }

    // MARK: - Gönderilebilirlik

    func test_canSubmit_requiresMandatoryFieldsPerSourceKind() {
        let viewModel = makeViewModel()

        viewModel.sourceKind = .xtream
        XCTAssertFalse(viewModel.canSubmit)
        viewModel.host = "panel.example.com"
        viewModel.username = "u"
        XCTAssertFalse(viewModel.canSubmit, "Parola olmadan gönderilememeli")
        viewModel.password = "p"
        XCTAssertTrue(viewModel.canSubmit)

        viewModel.sourceKind = .m3u
        XCTAssertFalse(viewModel.canSubmit, "M3U için bağlantı gerekli")
        viewModel.m3uURL = "http://example.com/l.m3u"
        XCTAssertTrue(viewModel.canSubmit)
    }

    /// ⚠️ Dört haneli girişin gizlice bir bayi koduna dönüşmesi kaldırıldı.
    /// App Review bu davranışı "gizlenmiş özellik" sayıp uygulamayı
    /// reddetti (guideline 5.6): kullanıcı adres yazan bir alanın aslında
    /// belgelenmemiş başka sunuculara yönlendirebildiğini bilemiyordu.
    /// Artık sunucu adresi **her zaman** yazıldığı gibi değerlendirilir;
    /// "8811" geçerli bir adres değildir ve normal geçersiz-adres hatasını
    /// alır — `test_invalidHost_showsErrorWithoutTouchingNetwork` ile aynı yol.
    func test_fourDigitHostIsNotSpecialCased() async {
        let viewModel = makeViewModel()
        viewModel.host = "8811"
        viewModel.username = "u"
        viewModel.password = "p"

        await viewModel.submit()

        XCTAssertNotNil(viewModel.errorMessage)
        XCTAssertEqual(validator.callCount, 0, "Geçersiz adresle sunucuya gidilmemeli")
        XCTAssertEqual(playlists.addedPlaylists.count, 0)
        XCTAssertEqual(viewModel.step, .form)
    }

    func test_longDNSConnectsDirectly() async {
        let viewModel = makeViewModel()
        viewModel.host = "http://xyz.example.com:8080//"
        viewModel.username = "u"
        viewModel.password = "p"

        await viewModel.submit()

        XCTAssertEqual(validator.receivedHosts, ["xyz.example.com"])
        XCTAssertEqual(playlists.addedPlaylists.count, 1)
        XCTAssertEqual(viewModel.step, .done)
    }

    // MARK: - Form doğrulaması ağa çıkmadan

    func test_invalidHost_showsErrorWithoutTouchingNetwork() async {
        let viewModel = makeViewModel()
        viewModel.sourceKind = .xtream
        viewModel.host = "gecersiz"
        viewModel.username = "u"
        viewModel.password = "p"

        await viewModel.submit()

        XCTAssertNotNil(viewModel.errorMessage)
        XCTAssertEqual(validator.callCount, 0, "Form hatalıyken sunucuya gidilmemeli")
        XCTAssertEqual(playlists.addedPlaylists.count, 0)
        XCTAssertEqual(viewModel.step, .form)
    }

    // MARK: - Kaydetmeden önce doğrulama

    func test_validationFailure_doesNotSavePlaylist() async {
        // ⚠️ EN KRİTİK DAVRANIŞ: hatalı bilgiyle kaynak kaydedilmemeli,
        // yoksa kullanıcı onu silmek zorunda kalır.
        validator.result = .failure(AppError.unauthorized)

        let viewModel = makeViewModel()
        viewModel.sourceKind = .xtream
        viewModel.host = "panel.example.com"
        viewModel.username = "u"
        viewModel.password = "yanlis"

        await viewModel.submit()

        XCTAssertEqual(validator.callCount, 1)
        XCTAssertTrue(playlists.addedPlaylists.isEmpty, "Doğrulama başarısızken kayıt olmamalı")
        XCTAssertEqual(viewModel.step, .form, "Kullanıcı forma dönüp düzeltebilmeli")
        XCTAssertNotNil(viewModel.errorMessage)
    }

    func test_validationReceivesPasswordButPlaylistDoesNot() async {
        let viewModel = makeViewModel()
        viewModel.sourceKind = .xtream
        viewModel.host = "panel.example.com"
        viewModel.username = "kullanici"
        viewModel.password = "gizli123"

        await viewModel.submit()

        // Parola doğrulamaya gitmeli...
        XCTAssertEqual(validator.receivedPassword, "gizli123")
        // ...ama entity'de bulunmamalı.
        let saved = try? XCTUnwrap(playlists.addedPlaylists.first)
        XCTAssertFalse(String(describing: saved).contains("gizli123"))
        // Depoya ayrı parametre olarak verilmeli (Keychain'e yazılmak üzere).
        XCTAssertEqual(playlists.addedPasswords.first, "gizli123")
    }

    // MARK: - Başarılı akış

    func test_successfulFlow_savesActivatesAndSyncs() async {
        let viewModel = makeViewModel()
        viewModel.sourceKind = .m3u
        viewModel.m3uURL = "http://liste.example.com/p.m3u"

        await viewModel.submit()

        XCTAssertEqual(playlists.addedPlaylists.count, 1)
        XCTAssertEqual(playlists.activatedIDs, ["p1"], "Yeni kaynak etkinleştirilmeli")
        XCTAssertEqual(sync.syncedIDs, ["p1"], "İlk senkronizasyon başlatılmalı")
        XCTAssertEqual(viewModel.step, .done)
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertEqual(
            viewModel.syncCounts,
            SyncContentCounts(channels: 24, movies: 12, series: 3)
        )
    }

    func test_syncFailure_stillCompletesButWarns() async {
        // Kaynak kaydedildi ama içerik çekilemedi. Kullanıcı ana ekrana
        // geçebilmeli; yenileme sonra tekrar denenir.
        sync.error = AppError.network(reason: "kopuk")

        let viewModel = makeViewModel()
        viewModel.sourceKind = .m3u
        viewModel.m3uURL = "http://liste.example.com/p.m3u"

        await viewModel.submit()

        XCTAssertEqual(playlists.addedPlaylists.count, 1, "Kaynak kaydedilmiş olmalı")
        XCTAssertEqual(viewModel.step, .done)
        XCTAssertNotNil(viewModel.errorMessage, "Kullanıcı sorunu bilmeli")
    }

    func test_validatedSubscriptionIsStoredEvenWhenInitialSyncFails() async {
        let deadline = Date(timeIntervalSince1970: 2_000_000_000)
        validator.result = .success(ProviderAccount(
            username: "u", expiresAt: deadline, isTrial: false,
            maxConnections: 1, activeConnections: 0, subscriptionStatus: .active
        ))
        sync.error = AppError.network(reason: "offline")
        let model = makeViewModel()
        model.sourceKind = .xtream
        model.host = "https://example.com"
        model.username = "u"
        model.password = "p"

        await model.submit()

        XCTAssertEqual(playlists.addedPlaylists.first?.expiresAt, deadline)
        XCTAssertEqual(playlists.addedPlaylists.first?.subscriptionStatus, .active)
        XCTAssertEqual(model.step, .done)
        XCTAssertNotNil(model.errorMessage)
    }

    func test_expiredSubscriptionIsNotStoredOrActivated() async {
        validator.result = .failure(AppError.subscriptionUnavailable(
            SubscriptionAccessBlock(status: .expired, expiresAt: Date(timeIntervalSince1970: 0))
        ))
        let model = makeViewModel()
        model.sourceKind = .xtream
        model.host = "https://example.com"
        model.username = "u"
        model.password = "p"

        await model.submit()

        XCTAssertTrue(playlists.addedPlaylists.isEmpty)
        XCTAssertTrue(playlists.activatedIDs.isEmpty)
        XCTAssertTrue(sync.syncedIDs.isEmpty)
        XCTAssertEqual(model.step, .form)
        XCTAssertNotNil(model.errorMessage)
    }

    func test_convertedM3USubscriptionDenialCannotFallBackToAnUnrestrictedPlaylist() async {
        validator.queuedResults = [
            .failure(AppError.subscriptionUnavailable(
                SubscriptionAccessBlock(status: .expired, expiresAt: Date(timeIntervalSince1970: 0))
            )),
            .success(validator.successAccount)
        ]
        let model = makeViewModel()
        model.sourceKind = .m3u
        model.m3uURL = "https://example.com/get.php?username=u&password=p&type=m3u_plus"

        await model.submit()

        XCTAssertEqual(validator.callCount, 1, "Known subscription denial must not retry as plain M3U")
        XCTAssertTrue(playlists.addedPlaylists.isEmpty)
        XCTAssertTrue(playlists.activatedIDs.isEmpty)
        XCTAssertTrue(sync.syncedIDs.isEmpty)
        XCTAssertEqual(model.step, .form)
        XCTAssertNotNil(model.errorMessage)
    }

    // MARK: - Dosyalar uygulamasından M3U

    func test_fileOption_isOfferedOnlyWhenImporterIsAvailable() {
        XCTAssertEqual(makeViewModel().availableSourceKinds, [.xtream, .m3u, .file])
        XCTAssertEqual(makeViewModel(withFileImport: false).availableSourceKinds, [.xtream, .m3u])
    }

    func test_fileSource_requiresASelectedFile() {
        let viewModel = makeViewModel()
        viewModel.sourceKind = .file
        XCTAssertFalse(viewModel.canSubmit)

        viewModel.selectFile(URL(fileURLWithPath: "/tmp/Ev Listesi.m3u"))

        XCTAssertTrue(viewModel.canSubmit)
        XCTAssertEqual(viewModel.selectedFileName, "Ev Listesi.m3u")
        XCTAssertEqual(viewModel.name, "Ev Listesi", "Boş ad dosya adından doldurulmalı")
    }

    func test_fileSource_importsValidatesAndSavesLocalPlaylist() async {
        let viewModel = makeViewModel()
        viewModel.sourceKind = .file
        viewModel.selectFile(URL(fileURLWithPath: "/tmp/liste.m3u8"))

        await viewModel.submit()

        XCTAssertEqual(localFiles.importedSources.map(\.lastPathComponent), ["liste.m3u8"])
        XCTAssertEqual(validator.callCount, 1, "Kopyalanan dosya kaydetmeden önce okunabilmeli")
        XCTAssertEqual(playlists.addedPlaylists.first?.kind, .m3uLocalFile(fileName: "imported-1.m3u"))
        XCTAssertNil(playlists.addedPasswords.first ?? nil, "Yerel liste parola taşımaz")
        XCTAssertEqual(playlists.activatedIDs, ["p1"])
        XCTAssertEqual(sync.syncedIDs, ["p1"])
        XCTAssertTrue(localFiles.removedNames.isEmpty)
        XCTAssertEqual(viewModel.step, .done)
    }

    func test_unreadableFile_isDiscardedAndNotSaved() async {
        validator.result = .failure(AppError.invalidResponse(reason: "M3U değil"))
        let viewModel = makeViewModel()
        viewModel.sourceKind = .file
        viewModel.selectFile(URL(fileURLWithPath: "/tmp/not-a-playlist.txt"))

        await viewModel.submit()

        XCTAssertTrue(playlists.addedPlaylists.isEmpty)
        XCTAssertEqual(localFiles.removedNames, ["imported-1.m3u"], "Reddedilen kopya uygulamada kalmamalı")
        XCTAssertEqual(viewModel.step, .form)
        XCTAssertNotNil(viewModel.errorMessage)
    }

    func test_failedFileCopy_showsErrorWithoutValidation() async {
        localFiles.importError = AppError.storage(reason: "izin yok")
        let viewModel = makeViewModel()
        viewModel.sourceKind = .file
        viewModel.selectFile(URL(fileURLWithPath: "/tmp/liste.m3u"))

        await viewModel.submit()

        XCTAssertEqual(validator.callCount, 0)
        XCTAssertTrue(playlists.addedPlaylists.isEmpty)
        XCTAssertEqual(viewModel.step, .form)
        XCTAssertNotNil(viewModel.errorMessage)
    }

    // MARK: - Ad üretimi

    func test_emptyName_fallsBackToHost() async {
        let viewModel = makeViewModel()
        viewModel.sourceKind = .m3u
        viewModel.m3uURL = "http://liste.example.com/p.m3u"
        viewModel.name = ""

        await viewModel.submit()

        XCTAssertEqual(playlists.addedPlaylists.first?.name, "liste.example.com")
    }
}

// MARK: - Sahte bağımlılıklar

@MainActor
private final class SpyPlaylistRepository: PlaylistRepository {

    nonisolated(unsafe) var addedPlaylists: [Playlist] = []
    nonisolated(unsafe) var addedPasswords: [String?] = []
    nonisolated(unsafe) var activatedIDs: [Playlist.ID] = []

    nonisolated func all() async throws -> [Playlist] { addedPlaylists }
    nonisolated func playlist(id: Playlist.ID) async throws -> Playlist? {
        addedPlaylists.first { $0.id == id }
    }
    nonisolated func activePlaylist() async throws -> Playlist? { nil }

    nonisolated func add(_ playlist: Playlist, password: String?) async throws {
        addedPlaylists.append(playlist)
        addedPasswords.append(password)
    }

    nonisolated func update(_ playlist: Playlist) async throws {}

    nonisolated func setActive(id: Playlist.ID) async throws {
        activatedIDs.append(id)
    }

    nonisolated func delete(id: Playlist.ID) async throws {}
}

private final class StubValidator: PlaylistValidating, @unchecked Sendable {

    let successAccount =
        ProviderAccount(
            username: "u", expiresAt: nil, isTrial: false,
            maxConnections: 1, activeConnections: 0
        )
    lazy var result: Result<ProviderAccount, Error> = .success(successAccount)
    var queuedResults: [Result<ProviderAccount, Error>] = []
    private(set) var callCount = 0
    private(set) var receivedPassword: String?
    private(set) var receivedHosts: [String] = []

    func validate(_ playlist: Playlist, password: String?) async throws -> ProviderAccount {
        callCount += 1
        receivedPassword = password
        if case .xtream(let host, _) = playlist.kind {
            receivedHosts.append(host.host ?? host.absoluteString)
        }
        if !queuedResults.isEmpty {
            return try queuedResults.removeFirst().get()
        }
        return try result.get()
    }
}

private final class StubLocalFiles: LocalPlaylistImporting, @unchecked Sendable {

    var importError: Error?
    private(set) var importedSources: [URL] = []
    private(set) var removedNames: [String] = []

    func importPlaylist(from source: URL) async throws -> String {
        importedSources.append(source)
        if let importError { throw importError }
        return "imported-\(importedSources.count).m3u"
    }

    func removeImportedPlaylist(named fileName: String) async {
        removedNames.append(fileName)
    }
}

private final class SpySync: ContentSyncing, @unchecked Sendable {

    var error: Error?
    private(set) var syncedIDs: [Playlist.ID] = []

    func sync(playlistID: Playlist.ID) async throws {
        syncedIDs.append(playlistID)
        try await Task.sleep(nanoseconds: 20_000_000)
        if let error { throw error }
    }

    func syncEPG(playlistID: Playlist.ID) async throws {}

    func observeProgress(playlistID: Playlist.ID) -> AsyncStream<SyncStage> {
        AsyncStream { continuation in
            let counts = SyncContentCounts(channels: 24, movies: 12, series: 3)
            continuation.yield(.fetchingChannels(done: 24, total: 24))
            continuation.yield(.fetchingMovies(done: 12, total: 12))
            continuation.yield(.fetchingSeries(done: 3, total: 3))
            continuation.yield(.finished(at: Date(), counts: counts))
            continuation.finish()
        }
    }
}
