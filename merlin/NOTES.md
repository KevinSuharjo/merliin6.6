# Merlin port notes (Redmi Note 9, MT6768 / Helio G85)

Derived from diffing `lancelot` 4.19 (`KevinSuharjo/android_kernel_xiaomi_mt6768`,
branch `lineage-24.0`) against the `lancelot` 6.6 bring-up
(`lancelot6.6/kernel-modules-6.6`, branch `dev/xiaomi-lancelot`).

## 1. 6.6 architecture vs 4.19

- 4.19: `lancelot.dts` is a **standalone full DTS** with `#include "mediatek/lancelot/cust.dtsi"`
  and `#include "mediatek/cust_mt6768_lancelot_camera.dtsi"`.
- 6.6: `lancelot.dts` is a **DT overlay plugin** (`/dts-v1/; /plugin/;`) over the base
  `mt6768.dts`; board nodes are patched inline by label and by full path
  (`&{/i2c@11004000}`, `&{/spi3@11013000}`, ...).
- Base SoC files + device DTS live in `kernel_device_modules-6.6`, **not** in `kernel-6.6`.

## 2. New nodes in lancelot 6.6 (must exist for merlin too)

`battery_manager`, `mtk_gauge`, `mt6370`, `mtk_ctd`, `extcon_usb`,
`dispsys_config`, `dsi0`, `mtk_leds`, `flashlights_mt6370`,
`gpufreq`, `mgm`, `utos`, `mt_pmic_vdram2_ldo_reg`.

These map directly to the reported broken features:
- `mtk_ctd` → charging detection
- `flashlights_mt6370` + `mtk_leds` → flashlight
- `mgm` / `utos` / `sleep` → deep-sleep panic
- `mt6370` → PMIC / charging / sound codec path

## 3. Hardware delta merlin vs lancelot (from 4.19 — nearly identical)

| Component | merlin (Redmi Note 9) | lancelot (Redmi 9) |
|---|---|---|
| Touch | Novatek `NVT-ts-spi` + `focaltech,fts`, I2C addr `0x5d`, criteria `592F/593D/5948` | FocalTech `8719P`, addr `0x14`, criteria `5932/5939/5944` |
| Audio amp | **`cirrus,cs35l41` on `&spi3`** (merlin only) | `awinic,aw87519` smart PA |
| Camera | different main/sub/eeprom/af ordering, no lancelot camera dtsi | `cust_mt6768_lancelot_camera.dtsi` |
| Everything else | identical label set (only extra `&spi3` on merlin) | — |

## 4. Port checklist

- [ ] `merlin.dts` overlay (copy 6.6 `lancelot.dts`; change model/compatible to `xiaomi,merlin`;
      swap touch node to Novatek+FTFB @0x5d; add `cs35l41` on spi3; fix camera)
- [ ] Touch driver: confirm Novatek/FT variant for merlin in 6.6 tree
- [ ] Panel: confirm whether merlin panel == `xiaomi,lancelot-j19-panel` or needs
      `panel-xiaomi-merlin-*.c`
- [ ] Add `CONFIG_MATCH_XIAOMI_MERLIN` Kconfig + Makefile dtb rule (`merlin.dtb`)
- [ ] `kernel/configs/vendor/merlin.config`
- [ ] Audio: CS35L41 smart amp on SPI3 (merlin-specific — likely the sound bug)
- [ ] Register panel driver in Kconfig/Makefile if new

## 5. Known broken on lancelot 6.6 (upstream, likely same on merlin)

camera, charging detection, flashlight, bluetooth, sound, recovery/fastboot,
deep-sleep (low-battery EL3 panic), occasional boot failure.
