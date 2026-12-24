#!/usr/bin/env bash
# Ubuntu 24.04 (amd64) üzerinde çekirdeği ve çalışma paketini derlemek için gerekenleri kurar. Kök ister.
# Kurulan kitaplıklar aynı zamanda runtime.zip içine girer, bu yüzden liste iki mimaride de açık yazılıdır.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
. /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 24.04 ]] || { echo "Ubuntu 24.04 gerekli" >&2; exit 1; }

# arm64 paketleri ayrı sunucuda durur; var olan kaynakları amd64'e bağla.
dpkg --add-architecture arm64
sed -i '/^Architectures:/d; s/^Types:.*/&\nArchitectures: amd64/' /etc/apt/sources.list.d/ubuntu.sources
cat > /etc/apt/sources.list.d/ubuntu-arm64.sources <<'S'
Types: deb
Architectures: arm64
URIs: http://ports.ubuntu.com/ubuntu-ports/
Suites: noble noble-updates noble-security
Components: main universe
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
S

araclar=(ca-certificates git curl file patchelf pkg-config python3 python3-pyelftools cmake ninja-build nasm perl
  clang-19 llvm-19 lld-19 gcc g++ g++-14 gcc-aarch64-linux-gnu g++-14-aarch64-linux-gnu g++-aarch64-linux-gnu
  binutils binutils-aarch64-linux-gnu xz-utils zstd zip unzip xkb-data)
ortak=(libc6 libgcc-s1 libstdc++6 libvulkan1 libudev1 libuuid1 libx11-6 libx11-xcb1 libxcursor1 libxext6
  libxfixes3 libxi6 libxrandr2 libxrender1 libxss1 libxcb1 libxcb-dri3-0 libxcb-present0 libxcb-randr0
  libxcb-render0 libxcb-shm0 libxcb-sync1 libxau6 libxdmcp6 libxkbcommon0 libdbus-1-3 libsystemd0 zlib1g
  libdrm2 libcap2 libudev-dev uuid-dev libx11-dev libxext-dev)
amd64=(libsdl2-dev libsdl2-2.0-0 libvulkan-dev libasound2-dev libpulse-dev libdbus-1-dev libegl-dev libgl-dev
  libgles-dev libdrm-dev libgbm-dev)

apt-get -o Acquire::Retries=3 update -q
# İki mimarinin kitaplıkları aynı sürümde olmak zorunda; önce kurulu olanları güncelle.
apt-get -o Acquire::Retries=3 upgrade -yq --no-install-recommends
apt-get -o Acquire::Retries=3 install -yq --no-install-recommends "${araclar[@]}" \
  "${ortak[@]/%/:amd64}" "${ortak[@]/%/:arm64}" "${amd64[@]/%/:amd64}"

# Derleme betikleri sürümsüz adları arar.
for arac in clang clang++ ld.lld lld llvm-ar llvm-ranlib llvm-objcopy; do
  ln -sfn "/usr/bin/$arac-19" "/usr/local/bin/$arac"
done
