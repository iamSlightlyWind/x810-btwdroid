#!/usr/bin/env bash
# Stage the same SHA-256 verified GPU/VPU firmware as the X810 boot image.
# Built-in drivers can request it again after switch-root or during resume.
set -euo pipefail
umask 022

project_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
lock="$project_dir/kernel/SOURCE.lock"
package_files="$project_dir/packages/x810-device-support/files"
target="${1:-$package_files}/usr/lib/firmware/qcom"

die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
[[ $# -le 1 ]] || die "usage: $0 [destination-root]"
mapfile -t repos < <(sed -n 's/^kernel_repository=//p' "$lock")
mapfile -t commits < <(sed -n 's/^kernel_commit=//p' "$lock")
[[ ${#repos[@]} == 1 && ${#commits[@]} == 1 &&
   ${repos[0]} == https://* && ${commits[0]} =~ ^[0-9a-f]{40}$ ]] \
  || die "invalid kernel repository or commit lock"
commit="${commits[0]}"

mkdir -p "$project_dir/work"
work="$(mktemp -d "$project_dir/work/runtime-fw.XXXXXXXX")"
trap 'rm -rf -- "$work"' EXIT
source=""
for candidate in "$project_dir/cache/kernel-build/sources/x810-fedroid-$commit" \
                 "$project_dir/../x810-fedroid"; do
  # Reuse an exact Git object, never an uncommitted working tree.
  if [[ -e "$candidate/.git" ]] && git -C "$candidate" cat-file -e "$commit^{commit}" 2>/dev/null; then
    source="$candidate"
    break
  fi
done
if [[ -z "$source" ]]; then
  source="$work/source.git"
  git init -q --bare "$source"
  git -C "$source" fetch -q --depth=1 "${repos[0]}" "$commit"
  [[ "$(git -C "$source" rev-parse FETCH_HEAD)" == "$commit" ]] \
    || die "fetched kernel source does not match $commit"
fi

mkdir "$work/input"
git -C "$source" archive "$commit" -- tools/x810-gpu-firmware.py tools/x810-vpu-firmware.py \
  firmware/x810-cyg1 firmware/x810-vpu-cyg1 | tar -xf - -C "$work/input"
python3 "$work/input/tools/x810-gpu-firmware.py" stage \
  --source "$work/input/firmware/x810-cyg1" --dest "$target"
python3 "$work/input/tools/x810-vpu-firmware.py" stage \
  --source "$work/input/firmware/x810-vpu-cyg1/vpu30_4v.mbn" --dest "$target/vpu"
