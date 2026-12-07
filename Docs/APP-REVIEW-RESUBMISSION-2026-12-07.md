# Build 14 — App Store metinleri, Review Notes ve Apple yanıtı (7 Aralık 2026)

Bu dosya App Store Connect'e **girilecek** metinlerin kaynağıdır. Girildiği
veya gönderildiği anlamına gelmez; gerçek durum App Store Connect'te okunur.
Önceki taslaklar (`APP-STORE-METIN-TASLAKLARI.md`) build 12 öncesidir; Quick
Setup / kod tabanlı giriş ve Google Play test adresi içerdikleri için
kullanılmamalıdır.

## Gerçek ret geçmişi (App Store Connect'ten okundu)

| Tarih | Build / cihaz | Madde | Apple'ın metni (özet) |
|---|---|---|---|
| 22 Ağu 2026 | — | 2.1 Information Needed | Fiziksel cihazda ekran kaydı, test cihazları, amaç/hedef kitle, kurulum adımları, dış servisler, bölgesel farklar, korumalı materyal belgeleri |
| 27 Ağu 2026 | — | 5.6 | "features that appear to have been intentionally hidden during the review process" |
| 31 Ağu 2026 | — | 5.6 | Aynı. 3 Eylül'de Apple: 5.6.4 sorunu giderildi, yeni binary gönderin |
| 27 Eyl 2026 | 1.0 (6) / iPhone 17 Pro Max | 2.3.6 | Yaş derecelendirmesinde In-App Controls var ama ebeveyn kontrolü bulunamadı |
| 7 Eki 2026 | 1.0 (7) / iPad Air 11" (M3) | 4.3(a) | Başka geliştiricilerin uygulamalarına benzer binary/metadata/konsept + Extended Review uyarısı |
| 11 Kas 2026 | 1.0.0 (12) | 4.3(a) | Aynı metin; 8 Ekim'deki açıklama sorumuza somut yanıt yok |

## Açıklama (English)

```text
Octopus is a player for IPTV sources you are already authorized to use. Add an Xtream account, an M3U link, or an M3U file from the Files app, and Octopus organizes live channels, movies, and series on iPhone and iPad.

• Three ways to add a source: an Xtream account, an M3U or M3U8 link, or a playlist file imported from Files, iCloud Drive, or connected storage. You can also open an M3U file in Octopus straight from Files, Safari downloads, or Mail.
• Live TV with categories, favorites, search, and program information when your source provides it.
• Movies and series with saved progress, so you can continue where you left off.
• Parental Controls: keep sensitive content and selected categories behind a PIN across lists, search, home shelves, favorites, and the player.
• Playlist PIN: lock any source with its own 4-digit PIN. A locked source asks for its PIN again whenever Octopus returns from the background.
• Source check: review local catalog counts, duplicate stream keys, and missing guide or artwork fields, then share a support report yourself. The report leaves out addresses, credentials, content titles, and PINs.
• Playback options: audio and subtitle tracks, picture fit, and live buffering. A compatibility engine opens formats the native iOS player cannot.
• Accessibility: player controls stay on screen while VoiceOver or Switch Control is running, and you can turn off auto-hiding controls in Settings.
• Sample library: explore the app with openly licensed short films before adding your own source.

Octopus does not provide channels, subscriptions, or a content catalog, and it does not sell or link to IPTV services. Content, program information, and playback compatibility depend on your source and device.
```

> ⚠️ PiP/AirPlay cümlesi bilinçli olarak çıkarıldı: build 14'te fiziksel
> cihazda doğrulanmadı. Cihazda doğrulanırsa şu cümle eklenebilir:
> "Picture in Picture and AirPlay with the native iOS player for compatible streams."

## Diğer alanlar

| Alan | Değer |
|---|---|
| Subtitle | `Your playlists, organized` (değişmez) |
| Promotional Text | `Add your own Xtream account, M3U link, or M3U file. Lock playlists with a PIN, filter sensitive categories, and check your catalog with a local source report.` |
| Keywords | `iptv,xtream,m3u,m3u8,player,live tv,epg,playlist,favorites,parental` |
| Marketing URL | **Boşaltılmalı** — `octopusplayer.com` yalnızca Android/Windows, APK indirme ve "TV'deki kodu girin" anlatıyor; iOS uygulamasıyla çelişir |
| Support URL | `https://octopusplayer.com/support` — sayfada iOS'a özgü bölüm var ama üst menüde "Aktivasyon Kodu" duruyor; iOS'a özel sade bir destek sayfası önerilir |
| Review attachment | 25 Ağustos tarihli "WhatsApp Video" eski binary'yi gösterir; kaldırılmalı, build 14'ün fiziksel cihaz kaydı eklenmeli |

## Review Notes (English, ≤ 4000 karakter)

```text
WHAT OCTOPUS IS
Octopus is a media player for IPTV sources the user is already authorized to use (Xtream accounts, M3U/M3U8 links, or M3U files). It does not sell subscriptions, include channels, or link to IPTV services. Audience: people who already have a legal IPTV or M3U source and want a native iPhone/iPad player with parental controls.

WHAT CHANGED IN BUILD 14
- Removed all reseller/remote-configuration code from the iOS binary: no activation codes, no remotely managed branding, announcements, maintenance screens, support links, or server lists. The app sends no requests to our own servers. The app behaves the same during and after review; nothing is remotely enabled.
- New: import an M3U file from the Files app (Add source > File), or open an .m3u file in Octopus from Files, Safari, or Mail.
- New: Playlist PIN in Settings > Sources (row menu "Set Playlist PIN").
- New: Settings > Player > Auto-Hide Controls; controls never auto-hide while VoiceOver or Switch Control is on.

HOW TO REVIEW (no account needed)
1. Fresh install: tap "Explore Sample Library", read the license information, then "Open Sample Library". It contains two Creative Commons (CC BY 3.0) Blender Foundation films with credits, a sample live channel, a clearly labelled sample guide, and a sample episode list.
2. Movies: play a film, close the player, reopen it to see saved progress. Add a favorite.
3. Live TV: select a channel to start the preview, tap the preview for full screen, open "Channels" to switch channels.
4. M3U link: Settings (gear icon) > tap the active source name in the Source section > + > M3U, enter https://octopusplayer.com/review/test.m3u, then "Save and load content". It lists 11 openly licensed MP4 films as channels.
5. M3U file: in Safari, long-press the same URL and choose "Download Linked File". Then either open the download in Files and share it to Octopus ("Open in Octopus"), or in Octopus go to Sources > + > File > Choose M3U File. Tap "Import and load content".
6. Playlist PIN: on the same Sources screen, tap "..." on a source > Set Playlist PIN. Send the app to the background and reopen it; the source asks for the PIN.
7. Parental Controls: Settings > Parental Controls. The initial PIN is 0000. Unlock, select a category under "Manage protected categories", relock, and confirm the category is hidden everywhere. No age assurance is performed.
8. Source check: Settings > Source check and support report.

DEVICES TESTED FOR BUILD 14
[Doldurulacak: CI simülatörleri ve geliştiricinin fiziksel cihaz modeli/iOS sürümü. Doğrulanmayan cihaz yazılmaz.]

EXTERNAL SERVICES
None operated by us. Network requests go only to the source the user adds, to archive.org/blender.org when the user opens the sample library, and to octopusplayer.com only when the user opens the privacy policy or support links in Safari. No analytics, advertising, or tracking SDKs.

REGIONS
The app works the same in every region.

ATS
User-supplied IPTV providers often serve playlists and streams over HTTP and are outside our control, so an ATS exception is required. Our own links use HTTPS.

THIRD-PARTY MATERIAL
Sample films: Big Buck Bunny and Sintel, (c) Blender Foundation, CC BY 3.0, credited in the app. Users are responsible for the rights to sources they add.
```

## Apple'a yanıt (English) — gönderim onayı ve build 14 doğrulaması sonrası

```text
Hello App Review Team,

Thank you for your review. We have made structural changes in build 14 in response to Guideline 4.3(a), and we would like to explain them.

Octopus is our own codebase. It has never been submitted under another name or account, and no part of it was purchased as an app template. We understand the concern was likely the white-label infrastructure that earlier builds still carried. Build 14 removes all of it. The binary no longer contains reseller activation codes, remotely managed branding, announcements or maintenance screens, support links, or alternate server lists. It no longer contacts our own servers at all, and the privacy manifest now declares no collected data.

Build 14 also adds features that are specific to iOS and that reviewers can test without an account:
- importing an M3U playlist from the Files app, or opening one in Octopus from Files, Safari, or Mail, with a secure copy into the app container;
- a per-source playlist PIN in Settings > Sources;
- parental controls that apply across lists, search, home shelves, favorites, and the player;
- a local source check that produces a support report without addresses or credentials;
- player controls that stay visible for VoiceOver and Switch Control users.

The Review Notes list step-by-step instructions and a sample library of openly licensed films.

If the app still appears similar to another app, we would be grateful for any detail about which aspect (binary, metadata, or concept) prompted the concern so we can address it directly.

Thank you.
```

> Yanıttaki her iddia build 14 kaynağıyla doğrulanabilir olmalı. CI veya
> cihaz testi başarısız olursa ilgili madde metinden çıkarılır.
