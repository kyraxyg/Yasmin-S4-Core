#!/usr/bin/env bash
# Yasmin çalışma paketini (runtime.zip) üretir ve uygulama kaynağına yerleştirir.
# Kullanım: calisma-paketi.sh <çekirdek kaynağı> <uygulama kaynağı>
# İki kaynağa da patches/ altındaki yamalar uygulanmış olmalı.
# Gerekenler: Debian/Ubuntu amd64, runtime/scripts/install-debian-runtime-deps.sh içindeki paketler,
# clang/llvm 19+, node 20+.
set -euo pipefail
core=$(cd "$1" && pwd); app=$(cd "$2" && pwd)
jobs=${JOBS:-$(nproc)}
map="-ffile-prefix-map=$core=/usr/src/bachata-s4"

# 1. ARM64 çekirdek (FEX) — varsayılan işlemci çeviricisi
[[ -n "${ARM64_HAZIR:-}" ]] || bash "$core/runtime/scripts/build-shadps4-arm64.sh"

# 2. x86_64 çekirdek — ayarlardan Box64 seçilince kullanılır
x64="$core/runtime/build/shadps4-x86_64"
off=(); for v in XCURSOR XDBE XINPUT XFIXES XRANDR XSCRNSAVER XSHAPE XSYNC XTEST; do off+=("-DSDL_X11_$v=OFF"); done
cmake -S "$core" -B "$x64" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr \
  -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++ -DCMAKE_C_FLAGS="$map" -DCMAKE_CXX_FLAGS="$map" \
  -DCMAKE_EXE_LINKER_FLAGS="-Wl,--build-id=sha1" -DCMAKE_CXX_SCAN_FOR_MODULES=OFF \
  -DCMAKE_AR="$(command -v llvm-ar)" -DCMAKE_RANLIB="$(command -v llvm-ranlib)" \
  -DENABLE_BACHATA_RUNTIME=ON -DENABLE_USERFAULTFD=OFF -DENABLE_DISCORD_RPC=OFF -DENABLE_UPDATER=OFF \
  -DENABLE_TESTS=OFF "${off[@]}" -DSDL_WAYLAND=OFF
cmake --build "$x64" --target shadps4 --parallel "$jobs"

# 3. Uygulama deposunun parçaları
cd "$app"
git submodule update --init --depth 1 runtime/sources/box64
bash runtime/scripts/checkout-component.sh winlator-app https://github.com/JICA98/winlator-app.git \
  72ec347c9ced676e206fbc3762b9d567852cb3e3
bash runtime/scripts/vendor-vortek.sh
mkdir -p runtime/sources/mesa
ln -sfn "$core/externals/vulkan-headers/include" runtime/sources/mesa/include
runtime/scripts/build-box64-host.sh
runtime/scripts/build-vortek-client.sh

# 4. Çekirdekleri paketleyicinin beklediği yere koy (hata ayıklama bilgisi atılır)
needed() { readelf -d "$1" | sed -n 's/.*Shared library: \[\([^]]*\)\].*/\1/p' | LC_ALL=C sort -u; }
b=runtime/build
mkdir -p $b/shadps4-arm64-stage/bin $b/shadps4-stage/bin $b/fexcore-smoke-stage/bin
aarch64-linux-gnu-strip -o $b/shadps4-arm64-stage/bin/shadps4-arm64 "$core/$b/shadps4-arm64/shadps4"
needed "$core/$b/shadps4-arm64/shadps4" > $b/shadps4-arm64-stage/needed.txt
strip -o $b/shadps4-stage/bin/shadps4 "$x64/shadps4"
needed "$x64/shadps4" > $b/shadps4-stage/needed.txt
cp "$core/$b/fexcore-smoke-stage/bin/"* $b/fexcore-smoke-stage/bin/

# 5. Sistem kitaplıklarını topla, paketle, denetle
node runtime/scripts/stage-debian-runtime.mjs
node runtime/scripts/package-runtime.mjs
node runtime/tests/verify-runtime.mjs
