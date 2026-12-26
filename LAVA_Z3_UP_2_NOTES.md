# LAVA Z3 UP 2 (`Z3_UP_2` / `k62v1_64_bsp` / `MT6765`) — Linux `4.19.325-cip132-st16` Port

> **WARNING / PRECAUTIONS — DO NOT TOUCH (EXPERIMENTAL WIP / "IT'S A BOMB")**
>
> - **Do NOT flash this on a daily-driver phone.** This is an archived, unfinished experimental port — treat it like a live bomb if you don't have a working rollback.
> - **Known risks:** unbootable system / black screen, broken or misaligned touch, broken Bluetooth/Wi-Fi/GPS/FM without matching kernel modules, untested camera/audio/fingerprint/charging/VoLTE on `v11`.
> - **Project is currently PAUSED** — stock `4.19.127` is recommended for daily use.
> - **If you ever test it in the future:** back up `boot_a` + `vbmeta_a` first, keep `stock_boot.img` ready for rollback, and use **SP Flash Tool → `Download Only`** (ONLY `boot_a` + `vbmeta_a`). **NEVER** use `Format All + Download`.
> - **No warranty** — flash strictly at your own risk.

**Status:** Paused at **`v11`** (compiled, 3-pass statically verified, **not yet flashed/tested on device**).  
**Last Hardware-Tested Build:** **`v9`** (OrangeFox 11 crystal-clear display + live touch; Stock Android 11 reached `sys.boot_completed=1`, `mState=ON`, zero native tombstones, blocked only by the `ged_ge` `18 -> 16` ABI mismatch which is fixed in `v10`/`v11`).

---

## 1. Confirmed Hardware (from Device + Stock `4.19.127` Disassembly)

| Subsystem | Confirmed Value |
| --- | --- |
| Device / Board | `LAVA/Z3_UP_2b/Z3_UP_2`, `k62v1_64_bsp`, `mt6765` (`MT6762V/WD`) |
| Stock ROM / Patch | Android 11 V01 `LAVA_Z3_UP_2b_SW_V01_HW_V2.0.0`, patch `2022-05-05`, stock kernel `4.19.127` |
| Storage / Partitions | 3 GB RAM / 32 GB eMMC, `4 GB` `super`, Virtual A/B, Recovery-as-Boot |
| Display (LCM) | **`nt36525b_720x1600_sc_incell`** (Sprocomm incell, `SYNC_PULSE_VDO_MODE`, `PLL_CLOCK = 320`) |
| Touchscreen | **Novatek `NVT-ts`** (`PID=621B`, `fw_ver=1`, `x_num=18`, `y_num=32`, `irq=142` = `mt-eint 20 Edge cap_touch`, `INT_TRIGGER_TYPE = IRQF_TRIGGER_RISING (1)`) |
| GPU | PowerVR Rogue `BVNC 22.87.104.18`, **DDK `1.13@5776728`** (verified in `vendor_a.img/lib64/egl/libGLESv2_mtk.so`) |
| GED / gralloc_extra | **Both 64-bit & 32-bit `libgralloc_extra.so`** pass **`region_num = 16`** (`68 B`); `libged.so` `QUERY_GPU_DVFS_INFO` passes `in=8 B, out=24 B` |
| TEE | TrustKernel `tkcore 3.4p6` (`tkcoreos-rev: 0.9.9-gp`) |
| Fingerprint | **`fpsensor_spi_tee_mtk_v1.23.1`** (`mediatek,fingerprint`, `leadcore,leadcore-fp`, `fpsensor_finger_rst_high/low`, `fpsensor_eint_as_int`, `fpsensor_spi_*`) |
| Flashlight / Torch | **`flashlights-aw3641e`** (`mediatek,flashlights_aw3641e`) |
| Charger ICs | `mediatek,eta6937` + `mediatek,psc5415e` |
| Cameras | `s5k4h7_mipi_raw` + `hi556_mipi_raw` |
| Speaker PA | `awinic,aw87xxx_pa_59` / `_58` |
| PMIC / Headset | `MT6357` (`CONFIG_SND_SOC_MT6357_ACCDET=y`) |
| Sensors | `CONFIG_MTK_ALSPSHUB=y` (proximity + ambient light / auto-brightness) |
| Connectivity Modules | `wmt_drv.ko`, `wmt_chrdev_wifi.ko`, `wlan_drv_gen4m.ko`, `bt_drv.ko`, `fmradio_drv.ko`, `gps_drv.ko`, `trace_mmstat.ko`, `met.ko`, `kheaders.ko` |

---

## 2. Base & Donor Sources

- **Base tree:** `Teracube-Inc/kernel_teracube_mt6765-4.19` branch `mt6765-bp4a-oss` (`72a58b6af`, `4.19.325-cip132-st16`)
- **Donor tree:** `MicromaxOSS/1B_R_Kernel` (`4.19.127`, supplied LCM `sc_incell`, `NT36xxx`, `fpsensor_tee` v1.23.1, `flashlights-aw3641e.c`, `m1.13ED5776728` GPU DDK, `psc5415e`, `aw87xxx`, `tkcore 3.4p6`)
- **Defconfig:** `arch/arm64/configs/lava_z3_up_2_defconfig`

---

## 3. Summary of Changes (`v1` → `v11`)

### `v1`–`v7` (Bring-up Foundation)
- Ported TrustKernel `tkcore 3.4p6`, PowerVR `m1.13ED5776728` (keeping Teracube `mt6765/mtk_mfgsys.c` `psDevNode` API), `CSRAM_BASE=0x00110800`, `MAX_VSRAM/VPROC_VOLT=112000`.
- Added LCMs (`nt36525b_720x1600_sc_incell`, `nt36525b_720x1600_incell`, `ili9882h_720x1600_incell`, `ft8006_720x1600_incell_pd6511`).
- Added `NT36xxx` (`mediatek,cap_touch` match, `tpd_gpio_output`/`tpd_gpio_as_int` delegation, error-path cleanup), disabled conflicting `chipone/` driver, added `mtk_lcm_name` dispatch & `IS_ERR_OR_NULL` guards in `mtk_tpd.c`.
- Added `psc5415e` charger & `aw87xxx` SmartPA.

### `v8` (Display Reset Fix + Clang 18 Strict-Prototype Fixes)
- `drivers/misc/mediatek/video/mt6765/dispsys/ddp_dsi.c`:
  - `lcm_set_reset_pin()`: removed `_is_lcm_cmd_mode()` guard (stock `4.19.127` `0x6e4240` toggles unconditionally for video-mode panels) + temporary `[UZDISP]` `pr_info`.
  - `lcd_enp_bias_setting()` / `lcd_enn_bias_setting()`: temporary `[UZDISP]` `pr_info`.
  - `ddp_dsi_power_on()`: disabled extra `DPHY_Reset()`.
- Fixed `-Wstrict-prototypes` (`()` → `(void)`) in `display_recorder.c`, `mtk_wcn_consys_hw.c`, `drv_init/*`, `mtk-auddrv-afe.c`.

### `v9` (Hardware-Proven Crystal-Clear OrangeFox Display + Live Touch)
- `drivers/misc/mediatek/lcm/nt36525b_720x1600_sc_incell/nt36525b_720x1600_sc_incell.c`:
  - Exact stock `4.19.127` (`0x6b1df4..0x6b1ee4`) **double-reset pulse** in `lcm_power_onoff(1)`.
  - `PLL_CLOCK = 320` (was `331`, matches stock `0x6b1b98`).
  - Calls `nvt_ts_resume_ext()` at end of `lcm_init()` (matches stock `0x6b1bf8 -> 0x97ff64 -> 0x97ff80`).
- `drivers/input/touchscreen/NT36xxx/nt36xxx.c`: added `nvt_ts_resume_ext()`.

### `v10` (Root-Cause Fix for Android 11 Black Screen + Full Y Range)
- `drivers/gpu/mediatek/ged/src/ged_ge.h`: `GE_ALLOC_STRUCT_NUM` `18` → **`16`** (matches both 64-bit & 32-bit stock `libgralloc_extra.so` — previously every `GED_BRIDGE_COMMAND_GE_ALLOC` returned `-EFAULT` → `EGL_BAD_MATCH` → `Launcher3`/`SystemUI` `Bitmap` NPE crash loop).
- `drivers/gpu/mediatek/ged/src/ged_ge.c`: `ged_bridge_ge_alloc()` checks `ge_fd >= 0` instead of `!!(ge_fd)`.
- `drivers/gpu/mediatek/ged/src/ged_main.c`: `GED_BRIDGE_COMMAND_QUERY_GPU_DVFS_INFO` handles stock `libged.so` `8/24 B` buffers safely alongside `12/32 B`.
- `drivers/input/touchscreen/mediatek/mtk_tpd.c`: fixed legacy tablet bug clamping `1600 -> 1536` (`if (2560 == TPD_RES_X && 1600 == TPD_RES_Y)`).

### `v11` (Full From-Scratch Audit Fixes — Latest WIP)
- **Fingerprint:** replaced wrong Teracube `icn7152l` `fpsensor_tee/` with exact `1B_R_Kernel` `fpsensor_spi_tee_mtk_v1.23.1` + added `"mediatek,fingerprint"` to `fpsensor_of_match[]`.
- **Flashlight:** ported `drivers/misc/mediatek/flashlight/flashlights-aw3641e.c` + Kconfig/Makefile + `CONFIG_MTK_FLASHLIGHT_AW3641E=y`.
- **Sensors:** enabled `CONFIG_MTK_ALSPSHUB=y` (and `CONFIG_MTK_BAROHUB=y`).
- **USB Gadget:** enabled `CONFIG_USB_CONFIGFS_ECM=y`, `NCM=y`, `OBEX=y` (matching stock).
- **Audio Warning Cleanup:** disabled unused `CONFIG_SND_SOC_MT6359_ACCDET` (MT6765 uses built-in `MT6357_ACCDET`).

---

## 4. Build Instructions (Ubuntu 24.04 / Clang 18 + LLD 18)

```bash
./build_lava_419325.sh
```
Or manually:
```bash
mkdir -p ../out_419325
make -C . O=../out_419325 ARCH=arm64 CC=clang CLANG_TRIPLE=aarch64-linux-gnu- \
  CROSS_COMPILE=aarch64-linux-gnu- LD=ld.lld AR=llvm-ar NM=llvm-nm \
  OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump STRIP=llvm-strip lava_z3_up_2_defconfig
make -C . O=../out_419325 -j"$(nproc)" ARCH=arm64 CC=clang CLANG_TRIPLE=aarch64-linux-gnu- \
  CROSS_COMPILE=aarch64-linux-gnu- LD=ld.lld AR=llvm-ar NM=llvm-nm \
  OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump STRIP=llvm-strip \
  KCFLAGS="-Wno-unused-but-set-variable -Wno-error" Image.gz modules
```

**Repack rule (OFOX 11 Dual-Boot):**
- Header v2, page size `2048`, cmdline `bootopt=64S3,32N2,64N2 buildvariant=user`
- Keep exact OrangeFox 11 ramdisk (`17,991,303 B`) and DTB (`108,827 B`, SHA-256 prefix `9ee16006121b2b4a`)
- Pad `boot.img` to `32 MiB` (`33,554,432 B`); payload must stay `<= 32 MiB` (`v11` is `27.80 MiB`)
- Flash with **SP Flash Tool → `Download Only`** using **ONLY `boot_a` + `vbmeta_a` (`AVB0 flags=3`)** — NEVER `Format All + Download`!

---

## 5. Prebuilt Artifacts (`v11` WIP)

- **GitHub Release (`v11-wip`):** attached to this repository
- **Google Drive (`lucky z3/13_UZAIR_Kernel_4.19.325_BETA`):**
  - `UZAIR_Kernel_4.19.325_v11_OFOX_DUALBOOT_SPFlash_BOOT_ONLY.zip` (`28M`, SHA-256 `31f1dc5d638247c6c6b7b2d86689e5e76cff2e22f3db00e964698231eefe2b59`)
  - `UZAIR_4.19.325_v11_modules_Magisk.zip` (`5.0M`, SHA-256 `7761a34b13490e5df6dd1822de90d27e04078da1d6595de1ce7c234491cd83b3`)
- **Device Tree (TWRP 11 / OrangeFox 11):** https://github.com/mohduzairnaim/android_device_lava_Z3_UP_2

---

## 6. Resume Checklist (Next Session)

1. Flash `v11` via SP Flash Tool (`Download Only`, ONLY `boot_a` + `vbmeta_a`, keep `stock_boot.img` rollback ready).
2. Test **Android 11 UI boot** (`uname -a`, home screen, GPU rendering, `settings put system screen_brightness_mode 0; settings put system screen_brightness 255` if dim).
3. Test **Touch coordinates** in OrangeFox & Android 11:
   - Earlier `v9` user tap on top-left gave `X=569/720, Y=1/1536`, and `stock_Image` `nvt_ts_work_func` (`0x980e84`) does **NOT** invert X/Y.
   - Run `adb shell getevent -c 8 -l /dev/input/event3` on **TOP-RIGHT** and **BOTTOM-LEFT** to verify if mirroring/offset is real.
4. Install `UZAIR_4.19.325_v11_modules_Magisk.zip` (via Magisk) and test Wi-Fi / BT / GPS / FM.
5. Test remaining hardware:
   - **Rear camera (`s5k4h7_mipi_raw`):** note `1B_R_Kernel` uses `s5k4h7mipiraw_Sensor.c` + OTP matching `stock_Image` strings, whereas Teracube uses `s5k4h7_mipi_Sensor.c`. Swap if rear camera fails.
   - **Audio / calls / speaker / mic:** check `GPIO20` (`mt-soc-dl1-pcm`) warning and `aw87xxx` firmware files.
   - **Fingerprint (`fpsensor_tee`)**, **Torch (`aw3641e`)**, **Auto-brightness / Proximity (`alspshub`)**, **Charging (`eta6937`/`psc5415e`)**, **SIM / VoLTE / Data**, **Sleep / Wake**.
6. Once verified stable, remove temporary `[UZDISP]` `pr_info` logs from `ddp_dsi.c` and cut final release.
