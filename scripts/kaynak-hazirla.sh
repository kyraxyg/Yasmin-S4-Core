#!/usr/bin/env bash
# Kaynağı sabit commit'ten indirir, patches/ altındaki yamaları uygular, gereken alt modülleri çeker.
# Kullanım: kaynak-hazirla.sh cekirdek|basliklar|uygulama <hedef klasör>
#   cekirdek   çekirdeğin tamamı
#   basliklar  çekirdekten yalnızca Vulkan başlıkları (paketleme adımına yeter)
#   uygulama   Android uygulaması
set -euo pipefail
tur=$1; hedef=$2
yamalar=$(cd "$(dirname "${BASH_SOURCE[0]}")/../patches" && pwd)

case $tur in
  cekirdek|basliklar)
    adres=${CEKIRDEK_ADRESI:-https://github.com/zenithblue-oss/shadps4-arm64}
    commit=be6bc2e9c60799e071dd2fafa6216e8d80ec619c; klasor=core ;;
  uygulama)
    adres=${UYGULAMA_ADRESI:-https://github.com/kyraxyg/AetherPS4}
    commit=3347fc13f19860855ce91b66356940989ea6b6a6; klasor=android ;;
  *) echo "bilinmeyen tür: $tur" >&2; exit 64 ;;
esac

# Ağ kesintisi bütün derlemeyi düşürmesin.
yinele() { local i; for i in 1 2 3; do "$@" && return; sleep $((i * 10)); done; return 1; }

git init -q "$hedef"
cd "$hedef"
git remote add origin "$adres"
yinele git fetch -q --depth 1 origin "$commit"
git checkout -q --detach FETCH_HEAD
for yama in "$yamalar/$klasor"/*.patch; do
  echo "yama: ${yama##*/}"
  git apply --index "$yama"
done

case $tur in
  basliklar) moduller=(externals/vulkan-headers) ;;
  uygulama) moduller=(externals/libdeflate externals/winlator-app) ;;
  cekirdek)
    # Yalnızca Windows, macOS ve BSD derlemelerinin kullandıkları atlanır.
    mapfile -t moduller < <(git config -f .gitmodules --get-regexp '\.path$' | cut -d' ' -f2 |
      grep -vxE 'externals/(epoll-shim|ext-wepoll|mesa-kosmickrisp|libadrenotools)') ;;
esac
# --force: yarıda kesilen bir indirmeden sonra git, boş kalan klasörü tamamlanmış sayabiliyor.
yinele git submodule --quiet update --init --force --depth 1 --jobs 8 "${moduller[@]}"
if [[ $tur == cekirdek ]]; then
  yinele git -C externals/sirit submodule --quiet update --init --force --depth 1
  yinele git -C externals/zydis submodule --quiet update --init --force --depth 1
fi
