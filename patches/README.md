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
```

Uygulama kaynağında:

```bash
git apply --index /yol/patches/android/0001-dlc-ve-guncelleme-ayri-klasor.patch
git apply --index /yol/patches/android/0002-yasmin-arayuzu.patch
git submodule update --init externals/libdeflate
```

Çekirdek `runtime/scripts/build-shadps4-arm64.sh` ile derlenir. Ayrıntı ve sınamalar: [docs/rapor.md](../docs/rapor.md).

Yamalar GPL-2.0-or-later lisanslıdır, `0002` içindeki değişikliklerin sahipleri `core/upstream-alinanlar.txt` dosyasındadır.
