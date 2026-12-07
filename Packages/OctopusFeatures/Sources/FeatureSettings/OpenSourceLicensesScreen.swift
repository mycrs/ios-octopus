import SwiftUI
import OctopusDesignSystem

/// Uygulamaya dahil edilen açık kaynak bileşenler ve lisans metinleri.
///
/// Octopus'un geri kalanı bu depoda geliştirilmiş özgün koddur; burada
/// yalnızca üçüncü taraf kütüphaneler listelenir. MIT ve LGPL-2.1,
/// telif bildiriminin ve lisans metninin kullanıcıya sunulmasını ister.
/// Metinler projelerin kendi LICENSE/COPYING dosyalarından alınıp
/// uygulama paketine `License-*.txt` olarak eklenmiştir.
struct OpenSourceComponent: Identifiable, Equatable {
    let id: String
    let name: String
    let purpose: String
    let licenseName: String
    let copyright: String
    let sourceURL: URL?
    let licenseResource: String

    static let all: [OpenSourceComponent] = [
        OpenSourceComponent(
            id: "grdb",
            name: "GRDB.swift",
            purpose: "Yerel SQLite veritabanı",
            licenseName: "MIT License",
            copyright: "Copyright (C) 2015-2025 Gwendal Roué",
            sourceURL: URL(string: "https://github.com/groue/GRDB.swift"),
            licenseResource: "License-GRDB"
        ),
        OpenSourceComponent(
            id: "nuke",
            name: "Nuke",
            purpose: "Kanal logosu ve afiş önbelleği",
            licenseName: "MIT License",
            copyright: "Copyright (c) 2015-2026 Alexander Grebenyuk",
            sourceURL: URL(string: "https://github.com/kean/Nuke"),
            licenseResource: "License-Nuke"
        ),
        // Sürümler 7 Aralık 2026 arşiv denetiminden: vlckit-spm 3.6.0 ikilisi
        // (MobileVLCKit, dinamik framework) libVLC 3.0.21 ve FFmpeg 4.4.4 içerir.
        OpenSourceComponent(
            id: "vlckit",
            name: "VLCKit 3.6.0",
            purpose: "Yerel oynatıcının açamadığı biçimler için uyumluluk oynatıcısı. libVLC 3.0.21 ve FFmpeg 4.4.4 içerir; değiştirilmeden, ayrı ve dinamik bağlı bir framework olarak dağıtılır.",
            licenseName: "GNU Lesser General Public License v2.1",
            copyright: "Copyright (C) VideoLAN, VLC authors and FFmpeg developers",
            sourceURL: URL(string: "https://code.videolan.org/videolan/VLCKit/-/tree/3.6.0"),
            licenseResource: "License-VLCKit-LGPL-2.1"
        )
    ]
}

/// Ayarlar > Uygulama > Açık kaynak lisansları.
struct OpenSourceLicensesScreen: View {
    @Environment(\.locale) private var locale

    var body: some View {
        List {
            Section {
                ForEach(OpenSourceComponent.all) { component in
                    NavigationLink {
                        OpenSourceLicenseDetailView(component: component)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: component.name)
                                .font(Theme.Typography.rowTitle)
                            Text(verbatim: component.licenseName)
                                .font(Theme.Typography.caption)
                                .foregroundColor(Theme.Palette.textSecondary)
                        }
                        .padding(.vertical, 2)
                    }
                    .accessibilityIdentifier("licenses.\(component.id)")
                }
            } footer: {
                Text(AppLocalization.localized(
                    "Octopus bu kütüphaneler dışında bu uygulama için geliştirilmiş kendi kaynak kodunu kullanır.",
                    locale: locale
                ))
            }
        }
        .navigationTitle(AppLocalization.localized("Açık kaynak lisansları", locale: locale))
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct OpenSourceLicenseDetailView: View {
    let component: OpenSourceComponent
    @Environment(\.locale) private var locale

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                Text(AppLocalization.localized(component.purpose, locale: locale))
                    .font(Theme.Typography.rowSubtitle)
                    .foregroundColor(Theme.Palette.textSecondary)
                Text(verbatim: component.copyright)
                    .font(Theme.Typography.caption)
                if let sourceURL = component.sourceURL {
                    Link(destination: sourceURL) {
                        Label(AppLocalization.localized("Kaynak kodu", locale: locale),
                              systemImage: "chevron.left.forwardslash.chevron.right")
                    }
                    .font(Theme.Typography.rowSubtitle)
                }
                Divider()
                Text(verbatim: licenseText)
                    .font(.system(.footnote, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(Theme.Spacing.lg)
        }
        .navigationTitle(Text(verbatim: component.name))
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Lisans metni uygulama paketinden okunur; eksikse lisans adı gösterilir.
    private var licenseText: String {
        guard let url = Bundle.main.url(forResource: component.licenseResource, withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8)
        else { return component.licenseName }
        return text
    }
}
