import SwiftUI
import OctopusDomain
import OctopusDesignSystem

struct OnboardingHeroHeader: View {
    @Environment(\.brandColor) private var brandColor

    var body: some View {
        HStack(alignment: .center, spacing: Theme.Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                    .fill(brandColor.opacity(0.16))
                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 23, weight: .semibold))
                    .foregroundColor(brandColor)
            }
            .frame(width: 52, height: 52)

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text("Kaynak ekle")
                    .font(Theme.Typography.screenTitle)
                    .foregroundColor(Theme.Palette.textPrimary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct OnboardingSourcePicker: View {
    let kinds: [AddPlaylistViewModel.SourceKind]
    @Binding var selection: AddPlaylistViewModel.SourceKind
    @Environment(\.brandColor) private var brandColor
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize >= .xxLarge
            ? AnyLayout(VStackLayout(spacing: Theme.Spacing.xs))
            : AnyLayout(HStackLayout(spacing: Theme.Spacing.xs))
        return layout {
            ForEach(kinds) { kind in
                let isSelected = selection == kind

                Button {
                    guard selection != kind else { return }
                    Haptics.selection()
                    withAnimation(.easeInOut(duration: 0.22)) {
                        selection = kind
                    }
                } label: {
                    HStack(spacing: Theme.Spacing.sm) {
                        Image(systemName: kind.icon)
                            .font(.system(size: 14, weight: .semibold))
                        Text(AppLocalization.localized(kind.title, locale: locale))
                            .font(Theme.Typography.caption.weight(.semibold))
                    }
                    .foregroundColor(isSelected ? Theme.Palette.textPrimary : Theme.Palette.textSecondary)
                    .padding(.vertical, Theme.Spacing.sm)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(isSelected ? brandColor.opacity(0.16) : .clear)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? [.isSelected] : [])
            }
        }
        .padding(Theme.Spacing.xs)
        .background(Theme.Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                .stroke(Color.white.opacity(0.07), lineWidth: 1)
        }
    }
}

/// Dosyalar uygulamasından M3U seçimi.
///
/// Seçilen dosya henüz kopyalanmaz; kaydetme adımında uygulama alanına
/// alınır ve doğrulanır. Böylece vazgeçilen seçimler iz bırakmaz.
struct LocalPlaylistFilePicker: View {
    let fileName: String?
    let onChoose: () -> Void
    @Environment(\.brandColor) private var brandColor
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Button(action: onChoose) {
                HStack(spacing: Theme.Spacing.md) {
                    Image(systemName: fileName == nil ? "doc.badge.plus" : "doc.text.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(brandColor)
                        .frame(width: 32)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(AppLocalization.localized(
                            fileName == nil ? "M3U dosyası seç" : "Başka dosya seç",
                            locale: locale
                        ))
                        .font(Theme.Typography.rowTitle)
                        .foregroundColor(Theme.Palette.textPrimary)
                        if let fileName {
                            Text(verbatim: fileName)
                                .font(Theme.Typography.caption)
                                .foregroundColor(Theme.Palette.textSecondary)
                                .lineLimit(2)
                                .truncationMode(.middle)
                        }
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "folder")
                        .foregroundColor(Theme.Palette.textTertiary)
                }
                .padding(Theme.Spacing.md)
                .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                .background(Theme.Palette.surface)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("onboarding.file.choose")

            Text(AppLocalization.localized(
                "Dosyalar uygulamasından, iCloud Drive'dan veya bağlı bir depolama aygıtından .m3u/.m3u8 listesi seçebilirsin. Liste uygulamaya kopyalanır; kaynağı silince kopya da silinir.",
                locale: locale
            ))
            .font(Theme.Typography.caption)
            .foregroundColor(Theme.Palette.textTertiary)
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct OnboardingSubmitButton: View {
    let title: String
    let isEnabled: Bool
    let action: () -> Void
    @Environment(\.brandColor) private var brandColor
    @Environment(\.locale) private var locale

    var body: some View {
        Button {
            Haptics.light()
            action()
        } label: {
            HStack(spacing: Theme.Spacing.sm) {
                Text(AppLocalization.localized(title, locale: locale))
                    .font(Theme.Typography.rowTitle)
                Image(systemName: "arrow.right")
                    .font(.system(size: 14, weight: .bold))
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 54)
            .foregroundColor(Theme.contentColor(on: brandColor))
            .background(brandColor)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : 0.42)
        .disabled(!isEnabled)
    }
}

extension AddPlaylistViewModel.SourceKind {
    var icon: String {
        switch self {
        case .xtream: return "server.rack"
        case .m3u: return "link"
        case .file: return "doc.text"
        }
    }
}
