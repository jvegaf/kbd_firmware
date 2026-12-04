#!/usr/bin/env bash
#
# Build a Vial/QMK keymap inside the QMK CLI Docker image.
#
# This is needed because the host has no `qmk` CLI, and because
# `make vial-qmk-init` links the keymaps directory into the build tree with an
# absolute symlink that points outside the Docker bind mount. Inside the
# container that symlink dangles, so here the keymaps are *copied* into the
# mounted tree instead.
#
# Usage:
#   [kb=<keyboard>] [kr=<revision>] [km=<keymap>] [IMAGE=<image>] ./docker-build.sh
#
# Environment:
#   kb     Keyboard name, e.g. crkbd.                     (required)
#   kr     Keyboard revision, e.g. rev4_1/standard.       (optional)
#   km     Keymap name, e.g. vial.                        (required)
#   IMAGE  Docker image. Default: ghcr.io/qmk/qmk_cli:latest
#
# Example:
#   kb=crkbd kr=rev4_1/standard km=vial ./docker-build.sh

set -euo pipefail

usage() {
	cat <<'EOF'
Usage: [kb=<keyboard>] [kr=<revision>] [km=<keymap>] [IMAGE=<image>] ./docker-build.sh

Build a Vial/QMK keymap inside the QMK CLI Docker image.

Environment:
  kb     Keyboard name, e.g. crkbd.                     (required)
  kr     Keyboard revision, e.g. rev4_1/standard.       (optional)
  km     Keymap name, e.g. vial.                        (required)
  IMAGE  Docker image. Default: ghcr.io/qmk/qmk_cli:latest

Example:
  kb=crkbd kr=rev4_1/standard km=vial ./docker-build.sh
EOF
}

die() {
	printf 'error: %s\n' "$*" >&2
	exit 1
}

case "${1:-}" in
-h | --help | help)
	usage
	exit 0
	;;
esac

kb="${kb:-}"
kr="${kr:-}"
km="${km:-}"
IMAGE="${IMAGE:-ghcr.io/qmk/qmk_cli:latest}"

[[ -n "${kb}" ]] || die "environment variable 'kb' is required (e.g. kb=crkbd)"
[[ -n "${km}" ]] || die "environment variable 'km' is required (e.g. km=vial)"

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

qmk_tree="${repo_root}/src/vial-kb/vial-qmk"
kb_src="${repo_root}/keyboards/${kb}/qmk/qmk_firmware"
keymaps_src="${repo_root}/keyboards/${kb}/vial-kb/vial-qmk/keymaps"
artifact_dir="${repo_root}/keyboards/${kb}/vial-kb/vial-qmk/.build"
tmp_dir="${qmk_tree}/keyboards/tmp/${kb}"

# `make tmp/<kb>[/<kr>]:<km>` inside the container
target="tmp/${kb}${kr:+/${kr}}"

# QMK names artifacts after the keyboard target with `/` replaced by `_`.
file="$(printf '%s' "${kb}${kr:+_${kr}}_${km}" | tr '/' '_')"
build_prefix="tmp_${file}"

[[ -d "${qmk_tree}" ]] || die "vial-qmk tree not found at ${qmk_tree} (run 'make git-submodule')"
[[ -d "${kb_src}" ]] || die "keyboard definition not found at ${kb_src}"
[[ -d "${keymaps_src}" ]] || die "vial keymaps not found at ${keymaps_src}"
[[ -d "${keymaps_src}/${km}" ]] || die "keymap '${km}' not found at ${keymaps_src}/${km}"
command -v docker >/dev/null 2>&1 || die "'docker' is not installed or not in PATH"

echo "Preparing ${tmp_dir}"
rm -rf "${tmp_dir}"
mkdir -p "${tmp_dir}"
cp -r "${kb_src}/." "${tmp_dir}/"

# Drop the copied keymaps directory (default/via from qmk_firmware) and replace
# it with a real copy of the vial keymaps, so no path escapes the bind mount.
rm -rf "${tmp_dir}/keymaps"

keymaps_dest="${tmp_dir}${kr:+/${kr}}/keymaps"
mkdir -p "$(dirname -- "${keymaps_dest}")"
rm -rf "${keymaps_dest}"
cp -r "${keymaps_src}" "${keymaps_dest}"

mkdir -p "${artifact_dir}"

echo "Building '${target}:${km}' with image ${IMAGE}"
# A non-login shell is required: `bash -l` rewrites PATH from /etc/profile and
# drops the image's own /opt/qmk/bin, which holds both the `qmk` CLI and the
# ARM toolchain the QMK Makefile shells out to.
docker run --rm \
	--user "$(id -u):$(id -g)" \
	-w /qmk_firmware \
	-v "${qmk_tree}:/qmk_firmware:z" \
	--entrypoint bash \
	"${IMAGE}" -c "make ${target}:${km}"

echo "Collecting artifacts"
for ext in bin hex uf2; do
	src="${qmk_tree}/.build/${build_prefix}.${ext}"
	if [[ -f "${src}" ]]; then
		cp "${src}" "${artifact_dir}/${file}.${ext}"
		echo "Copied ${artifact_dir}/${file}.${ext}"
	fi
done

uf2="${artifact_dir}/${file}.uf2"
if [[ ! -f "${uf2}" ]]; then
	echo "error: expected firmware ${uf2} was not produced." >&2
	echo "       files found in ${qmk_tree}/.build:" >&2
	ls -1 "${qmk_tree}/.build" 2>/dev/null | sed 's/^/       /' >&2 || true
	echo "       check that 'kb', 'kr' and 'km' name an existing keyboard target." >&2
	exit 1
fi

echo "Firmware ready: ${uf2}"
