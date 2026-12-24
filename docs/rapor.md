# İnceleme raporu

Çekirdek kaynağı bu depoda değil. Bu yüzden değişiklikler `patches/` altında, uygulanacakları kaynağın üstüne yama olarak duruyor.

## 1. PKG desteği: eklendi

`--pkg-info` paketi tanır, `--install-pkg` kurar. Yalnızca varsayılan parolayla paketlenmiş fPKG'ler açılır. Konsol anahtarı kullanılmaz, mağaza PKG'leri reddedilir.

| Paket | Kurulduğu yer |
|---|---|
| Oyun | `games/CUSAxxxxx` |
| Güncelleme | `games/CUSAxxxxx-patch` |
| Eklenti | `addcont/CUSAxxxxx/<etiket>` |

Denenen: LibOrbisPkg ile üretilmiş oyun, güncelleme ve eklenti paketleri; 155 MB'lık oyunun bütün dosyaları kaynağıyla aynı çıktı. Rastgele bozulmuş 6.379 pakette çökme olmadı. **Gerçek bir oyun paketiyle denenmedi.**

## 2. DLC hatası: nedeni bulundu, düzeltildi

Android uygulaması güncelleme ve eklentileri oyunun klasörünün üzerine açıyordu (`ContentImporter.overlayStaging`). Eklentinin `sce_sys/param.sfo` dosyası oyununkinin yerine geçiyor, uygulama da adı bu dosyadan yeniden okuyordu. Ratchet & Clank bu yüzden "The Bouncer" olarak görünüyordu. Çekirdek de oyunu eklentinin sürümü ve özellikleriyle başlatıyordu.

- **Uygulama:** eklenti ve güncelleme kendi klasörüne gider, oyunun klasörüne hiç yazılmaz. Kütüphane, eklentinin adını oyuna vermez ve `-patch` klasörünü ayrı oyun saymaz.
- **Çekirdek:** eklentiye ait `param.sfo` atlanır. Eklenti listesi, bağlama ve ayırma upstream ile aynı davranır.
- **Eskiden bozulmuş kurulumlar:** oyunun asıl `param.sfo` dosyası kaybolduğu için kendiliğinden düzelmez. Oyunun PKG'sini yeniden kurmak yeterlidir, "zaten kurulu" hatası bu durumda verilmez. Eklentiyi de yeniden kurun.

Uygulama yaması 0.1.8 kaynağı içindir. Sonraki sürümlerin uygulama kaynağı açık değil, aynı hatanın onlarda da aynı yerde olduğu doğrulanmadı.

## 3. Hızlandırma: kararlar

| Sıra | Konu | Karar |
|---|---|---|
| 1 | Derlenen Vulkan boru hatları Android'de hiç saklanmıyor, her açılışta yeniden derleniyor | **Yapıldı.** Oyun ve sürücü başına saklanır, sürücü değişince ya da dosya bozulunca atılır. `YASMIN_NO_DRIVER_CACHE=1` kapatır |
| 2 | Her sistem çağrısında kilit alınıyor | **Yapıldı.** Arama x86'da tek iş parçacığında 34 ns'den 2 ns'ye, üç iş parçacığında 309 ns'den 3,5 ns'ye indi |
| 3 | FEX ayarları çekirdeğe ulaşmıyor (`TSOEnabled`, `Multiblock` vb. hep varsayılan) | Sırada. Oyun başına ayar olmalı, TSO'yu kapatmak bazı oyunları bozar |
| 4 | Gölgelendirici çevirileri de her açılışta yineleniyor | Sırada. Önbellek, oyunun bellek adreslerini sakladığı için çöküyor; önce o biçim düzeltilmeli |
| 5 | Günlük yazımı varsayılan olarak eşzamanlı | Uygulama zaten kapatıyor, çekirdekte değişiklik gerekmedi |
| 6 | Boru hattı derlemesi çizim iş parçacığını bekletiyor | Sonra. Eşzamansız derleme eksik çizim riski taşır |
| 7 | Her çizim geçişinde görüntü belleğe yazılıp geri okunuyor (Adreno'da pahalı) | Sonra. Kazancı büyük olabilir, cihazda profil gerekir |
| 8 | Derlemede işlemciye özel seçenek ve LTO yok | Sonra. Hedef cihaz listesi belli olunca |

1 ve 2'nin oyunlardaki kare hızına etkisi ölçülmedi.

## 4. Upstream

Çatallanma noktası 22 Haziran 2026. O günden 0.22.1'e kadar 687 commit var. Hepsi tek tek denendi:

| Sonuç | Commit |
|---|---|
| Alındı | 167 |
| Çakışmasız uygulandı ama alınmadı (Windows, macOS, NVIDIA, x86 yamaları, büyük yeniden yazımlar) | 65 |
| Derlemeyi bozdu, çıkarıldı | 10 |
| Çakıştı | 392 |
| Kaynak kodu değiştirmiyor | 53 |

Alınanların ağırlığı gölgelendirici çevirici, video çekirdeği, ses, kayıt verisi ve çekirdek düzeltmeleri. Tam liste `patches/core/upstream-alinanlar.txt` içinde.

Çakışan commitlerin çoğu bellek yöneticisi, bağlayıcı ve ağ katmanının yeniden yazımına bağlı. Bunları almak için çatalın tamamını yeni sürüme taşımak gerekir: 209 dosya, 98 çakışma. Bu ayrı bir iş ve cihazda oyun oyun deneme ister.

## 5. Arayüz

Taslak `docs/ui/mockup.html`. İlk taslak orijinalin bazı işlevlerini atladığı için bırakıldı. İkincisi 0.1.8 kaynağının envanteri üstüne kuruldu: 93 çekirdek ve 118 Box64 ayarının tamamı, zip'ten sürücü ekleme, oyuna özel sürücü ve ayar, kumanda ve dokunmatik düzeni. Denetim listesi her işlevin taslaktaki yerini gösterir.

- Kod isteyen ayarlar adlarıyla açılır liste oldu. Konsol dili 31 dili gösterir, karşılıklar çekirdeğin kendi tablosundan alındı.
- Renk düzeltmesi 0.1.8 kaynağında ve çekirdekte yok, eklenmesi gerekir.
- 0.1.8'den sonraki uygulama sürümlerinin kaynağı kapalı. PS5 desteği gibi yeni ekranlar taslakta yok.

## 6. İncelenen diğer depolar

- **AetherPS4:** iOS portu, ama `android/BachataS4` altında 0.1.8 uygulamasının tam kaynağı var. Yeni arayüz bunun üstüne kurulabilir. **Kaynak başka bir yere alınmadan silmeyin.** İçindeki `PkgRsa.kt` ve `keys.h`, yayımlanmış sahte paket anahtarlarını taşıyor; buradaki okuyucunun onlara ihtiyacı yok.
- **Bachata-S4-Plus:** kaynak yok, APK üzerinde smali değişiklikleri. Alınacak kod bulunmadı.
- **mrbin:** PKG'yi açmadan tanıma, duraklatma ve yarım klasör bırakmama fikirleri taslağa girdi.

## Doğrulama

- Üç yama birlikte ARM64 olarak derlendi ve bağlandı (clang 19, FEX açık).
- Derlenen çekirdek, ARM64 öykünücüsünde örnek oyun, güncelleme ve eklentiyi doğru klasörlere kurdu.
- Android `core:data` testleri: 69 testin hepsi geçti. Uygulamanın Kotlin kodu derlendi.
- Deponun kaynak testleri: 48 dosyanın 18'i değişiklikten önce de geçmiyordu, yamalar yeni hata eklemedi.
- **APK üretilmedi, telefonda hiçbir oyun açılmadı.** APK için Debian çalışma ortamının ve grafik sürücüsünün de paketlenmesi gerekir.
