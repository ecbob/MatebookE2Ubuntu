# Patches provenance and licensing

## Upstream patches (GPL-2.0-only)

| File | Origin | License |
|---|---|---|
| `0001-drm-i915-dsi-preserve-firmware-state.patch` | [northws/matebook-e-oled-fix](https://github.com/northws/matebook-e-oled-fix) (`patches/v7.2/`), originally from [muyuawa/matebook-e-2023-linux](https://github.com/muyuawa/matebook-e-2023-linux) | GPL-2.0-only |
| `0002-drm-i915-dsi-huawei-drr-wxx-oled-0023.patch` | [northws/matebook-e-oled-fix](https://github.com/northws/matebook-e-oled-fix) (`patches/v7.2/`, revision 0023) | GPL-2.0-only |

Both patches modify the Linux kernel's i915 driver and therefore remain
under the GNU General Public License v2.0 only, as in the upstream
repository. They are included here unmodified (only line offsets differ
when applied to the Ubuntu 7.3.0-23 source tree).

## Original patches in this repository (MIT)

| File | Description | License |
|---|---|---|
| `0003-drr-wxx-120hz-mode.patch` | Register a clock-doubled 120 Hz variant of the DSI panel fixed mode (`intel_panel_add_vbt_lfp_fixed_mode`). | MIT (see root `LICENSE`) |
| `0004-drr-wxx-120hz-bd-auto.patch` | Auto-select Raydium BD selector by committing mode refresh rate (`intel_dsc_dsi_pps_write`, `huawei_ddic_fps` default -2). | MIT (see root `LICENSE`) |

The Linux kernel source these patches apply to is GPL-2.0-only.
