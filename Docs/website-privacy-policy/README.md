# Gizlilik politikası sayfası — build 14 güncellemesi

**Neden:** Canlı sayfanın "03a. iOS Service Requests" bölümü, iOS uygulamasının
Hızlı Kurulum ile aktivasyon kodu gönderdiğini ve IP/teknik kayıt tutulduğunu
söylüyor. Build 14'te bu davranış yok; App Store gizlilik etiketi "Data Not
Collected". Politika ile uygulama davranışı aynı olmalı (Guideline 5.1.1).

| Dosya | Açıklama |
|---|---|
| `live-2026-12-07.html` | 7 Aralık 2026'da canlıdan alınan kopya. SHA-256 `7a01c357874dbdaad239f802de422966c7629c24be760f3c14080992f2b49505`, 23.056 bayt. `C:\qruze_player\octopus-public-site\privacy-policy\index.html` ile bayt bayt aynı. |
| `index.html` | Yayınlanacak sayfa. SHA-256 `3282fc66f833463d4fc91d223605adf5d89d0fe9bdc8ab64702bbc8e0b5b5865`, 22066 bayt. |

Değişenler (başka hiçbir şey değişmedi; stil, menü, diğer bölümler ve iletişim
korunur):
- "Last updated / Son güncelleme" → 7 December 2026 / 7 Aralık 2026
- Bölüm 03 başlığı (EN/TR) → "(Android, Android TV, Windows)" eklendi
- Bölüm 03a (EN/TR) → "iOS App / iOS Uygulaması": sunucuya istek yok, veriler
  cihazda, parola Keychain'de, örnek kitaplık archive.org/blender.org'dan
- Bölüm 01'deki 3a çapraz bağlantı cümlesi (EN/TR)

## Yayınlama adımları

1. `Docs/website-privacy-policy/index.html` dosyasını sitenin kaynağına kopyala:
   `C:\qruze_player\octopus-public-site\privacy-policy\index.html`
2. Siteyi her zamanki gibi derle/dağıt (önceki sürüm `dist/octopusplayer-public`
   klasörüyle yayınlanmıştı) veya dosyayı sunucudaki
   `/privacy-policy/index.html` üzerine yükle.
3. Doğrula (önbellek temizlendikten sonra):

```bash
curl -sL https://octopusplayer.com/privacy-policy/ | sha256sum
```

   Beklenen: `3282fc66f833463d4fc91d223605adf5d89d0fe9bdc8ab64702bbc8e0b5b5865`. CDN/önbellek araya HTML ekliyorsa hash değişebilir;
   o durumda sayfada "iOS App" başlığı ve "does not send any requests to
   Octopus servers" cümlesi görünmeli, "When using Quick Setup on iOS" cümlesi
   görünmemeli.

İsteğe bağlı: iletişim bölümündeki kişisel Gmail adresi yerine
`app@octopusplayer.com` kullanmak tutarlılık sağlar; bu dosyada değiştirilmedi.
