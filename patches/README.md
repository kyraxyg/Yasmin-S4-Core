# Yamalar

| Klasör | Uygulanacağı kaynak | Commit |
|---|---|---|
| `core/` | [zenithblue-oss/shadps4-arm64](https://github.com/zenithblue-oss/shadps4-arm64) | `be6bc2e` |
| `android/` | [kyraxyg/AetherPS4](https://github.com/kyraxyg/AetherPS4) | `3347fc1` |

Kaynağın klasöründe, sırayla:

```bash
git apply --index /yol/patches/core/0001-dlc-ve-pkg.patch
git apply --index /yol/patches/core/0002-upstream-duzeltmeleri.patch
git apply --index /yol/patches/core/0003-hizlandirma.patch
git apply --index /yol/patches/core/0004-renk-ve-olay-bayragi.patch
git apply --index /yol/patches/core/0005-is-parcaciklari.patch
git apply --index /yol/patches/core/0006-kaynak-izleme.patch
git apply --index /yol/patches/core/0007-bekleme-ve-geri-okuma.patch
git apply --index /yol/patches/core/0008-govde-ici-tablolar.patch
git apply --index /yol/patches/core/0009-konusma-sesleri.patch
```

Uygulama kaynağında:

```bash
git apply --index /yol/patches/android/0001-dlc-ve-guncelleme-ayri-klasor.patch
git apply --index /yol/patches/android/0002-yasmin-arayuzu.patch
git apply --index /yol/patches/android/0003-calisma-paketi-ve-ayri-kimlik.patch
git apply --index /yol/patches/android/0004-ekran-yonu.patch
git apply --index /yol/patches/android/0005-dokunmatik-tuslar.patch
git submodule update --init externals/libdeflate
```

Çalışma paketi (`runtime.zip`) `scripts/calisma-paketi.sh <çekirdek> <uygulama>` ile üretilir. Ardından
uygulama `android/BachataS4` içinde `./gradlew :app:assembleFdroidDebug` ile derlenir. Ayrıntı ve sınamalar: [docs/rapor.md](../docs/rapor.md).

Yamalar GPL-2.0-or-later lisanslıdır, `0002` içindeki değişikliklerin sahipleri `core/upstream-alinanlar.txt` dosyasındadır.

## GitHub'da derleme

`.github/workflows/apk.yml` yamalar veya betikler değiştiğinde APK'yı kendiliğinden derler. Bitince APK,
Actions sekmesinde ilgili çalışmanın altındaki **Artifacts** bölümünde 30 gün durur.

- **İmza:** `YASMIN_IMZA` adlı gizli değer (Settings > Secrets and variables > Actions) imza dosyasının base64
  metnidir. Tanımlı değilse APK geçici bir imzayla derlenir ve kurulu Yasmin'in üstüne kurulamaz.
- **Kaynak depoları:** Taşınır veya silinirse yeni adresler aynı sayfanın Variables bölümüne `CEKIRDEK_ADRESI`
  ve `UYGULAMA_ADRESI` olarak yazılır. Yeni depoda tablodaki commit bulunmalıdır.

Bilgisayarda aynı adımlar (Ubuntu 24.04, node 20+):

```bash
sudo bash scripts/derleme-paketleri.sh
bash scripts/kaynak-hazirla.sh cekirdek core
bash scripts/kaynak-hazirla.sh uygulama app
bash scripts/calisma-paketi.sh core app
```
