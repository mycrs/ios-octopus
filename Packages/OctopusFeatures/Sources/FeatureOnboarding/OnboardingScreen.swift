import SwiftUI
import OctopusDomain
import OctopusDesignSystem
import OctopusNavigation

/// Bu feature'ın ihtiyaç duyduğu her şey.
///
/// ⚠️ KALIP: Her feature bağımlılıklarını **protokol** olarak burada beyan eder.
/// Somut tipleri (`XtreamContentProvider`, `GRDBPlaylistRepository`…) görmez.
/// Bağlama işi yalnızca `AppContainer`'da yapılır.
public struct OnboardingDependencies {
    public let playlists: PlaylistRepository
    /// Kaynağı **kaydetmeden önce** doğrular — hatalı bilgiyle kayıt oluşmasın.
    public let validator: PlaylistValidating
    public let sync: ContentSyncing
    /// Kaynağı etkinleştirir.
    public let activatePlaylist: @MainActor (Playlist.ID) async throws -> Void
    /// Dosyalar'dan seçilen M3U'yu uygulamanın kendi alanına kopyalar.
    /// `nil` ise dosya seçeneği formda gösterilmez.
    public let localFiles: LocalPlaylistImporting?
    /// Açık örnek içeriği ayrı bir kaynağa kurar ve etkinleştirir.
    public let installSampleLibrary: (@MainActor () async throws -> Void)?

    public init(
        playlists: PlaylistRepository,
        validator: PlaylistValidating,
        sync: ContentSyncing,
        activatePlaylist: (@MainActor (Playlist.ID) async throws -> Void)? = nil,
        localFiles: LocalPlaylistImporting? = nil,
        installSampleLibrary: (@MainActor () async throws -> Void)? = nil
    ) {
        self.playlists = playlists
        self.validator = validator
        self.sync = sync
        self.activatePlaylist = activatePlaylist ?? { id in
            try await playlists.setActive(id: id)
        }
        self.localFiles = localFiles
        self.installSampleLibrary = installSampleLibrary
    }
}

/// Kaynak ekleme akışının giriş noktası.
///
/// İlk açılışta karşılama gösterilir; kullanıcı başlayınca forma geçilir.
public struct OnboardingScreen: View {

    private let dependencies: OnboardingDependencies
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var theme: ThemeController
    @State private var showsForm = false
    @State private var showsSampleLibrary = false

    public init(dependencies: OnboardingDependencies) {
        self.dependencies = dependencies
#if DEBUG
        _showsForm = State(initialValue: OnboardingDebugLaunch.opensForm)
#endif
    }

    public var body: some View {
        ZStack {
            // ⚠️ `ignoresSafeArea()` şart: yalnızca `.background(...)` verilirse
            // renk güvenli alanla sınırlı kalır ve durum çubuğu ile ana ekran
            // göstergesi bölgesi sistem siyahında görünür — ekran ortada
            // "kutu içinde" duruyormuş gibi olur.
            Theme.Palette.background.ignoresSafeArea()

            if showsForm {
                AddPlaylistView(dependencies: dependencies) {
                    // Kaynak eklendi ve senkronize oldu; ana ekrana geç.
                    router.needsOnboarding = false
                }
            } else {
                welcome
            }
        }
        .sheet(isPresented: $showsSampleLibrary) {
            if let install = dependencies.installSampleLibrary {
                NavigationStack {
                    SampleLibraryOnboardingScreen(install: install) {
                        showsSampleLibrary = false
                        router.needsOnboarding = false
                    }
                }
            }
        }
    }

    private var welcome: some View {
        ZStack {
            OnboardingBackgroundGlow(opacity: 0.22, center: .top, endRadius: 420)

            GeometryReader { proxy in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: Theme.Spacing.xl) {
                        Spacer(minLength: 0)
                            .frame(maxHeight: 72)

                        OnboardingWelcomeBrand()
                        OnboardingCapabilities()
                        OnboardingContentDisclaimer()
                        AppPolicyLinks()

                        Spacer(minLength: Theme.Spacing.xl)
                    }
                    .padding(Theme.Spacing.xl)
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: proxy.size.height)
                }
            }
        }
        .safeAreaInset(edge: .bottom) { welcomeActions }
    }

    private var welcomeActions: some View {
        VStack(spacing: Theme.Spacing.sm) {
            startButton
            if dependencies.installSampleLibrary != nil {
                Button {
                    showsSampleLibrary = true
                } label: {
                    Label("Örnek kütüphaneyi keşfet", systemImage: "books.vertical")
                        .font(Theme.Typography.rowSubtitle)
                        .frame(maxWidth: .infinity, minHeight: 48)
                }
                .tint(theme.accent)
                .accessibilityIdentifier("sample-library.open")
            }
        }
        .padding(Theme.Spacing.lg)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        .background(Theme.Palette.background.opacity(0.96))
    }

    private var startButton: some View {
        OnboardingSubmitButton(title: "Kuruluma başla", isEnabled: true) {
            showsForm = true
        }
    }
}
