import SwiftUI
import OctopusDomain
import OctopusDesignSystem

/// Bir kaynağa liste PIN'i koyma veya mevcut PIN'le kaldırma formu.
struct PlaylistPINSheet: View {

    enum Mode: Identifiable, Equatable {
        case set(Playlist.ID, name: String)
        case remove(Playlist.ID, name: String)

        var id: String {
            switch self {
            case .set(let id, _): return "set-\(id.value)"
            case .remove(let id, _): return "remove-\(id.value)"
            }
        }
    }

    let mode: Mode
    @ObservedObject var viewModel: PlaylistManagerViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var pin = ""
    @State private var confirmation = ""
    @State private var isSaving = false
    @FocusState private var focusedField: Field?

    private enum Field { case pin, confirmation }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField(AppLocalization.localized(primaryTitle, locale: locale), text: $pin)
                        .keyboardType(.numberPad)
                        .textContentType(.oneTimeCode)
                        .focused($focusedField, equals: .pin)
                        .accessibilityIdentifier("playlist.pin.primary")
                    if isSetting {
                        SecureField(AppLocalization.localized("PIN'i tekrar gir", locale: locale), text: $confirmation)
                            .keyboardType(.numberPad)
                            .textContentType(.oneTimeCode)
                            .focused($focusedField, equals: .confirmation)
                            .accessibilityIdentifier("playlist.pin.confirmation")
                    }
                } header: {
                    Text(verbatim: playlistName)
                } footer: {
                    Text(AppLocalization.localized(footer, locale: locale))
                }

                if let error = viewModel.pinErrorMessage {
                    Section {
                        Label(AppLocalization.localized(error, locale: locale),
                              systemImage: "exclamationmark.circle.fill")
                            .foregroundColor(Theme.Palette.error)
                    }
                }
            }
            .navigationTitle(AppLocalization.localized(title, locale: locale))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSetting ? "Kaydet" : "Kaldır", action: submit)
                        .disabled(!canSubmit)
                }
            }
            .onAppear {
                viewModel.clearPINError()
                focusedField = .pin
            }
        }
    }

    // MARK: - Durum

    private var isSetting: Bool {
        if case .set = mode { return true }
        return false
    }

    private var playlistName: String {
        switch mode {
        case .set(_, let name), .remove(_, let name): return name
        }
    }

    private var title: String {
        isSetting ? "Liste PIN'i belirle" : "Liste PIN'ini kaldır"
    }

    private var primaryTitle: String {
        isSetting ? "4 haneli yeni PIN" : "Mevcut liste PIN'i"
    }

    private var footer: String {
        isSetting
            ? "Bu liste, uygulama her açıldığında veya arka plandan döndüğünde bu PIN ile açılır. PIN cihazda güvenli olarak saklanır; unutursan kaynağı silip yeniden ekleyebilirsin."
            : "Kilidi kaldırmak için listenin mevcut PIN'ini gir."
    }

    private var canSubmit: Bool {
        guard !isSaving, pin.count == 4 else { return false }
        return !isSetting || confirmation.count == 4
    }

    private func submit() {
        guard canSubmit else { return }
        isSaving = true
        let enteredPIN = pin
        let enteredConfirmation = confirmation
        Task {
            let succeeded: Bool
            switch mode {
            case .set(let id, _):
                succeeded = await viewModel.setPIN(enteredPIN, confirmation: enteredConfirmation, for: id)
            case .remove(let id, _):
                succeeded = await viewModel.removePIN(currentPIN: enteredPIN, for: id)
            }
            isSaving = false
            if succeeded {
                Haptics.success()
                dismiss()
            } else {
                Haptics.warning()
                pin = ""
                confirmation = ""
                focusedField = .pin
            }
        }
    }
}
