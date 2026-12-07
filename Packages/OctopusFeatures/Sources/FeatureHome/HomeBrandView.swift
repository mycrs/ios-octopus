import SwiftUI
import OctopusDesignSystem

/// Ana sayfa navigasyonundaki ürün kimliği. Ad ve logo uygulamaya gömülüdür.
struct HomeNavigationBrand: View {

    var body: some View {
        HStack(spacing: Theme.Spacing.sm) {
            HomeBrandLogo(size: 34)

            Text(verbatim: "Octopus")
                .font(Theme.Typography.rowTitle.weight(.semibold))
                .foregroundColor(Theme.Palette.textPrimary)
                .lineLimit(1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(verbatim: "Octopus"))
    }
}

struct HomeBrandLogo: View {
    let size: CGFloat

    var body: some View {
        DefaultBrandLogoView()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
