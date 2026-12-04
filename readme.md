# KBD firmware

## How to build

## 1. Setting Up Your QMK Environment

Please see <https://docs.qmk.fm/#/newbs_getting_started> and set up 1 to 3.

```sh
qmk setup -H <vial-qmk location> # ./src/vial-kb/vial-qmk
```

## 2. Getting source files

Please get source files of `qmk/qmk_firmware` and `vial-kb/vial-qmk`

```sh
make git-submodule
```

## 3. Building firmwares

### for VIA

```sh
make qmk-clean
kb=crkbd make qmk-init
kb=crkbd kr=rev4_1/standard km=via make qmk-compile
```

A built data will be stored on `keyboards/crkbd/qmk/qmk_firmware/.build`\
Please change `kb`, `kr` and `km` when build other.

### for Vial

```sh
make vial-qmk-clean
kb=crkbd make vial-qmk-init
kb=crkbd kr=rev4_1/mini km=vial_mini make vial-qmk-compile
```

A built data will be stored on `keyboards/crkbd/vial-kb/vial-qmk/.build`\
Please change `kb`, `kr` and `km` when build other.

### Building with Docker

Only Docker is needed; there is no `qmk` CLI on the host. The wrapper copies
the keymaps into the build tree (the `vial-qmk-init` symlink would dangle
inside the container) and runs `make` in the QMK CLI image.

```sh
kb=crkbd kr=rev4_1/standard km=vial make docker-vial-compile
```

Or call the script directly (same environment variables, plus `IMAGE` to
override the default `ghcr.io/qmk/qmk_cli:latest`):

```sh
kb=crkbd kr=rev4_1/standard km=vial ./docker-build.sh
```

The firmware is written to
`keyboards/crkbd/vial-kb/vial-qmk/.build/crkbd_rev4_1_standard_vial.uf2`.\
To flash it, put the keyboard in bootloader mode (double-tap reset) and copy
that `.uf2` file to the `RPI-RP2` mass-storage device; no `:flash` target is
needed.

### All cleaning and building

```sh
make update-all
```
