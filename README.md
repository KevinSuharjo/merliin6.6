# merliin6.6

Orchestration repo for porting the **kernel 6.6** MT6768 bring-up (Upstream: `lancelot6.6` / Redmi 9) to **Redmi Note 9 (`merlin`)**.

This repo does **not** contain the kernel tree. It contains:

- `.github/workflows/` — CI build + interactive upterm SSH debugger on GitHub Actions runners
- `scripts/` — fetch upstream 6.6 sources + build pipeline (adapted from `lc44/integration/scripts/build-lancelot.sh`)
- `merlin/` — merlin-specific files (device config fragment, DT overlay, panel/touch notes)

## Upstream 6.6 architecture (3 repos)

| Repo | Role |
|---|---|
| `mt6768-dev/kernel-6.6` (`android15-6.6`) | ACK 6.6.144 kernel core (**no device DTS**) |
| `lancelot6.6/kernel-modules-6.6` (`dev/xiaomi-lancelot`) | MediaTek vendor modules + **DTS, panel, device config fragments** |
| `lancelot6.6/mt6768-connectivity-6.6` (`dev/lancelot`) | out-of-tree wlan/bt/gps/fm/conninfra drivers |

## Layout created by `scripts/setup-sources.sh`

```
<repo>/
├── active/lancelot/
│   ├── kernel-6.6/
│   ├── kernel_device_modules-6.6/
│   └── vendor/mediatek/kernel_modules/connectivity/
├── tools/clang-r510928/        # AOSP prebuilt clang r510928
└── out/                        # build output (gitignored)
```

## Usage

```bash
# 1. fetch sources + toolchain
bash scripts/setup-sources.sh

# 2. (once merlin files exist) copy them into the device-modules tree
bash scripts/apply-merlin.sh

# 3. build (stages: configure | kernel | device | dtbs | connectivity | install)
bash scripts/build-merlin.sh configure
bash scripts/build-merlin.sh dtbs
```

## CI

- **Actions → "Kernel 6.6 Debug SSH"** → Run workflow → join the upterm SSH link from the log.
- **Actions → "Build merlin 6.6"** → Run workflow (pick a stage).

## Status

See `merlin/NOTES.md` for the lancelot↔merlin hardware delta and current porting progress.
