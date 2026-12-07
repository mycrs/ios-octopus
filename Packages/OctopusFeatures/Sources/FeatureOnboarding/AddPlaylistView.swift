import SwiftUI
import UniformTypeIdentifiers
import OctopusDomain
import OctopusDesignSystem

/// Kaynak ekleme formu.
public struct AddPlaylistView: View {

    @StateObject private var viewModel: AddPlaylistViewModel
    private let onFinished: () -> Void
    @State private var isChoosingFile = false

    @FocusState private var focusedField: AddPlaylistField?

    /// Dosyalar'da seçilebilecek liste türleri. `.m3u8` bazı sağlayıcılarda
    /// sistemin tanıdığı bir türe bağlı değildir; uzantıdan türetilir.
    private static let playlistTypes: [UTType] = {
        var types: [UTType] = [.m3uPlaylist]
        if let m3u8 = UTType(filenameExtension: "m3u8") { types.append(m3u8) }
        types.append(.plainText)
        return types
    }()

    /// - Parameter initialFile: "Octopus ile Aç" ile gelen M3U; form dosya
    ///   seçeneğinde, dosya seçili olarak açılır.
    public init(
        dependencies: OnboardingDependencies,
        initialFile: URL? = nil,
        onFinished: @escaping () -> Void
    ) {
        let model = AddPlaylistViewModel(dependencies: dependencies)
        if let initialFile, dependencies.localFiles != nil {
            model.sourceKind = .file
            model.selectFile(initialFile)
        }
#if DEBUG
        if OnboardingDebugLaunch.opensForm {
            model.sourceKind = .xtream
        }
#endif
        _viewModel = StateObject(wrappedValue: model)
        self.onFinished = onFinished
    }

    public var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()
            OnboardingBackgroundGlow(opacity: 0.13, center: .topTrailing, endRadius: 380)

            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                    header
                    sourcePicker
                    AddPlaylistFieldsView(
                        viewModel: viewModel,
                        focusedField: $focusedField,
                        onChooseFile: {
                            focusedField = nil
                            isChoosingFile = true
                        }
                    )
                    if let errorMessage = viewModel.errorMessage {
                        InlineMessageView(text: errorMessage, kind: .error)
                    }
                    submitButton
                }
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.vertical, Theme.Spacing.xl)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)

            if displayedStep.isBusy {
                SyncOverlayView(
                    step: displayedStep,
                    counts: displayedCounts
                )
            }
        }
        .onChange(of: viewModel.step) { step in
            if step == .done {
                Haptics.success()
                onFinished()
            }
        }
        .onChange(of: viewModel.errorMessage) { message in
            if message != nil { Haptics.warning() }
        }
        .onAppear { viewModel.reconcileSourceKind() }
        .fileImporter(
            isPresented: $isChoosingFile,
            allowedContentTypes: Self.playlistTypes,
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first { viewModel.selectFile(url) }
            case .failure:
                viewModel.fileSelectionFailed()
            }
        }
    }

    // MARK: - Bölümler

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            OnboardingHeroHeader()

            Text("Kullanma iznin olan kaynağın bilgilerini gir. Kaydetmeden önce bağlantı sınanır.")
                .font(Theme.Typography.rowSubtitle)
                .foregroundColor(Theme.Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// ⚠️ Tek seçenek kalınca seçici **hiç çizilmiyor**: tek düğmeli bir
    /// segment kontrolü, olmayan bir seçim varmış gibi görünür.
    @ViewBuilder
    private var sourcePicker: some View {
        let kinds = viewModel.availableSourceKinds

        if kinds.count > 1 {
            OnboardingSourcePicker(kinds: kinds, selection: $viewModel.sourceKind)
            .disabled(viewModel.step.isBusy)
        }
    }

    private var submitButton: some View {
        OnboardingSubmitButton(
            title: viewModel.sourceKind == .file
                ? "İçe aktar ve içeriği getir"
                : "Kaydet ve içeriği getir",
            isEnabled: viewModel.canSubmit
        ) {
            focusedField = nil
            Task { await viewModel.submit() }
        }
    }

    private var displayedStep: AddPlaylistViewModel.Step {
#if DEBUG
        if let step = OnboardingDebugLaunch.forcedStep { return step }
#endif
        return viewModel.step
    }

    private var displayedCounts: SyncContentCounts {
#if DEBUG
        if let counts = OnboardingDebugLaunch.forcedCounts { return counts }
#endif
        return viewModel.syncCounts
    }
}
