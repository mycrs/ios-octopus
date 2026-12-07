import Foundation
import OctopusCore
import OctopusDomain
import OctopusData
import OctopusDesignSystem   // ThemeController
import OctopusNavigation
import OctopusPlayback
import OctopusPlaybackVLC
import FeatureOnboarding
import FeatureHome
import FeatureLive
import FeatureVOD
import FeatureSeries
import FeatureSearch
import FeatureFavorites
import FeaturePlayer
import FeatureSettings

/// 🔌 COMPOSITION ROOT — somut tiplerin birleştiği **tek** yer.
///
/// Uygulamanın tamamında `XtreamContentProvider`, `GRDBChannelRepository` gibi
/// somut sınıfların adı yalnızca bu dosyada geçer. Feature'lar protokol görür.
///
/// Bu dosya büyüdüğünde bile sadece `let x = XImpl(...)` satırları çoğalır —
/// mantık barındırmaz. `OctopusApp.swift` bu sayede 40 satırda kalır.
@MainActor
final class AppContainer: ObservableObject {

    // MARK: - Gezinme

    let router = AppRouter()

    // MARK: - Altyapı

    private let secrets: SecretStore

    // MARK: - Depolar (hepsi PROTOKOL tipinde — somut tip dışarı sızmaz)

    private let playlists: PlaylistRepository
    private let channels: ChannelRepository
    private let vod: VODRepository
    private let series: SeriesRepository
    private let epg: EPGRepository
    private let favorites: FavoritesRepository
    private let progress: PlaybackProgressRepository
    private let history: WatchHistoryRepository
    private let streams: StreamResolving
    private let sync: ContentSyncing
    private let validator: PlaylistValidating
    private let sourceHealth: SourceHealthReading?
    /// Dosyalar uygulamasından içe aktarılan M3U kopyaları.
    private let localPlaylistFiles: LocalPlaylistImporting
    /// Ebeveyn kilidi depolamadan bağımsız çalışır (Keychain).
    private let parental: ParentalControlling
    /// Kullanıcının bir listeye koyduğu PIN; +18 kilidinden ayrı erişim kapısı.
    private let playlistAccess: PlaylistAccessControlling

    /// Yalnızca CI ekran görüntüsü tohumlaması için saklanır.
    /// Depolar protokol arkasında; bu referans onların yerine geçmez.
    private let seedableDatabase: AppDatabase?

    // MARK: - Oynatma

    private let engineResolver: PlaybackEngineResolver

    /// Açılışta kalıcı depolama kurulamadıysa doldurulur.
    /// Uygulama çalışmaya devam eder ama veriler kalıcı olmaz.
    @Published private(set) var startupFailure: AppError?

    /// Kullanıcının seçtiği vurgu rengi.
    let themeController = ThemeController()

    /// Uygulama dili: cihaz tercihi veya Ayarlar'daki açık kullanıcı seçimi.
    let languageController = LanguageController()

    /// İçerik erişimi değiştiğinde sekme köklerini yeniden kurar. Böylece
    /// daha önce yüklenmiş listelerde korumalı bir kart görünür kalmaz.
    @Published private(set) var contentProtectionRevision = 0
    @Published private(set) var isActivePlaylistLocked = false
    @Published private(set) var isResolvingPlaylistAccess = true
    @Published private(set) var activePlaylistName: String?
    @Published private(set) var subscriptionState = PlaylistSubscriptionMonitor.State()
    private lazy var subscriptionMonitor = PlaylistSubscriptionMonitor(
        playlists: playlists, validator: validator,
        password: { [secrets] playlist in try secrets.read(for: playlist.credentialKey) },
        onChange: { [weak self] state in self?.subscriptionDidChange(state) }
    )
    private var activePlaylistID: Playlist.ID?
    private var playlistTransitionGeneration = 0
    private var playlistActivationGeneration = 0
    private var activeAccessGeneration = 0

    /// Oynatma tercihleri — hem Ayarlar ekranı düzenler, hem motorlar okur.
    /// Tek örnek olmalı: iki kopya olsaydı ayarı değiştirmek oynatıcıya
    /// ulaşmazdı (`ThemeController` ile aynı gerekçe).
    let playbackPreferences = PlaybackPreferences()

    /// Mini oynatıcı ve tam ekran oynatıcının **paylaştığı** denetleyici.
    /// `init` sonunda kurulur; motor zinciri hazır olmadan üretilemez.
    let playbackController: PlayerController

    func contentProtectionDidChange() {
        contentProtectionRevision &+= 1
        router.clearOpenScreens()
    }

    func refreshSubscription(force: Bool = false) async {
        await subscriptionMonitor.refresh(force: force)
    }

    private func subscriptionDidChange(_ state: PlaylistSubscriptionMonitor.State) {
        let previous = subscriptionState
        subscriptionState = state
        guard state.block != nil else { return }
        if let session = playbackController.session {
            playbackController.stop(ifCurrent: session)
        }
        if previous.block != state.block || previous.playlistID != state.playlistID {
            router.clearOpenScreens()
        }
    }

    /// Uygulama görünürlüğünü kaybedince geçici erişim sona erer.
    func lockProtectedContent() async {
        await parental.lock()
        await playlistAccess.lockAll()
        await refreshActivePlaylistAccess()
        if isActivePlaylistLocked {
            // Korumalı liste arka planda PiP veya açık detay üzerinden görünür kalmamalı.
            router.clearOpenScreens()
        }
        // Tam ekran oynatıcı dışarıdaki PiP oturumunu yönetir; burada onu
        // koşulsuz kapatmak normal içerikte PiP'i bozardı. Sekme kökleri
        // yeniden kurulur, oynatıcı da kendi kaynağını ayrıca doğrular.
        contentProtectionRevision &+= 1
    }

    // MARK: - Kurulum

    /// - Parameter database: Testler için enjekte edilir. `nil` ise
    ///   diskteki kalıcı veritabanı açılır.
    init(database: AppDatabase? = nil, playlistAccessOverride: PlaylistAccessControlling? = nil) {
        // Görsel boru hattı depolardan önce kurulur: ilk ekran açılmadan
        // hazır olmalı, sonradan değiştirmek yarım kalan indirmeleri iptal eder.
        ImageLoading.configure()

        let secretStore = KeychainSecretStore()
        secrets = secretStore
        let localFiles = LocalPlaylistFileStore()
        localPlaylistFiles = localFiles
        parental = KeychainParentalControl(secrets: secretStore)
        playlistAccess = playlistAccessOverride ?? KeychainPlaylistAccessControl(secrets: secretStore)

        let openedDatabase = database ?? Self.openDatabase()
        seedableDatabase = openedDatabase

        if let database = openedDatabase {
            let playlistRepository = GRDBPlaylistRepository(
                database: database,
                secrets: secretStore,
                localFiles: localFiles
            )
            let progressRepository = GRDBPlaybackProgressRepository(database: database)

            // Kaynak türü dallanması yalnızca bu fabrikada olur.
            // Dizi deposu ağaç yüklemek için buna ihtiyaç duyduğundan
            // depolardan önce kurulur.
            // Kullanıcının girdiği kaynak adresine doğrudan bağlanılır;
            // uygulamanın kendi sunucusu araya girmez, adres değiştirilmez.
            let providerFactory = DefaultContentProviderFactory(
                httpClient: URLSessionHTTPClient(),
                secrets: secretStore
            )

            playlists = playlistRepository
            sourceHealth = GRDBSourceHealthReader(database: database)
            channels = GRDBChannelRepository(database: database)
            vod = GRDBVODRepository(
                database: database,
                detailLoader: ProviderMovieDetailLoader(
                    playlists: playlistRepository,
                    providerFactory: providerFactory
                )
            )
            series = GRDBSeriesRepository(
                database: database,
                // Sezon/bölüm ağacı ayrı bir istektir; depo yerel veriden
                // sorumlu, bu yükleyici uzak veriden.
                detailLoader: ProviderSeriesDetailLoader(
                    playlists: playlistRepository,
                    providerFactory: providerFactory
                )
            )
            epg = GRDBEPGRepository(database: database)
            favorites = GRDBFavoritesRepository(database: database)
            progress = progressRepository
            history = GRDBWatchHistoryRepository(database: database)
            streams = ProviderStreamResolver(
                playlists: playlistRepository,
                providerFactory: providerFactory,
                progress: progressRepository
            )
            sync = ContentSyncService(
                playlists: playlistRepository,
                providerFactory: providerFactory,
                database: database
            )
            // Doğrulama fabrikadan ayrı: kullanıcının az önce yazdığı parolayla
            // çalışır, parola henüz Keychain'de değildir.
            validator = ProviderValidator()

            startupFailure = nil
        } else {
            // Depolama hiç kurulamadı (disk dolu, izin sorunu…).
            // Çökmek yerine bellek içi depolarla açılır; kullanıcı uyarılır.
            Log.app.error("Depolama kurulamadı — oturumluk belleğe düşülüyor")
            playlists = InMemoryPlaylistRepository()
            sourceHealth = nil
            channels = InMemoryChannelRepository()
            vod = InMemoryVODRepository()
            series = InMemorySeriesRepository()
            epg = InMemoryEPGRepository()
            favorites = InMemoryFavoritesRepository()
            progress = InMemoryPlaybackProgressRepository()
            history = InMemoryWatchHistoryRepository()
            // Depolama yokken senkronizasyonun yazacak yeri de yok.
            streams = ScaffoldStreamResolver()
            sync = ScaffoldContentSync()
            validator = ScaffoldValidator()
            startupFailure = .storage(reason: "Veritabanı açılamadı")
        }

        // Motor zinciri: AVPlayer her zaman var, yedek motor (VLC) bağlıysa
        // eklenir. Hiçbiri yoksa uygulama AVPlayer'la çalışmaya devam eder —
        // çökmez. Motorlar tercihleri **kendileri** okur (tampon süresi gibi
        // değerler `load()` anında geçerli olmalı, kurulum anında değil).
        let preferences = playbackPreferences
        // ⚠️ Motor sırası biçime göre — ölçümle verilmiş karar.
        //
        // Bir ara VLC ana motor yapılmıştı; her kanalı açtığı için bekleme
        // olmuyordu. Gerçek cihazda ölçünce bedeli çıktı: sıradan bir kanal
        // 49 MB yerine 117 MB, 4K kanal ~400 MB ve **PiP ile AirPlay tüm
        // katalogda kayboluyordu** — VLC ikisini de desteklemiyor.
        //
        // Karışık bir katalogda bu kötü takas: `.ts` canlı yayınlar zaten
        // `isNativelySupported == false` olduğu için beklemeden VLC'ye
        // gidiyor; AVPlayer'ı ana motor tutmak yalnızca HLS ve `.mp4`
        // içerikte fark yaratıyor ve orada sistem entegrasyonunu geri
        // veriyor. Filmler için PiP/AirPlay kaybı özellikle ağırdı.
        let audioWorker = AudioSessionWorker()
        engineResolver = PlaybackEngineResolver(
            native: {
                AVPlayerEngine(audioSession: AudioSessionController(worker: audioWorker), preferences: preferences)
            },
            fallback: Self.makeFallbackEngineFactory(preferences: preferences, audioWorker: audioWorker)
        )

        // ⚠️ Oynatma denetleyicisi **tek örnek**: mini oynatıcı (Canlı TV)
        // ile tam ekran oynatıcı aynı motoru paylaşır.
        //
        // Ayrı controller'lar kurulduğunda tam ekrana geçmek yayını
        // sıfırdan açıyordu (motor bırakılıp yeniden bağlanıyordu) ve
        // kullanıcı birkaç saniye siyah ekran görüyordu. Tek örnekle geçiş
        // yalnızca video yüzeyinin yer değiştirmesinden ibaret.
        //
        // Aynı anda iki bağlantı riski de böylece ortadan kalkıyor: IPTV
        // panelleri eşzamanlı oturumu sınırlar ve iki motor açık kalırsa
        // kullanıcı hızla `connectionLimitReached` görürdü.
        playbackController = PlayerController(
            resolver: engineResolver,
            progress: progress,
            history: history,
            preferences: playbackPreferences
        )

        Log.app.info("AppContainer hazır — yedek motor: \(Self.fallbackEngineName, privacy: .public)")
    }

    // MARK: - Yedek oynatma motoru

    /// Yedek motor fabrikası.
    ///
    /// ⚠️ Bir dönem üçüncü motor (KSPlayer/FFmpeg) da bağlıydı ve **tek
    /// satırla** seçilebiliyordu; UHD yayınlarında kütüphanenin kendi iz
    /// ayrıştırması deterministik olarak çöktüğü için kaldırıldı
    /// (bkz. `Docs/BRAIN.md`). Bırakılan ders: yeni bir motor eklemek
    /// yalnızca burayı ve yeni modülü ilgilendirir — resolver, controller
    /// ve ekranlar değişmez.
    /// Ana motor fabrikası.
    ///
    /// ⚠️ VLC bağlı değilse (modül çıkarılmışsa) AVPlayer'a düşülür —
    /// uygulama motorsuz kalmaz.
    private static func makeFallbackEngineFactory(
        preferences: PlaybackPreferences,
        audioWorker: AudioSessionWorker
    ) -> PlaybackEngineResolver.EngineFactory? {
        guard VLCEngineFactory.isAvailable else { return nil }
        return {
            VLCEngineFactory.makeEngine(
                preferences: preferences,
                audioSession: AudioSessionController(worker: audioWorker)
            )
        }
    }

    private static var fallbackEngineName: String {
        VLCEngineFactory.isAvailable ? "VLC" : "yok"
    }

    /// Kalıcı veritabanını açar; olmazsa oturumluk belleğe düşer.
    ///
    /// Depolama sorunu uygulamayı çökertmemeli — kullanıcı en azından
    /// kaynağını girip yayın izleyebilmeli.
    private static func openDatabase() -> AppDatabase? {
        do {
            return try AppDatabase.makeShared()
        } catch {
            Log.app.error("Kalıcı veritabanı açılamadı: \(String(describing: error))")
            return try? AppDatabase.makeInMemory()
        }
    }

    /// Açılışta kaynak var mı? Yoksa onboarding gösterilir.
    func bootstrap() async {
        await seedDemoDataIfRequested()

        do {
            let active = try await playlists.activePlaylist()
            activePlaylistID = active?.id
            router.needsOnboarding = (active == nil)
            await refreshActivePlaylistAccess(active: active)

            #if DEBUG
            // CI görsel denetimi: kullanıcının PIN koyduğu listenin kapısının
            // uygulama açılışında katalogdan önce durduğunu gösterir.
            if ProcessInfo.processInfo.arguments.contains("-startupPlaylistLock"),
               let active {
                try? await playlistAccess.configure(active.id, pin: "4821")
                await playlistAccess.lockAll()
                await refreshActivePlaylistAccess(active: active)
                // CODE_SIGNING_ALLOWED=NO ile çalışan CI simülatöründe Keychain
                // yazımı reddedilebilir. Görsel regresyon yine de gerçek kök
                // kapısını çizsin; üretim davranışı bu DEBUG yedeğine bağlı değil.
                isActivePlaylistLocked = true
                activePlaylistName = active.name
            }
            #endif
        } catch {
            Log.app.error("Açılış kontrolü başarısız: \(String(describing: error))")
            router.needsOnboarding = true
            isActivePlaylistLocked = false
            activePlaylistName = nil
            isResolvingPlaylistAccess = false
        }

        Task { [weak self] in await self?.refreshSubscription() }

        #if DEBUG
        // Açılışta doğrudan oynatıcıyı açar. Onboarding gösteriliyorsa
        // atlanır — oynatacak kaynak yok.
        if !router.needsOnboarding {
            if ProcessInfo.processInfo.arguments.contains("-startupSettings") {
                router.switchTab(to: .home, then: .about)
            } else if ProcessInfo.processInfo.arguments.contains("-startupSearch") {
                router.switchTab(to: .home, then: .search)
            } else if DemoCatalogSeeder.isPlayerRequested {
                // Tek parça bayrak: Xcode'un argüman listesinde boşluklu
                // satır tek argüman sayıldığı için elle kurulumda
                // `-startup.player <key>` biçimi çalışmıyordu.
                router.presentPlayer(DemoCatalogSeeder.firstChannelSource)
            } else {
                router.openStartupPlayerIfRequested()
            }
        }
        #endif
    }

    /// CI ekran görüntüsü modu: sahte katalog yazılır.
    ///
    /// Tasarım kör yapılmasın diye — kaynak eklenmemiş bir uygulamada
    /// yalnızca karşılama ekranı kare alınabiliyordu.
    private func seedDemoDataIfRequested() async {
        #if DEBUG
        guard DemoCatalogSeeder.isRequested, let database = seedableDatabase else { return }
        do {
            try await DemoCatalogSeeder.seed(into: database, secrets: secrets)
        } catch {
            Log.app.error("Demo katalog tohumlanamadı: \(String(describing: error))")
        }
        #endif
    }

    // MARK: - Feature bağımlılıkları
    //
    // Her feature yalnızca ihtiyaç duyduğunu alır. `FeatureLive`'a
    // `PlaylistRepository` verilmez — göremediği şeyi yanlışlıkla kullanamaz.

    func makeOnboardingDependencies() -> OnboardingDependencies {
        OnboardingDependencies(
            playlists: playlists,
            validator: validator,
            sync: sync,
            activatePlaylist: { [weak self] id in
                guard let self else { return }
                try await self.activateNewPlaylist(id)
            },
            localFiles: localPlaylistFiles,
            installSampleLibrary: { [weak self] in
                guard let self else { throw CancellationError() }
                try await self.installSampleLibrary()
            }
        )
    }

    func makeHomeDependencies() -> HomeDependencies {
        HomeDependencies(
            playlists: playlists,
            channels: channels,
            vod: vod,
            series: series,
            progress: progress,
            history: history,
            sync: sync,
            parental: parental
        )
    }

    func makeLiveDependencies() -> LiveDependencies {
        LiveDependencies(
            playlists: playlists,
            channels: channels,
            epg: epg,
            favorites: favorites,
            history: history,
            // Gömülü mini oynatıcı için — tam ekran oynatıcıyla **aynı**
            // resolver ve akış çözücü kullanılır ki motor seçimi ve
            // 403/kimlik davranışı iki yerde ayrışmasın.
            resolver: engineResolver,
            streams: streams,
            progress: progress,
            // Tam ekran oynatıcıyla aynı örnek — geçiş kesintisiz olsun.
            controller: playbackController,
            preferences: playbackPreferences,
            parental: parental
        )
    }

    func makeVODDependencies() -> VODDependencies {
        VODDependencies(
            playlists: playlists,
            vod: vod,
            favorites: favorites,
            progress: progress,
            parental: parental
        )
    }

    func makeSeriesDependencies() -> SeriesDependencies {
        SeriesDependencies(
            playlists: playlists,
            series: series,
            favorites: favorites,
            progress: progress,
            parental: parental
        )
    }

    func makeFavoritesDependencies() -> FavoritesDependencies {
        FavoritesDependencies(
            playlists: playlists,
            favorites: favorites,
            parental: parental
        )
    }

    func makeSearchDependencies() -> SearchDependencies {
        SearchDependencies(
            playlists: playlists,
            channels: channels,
            vod: vod,
            series: series,
            parental: parental
        )
    }

    func makePlayerDependencies() -> PlayerDependencies {
        PlayerDependencies(
            resolver: engineResolver,
            streams: streams,
            progress: progress,
            history: history,
            channels: channels,
            vod: vod,
            series: series,
            // Mini oynatıcıyla aynı örnek — bkz. LiveDependencies.
            controller: playbackController,
            epg: epg,
            preferences: playbackPreferences,
            // Zaplama listesi de süzülmeli — yoksa kilit oynatıcıdan atlatılır.
            parental: parental
        )
    }

    func makeSettingsDependencies() -> SettingsDependencies {
        SettingsDependencies(
            playlists: playlists,
            sync: sync,
            progress: progress,
            history: history,
            parental: parental,
            channels: channels,
            vod: vod,
            series: series,
            playlistAccess: playlistAccess,
            sourceHealth: sourceHealth,
            playerDiagnostics: { [weak self] in self?.playbackController.diagnosticSnapshot },
            activatePlaylist: { [weak self] id, pin in
                guard let self else { return false }
                return try await self.activatePlaylist(id, enteredPIN: pin)
            },
            removePlaylistLock: { [weak self] id in
                await self?.playlistAccess.remove(id)
            },
            notifyPlaylistChanged: { [weak self] in
                await self?.refreshAfterPlaylistChange()
            },
            notifyProtectionChanged: { [weak self] in
                self?.contentProtectionDidChange()
            },
            installSampleLibrary: { [weak self] in
                guard let self else { throw CancellationError() }
                try await self.installSampleLibrary()
            }
        )
    }

    // MARK: - Kaynak etkinleştirme ve liste PIN'i

    private func installSampleLibrary() async throws {
        let id = SampleLibraryCatalog.playlistID
        let existingPlaylist = try await playlists.playlist(id: id)
        if let existing = existingPlaylist {
            guard case .sampleLibrary = existing.kind else {
                throw AppError.invalidResponse(reason: "Örnek kitaplık hazırlanamadı")
            }
        } else {
            try await playlists.add(
                Playlist(id: id, name: languageController.localized(SampleLibraryCatalog.playlistName),
                         kind: .sampleLibrary, createdAt: Date()),
                password: nil
            )
        }
        // Kurulum başarısızsa kullanıcının aktif kaynağı değişmez.
        try await sync.sync(playlistID: id)
        try Task.checkCancellation()
        guard try await activatePlaylist(id, enteredPIN: nil) else {
            throw AppError.unauthorized
        }
    }

    func unlockActivePlaylist(with pin: String) async -> Bool {
        guard let active = try? await playlists.activePlaylist() else {
            return false
        }
        let didUnlock = await playlistAccess.unlock(active.id, with: pin)
        guard active.id == activePlaylistID else { return false }
        await refreshActivePlaylistAccess(active: active)
        return didUnlock
    }

    /// Yeni eklenen kaynağı etkinleştirir.
    ///
    /// Aynı kimlikle bırakılmış eski bir liste PIN'i yeni kaynağa taşınmaz;
    /// kullanıcı PIN'i istediğinde Ayarlar > Kaynaklar'dan kendisi koyar.
    private func activateNewPlaylist(_ id: Playlist.ID) async throws {
        playlistActivationGeneration &+= 1
        let generation = playlistActivationGeneration
        await playlistAccess.remove(id)
        do {
            guard generation == playlistActivationGeneration, !Task.isCancelled else {
                throw CancellationError()
            }
            try await playlists.setActive(id: id)
        } catch {
            if generation == playlistActivationGeneration {
                await playlistAccess.remove(id)
            }
            throw error
        }
        guard generation == playlistActivationGeneration else { return }
        await refreshAfterPlaylistChange()
    }

    private func activatePlaylist(_ id: Playlist.ID, enteredPIN: String?) async throws -> Bool {
        playlistActivationGeneration &+= 1
        let generation = playlistActivationGeneration
        if await playlistAccess.isProtected(id), !(await playlistAccess.isUnlocked(id)) {
            guard let enteredPIN,
                  await playlistAccess.unlock(id, with: enteredPIN)
            else { return false }
        }
        guard generation == playlistActivationGeneration, !Task.isCancelled else {
            throw CancellationError()
        }
        try await playlists.setActive(id: id)
        guard generation == playlistActivationGeneration else { return true }
        await refreshAfterPlaylistChange()
        return true
    }

    private func refreshAfterPlaylistChange() async {
        playlistTransitionGeneration &+= 1
        let generation = playlistTransitionGeneration
        let active: Playlist?
        do {
            active = try await playlists.activePlaylist()
        } catch {
            Log.app.error("Etkin kaynak yeniden okunamadı")
            return
        }
        guard generation == playlistTransitionGeneration else { return }
        let previousID = activePlaylistID
        if previousID != active?.id {
            activePlaylistID = active?.id
            isResolvingPlaylistAccess = active != nil
            activePlaylistName = active?.name
            router.needsOnboarding = active == nil
            // Yenileme neslini await'ten önce yayımla: aynı kaynağa ait ikinci
            // bildirim ilkini iptal etse bile ekranlar eski bağlamda kalmasın.
            router.resetAfterPlaylistChange()
            contentProtectionRevision &+= 1
            // finish motoru bekleyen ilerleme yazımından önce bırakır.
            await playbackController.finish()
            // A→B→C'de A işi de bırakılır; A→B→A'da yeniden seçilmiş A
            // kaynağının güncel işi eski geçiş tarafından iptal edilmez.
            if let previousID, previousID != activePlaylistID {
                await sync.cancel(playlistID: previousID)
            }
            guard generation == playlistTransitionGeneration else { return }
        }
        guard generation == playlistTransitionGeneration else { return }
        router.needsOnboarding = active == nil
        await refreshActivePlaylistAccess(active: active)
    }

    private func refreshActivePlaylistAccess(active supplied: Playlist? = nil) async {
        activeAccessGeneration &+= 1
        let generation = activeAccessGeneration
        let active: Playlist?
        if let supplied {
            active = supplied
        } else {
            active = try? await playlists.activePlaylist()
        }
        guard generation == activeAccessGeneration, active?.id == activePlaylistID else { return }
        subscriptionMonitor.select(active)
        guard let active else {
            activePlaylistName = nil
            isActivePlaylistLocked = false
            isResolvingPlaylistAccess = false
            return
        }
        let isProtected = await playlistAccess.isProtected(active.id)
        let isUnlocked = await playlistAccess.isUnlocked(active.id)
        guard generation == activeAccessGeneration, active.id == activePlaylistID else { return }
        activePlaylistName = active.name
        isActivePlaylistLocked = isProtected && !isUnlocked
        isResolvingPlaylistAccess = false
    }
}
