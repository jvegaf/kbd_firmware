# Docker-based Vial firmware build for Corne v4 (crkbd / rev4_1 / standard)

Status: closed — implemented, built, verified and committed on branch `self_mini` (not pushed).
Commit: `feat: build corne v4 vial firmware via docker` (holds T1–T3; T4 is the Engram mirror
shipped alongside it).
Scope: additive only (`docker-build.sh` new, one Makefile target, one readme section).

## Specs

- **S1** — Build the Corne v4 firmware through Docker instead of a host `qmk` CLI.
  User (verbatim): "analiza el repo y proponme la manera de compilar el firmare para mi corne v4 mediante docker"
- **S2** — Target the standard variant with the Vial keymap, nothing else.
  User (verbatim): "standard vial"
  Resolved target: keyboard `crkbd`, revision `rev4_1/standard`, keymap `vial`
  (Corne v4 = `crkbd/rev4_1/standard`; `rev4_1/mini` would be the Corne v4 mini).
- **S3** — Produce a flashable artifact for the RP2040, left where the repo already collects firmware:
  `keyboards/crkbd/vial-kb/vial-qmk/.build/crkbd_rev4_1_standard_vial.uf2`.
- **S4** — Do not change or remove any existing Makefile target, variable or build path
  (approved in the proposal: additions only; `qmk-init`/`vial-qmk-init` keep their symlink behavior).
- **S5** — Single documented entry point, same `kb`/`kr`/`km` convention as the rest of the Makefile:
  `kb=crkbd kr=rev4_1/standard km=vial make docker-vial-compile`.
- **S6** — Record this feature in Engram (user, verbatim): "perfect, sincroniza odd engram"

## Tasks

- **T1** — `docker-build.sh` (new, 0755): prepare `src/vial-kb/vial-qmk/keyboards/tmp/<kb>/<kr>/keymaps`
  as a real copied directory inside the bind mount, run `make tmp/<kb>/<kr>:<km>` in the container,
  collect `.build/tmp_<file>.{bin,hex,uf2}` into the repo artifact path, fail loudly when the `.uf2`
  is missing. Covers S1, S3. Route: `gentle-ai-worker`. Commit: none.
- **T2** — `Makefile`: `docker-vial-compile` target + `.PHONY` entry, nothing else touched. Covers S4, S5.
  Route: `gentle-ai-worker`. Commit: none.
- **T3** — `readme.md`: "Building with Docker" section (make form, direct script form, `IMAGE` override,
  artifact path, RPI-RP2 flashing note). Covers S5. Route: `gentle-ai-worker`. Commit: none.
- **T4** — Sync the ODD record with Engram. Covers S6. Route: parent. Commit: none.

## Log

- **L1** — Original request (verbatim): "analiza el repo y proponme la manera de compilar el firmare para mi corne v4 mediante docker. presta atencion a @Makefile y @src/vial-kb/vial-qmk/docs/getting_started_docker.md para orientarte"
- **L2** — Variant/flavor decision (verbatim): "standard vial"
- **L3** — Sync request (verbatim): "perfect, sincroniza odd engram"
- **L4** — Evidence: host has Docker 29.10.1 and no `qmk` CLI, which is why the Docker route is required at all.
- **L5** — Evidence: `util/docker_build.sh` cannot be used as-is. It mounts only `$PWD`
  (`src/vial-kb/vial-qmk`), while `vial-qmk-init` links the keymaps directory with an absolute path
  outside that mount, so the symlink dangles inside the container. `qmk-init` has the same problem,
  symlinking the whole keyboard directory. Fix: copy the keymaps into the mounted tree.
- **L6** — Evidence (writer, observed failure): `bash -lc` breaks the build. A login shell rewrites
  `PATH` from `/etc/profile` and drops `/opt/qmk/bin` + `/opt/uv/tools/qmk/bin`, giving
  `make: qmk: No such file or directory`. The wrapper uses `--entrypoint bash` with `-c` (non-login).
- **L7** — Evidence: `make tmp/<kb>/<kr>:<km>` inside the container is preferred over `qmk compile`,
  so the build does not depend on the image's qmk CLI version versus the pinned vial-qmk tree.
- **L8** — Verification: `kb=crkbd kr=rev4_1/standard km=vial make docker-vial-compile` → exit 0,
  `Creating UF2 file ... [OK]`, artifact `crkbd_rev4_1_standard_vial.uf2`, 158208 bytes,
  `file` reports `UF2 firmware image, family Raspberry Pi RP2040, base address 0x10000000, 309 total blocks`.
  Re-run by the parent as an independent spot check: exit 0. Writer also proved idempotency (3 runs)
  and 0 leftover symlinks under `keyboards/tmp/crkbd/`.
- **L9** — Known cosmetic noise: the image sets `QMK_USERSPACE=/qmk_userspace` (unmounted) and prints
  `cp: cannot create regular file '/qmk_userspace/...': No such file or directory` while still exiting 0.
  Left untouched to keep the diff minimal.
- **L10** — Flashing: drag the `.uf2` onto the `RPI-RP2` mass-storage device (one half at a time).
  No `:flash` target and no `--privileged` container needed.
- **L11** — Decision: no separate verifier (assessment plan: writer self-verification stands) and no
  native review started — every change is additive and the real build is the regression proof.
- **L12** — Committed the feature unit on branch `self_mini`: `Makefile`, `readme.md`,
  `docker-build.sh` and this document, 222 insertions, one work unit (< 400 authored lines).
  Deliberately left out of that commit: the rebuilt versioned `.uf2` (QMK embeds the git version,
  so every build dirties it) and the pre-existing submodule churn under `src/qmk/qmk_firmware`
  and `src/vial-kb/vial-qmk`. Not pushed.
