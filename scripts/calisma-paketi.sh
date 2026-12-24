#!/usr/bin/env bash
# Yasmin çalışma paketini (runtime.zip) üretir ve uygulama kaynağına yerleştirir.
# Kullanım: calisma-paketi.sh <çekirdek kaynağı> <uygulama kaynağı> [adım]
#   arm64    ARM64 çekirdek (uygulama kaynağı gerekmez, "-" yazın)
#   x86_64   x86_64 çekirdek (uygulama kaynağı gerekmez, "-" yazın)
#   paket    derlenmiş çekirdeklerden paketi oluşturur
#   verilmezse hepsi sırayla
# Kaynakları kaynak-hazirla.sh, gerekenleri derleme-paketleri.sh hazırlar; ayrıca node 20+ gerekir.
set -euo pipefail
core=$(cd "$1" && pwd)
adim=${3:-hepsi}
jobs=${JOBS:-$(nproc)}
map="-ffile-prefix-map=$core=/usr/src/bachata-s4"
b=runtime/build
needed() { readelf -d "$1" | sed -n 's/.*Shared library: \[\([^]]*\)\].*/\1/p' | LC_ALL=C sort -u; }

# 1. ARM64 çekirdek (FEX), varsayılan işlemci çeviricisi. Hata ayıklama bilgisi atılır.
if [[ $adim == arm64 || $adim == hepsi ]]; then
  bash "$core/runtime/scripts/build-shadps4-arm64.sh"
  aarch64-linux-gnu-strip "$core/$b/shadps4-arm64-stage/bin/shadps4-arm64"
fi

# 2. x86_64 çekirdek, ayarlardan Box64 seçilince kullanılır
if [[ $adim == x86_64 || $adim == hepsi ]]; then
  x64="$core/$b/shadps4-x86_64"
  off=(); for v in XCURSOR XDBE XINPUT XFIXES XRANDR XSCRNSAVER XSHAPE XSYNC XTEST; do off+=("-DSDL_X11_$v=OFF"); done
  cmake -S "$core" -B "$x64" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr \
    -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++ -DCMAKE_C_FLAGS="$map" -DCMAKE_CXX_FLAGS="$map" \
    -DCMAKE_EXE_LINKER_FLAGS="-Wl,--build-id=sha1" -DCMAKE_CXX_SCAN_FOR_MODULES=OFF \
    -DCMAKE_AR="$(command -v llvm-ar)" -DCMAKE_RANLIB="$(command -v llvm-ranlib)" \
    -DENABLE_BACHATA_RUNTIME=ON -DENABLE_USERFAULTFD=OFF -DENABLE_DISCORD_RPC=OFF -DENABLE_UPDATER=OFF \
    -DENABLE_TESTS=OFF "${off[@]}" -DSDL_WAYLAND=OFF
  cmake --build "$x64" --target shadps4 --parallel "$jobs"
  mkdir -p "$core/$b/shadps4-stage/bin"
  strip -o "$core/$b/shadps4-stage/bin/shadps4" "$x64/shadps4"
  needed "$x64/shadps4" > "$core/$b/shadps4-stage/needed.txt"
fi
[[ $adim == paket || $adim == hepsi ]] || exit 0

# 3. Uygulama deposunun parçaları
cd "$2"
git submodule update --init --depth 1 runtime/sources/box64
bash runtime/scripts/checkout-component.sh winlator-app https://github.com/JICA98/winlator-app.git \
  72ec347c9ced676e206fbc3762b9d567852cb3e3
bash runtime/scripts/vendor-vortek.sh
mkdir -p runtime/sources/mesa
ln -sfn "$core/externals/vulkan-headers/include" runtime/sources/mesa/include
runtime/scripts/build-box64-host.sh
runtime/scripts/build-vortek-client.sh

# 4. Çekirdekleri paketleyicinin beklediği yere koy
for stage in shadps4-arm64-stage shadps4-stage fexcore-smoke-stage; do
  rm -rf "${b:?}/$stage"
  cp -a "$core/$b/$stage" "$b/$stage"
done
# İndirilen derleme çıktılarında çalıştırma izni kaybolur.
chmod 755 $b/{shadps4-arm64-stage,shadps4-stage,fexcore-smoke-stage}/bin/*

# 5. Sistem kitaplıklarını topla, paketle, denetle
node runtime/scripts/stage-debian-runtime.mjs
node runtime/scripts/package-runtime.mjs
node runtime/tests/verify-runtime.mjs
