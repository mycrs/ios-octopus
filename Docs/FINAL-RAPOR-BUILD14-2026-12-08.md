# Octopus Player iOS — Build 14 final raporu (8 Aralık 2026)

Karar: **READY WITH CONDITIONS** — build 14 proje sahibinin onayıyla Apple
incelemesine gönderildi (Waiting for Review). Koşullar §15'te.

## 1. Özet

| | |
|---|---|
| Gönderilen build | 1.0.0 (14), `com.octopus.iptv`, ASC build id `7c7b17bd-973b-413a-b133-4d52d9437c3e` |
| Kaynak commit | `7e7709bef993f9abb23cad997df7fb54a82feb28` (deponun 329. commit'i) |
| CI | [App Store Release run 47843295622](https://github.com/mycrs/ios-octopus/actions/runs/47843295622), attempt 7 — tüm işler yeşil |
| ASC durumu | Review submission `c9a07540…` **WAITING_FOR_REVIEW**, gönderim 2026-12-07 21:29:29 UTC |
| Yayın | **Manuel** (onaydan sonra mağazaya çıkış proje sahibinin "Release" kararıyla) |
| Apple'a mesaj | Gönderildi (Resolution Center, 8 Aralık 00:27 TSİ) — metin §14 |

## 2. Binary = commit kanıtı

1. Yükleme işi (`İmzalı test paketi`) `git fetch … +7e7709bef993…` ve
   `git log -1` → `7e7709bef993f9abb23cad997df7fb54a82feb28`.
2. `xcodebuild archive` → `ARCHIVE SUCCEEDED`, `EXPORT SUCCEEDED`,
   `altool` → `UPLOAD SUCCEEDED`, **Delivery UUID `7c7b17bd-973b-413a-b133-4d52d9437c3e`**.
3. ASC `builds` API: version 14, id **aynı UUID**, `processingState: VALID`,
   `APP_STORE_ELIGIBLE`, `usesNonExemptEncryption: false`.
4. Yüklenen IPA (GitHub artefaktı `Octopus-ipa`, SHA-256 `a26ffd58…e0ca`):
   `CFBundleShortVersionString 1.0.0`, `CFBundleVersion 14`, `MinimumOSVersion 16.0`,
   `DTXcode 2660`, `DTXcodeBuild 17F113`, `DTSDKName iphoneos26.5`, `UIDeviceFamily [1,2]`.
5. Testler aynı SHA üzerinde koştu (yeniden denemeler SHA'yı değiştirmez).
   Simülatör testlerindeki uygulama ile cihaz arşivi aynı kaynaktan, farklı
   platform için derlenmiş ayrı ikililerdir.

Sonradan eklenen commit'ler (`ae259d0`, `2e54d32`) yalnızca belge ve bir
denetim betiği içerir; uygulama kaynağına dokunmaz.

## 3. Ret geçmişi — son doğrulama

| Tarih | Kural | Kök neden | Build 14'teki durum | Kanıt |
|---|---|---|---|---|
| 22.08 | 2.1 bilgi talebi | İnceleme bilgisi eksik | Review Notes eski tüm soruları yanıtlıyor, hesap gerekmez, açık lisanslı örnek içerik | ASC notları 3369 karakter, SHA-256 `de60ef1a…` = `Docs/REVIEW-NOTES-BUILD14.txt` |
| 27.08, 31.08 | 5.6 gizlenmiş özellik | 4 haneli adres bayi koduna dönüşüyordu | Bayi/panel altyapısı iOS'tan tamamen kaldırıldı | IPA yürütülebilirinde `reseller`, `activationCode`, `PanelActivation`, `DNSFailover` = 0; "panel" geçen 4 dize yalnızca oynatıcı kanal paneli günlükleri |
| 27.09 | 2.3.6 ebeveyn denetimi bulunamadı | Özellik görünür değildi | Liste PIN'i Ayarlar > Listeler'de görünür menü öğesi | `PlaylistManagerViewModelTests` PIN testleri |
| 07.10, 11.11 | 4.3(a) spam | Apple benzerliği belirtmedi | Özgünlük PDF'i eklendi, bayi entegrasyonu şeffaf açıklandı, benzer bulunan yön soruldu | PDF MD5 `813b7801…` ASC eki = repo dosyası |

4.3(a) öznel bir karardır; sonucu önceden garanti edilemez. Hesapta "Extended
Review" uyarısı vardır.

## 4. Kalıcı düzeltmeler (bu oturum)

Bayi/panel servisleri, uzak yapılandırma, duyuru ve bakım kapısı kaldırıldı;
Dosyalar'dan M3U içe aktarma ve "Octopus ile Aç"; görünür liste PIN'i;
VoiceOver/Switch Control açıkken denetimlerin otomatik gizlenmemesi; Ayarlar'da
açık kaynak lisansları ekranı; gizlilik manifesti boş veri listesi. Ayrıntı:
`Docs/APP-REVIEW-RESUBMISSION-2026-12-07.md`, `Docs/BRAIN.md` sonu.

## 5. Güncel Apple gereksinimleri

- Gizlilik manifesti: `NSPrivacyCollectedDataTypes` boş, `NSPrivacyTracking` false (IPA'dan okundu).
- App Privacy: Data Not Collected.
- Yaş derecelendirmesi: yeni sorular (Shared Location, Dating and Relationships) "No" olarak kaydedildi; hesaplanan derecelendirme 13+ (ASC `appStoreAgeRating` hâlâ `TWELVE_PLUS` gösteriyor).
- Çin anakarası: dağıtım dışı (ASC'deki Çin güvenlik değerlendirmesi uyarıları bu yüzden uygulanmaz).
- **Uyarı:** `altool` — "This app was built with the iOS 26.5 SDK. Starting April 2027 … must be built with the iOS 27 SDK". Şu an engel değil; Nisan 2027'den önce Xcode 27'ye geçilmeli.

## 6. Gizlilik ve güvenlik

- iOS uygulaması Octopus sunucularına istek göndermez (panel/uzak yapılandırma kodu silindi). Ağ trafiği fiziksel cihazda yakalanmadı → **NOT TESTED**.
- Canlı gizlilik politikası `https://octopusplayer.com/privacy-policy/` SHA-256 `3282fc66…5865`, Last-Modified 2026-12-07 17:24:56 GMT; "03a iOS App" bölümü iOS'un sunucuya istek atmadığını ve Quick Setup içermediğini söylüyor; Quick Setup yalnızca Android/Windows başlığı altında.
- ATS `NSAllowsArbitraryLoads`: kullanıcının HTTP sağlayıcıları için gerekli; Review Notes'ta açıklandı. Sertifika doğrulaması zayıflatılmadı.

## 7. Oynatıcı ve medya (yalnızca simülatör)

Release akışı (iPhone 241,6 sn; iPad 333,9 sn) gerçek AVPlayerLayer karesini
(`player.native-video = ready`) bekler: film oynatma, duraklatma, yatay kilit,
kapanışta detaya dönüş; canlı kanal mini oynatıcı → tam ekran → kanal paneli →
arama → kanal değiştirme (Big Buck Bunny → Sintel) → dönüş; dizi bölümü
oynatma ve listeye dönüş; Ayarlar ve kaynak denetimi. Gerçek videoda sarma
(8 sn ileri / 2 sn geri, ±0,15 sn) `AVPlayerEngineTests`'te; bağlantı/kod
çözücü hataları, yedek motora geçiş, takılan yayın ve yetki hatası
`PlayerControllerTests`/`PlaybackRecoveryPolicyTests`'te sahte motorlarla.

## 8. Performans ve bellek

**NOT MEASURED.** Instruments (Allocations/Leaks/Time Profiler) çalıştırılmadı.

## 9. HIG ve erişilebilirlik

iPhone + iPad, iPad'de Full Screen Apps; film kartı dokunma alanları ekran
dışına taşmıyor ve çakışmıyor (UI testi); VoiceOver/Switch Control açıkken
denetimler gizlenmez (birim testi). VoiceOver ile elle tam tur **NOT TESTED**.

## 10. IPTV uygunluğu ve içerik hakları

Uygulama içerik sağlamaz; kullanıcının yetkili olduğu Xtream/M3U kaynağını
oynatır. İnceleme içeriği: Blender Foundation açık filmleri (CC BY), örnek
kitaplıkta kaynak/lisans ekranı. ASC "Content Rights": Yes. Test yayınları TR
çıkışlı istekte HTTP 206 döndü (7 Aralık).

## 11. Test matrisi

| Alan | Simülatör (CI, 7e7709b) | Fiziksel cihaz (build 14) |
|---|---|---|
| Mimari kuralları | PASS | — |
| Domain (Linux) | PASS — 61 test | — |
| OctopusData | PASS — 255 test | — |
| OctopusDesignSystem | PASS — 11 test | — |
| OctopusPlayback | PASS — 83 test | — |
| OctopusFeatures (9 hedef) | PASS — 247 test | — |
| Uygulama testleri (iOS derleme işi) | PASS — 42 test | — |
| Release akışı iPhone | PASS (241,6 sn) | NOT TESTED |
| Release akışı iPad | PASS (333,9 sn) | NOT TESTED |
| Film / canlı / dizi oynatma | PASS | NOT TESTED |
| Kanal değiştirme | PASS | NOT TESTED |
| Sarma | PASS (birim, gerçek video dosyası) | NOT TESTED |
| Bağlantı hataları / yedek motor | PASS (sahte motor) | NOT TESTED |
| Ses çıkışı | NOT TESTED | NOT TESTED |
| PiP / AirPlay | NOT TESTED | NOT TESTED |
| Bellek / performans | NOT MEASURED | NOT MEASURED |
| İmzalı arşiv + TestFlight yükleme | PASS | — |

Toplam: **699 XCTest, 0 hata** + iki Release UI akışı.

## 12. CI altyapı hataları ile ürün hatalarının ayrımı

| Olay | Sınıf | Kanıt |
|---|---|---|
| Attempt 1, 2, 4, 5, 6 — işler "not acquired by Runner of type hosted" ile iptal | **CI altyapısı** | Ek açıklama: "Due to capacity constraints, jobs targeting macOS arm64 runners may experience longer queue times"; runner adı boş, sıfır adım |
| Attempt 3 — iPad `verify-full-screen-apps` | **Simülatör ortamı** | Dokunuştan sonra `Wait for com.apple.Preferences to idle` t=73,47 → 95,03 sn (21,6 sn); ilk sorgu 5,88 sn; tanı dosyası `fullScreenSelectionVerified=true`; bu aşamada yalnızca `com.apple.Preferences` açılıp kapanıyor, Octopus başlatılmıyor. Attempt 7'de aynı imaj/Xcode (macos-26-arm64 20261130.0538.1, Xcode 26.6/17F113) ile en uzun sorgu 0,78 sn, ön hazırlık t=101 sn'de geçti |
| Ürün hatası | Yok | Tüm XCTest ve iki Release akışı geçti |

Test kriteri, Xcode, SDK ve simülatör sürümü değiştirilmedi. Kapasite sorunu
tekrarlarsa uyumlu seçenekler: `macos-26-xlarge` (ücretli büyük runner, aynı
macOS 26 imajı) veya `macos-26-intel` (ayrı x64 havuzu); seçilen etiketin
`xcodebuild -version` çıktısı 26.6/17F113 olarak doğrulanmalı. Bu gönderimde
gerek kalmadı.

## 13. Lisans denetimi (VLCKit)

- MobileVLCKit = VideoLAN resmi derlemesi `MobileVLCKit-3.6.0-c73b779f-dd8bfdba`
  (VLCKit `3.6.0` etiketi = `c73b779f`, VLC `3.0.21` = `dd8bfdba`), dinamik framework.
- Tamamlanan: LGPL-2.1 metni ve kaynak bağlantıları uygulama içinde; FFmpeg LGPL;
  x264/x265/a52/dca/mpeg2/faad gibi GPL modüller yok.
- **Açık bulgu:** libzvbi 0.2.35'in `src/packet-830.c` dosyası **GPL-2 only**
  (© Michael H. Schimek); dört fonksiyonu hem paketteki hem IPA'daki MobileVLCKit
  arm64 diliminde tanımlı. Tüm VLCKit'li buildlerde mevcut. Proje sahibi riski
  kabul ederek "şimdi gönder, 1.0.1'de düzelt" kararını verdi.
- Kalan yükümlülükler: (1) zvbi'siz VLCKit ile 1.0.1; (2) uygulama içi lisans
  ekranının bu bileşeni de doğru göstermesi; (3) LGPL kaynağının kopyasını en
  az 3 yıl erişilebilir tutmak; (4) iOS imzası ile LGPL yeniden bağlama hakkı
  ilişkisinin hukuk danışmanınca değerlendirilmesi.
- Ayrıntı ve yeniden üretim: `Docs/OZGUNLUK-DOSYASI.md` §4.3, `Scripts/audit-vlckit-zvbi.py`.
- Bu rapor hukuki görüş değildir.

## 14. App Store Connect durumu ve Apple'a giden mesaj

- Sürüm 1.0: build 14 bağlı, `WAITING_FOR_REVIEW`, yayın türü `MANUAL`.
- Açıklama 1742 karakter; anahtar kelimeler `iptv,xtream,m3u,m3u8,player,live tv,epg,playlist,favorites,parental`;
  Support URL `https://octopusplayer.com/support` (HTTP 200); Marketing URL boş;
  gizlilik politikası URL'si `https://octopusplayer.com/privacy-policy/`.
- Review ekleri: yalnızca `Octopus-Technical-Originality-Statement.pdf` (WhatsApp videosu silindi).
- Mesaj: `Docs/APP-REVIEW-REPLY-BUILD14.txt` (1649 karakter, SHA-256 `628a4398…29e0`),
  ASC'ye girilen metin bu dosyayla birebir aynı olduğu doğrulanarak gönderildi.

## 15. Koşullar, açık riskler ve sonraki adımlar

1. **Fiziksel cihaz:** build 14 hiçbir fiziksel cihazda denenmedi. TestFlight
   üzerinden iPhone ve iPad'de oynatma, ses, PiP/AirPlay kontrolü önerilir.
2. **GPL-2 libzvbi:** 1.0.1'de zvbi'siz VLCKit ve güncel lisans ekranı.
3. **4.3(a):** öznel; hesapta Extended Review uyarısı var.
4. **Performans/bellek ölçülmedi.**
5. **Xcode 27 / iOS 27 SDK** Nisan 2027 öncesi.
6. Onay gelirse yayın manuel: ASC'de "Release This Version" proje sahibinde.

## Puanlama (kanıta dayalı, her kategori 10 üzerinden)

| Kategori | Puan | Gerekçe |
|---|---|---|
| App Review kural uyumu | 7 | 5.6 kök nedeni silindi ve ikilide doğrulandı; 2.3.6, 2.1 kapatıldı; 4.3(a) sonucu belirsiz |
| Gizlilik | 8 | Manifest boş, Data Not Collected, politika canlı ve tutarlı; cihazda trafik yakalanmadı |
| Güvenlik | 7 | Uzak kontrol yok, sertifika doğrulaması zayıflatılmadı; kullanıcı HTTP kaynakları için ATS istisnası |
| Mimari ve kod kalitesi | 8 | Demir kurallar yeşil, 9 paket, singleton yok |
| Otomatik test | 8 | 699 XCTest + iki Release UI akışı, 0 hata; fiziksel cihaz otomasyonu yok |
| Oynatıcı işlevselliği | 6 | Film/canlı/dizi/kanal değiştirme/sarma simülatörde kanıtlı; ses, PiP, AirPlay test edilmedi |
| HIG ve erişilebilirlik | 7 | iPhone+iPad düzeni, dokunma alanları, VoiceOver duyarlı denetimler; elle VoiceOver turu yok |
| Lisans ve hukuki uyum | 4 | Bildirimler tam; GPL-2 libzvbi açık |
| ASC metadata ve gönderim hazırlığı | 9 | Tüm alanlar API ile doğrulandı, yayın manuel |
| Performans ve bellek | — | Ölçülmedi, puanlanmadı |
| **Toplam** | **64 / 90** | 100'e oranlanmış ≈ **71** |
