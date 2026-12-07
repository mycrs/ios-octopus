import SwiftUI
import OctopusDesignSystem

/// Kaynak formundaki odaklanabilir alanlar.
enum AddPlaylistField: Hashable {
    case host, username, password, url, epg, name
}

/// Seçili kaynak türüne göre değişen form alanları.
struct AddPlaylistFieldsView: View {

    @ObservedObject var viewModel: AddPlaylistViewModel
    let focusedField: FocusState<AddPlaylistField?>.Binding
    let onChooseFile: () -> Void
    @Environment(\.brandColor) private var brandColor

    var body: some View {
        VStack(spacing: Theme.Spacing.md) {
            switch viewModel.sourceKind {
            case .file:
                LocalPlaylistFilePicker(fileName: viewModel.selectedFileName, onChoose: onChooseFile)

            case .xtream:
                FormFieldView(
                    // ⚠️ "DNS adresi" değil: DNS bir ad çözümleme
                    // sistemidir, girilen şey sunucunun adresi. Sektörde
                    // yaygın olsa da yanlış terim, uygulamayı amatör
                    // gösteriyor ve İngilizcede hiç anlaşılmıyor.
                    title: "Sunucu adresi",
                    placeholder: "http://example.com:8080",
                    text: $viewModel.host,
                    icon: "network",
                    contentType: .URL
                )
                .focused(focusedField, equals: .host)

                FormFieldView(
                    title: "Kullanıcı adı",
                    placeholder: "kullanıcı adın",
                    text: $viewModel.username,
                    icon: "person.fill",
                    contentType: .username
                )
                .focused(focusedField, equals: .username)

                FormFieldView(
                    title: "Parola",
                    placeholder: "parolan",
                    text: $viewModel.password,
                    icon: "lock.fill",
                    isSecure: true,
                    contentType: .password
                )
                .focused(focusedField, equals: .password)

            case .m3u:
                FormFieldView(
                    title: "M3U bağlantısı",
                    placeholder: "http://example.com/liste.m3u",
                    text: $viewModel.m3uURL,
                    icon: "link",
                    contentType: .URL
                )
                .focused(focusedField, equals: .url)

                FormFieldView(
                    title: "EPG bağlantısı",
                    placeholder: "isteğe bağlı",
                    text: $viewModel.epgURL,
                    icon: "calendar",
                    contentType: .URL
                )
                .focused(focusedField, equals: .epg)
            }

            FormFieldView(
                title: "Kaynak adı",
                placeholder: "isteğe bağlı",
                text: $viewModel.name,
                icon: "tag.fill"
            )
            .focused(focusedField, equals: .name)
        }
        .padding(Theme.Spacing.lg)
        .background {
            LinearGradient(
                colors: [brandColor.opacity(0.055), Theme.Palette.surface.opacity(0.7)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                .stroke(brandColor.opacity(0.14), lineWidth: 1)
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.sourceKind)
        .disabled(viewModel.step.isBusy)
    }
}
