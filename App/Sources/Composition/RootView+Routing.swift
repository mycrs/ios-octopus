import SwiftUI
import OctopusDomain
import OctopusDesignSystem
import OctopusNavigation
import FeatureOnboarding
import FeatureHome
import FeatureLive
import FeatureVOD
import FeatureSeries
import FeatureSearch
import FeatureFavorites
import FeaturePlayer
import FeatureSettings

// MARK: - Route → Ekran eşlemesi
//
// Feature'lar birbirini import edemediği için bu eşleme burada yapılır.
// Yeni bir ekran eklemek = `AppRoute`'a bir case + buraya bir satır.

extension RootView {

    @ViewBuilder
    func destination(for route: AppRoute) -> some View {
        switch route {
        case .channels:
            LiveScreen(dependencies: container.makeLiveDependencies())
        case .channelGuide(let id):
            ChannelGuideView(
                channelID: id,
                dependencies: container.makeLiveDependencies()
            )
        case .movieDetail(let id):
            MovieDetailView(
                movieID: id,
                dependencies: container.makeVODDependencies()
            )
        case .categoryList:
            MoviesScreen(dependencies: container.makeVODDependencies())
        case .seriesDetail(let id):
            SeriesDetailView(
                seriesID: id,
                dependencies: container.makeSeriesDependencies()
            )
        case .seasonEpisodes(let seriesID, _):
            // Sezon seçimi detay ekranının içinde yapılır; doğrudan sezona
            // gelen bir bağlantı da diziyi açar.
            SeriesDetailView(
                seriesID: seriesID,
                dependencies: container.makeSeriesDependencies()
            )
        case .playlistManager:
            PlaylistManagerView(dependencies: container.makeSettingsDependencies())
        case .search:
            SearchScreen(dependencies: container.makeSearchDependencies())
        case .about:
            SettingsScreen(dependencies: container.makeSettingsDependencies())
        }
    }

    /// Sistem "Octopus ile Aç" ile bir M3U dosyası verdi.
    ///
    /// Dosya formda seçili gelir; kullanıcı adı ve içe aktarmayı kendisi
    /// onaylar. Kendiliğinden kaynak eklenmez.
    func handleOpenURL(_ url: URL) {
        guard url.isFileURL else { return }
        router.present(.importPlaylistFile(url))
    }

    @ViewBuilder
    func sheetContent(for sheet: AppSheet) -> some View {
        switch sheet {
        case .addPlaylist, .editPlaylist, .importPlaylistFile:
            // Kaynak yönetiminden de onboarding'den de aynı form açılır.
            NavigationStack {
                AddPlaylistView(
                    dependencies: container.makeOnboardingDependencies(),
                    initialFile: sheet.importedFileURL
                ) {
                    router.dismissSheet()
                }
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Vazgeç") { router.dismissSheet() }
                            .tint(container.themeController.accent)
                    }
                }
            }
        case .trackSelection, .parentalLock:
            SettingsScreen(dependencies: container.makeSettingsDependencies())
        case .playlistManager:
            NavigationStack {
                PlaylistManagerView(dependencies: container.makeSettingsDependencies())
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Kapat") { router.dismissSheet() }
                        }
                    }
            }
        }
    }
}

private extension AppSheet {
    var importedFileURL: URL? {
        if case .importPlaylistFile(let url) = self { return url }
        return nil
    }
}
