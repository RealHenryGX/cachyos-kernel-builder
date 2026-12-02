#!/usr/bin/env bash
set -euo pipefail

root_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
source_dir=${1:?usage: build.sh SOURCE_DIR}
output_dir=${2:-"$root_dir/artifacts"}

mkdir -p "$output_dir/packages"
source_dir=$(cd "$source_dir" && pwd)
output_dir=$(cd "$output_dir" && pwd)
cd "$source_dir/linux-cachyos"
target_modules="$output_dir/target.modules"

sed -i '/^makedepends=(/,/^)/ { /^[[:space:]]*pahole[[:space:]]*$/d; }' PKGBUILD
grep -Eq '^[[:space:]]*"config"[[:space:]]*$' PKGBUILD
sed -i '/^[[:space:]]*"config"[[:space:]]*$/a\    "0002-iwlwifi-disable-lar.patch"' PKGBUILD
_localmodcfg=yes _localmodcfg_path="$target_modules" \
  env -u CI -u GITHUB_RUN_ID makepkg --skipchecksums --syncdeps --noconfirm --needed
kernel_config=$(find "$source_dir/linux-cachyos/pkg" -type f -path '*/usr/lib/modules/*/build/.config' -print -quit)
[[ -n "$kernel_config" && -f "$kernel_config" ]]
cp -a "$kernel_config" "$output_dir/kernel.config"
cp -a ./*.pkg.tar.* "$output_dir/packages/"
kernel_package=$(printf '%s\n' "$output_dir"/packages/linux-cachyos-*.pkg.tar.* | head -n 1)
package_listing=$(tar --zstd -tf "$kernel_package")
grep -Eq '/kernel/drivers/md/dm-integrity\.ko\.(zst|xz|gz)$' <<<"$package_listing"
(
  cd "$output_dir/packages"
  sha256sum ./*.pkg.tar.* > SHA256SUMS
)

printf 'packages written to %s\n' "$output_dir/packages"
