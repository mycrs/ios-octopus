import SwiftUI
import OctopusDomain
import OctopusDesignSystem
import OctopusNavigation

/// Kayıtlı kaynakların yönetimi.
public struct PlaylistManagerView: View {

    @StateObject private var viewModel: PlaylistManagerViewModel
    @EnvironmentObject private var router: AppRouter
    @State private var pendingDeletion: PlaylistManagerViewModel.Row?
    @State private var playlistPIN = ""
    @State private var pinSheet: PlaylistPINSheet.Mode?

    public init(dependencies: SettingsDependencies) {
        _viewModel = StateObject(wrappedValue: PlaylistManagerViewModel(dependencies: dependencies))
    }

    public var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()
            content
        }
        .navigationTitle("Kaynaklar")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    router.present(.addPlaylist)
                } label: {
                    Image(systemName: "plus")
                }
                .tint(Theme.Palette.accent)
            }
        }
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
        .confirmationDialog(
            "Bu kaynak silinsin mi?",
            isPresented: .init(
                get: { pendingDeletion != nil },
                set: { if !$0 { pendingDeletion = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Sil", role: .destructive) {
                if let row = pendingDeletion {
                    Task { await viewModel.delete(row.id) }
                }
                pendingDeletion = nil
            }
            Button("Vazgeç", role: .cancel) { pendingDeletion = nil }
        } message: {
            Text("Kanallar ve filmler silinir. Favorilerin ve izleme geçmişin korunur.")
        }
        .alert("Liste kilitli", isPresented: .init(
            get: { viewModel.pendingUnlockID != nil },
            set: {
                if !$0 {
                    playlistPIN = ""
                    viewModel.cancelUnlock()
                }
            }
        )) {
            SecureField("4 haneli PIN", text: $playlistPIN)
                .keyboardType(.numberPad)
            Button("Aç") {
                guard let id = viewModel.pendingUnlockID else { return }
                let pin = playlistPIN
                playlistPIN = ""
                Task { await viewModel.activate(id, pin: pin) }
            }
            Button("Vazgeç", role: .cancel) {
                playlistPIN = ""
                viewModel.cancelUnlock()
            }
        } message: {
            Text("Bu kaynağı kullanmak için belirlenen PIN'i girin.")
        }
        .sheet(item: $pinSheet) { mode in
            PlaylistPINSheet(mode: mode, viewModel: viewModel)
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading {
            LoadingStateView(message: "Kaynaklar yükleniyor")
        } else if viewModel.rows.isEmpty {
            EmptyStateView(
                icon: "antenna.radiowaves.left.and.right",
                title: "Kaynak yok",
                message: "Xtream hesabını, M3U bağlantını veya M3U dosyanı ekleyerek başla.",
                actionTitle: "Kaynak ekle",
                action: { router.present(.addPlaylist) }
            )
        } else {
            list
        }
    }

    private var list: some View {
        ScrollView {
            LazyVStack(spacing: Theme.Spacing.md) {
                if let errorMessage = viewModel.errorMessage {
                    InlineMessageView(text: errorMessage, kind: .error)
                }

                ForEach(viewModel.rows) { row in
                    PlaylistRowView(
                        row: row,
                        isSyncing: viewModel.syncingID == row.id,
                        onActivate: { Task { await viewModel.activate(row.id) } },
                        onResync: { Task { await viewModel.resync(row.id) } },
                        onDelete: { pendingDeletion = row },
                        onSetPIN: { pinSheet = .set(row.id, name: row.name) },
                        onRemovePIN: { pinSheet = .remove(row.id, name: row.name) }
                    )
                }
            }
            .padding(Theme.Spacing.lg)
        }
    }
}
