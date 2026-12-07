# Octopus Player (iOS) — Teknik Özgünlük Dosyası

**Hazırlanma:** 7 Aralık 2026 · **Depo:** `github.com/mycrs/ios-octopus` (özel)
**Kapsam:** iOS / iPadOS uygulaması `com.octopus.iptv`. Android, Android TV ve
Windows sürümleri ayrı projelerdir ve bu dosyanın kapsamı dışındadır.

Bu dosyadaki her bilgi depodan yeniden üretilebilir. Komutlar her bölümün
sonunda verilmiştir. Tahmin veya doğrulanamayan iddia içermez.

---

## 1. Özet

| Kanıt | Değer | Nasıl doğrulanır |
|---|---|---|
| İlk commit | `fe84d5b` — 4 Ağustos 2026, "Faz 0: modüler mimari iskeleti" | `git log --reverse \| head -1` |
| İlk commit'in içeriği | 50 Swift dosyası, 3.427 satır; ekranlar yer tutucu ("Faz 4'te gelecek") | `git show fe84d5b:Packages/OctopusFeatures/Sources/FeatureLive/LiveScreen.swift` |
| Toplam commit | 318 (7 Aralık 2026 itibarıyla) | `git rev-list --count HEAD` |
| Uygulamanın kendi Swift kodu | ≈ 28.700 satır (9 yerel modül + uygulama kabuğu) | bölüm 3 |
| Test kodu | ≈ 16.400 satır, ~700 test fonksiyonu + Release UI yolculuğu | bölüm 3 |
| Depoya gömülü üçüncü taraf kaynak kodu | **Yok** (vendor/Pods klasörü yok) | `git ls-files \| grep -ci "vendor\|pods/"` → 0 |
| Üçüncü taraf bağımlılık | 3 adet, yalnızca Swift Package Manager ile: GRDB.swift (MIT), Nuke (MIT), VLCKit (LGPL-2.1) | bölüm 4 |
| Hazır şablon / satın alınmış kod | Depoda yok; ilk commit boş iskelet, özellikler fazlar hâlinde eklendi | bölüm 2 |

## 2. Geliştirme süreci (git geçmişinden)

Depo boş bir modüler iskeletle başlıyor ve özellikler numaralı fazlarla,
her fazın sonunda test/CI doğrulamasıyla ekleniyor:

| Tarih | Commit | Faz / iş |
|---|---|---|
| 04.08.2026 | `fe84d5b` | Faz 0 — modül iskeleti, mimari kurallar betiği, CI |
| 04.08.2026 | `5cdf460`, `776abf3`, `3fe56c7` | Faz 1 — GRDB şeması, göç zinciri, depolar |
| 04.08.2026 | `0de4f5a`…`0fa740c` | Faz 2 — ağ katmanı, Xtream sağlayıcısı, M3U ayrıştırıcı, akış hâlinde XMLTV ayrıştırıcı, senkronizasyon |
| 05.08.2026 | `f475298`, `eb52db7` | Faz 3 — kaynak ekleme ve kaynak yönetimi |
| 05.08.2026 | `dcb37eb`…`c522b86` | Faz 4 — kendi yönetim panelimize bağlanma (bölüm 6) |
| 05.08.2026 | `e8d5f85`, `0aee3f5`, `1b2cb50`…`d918288` | Canlı TV, EPG, film ve dizi katalogları |
| 05–06.08.2026 | `cef967a`, `205aece` | Ebeveyn kilidi ve tüm ekranlara yayılması |
| 09.08.2026 | `87f4ea8`, `7816f5f`, `183cf63` | AVPlayer motoru, PiP, VLCKit uyumluluk motoru |
| 10–11.08.2026 | `354ee8a`…`4908349` | VLC yüzeyinde SwiftUI denetimlerinin çizimi (20+ iterasyon) |
| Eylül–Ekim 2026 | — | App Review düzeltmeleri, örnek kitaplık, kaynak kontrolü, iPad yön yönetimi, Release UI testleri |
| 07.12.2026 | `74b7205`, `907b84d` | Bayi altyapısının kaldırılması; Dosyalar'dan içe aktarma, "Octopus ile Aç", liste PIN'i, erişilebilir denetimler |

**Commit sahipliği:** 289 commit `mycrs`, 28 commit `umar` (ekip Mac'i), 1 commit
`Codex` hesabından. 162 commit'te yapay zekâ kodlama asistanı (Claude) ortak
yazar olarak kayıtlıdır. Uygulama, ekibin belirlediği gereksinimlerle yapay
zekâ destekli geliştirme yöntemiyle yazılmıştır.

Mimari kararların gerekçeleri ve sahada öğrenilen dersler `Docs/BRAIN.md`
içinde tarihli olarak tutulur (2.700+ satır).

```bash
git log --reverse --format='%ad %h %s' --date=short | head -40
git log --format='%an' | sort | uniq -c
git log --format='%b' | grep -ci "co-authored-by: claude"
```

## 3. Kendi geliştirdiğimiz modüller

| Modül | Sorumluluk | Kaynak (satır) | Test (satır) |
|---|---|---|---|
| `OctopusDomain` | Varlıklar, depo protokolleri, iş kuralları (abonelik, ebeveyn filtresi, yetişkin içerik tespiti); yalnızca Foundation | 2.084 | 856 |
| `OctopusCore` | Log, Keychain sırrı deposu | 107 | — |
| `OctopusData` | Xtream ve M3U sağlayıcıları, akış hâlinde XMLTV, GRDB şeması ve göçler, senkronizasyon, yerel liste içe aktarma | 6.352 | 5.353 |
| `OctopusNavigation` | Rota ve yönlendirici | 307 | — |
| `OctopusDesignSystem` | Tema, bileşenler, yerelleştirme denetleyicisi, Nuke yapılandırması | 1.669 | 130 |
| `OctopusPlayback` | Motor protokolü, AVPlayer motoru, motor seçici, `PlayerController`, Now Playing, ses oturumu | 3.050 | 1.805 |
| `OctopusPlaybackVLC` | VLCKit motor bağdaştırıcısı | 795 | — |
| `OctopusFeatures` (9 hedef) | Onboarding, Ana sayfa, Canlı TV, Filmler, Diziler, Arama, Favoriler, Oynatıcı, Ayarlar | 12.319 | 6.348 |
| Uygulama kabuğu | Composition root, tam ekran oynatıcı sunumu, iPad yön politikası | 1.980 | 1.055 + 855 (UI) |

Ayırt edici, kendi tasarladığımız mekanizmalar (kod referanslarıyla):

- **Çift motorlu oynatma koordinatörü:** `PlayerController` biçim/ipucuna göre
  AVPlayer veya VLCKit seçer, yalnızca bir kez yedeğe düşer; "ses var ama
  görüntü yok" durumunu `AVPlayerLayer.isReadyForDisplay` gözcüsüyle yakalar.
  Ölü canlı yayında artan gecikmeyle 3 sessiz yeniden bağlanma yapar.
- **Mini ↔ tam ekran tek oturum:** Canlı TV'deki gömülü önizleme ile tam ekran
  aynı denetleyiciyi paylaşır; geçişte yayın yeniden açılmaz.
- **Ebeveyn kilidi 7 yüzeyde birden:** listeler, arama, ana sayfa rafları,
  favoriler ve oynatıcıdaki kanal geçişi. PIN, Keychain'de tuzlu SHA-256 olarak
  saklanır; okuma hatasında kilit kapalı kalır.
- **Kaynak kontrolü ve destek raporu:** tek tutarlı SQL okumasıyla katalog
  sayıları, tekrar eden yayın anahtarları ve eksik rehber/görsel alanları.
  Paylaşılan rapor adres, kimlik bilgisi, içerik adı ve PIN içermez.
- **Offline-first katalog:** GRDB üzerinde sayfalı ve indeksli sorgular;
  kaynak kontrolü SQL'i 50.000 kanallık sentetik katalogda doğrulandı
  (8 Ekim 2026, `Docs/APP-STORE-INCELEME-2026-10-08.md`).
- **iPad tam ekran yön politikası:** kendi UIKit hosting denetleyicisi ve
  sahne kilidi; kapanışta önceki yön ve gezinme yolu korunur.
- **Mimari kurallar betiği:** `Scripts/check-architecture.sh` modül sınırlarını
  ve `try!`/`as!`/force unwrap yasağını her değişiklikte denetler.

```bash
for m in Packages/*/; do echo "$m $(git ls-files "$m"Sources | grep swift$ | xargs cat | wc -l)"; done
git grep -h "func test" -- '*.swift' | wc -l
```

## 4. Üçüncü taraf bileşenler ve lisanslar

Depoda üçüncü taraf kaynak kodu bulunmaz. Bağımlılıklar Swift Package
Manager ile derleme anında indirilir.

| Bileşen | Kullanım | Lisans | Doğrulama |
|---|---|---|---|
| [GRDB.swift](https://github.com/groue/GRDB.swift) ≥ 7.0 | SQLite erişimi (yalnızca `OctopusData`) | MIT — © 2015-2025 Gwendal Roué | `gh api repos/groue/GRDB.swift/license` |
| [Nuke](https://github.com/kean/Nuke) ≥ 12.0 | Görsel önbelleği (yalnızca `OctopusDesignSystem`) | MIT — © 2015-2026 Alexander Grebenyuk | `gh api repos/kean/Nuke/license` |
| VLCKit 3.6.0 ([vlckit-spm](https://github.com/tylerjonesio/vlckit-spm) ikili paketi) | AVPlayer'ın açamadığı biçimler (yalnızca `OctopusPlaybackVLC`) | LGPL-2.1 — VideoLAN | `gh api repos/videolan/vlckit/license`, `repos/tylerjonesio/vlckit-spm/license` |

**7 Aralık 2026'da giderilen eksik:** MIT ve LGPL-2.1 telif bildirimi ve
lisans metninin kullanıcıya sunulmasını ister. Uygulamada böyle bir ekran
yoktu. Artık **Ayarlar > Uygulama > Açık kaynak lisansları** üç bileşeni,
amaçlarını, telif satırlarını, kaynak kod adreslerini ve projelerin kendi
LICENSE/COPYING dosyalarından alınmış tam lisans metinlerini gösteriyor
(`App/Resources/Licenses/`).

### 4.1 Arşivlenmiş binary denetimi (7 Aralık 2026)

Mağaza paketiyle aynı `xcodebuild archive -configuration Release
-destination 'generic/platform=iOS'` yolu imzasız çalıştırıldı (GitHub Actions
run 47833602115, kaynak `11c1ea0`, Xcode 26.6 / 17F113). Bulgular:

| Soru | Kanıt | Sonuç |
|---|---|---|
| Çözümlenen sürümler | `Package.resolved` | GRDB.swift 7.12.1, Nuke 12.9.0, vlckit-spm 3.6.0 (`e932bbd`) |
| VLCKit nasıl bağlı? | `file`: "Mach-O 64-bit **dynamically linked shared library** arm64"; `otool -D`: `@rpath/MobileVLCKit.framework/MobileVLCKit` | **Dinamik.** `Octopus.app/Frameworks/MobileVLCKit.framework` olarak ayrı dosya |
| Ana uygulama VLC kodunu içeriyor mu? | `otool -L Octopus`: `@rpath/MobileVLCKit.framework/MobileVLCKit`; `nm -gU Octopus \| grep _libvlc_` → 0 | Hayır; yalnızca dinamik bağımlılık |
| VLCKit içeriği | `strings`: "VLC media player 3.0.21", "FFmpeg version 4.4.4", libopus 1.3, zvbi 0.2.35, libass, libxml2 | libVLC 3.0.21 + FFmpeg 4.4.4 ve codec kütüphaneleri |
| FFmpeg lisansı | `strings`: "libavcodec/libavformat/libavutil/libswscale license: LGPL version 2.1 or later" | FFmpeg LGPL yapılandırmasıyla derlenmiş |
| İkili boyutu | 95.780.024 bayt (armv7, armv7s, arm64 dilimleri; App Store cihaz başına inceltir) | — |

**Tamamlanan LGPL-2.1 yükümlülükleri**
- Kütüphane değiştirilmeden, uygulamadan ayrı ve dinamik bağlı bir framework
  olarak dağıtılıyor (LGPL-2.1 §6(b) "uygun paylaşımlı kütüphane mekanizması").
- Lisans metni (`COPYING`) uygulama içinde tam olarak gösteriliyor.
- Kullanım bildirimi, telif satırı ve dağıtılan **sürümün** kaynağı
  (`code.videolan.org/videolan/VLCKit/-/tree/3.6.0`, libVLC
  `code.videolan.org/videolan/vlc/-/tree/3.0.21`) Ayarlar > Uygulama > Açık
  kaynak lisansları ekranında. Adresler 7 Aralık 2026'da HTTP 200 döndü.

**Çözülemeyen / hukuki değerlendirme gerektiren noktalar**
1. **Değiştirme hakkı ve iOS imzası:** LGPL-2.1 kullanıcının kütüphaneyi
   değiştirilmiş bir sürümle yeniden bağlayabilmesini amaçlar. iOS kod imzası
   bunu cihaz üzerinde pratikte engeller. VideoLAN libVLC'yi App Store
   dağıtımına izin vermek amacıyla LGPL'ye taşımıştır ve VLCKit bu amaçla
   yaygın biçimde kullanılır; yine de bu, mahkemede sınanmış bir yorum değildir.
2. **Modül bazında lisans:** VLC'nin bazı eklenti modülleri GPL lisanslıdır.
   `strings` çıktısında x264 dizeleri görüldü ("x264 - core %d", "x264 - core
   0000", "x264_build"). Bu dizeler FFmpeg'in H.264 **çözücüsünün** SEI
   ayrıştırma metinleriyle aynıdır ve GPL'li libx264 **kodlayıcısının**
   varlığını kanıtlamaz. Kesin sonuç için modül/sembol listesi ayrı bir
   denetim işinde çıkarılmıştır (bkz. 4.2). GPL'li bir modül bulunursa bu,
   uygulamanın geri kalanı için kaynak açma yükümlülüğü doğurabilecek bir
   hukuki sorudur ve bir hukuk danışmanına sorulmalıdır.
### 4.2 Modül ve sembol denetimi (run 47835978549, kaynak `ce6bc6c`)

`lipo -thin arm64` + `nm` ile MobileVLCKit (SHA-256 `7ee7971f…e8bd`)
incelendi:

- **241 libVLC modülü** statik olarak framework'ün içinde (`vlc_entry__*`).
- **x264 kodlayıcı API'si yok:** `x264_encoder_open` = 0. Görülen x264
  dizeleri FFmpeg'in H.264 çözücüsüne aittir; GPL'li libx264 bağlı değildir.
- VLC 3'ün bilinen **GPL lisanslı modüllerinden hiçbiri yok**: liba52
  (`codec_a52`), libdca (`codec_dca`), libmpeg2, libmad, FAAD, x264/x265,
  postproc filtresi, DVD okuma (dvdread/dvdnav), goom, projectM. a52/dts yalnızca
  VLC'nin kendi `packetizer_a52` / `packetizer_dts` modülleri olarak var.
- Bağlı üçüncü taraf kütüphanelerin çoğu LGPL veya izin verici lisanslıdır
  (FFmpeg LGPL 2.1+, mpg123, twolame, soxr, live555, libsmb2, libnfs: LGPL;
  opus, vorbis, theora, speex, vpx, aom, dav1d, libarchive: BSD; libass: ISC;
  libxml2: MIT; FreeType: FTL/GPL ikili lisans).
- `codec_libzvbi` (teletext) modülünün dayandığı libzvbi için bkz. 4.3 —
  **GPL-2 lisanslı bir dosya ikilide bulundu.**

### 4.3 libzvbi denetimi (7 Aralık 2026, yerel, ikili ve kaynak)

| Soru | Kanıt | Sonuç |
|---|---|---|
| Dağıtılan VLCKit hangi kaynaktan? | vlckit-spm `generate.sh` (3.6.0): `download.videolan.org/pub/cocoapods/prod/MobileVLCKit-3.6.0-c73b779f-dd8bfdba.tar.xz`; VideoLAN GitLab: VLCKit `3.6.0` etiketi = `c73b779f`, VLC `3.0.21` etiketi = `dd8bfdba` | VideoLAN'ın resmi derlemesi, değiştirilmemiş. Uygulamadaki kaynak bağlantıları tam doğru sürümü gösteriyor |
| İncelenen ikili | `VLCKit-all.xcframework.zip` SHA-256 `5da4747e…53f6` = `Package.swift` checksum; içindeki iOS MobileVLCKit SHA-256 `7ee7971f…e8bd` (4.2 ile aynı) | Uygulamaya giren ikilinin kendisi |
| libzvbi sürümü ve kaynağı | VLC 3.0.21 `contrib/src/zvbi/rules.mak`: `ZVBI_VERSION := 0.2.35`; indirilen `zvbi-0.2.35.tar.bz2` SHA-512 = VLC `contrib/src/zvbi/SHA512SUMS` | Tam olarak VLC'nin kullandığı tarball |
| libzvbi lisansı | `src/*.c` çoğunlukla "GNU Library General Public License … version 2 … or (at your option) any later version"; **`src/packet-830.c`: "GNU General Public License version 2"** (© 2003-2004 Michael H. Schimek, "or later" yok) | Kütüphane karışık lisanslı; bir dosya GPL-2-only |
| GPL-2 dosyası ikilide mi? | `packet.c` (LGPL) `vbi_decode_teletext_8301_local_time` ve `vbi_decode_teletext_8302_pdc` çağırıyor; arm64 diliminin sembol tablosunda (74.362 sembol) `_vbi_decode_teletext_8301_cni`, `_8301_local_time`, `_8302_cni`, `_8302_pdc` **tanımlı** | **Evet.** GPL-2-only kod MobileVLCKit.framework içinde statik olarak bulunuyor |

**Anlamı (hukuki görüş değildir):** MobileVLCKit yalnızca LGPL-2.1 bileşenlerinden
oluşmuyor. GPL-2 kapsamındaki kodu içeren bir ikiliyi kapalı kaynaklı bir
uygulamayla App Store koşullarında dağıtmak, GPL-2'nin kaynak açma (§3) ve
"ek kısıtlama getirmeme" (§6) koşullarıyla çatışabilir. Bu durum VLCKit 3.6.0
kullanan tüm buildler için geçerlidir (build 14'e özgü değildir) ve App Review
kriteri değildir; risk, telif sahibinin talebidir. Teknik giderim seçenekleri:
(1) libzvbi olmadan (`codec_libzvbi` kapalı) kendi VLCKit derlemesini üretip
paketi bu ikiliye bağlamak; (2) VLCKit yedek motorunu kaldırmak; (3) telif
sahibinden izin. Karar ve hukuki değerlendirme proje sahibine/hukuk danışmanına
aittir. Yeniden üretmek için: zip'i indir, SHA-256'yı `Package.swift`
checksum'ı ile karşılaştır, `python3 Scripts/audit-vlckit-zvbi.py <zip>`
(iOS arm64 dilimini `LC_SYMTAB` üzerinden okur; macOS gerekmez).

3. **Kaynağın üç yıl erişilebilirliği:** LGPL-2.1 §6, karşılık gelen kaynağın
   sağlanmasını ister. Şu an upstream VideoLAN deposuna bağlantı veriliyor;
   kaynağın bir kopyasını ekibin kendi sunucusunda da tutmak en güvenli yoldur.

## 5. Mimari kararlar (özet)

`Docs/BRAIN.md` §2'deki kilitli kararlardan seçmeler:

| Karar | Gerekçe |
|---|---|
| 9 bağımsız Swift paketi; feature'lar birbirini ve Data'yı import edemez | Derleyici modül sınırlarını zorlar, ana dosya şişmez |
| Somut tipler yalnızca `AppContainer` içinde birleşir; singleton yok | Bağımlılıklar `init` ile enjekte edilir, her ViewModel sahte bağımlılıkla test edilir |
| iOS 16 hedefi: `ObservableObject` + GRDB (SwiftData/`@Observable` değil) | Geniş cihaz desteği |
| AVPlayer birincil, VLCKit yedek | AVPlayer PiP/AirPlay/Now Playing verir; VLC yalnızca gerektiğinde ölçülmüş bellek bedeliyle devreye girer |
| Üçüncü denenen motor (KSPlayer) kaldırıldı | UHD/HEVC yayınında kütüphane içi deterministik çökme |
| XcodeGen; `.xcodeproj` depoda yok | Windows'ta düzenlenebilir proje tanımı |

## 6. Bayi altyapısı: neden vardı, neden kaldırıldı

**Neden vardı.** Octopus Player'ın Android, Android TV ve Windows sürümleri
ekibin kendi yönetim paneliyle (ayrı depo) çalışır. Panel; marka rengi,
duyuru, bakım modu, yedek sunucu listesi ve "hızlı kurulum" sunar. Hızlı
kurulumda kullanıcı liste bilgisini telefondan/webden girer, televizyonda 4
haneli kodla kurar. iOS sürümü ilk fazlarda bu ürün ailesiyle özellik
eşitliği için aynı panele bağlandı (Faz 4, `dcb37eb`…`c522b86`, 5 Ağustos
2026; bayi kodu genişletmeleri `0c04ef4`…`832a3bb`, 10 Ağustos 2026).

**Neden sorun oldu.**
1. Apple 27 ve 31 Ağustos'ta **5.6** ile reddetti: "Sunucu adresi" alanına 4
   haneli bir kod yazılınca alan, belgelenmemiş biçimde panelden gelen başka
   sunuculara yönlendiriyordu. Bu davranış 6 Eylül'de binary'den çıkarıldı
   (`caa2452`, `277bd36`).
2. Kalan parçalar (duyuru, bakım/platform kapısı, elle girişi kapatabilen
   bayrak, uzaktan marka, destek bağlantıları) uygulamanın incelemeden sonra
   uzaktan farklı davranabilmesine imkân veriyordu. Bu, Guideline 2.3.1 ve 5.6
   açısından risktir.
3. 8 Kasım'daki build 13 commit'i (`fa43b6f`) bunları yalnızca etkisizleştirdi.
   Panel istemcisi var olmayan bir adrese (`octopusplayer.com/api/app-config`,
   HTTP 404) istek atmaya devam ediyordu.

**Nasıl kaldırıldı (7 Aralık 2026, `74b7205`).** Domain varlıklarından App
katmanına kadar aktivasyon kodu, uzak yapılandırma, duyuru, bakım kapısı,
destek bağlantıları, DNS failover ve kullanılmayan HTTP POST yolu silindi.
iOS uygulaması artık geliştirici sunucusuna hiç istek atmaz. Gizlilik
manifesti ve App Store gizlilik etiketi "Data Not Collected" oldu. Kod git
geçmişinde durur. Android/Windows sürümleri ve panel etkilenmez.

**Korunan kullanıcı verisi.** Kaynaklar, favoriler, izleme geçmişi ve
ilerleme korunur. Eski bir sürümün yazdığı ve artık tanınmayan kaynak satırı
listeyi bozmaz, atlanır (test: `test_legacyActivationRow_…`). Hızlı kurulumla
konmuş liste PIN'leri korunur ve artık Ayarlar > Kaynaklar'dan yönetilebilir.

## 7. Apple'a sunulacak metin

İngilizce, yalnızca doğrulanabilir maddeleri içeren beyan:
[`APPLE-ORIGINALITY-STATEMENT-EN.md`](APPLE-ORIGINALITY-STATEMENT-EN.md).
App Review yanıtı ve Review Notes: [`APP-REVIEW-RESUBMISSION-2026-12-07.md`](APP-REVIEW-RESUBMISSION-2026-12-07.md).
