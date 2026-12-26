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

## 5. Arayüz: gerçek uygulamaya yazıldı

Yama `patches/android/0002-yasmin-arayuzu.patch`, görüntüler `docs/ui/ekranlar/`, onaylanan taslak `docs/ui/mockup.html`.

- **Ayarlar:** 88 çekirdek ve 118 Box64 ayarının tamamı Türkçe ad, açıklama ve arama ile. Kod isteyenler açılır liste. Taslaktaki 93 sayısı yanlıştı: beş ayar bu çekirdekte yok.
- **Oyuna özel:** ayar, sürücü, renk düzeltmesi, Adreno turbo, kumanda ve dokunmatik düzen genelden ayrı seçilir.
- **Sürücüler:** gömülü Turnip sürücüleri her sürümde listede, zip ile yenisi eklenir.
- **Renk düzeltmesi:** oyun içi menüden canlı değişir, o oyuna kaydedilir.
- **Kayıtlar (yeni):** yedekle, geri yükle, dışa ve içe aktar.

Orijinal uygulamada bulunup düzeltilen hatalar:

- Kumanda eşlemesi kaydediliyor ama oyuna hiç gitmiyordu.
- Tuşlar sırayla tanıtılırken basılı kalan çubuk sonraki tuşa da yazılıyordu.
- Oyuna özel dokunmatik düzen, genel düzenden değil fabrika düzeninden başlıyordu.
- Oyun kapanırken yeniden başlatma isteği kayboluyordu.
- Oyun kendi isteğiyle kapanınca siyah ekran kalıyordu.

Eksikler: kumanda titreşimi ve hareket algılayıcısı ayarları saklanır, emülatör bunları iletmez. Oyunu gerçekten duraklatma yok. "Uyumluluk raporu gönder" alınmadı.

## 6. İncelenen diğer depolar

- **AetherPS4:** iOS portu, ama `android/BachataS4` altında 0.1.8 uygulamasının tam kaynağı var. Yeni arayüz bunun üstüne kurulabilir. **Kaynak başka bir yere alınmadan silmeyin.** İçindeki `PkgRsa.kt` ve `keys.h`, yayımlanmış sahte paket anahtarlarını taşıyor; buradaki okuyucunun onlara ihtiyacı yok.
- **Bachata-S4-Plus:** kaynak yok, APK üzerinde smali değişiklikleri. Alınacak kod bulunmadı.
- **mrbin:** PKG'yi açmadan tanıma, duraklatma ve yarım klasör bırakmama fikirleri taslağa girdi.

## Doğrulama

- Çekirdek yamaları birlikte ARM64 olarak derlendi ve bağlandı (clang 19, FEX açık). Örnek oyun, güncelleme ve eklenti ARM64 öykünücüsünde doğru klasörlere kuruldu.
- Uygulamanın 343 birim testi geçti. İki sürüm türü (F-Droid, Play) derlendi.
- Uygulamanın tamamı Robolectric üzerinde açıldı: ekranlar arası gezinti, yön tuşları, başlatma, oyun içi menü, çökme, yeniden başlatma ve temiz çıkış denendi.
- Çalışma paketi üretildi (535 dosya): ARM64 ve x86_64 çekirdek, Box64, Vortek istemcisi, Ubuntu 24.04 kitaplıkları (glibc 2.39). Uygulamanın kendi kurucusu paketi kurdu, bütün özetler tuttu, ilk açılış ekranı "Her şey hazır" dedi.
- Paket ARM64 öykünücüsünde (QEMU, Cortex-A76) uygulamanın kullandığı komutla çalıştırıldı. OpenOrbis ile derlenen gerçek bir PS4 programı FEX üzerinden açıldı ve yazılımsal Vulkan ile ekrana kare bastı.
- Elle kırmızı/mavi takası aynı sahnede denendi: kırmızı görüntü maviye döndü. Android'in ekran sunucusu pikselleri ters okuduğu için çekirdek önceden çevirir; sıradan X sunucusunda bu yüzden ters görünür.
- Box64, x86_64 deneme programını çalıştırdı. x86_64 çekirdek derlendi, ama Box64 ile oyun açılışı denenmedi.
- QEMU 8.2.2, `STLUR` komutunda eksi konumu yanlış hesaplıyor. Bu komutu kullanan işlemci modellerinde (A710, max) örnek program bu yüzden çöküyor; hata öykünücünün.
- FEX'in kendi sınaması Cortex-A710 modelinde geçti, A76 modelinde `Bus error` ile durdu. Sistemin kendi kitaplıklarıyla da aynı oluyor; nedeni bulunmadı.
- APK: `com.yasmin.s4`, 175 MB. Orijinal Bachata ile yan yana kurulur, onun oyunlarını görmez.
- **Telefonda doğrulanmayanlar:** FPS kazancı, Adreno turbo, Turnip sürücüleri, Android'deki renkler ve gerçek oyun paketleri cihazda sınanmalı.

## İlk cihaz denemesi: AYN Odin 3 (Snapdragon 8 Elite, Android 15)

Çekirdek ve Turnip açıldı, Ratchet & Clank 01.09 güncellemesiyle tanındı, ama siyah ekranda kaldı.

- **Neden:** FEX köprüsü 1 ile 4095 arasındaki her işaretçi değerini geçersiz adres sayıp çağrıyı reddediyordu. Oyunlar yeni iş parçacığına çoğu zaman adres yerine sıra numarası verir. Günlükte iki dörtlü grubun her birinde 1, 2 ve 3 numaralı işçiler açılmamış; oyun tek kare gönderip durmuş. Hata özgün çekirdekte de var.
- **Düzeltme:** `patches/core/0005-is-parcaciklari.patch`. Aynı davranış küçük bir PS4 programıyla eski çekirdekte üretildi, yenisinde dört işçi de açılıp işini bitirdi. (QEMU bu denemelerin yarısından çoğunda kendi içinde çöküyor; eski çekirdekte de aynı.) İkinci denemede oyun bu noktayı geçti.
- **Yeni kayıt:** Oyun 10 ve 30 saniye kare göndermezse günlüğe `BACHATA_STALL` satırları yazılır: hangi iş parçacığı hangi işlevde bekliyor.
- **Ekran yönü:** Uygulama varsayılan olarak dikeye kilitliydi. Artık cihazı izler; menüdeki düğme otomatik, yatay ve dikey arasında geçer (`patches/android/0004-ekran-yonu.patch`).

### İkinci deneme: açılıştan 4 saniye sonra çökme

- **Neden:** `0x479ce9a9` hesaplama gölgelendiricisi çevrilirken bir resim kaynağının adresi izlenemedi ve çekirdek kendini durdurdu (çıkış 133). Özgün çekirdekte iki kalıp bu hataya yol açıyor: vektör şeridine yalnız bazı dallarda saklanan adres ve `V_READFIRSTLANE_B32` ile taşınan adres. Oyunun hangisini kullandığı günlükten anlaşılmıyor.
- **Düzeltme:** `patches/core/0006-kaynak-izleme.patch` iki kalıbı da izler (shadPS4 #4906, #5074 ve #5059'daki yaklaşım). İzi yine bulunamayan kaynak boş bağlanır, oyun sürer ve gölgelendiricinin kodu günlüğe `BACHATA_SHARP` satırlarıyla yazılır.
- **Sınama:** Rastgele üretilmiş 6000 geçerli gölgelendiricide çökme 27'den 0'a indi, hepsi doğru resmi bağladı. Eskiden çalışanların 5973'ünden 14'ünün çıktısı değişti. `spirv-val` denenen 1226 çıktının hepsini geçerli buldu. Üçüncü denemede oyun bu noktayı geçti.

### Üçüncü deneme: başlık ekranı açıldı, "Yeni oyun"dan sonra dondu

Oyun başlık ekranını 30 fps ile gösterdi. İki ayrı sorun kaldı; düzeltmeleri `patches/core/0007-bekleme-ve-geri-okuma.patch` içinde.

- **Erken çökme (çıkış 133, `condvar.cpp`):** Süresi dolan bir beklemeye geç gelen uyandırma, aynı iş parçacığının sonraki beklemesine denk geliyor ve çekirdek kendini durduruyordu. Artık geç gelen uyandırma yok sayılır, bekleme kalan süresiyle sürer. Aynı kod 9 iş parçacığıyla zorlandığında eski hali 3 denemenin 3'ünde çöktü, yenisi 3'ünde de 8 saniyede yaklaşık 100 bin beklemeyi hatasız bitirdi.
- **"Yeni oyun" donması:** Bu bir çökme değil. GPU boştaydı, oyunun ana ve çizim iş parçacıkları kendi kodlarında dönüp bir şey bekliyordu. En güçlü aday, GPU'nun yazdığı doğrusal resimlerin oyuna geri verilmemesi: shadPS4 #3741 aynı yerde donmayı, #4887 bu oyunun geri okumaya ihtiyacı olduğunu anlatıyor. Geri okuma Ratchet & Clank'te artık hep açık ve veri, "GPU bitti" işaretinden önce yazılıyor. **Nedenin bu olduğu günlükten kanıtlanmadı; cihazda denenmeli.** Geri okuma GPU'yu beklettiği için kare hızını düşürebilir.
- **Yeni kayıt:** Donma sürerse `BACHATA_STALL sample` satırları, dönen iş parçacığının tam yerini, yazmaçlarını ve çevresindeki kodu yazar. Bilerek sonsuz döngüye giren bir PS4 programında döngüyü doğru gösterdi.

### Dördüncü deneme: "Yeni oyun" geçildi, yükleme ekranında çökme

Önceki donma görülmedi, oyun yükleme ekranına geldi ve orada durdu (çıkış 133, geçersiz adresten okuma).

- **Neden:** Upstream'den alınan #5030 (`S_ADDC_U32`), eldeli toplama kullanmaya başladı; sabit hesaplama geçişi bu işlemi tanımıyordu. Kodunun yanındaki tabloyu program sayacından bulan gölgelendiricilerde adres yarım sabit kaldı ve kaynak arayıcı rastgele bellek okudu: kimi zaman boş kaynak bağladı, kimi zaman çöktü. İkinci denemedeki `0x479ce9a9` de aynı nedenden bulunamıyordu; `0006` yalnız belirtiyi gidermişti.
- **Düzeltme:** `patches/core/0008-govde-ici-tablolar.patch`. Eldeli toplama artık hesaplanır. Başka bir nedenle yarım sabit kalan kaynak da çökme yerine boş bağlanır.
- **Sınama:** Rapordaki 11 oyun gölgelendiricisinin 10'u eski kodla masaüstünde çöktü, yeni kodla 11'i de çevrildi, `spirv-val` hepsini geçerli buldu. Çökme anında çevrilen `0xa2ccea43` raporda kod olarak yok; aynı nedenle çöktüğü, okunan adresin biçiminden çıkarıldı.
- **Dokunmatik tuşlar:** Kapatılınca yalnız saydam yapılıyorlardı; yazı gölgeleri siyah kalıyor, görünmeyen PS tuşu menüyü açabiliyordu. Artık ekrandan tamamen kalkarlar (`patches/android/0005-dokunmatik-tuslar.patch`).

### Beşinci deneme: oyun başladı, konuşma sesleri yok

Oyun yükleme ekranını geçti ve oynanabildi; rapor kullanıcının kapatmasıyla bitti, çökme yok. Türkçe ses paketi (`a00s020.tr`) açılmıştı, ama karakterlerin sesi duyulmuyordu.

- **Neden:** Oyun sesi 8 kanallı verir. Android'e giden ses yolu bunun yalnız ön sol ve ön sağ kanalını çalıyor, gerisini atıyordu; konuşma ise orta kanaldadır. Bu özgün Bachata kodundan geliyor ve çevresel ses kullanan her oyunu etkiler.
- **Düzeltme:** `patches/core/0009-konusma-sesleri.patch` orta, yan ve arka kanalları çekirdeğin masaüstü ses yolundaki PS4 oranlarıyla (0,7071) stereoya katar.
- **Sınama:** Yalnız orta kanalda ses olan örnek eski kodda sessiz, yenisinde iki hoparlörde de duyulur. Cihazda henüz dinlenmedi.
