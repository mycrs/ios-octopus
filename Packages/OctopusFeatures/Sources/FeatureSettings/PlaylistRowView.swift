import SwiftUI
import OctopusDesignSystem

/// Kaynaklar ekranındaki tek kaynak satırı.
struct PlaylistRowView: View {

    let row: PlaylistManagerViewModel.Row
    let isSyncing: Bool
    let onActivate: () -> Void
    let onResync: () -> Void
    let onDelete: () -> Void
    let onSetPIN: () -> Void
    let onRemovePIN: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack(spacing: Theme.Spacing.sm) {
                if row.isActive {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(Theme.Palette.accent)
                        .accessibilityLabel(AppLocalization.localized("Aktif kaynak", locale: locale))
                }

                if row.isProtected {
                    Image(systemName: "lock.fill")
                        .foregroundColor(Theme.Palette.textSecondary)
                        .accessibilityLabel(AppLocalization.localized("PIN korumalı", locale: locale))
                }

                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    Text(verbatim: row.name)
                        .font(Theme.Typography.rowTitle)
                        .foregroundColor(Theme.Palette.textPrimary)
                    Text(AppLocalization.localized(row.detail, locale: locale))
                        .font(Theme.Typography.caption)
                        .foregroundColor(Theme.Palette.textSecondary)
                }

                Spacer(minLength: 0)

                if isSyncing {
                    ProgressView().tint(Theme.Palette.accent)
                }
            }

            if let lastSyncedText = row.lastSyncedText {
                Text(AppLocalization.localized(lastSyncedText, locale: locale))
                    .font(Theme.Typography.caption)
                    .foregroundColor(Theme.Palette.textTertiary)
            }

            actions
        }
        .padding(Theme.Spacing.lg)
        .background(Theme.Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                .strokeBorder(
                    row.isActive ? Theme.Palette.accent.opacity(0.5) : Color.clear,
                    lineWidth: 1
                )
        )
        // Aynı eylemler uzun basışla da erişilebilir; iOS kullanıcısının
        // listelerde beklediği yerel davranış.
        .contextMenu { menuItems }
    }

    private var actions: some View {
        HStack(spacing: Theme.Spacing.md) {
            if !row.isActive {
                Button("Bunu kullan", action: onActivate)
                    .buttonStyle(.bordered)
                    .tint(Theme.Palette.accent)
            }
            Button("Yenile", action: onResync)
                .buttonStyle(.bordered)
                .tint(Theme.Palette.textSecondary)
            Spacer(minLength: 0)
            Menu {
                menuItems
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 20, weight: .regular))
                    .frame(minWidth: 44, minHeight: 44)
            }
            .tint(Theme.Palette.textSecondary)
            .accessibilityLabel(AppLocalization.localized("Diğer eylemler", locale: locale))
            .accessibilityIdentifier("playlist.row.more")
        }
        .disabled(isSyncing)
        .font(Theme.Typography.caption)
    }

    @ViewBuilder
    private var menuItems: some View {
        if row.isProtected {
            Button(action: onRemovePIN) {
                Label("Liste PIN'ini kaldır", systemImage: "lock.open")
            }
        } else {
            Button(action: onSetPIN) {
                Label("Liste PIN'i belirle", systemImage: "lock")
            }
        }
        Button(action: onResync) {
            Label("Yenile", systemImage: "arrow.clockwise")
        }
        Button(role: .destructive, action: onDelete) {
            Label("Sil", systemImage: "trash")
        }
    }
}
