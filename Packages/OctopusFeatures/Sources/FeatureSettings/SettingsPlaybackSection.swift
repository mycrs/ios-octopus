import SwiftUI
import OctopusDesignSystem
import OctopusPlayback

/// Ayarlar → Oynatıcı bölümü.
///
/// ⚠️ Buradaki her satır **gerçekten bir davranışı değiştirir**; süs ayar
/// yok. Karşılıkları: tampon → `PlaybackPreferences.LiveBuffer` (motorların
/// `load()` anında okuduğu değer), yerleşim → `PlayerController.videoFit`,
/// yeniden bağlanma → `PlayerController.reconnectIfLive`, yedek motor →
/// ilk motor seçimi + `PlayerController.handleFailure`.
extension SettingsScreen {

    var playbackSection: some View {
        section("Oynatıcı") {
            liveBufferPicker
            videoFitPicker
            autoReconnectToggle
            autoHideControlsToggle
            fallbackEngineToggle
        }
    }

    /// Kanal geçiş hızını doğrudan belirleyen ayar.
    private var liveBufferPicker: some View {
        settingsCard {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                HStack(spacing: Theme.Spacing.md) {
                    rowLabel(icon: "timer", title: "Canlı yayın tamponu")
                    Spacer(minLength: Theme.Spacing.sm)

                    Picker("", selection: $playback.liveBuffer) {
                        ForEach(PlaybackPreferences.LiveBuffer.allCases) { option in
                            Text(AppLocalization.localized(option.title, locale: language.locale)).tag(option)
                        }
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                }

                Text(AppLocalization.localized(playback.liveBuffer.detail, locale: language.locale))
                    .font(Theme.Typography.caption)
                    .foregroundColor(Theme.Palette.textTertiary)
            }
        }
    }

    private var videoFitPicker: some View {
        settingsCard {
            HStack(spacing: Theme.Spacing.md) {
                rowLabel(
                    icon: "rectangle.arrowtriangle.2.inward",
                    title: "Görüntü yerleşimi"
                )
                Spacer(minLength: Theme.Spacing.sm)

                Picker("", selection: $playback.videoFit) {
                    Text("Ekrana sığdır").tag(VideoFit.fit)
                    Text("Ekranı doldur").tag(VideoFit.fill)
                }
                .pickerStyle(.menu)
                .labelsHidden()
            }
        }
    }

    private var autoReconnectToggle: some View {
        settingsCard {
            Toggle(isOn: $playback.autoReconnect) {
                VStack(alignment: .leading, spacing: 2) {
                    rowLabel(icon: "arrow.clockwise", title: "Kopunca yeniden bağlan")
                    Text("Canlı yayın kesilirse sessizce tekrar denenir")
                        .font(Theme.Typography.caption)
                        .foregroundColor(Theme.Palette.textTertiary)
                }
            }
            .tint(theme.accent)
        }
    }

    private var autoHideControlsToggle: some View {
        settingsCard {
            Toggle(isOn: $playback.autoHidesControls) {
                VStack(alignment: .leading, spacing: 2) {
                    rowLabel(icon: "eye.slash", title: "Denetimleri otomatik gizle")
                    Text("Oynatma sürerken birkaç saniye sonra gizlenir. VoiceOver açıkken her zaman görünür kalır.")
                        .font(Theme.Typography.caption)
                        .foregroundColor(Theme.Palette.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .tint(theme.accent)
            .accessibilityIdentifier("settings.player.autoHideControls")
        }
    }

    private var fallbackEngineToggle: some View {
        settingsCard {
            Toggle(isOn: $playback.useFallbackEngine) {
                VStack(alignment: .leading, spacing: 2) {
                    rowLabel(icon: "shippingbox", title: "Yedek oynatıcı")
                    // ⚠️ Kapatmanın bedeli açıkça yazılıyor: kullanıcı
                    // "neden kanallarım açılmıyor" diye dönmesin.
                    Text("Kapalıyken uyumsuz canlı yayın ve bazı filmler açılmayabilir")
                        .font(Theme.Typography.caption)
                        .foregroundColor(Theme.Palette.textTertiary)
                }
            }
            .tint(theme.accent)
        }
    }

    // MARK: - Ortak parçalar

    private func rowLabel(icon: String, title: String) -> some View {
        HStack(spacing: Theme.Spacing.md) {
            Image(systemName: icon)
                .foregroundColor(theme.accent)
                .frame(width: 24)
            Text(AppLocalization.localized(title, locale: language.locale))
                .font(Theme.Typography.rowTitle)
                .foregroundColor(Theme.Palette.textPrimary)
        }
    }

    /// Bölümdeki satırların ortak kabı — `startupSection`'daki seçiciyle
    /// aynı görünüm, tekrar yazmamak için burada.
    /// ⚠️ Etiketler Picker'a **bırakılmıyor**, elle çiziliyor: `.menu`
    /// stilindeki bir Picker `Form`/`List` dışında yalnızca seçili değeri
    /// gösteriyor, `label:` içeriğini hiç çizmiyor. Ekranda "Dengeli"
    /// yazıyordu ama neyin dengeli olduğu yazmıyordu.
    /// `maxWidth: .infinity` de kartlar eşit genişlikte dursun diye.
    private func settingsCard<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        content()
            .settingsSurface()
    }
}
