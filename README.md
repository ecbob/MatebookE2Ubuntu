# Huawei MateBook E 2023 (DRR-WXX) 显示修复与 120Hz 高刷

本仓记录一台 **HUAWEI MateBook E 2023（DRR-WXX）** 平板在 **Ubuntu 26.10
（内核 7.3.0-23-generic）** 下双系统黑屏的诊断与修复过程，以及在此基础上
打通 **2560×1600 @ 120Hz** 高刷的驱动开发。

硬件：Intel Alder Lake-UP4 核显 `8086:46aa`、12.6 英寸 AMOLED 双链路
command-mode DSI + DSC、DDIC Raydium RM69380 + RM692E6 级联。

## 结论

- 黑屏根因：i915/xe 驱动接管 UEFI 建立的 DSI/DSC 管线时 modeset 失败
  （CRTC pipe 时序 mismatch、flip/DSB 超时）。`nomodeset` 能显示但无 GPU
  加速。
- 修复：采用 [northws/matebook-e-oled-fix](https://github.com/northws/matebook-e-oled-fix)
  的 i915 补丁（保留固件 DSI/DSC 管线），移植到 7.3.0-23 编译安装为
  override 模块，60Hz 正常显示。
- 120Hz：在 0023 补丁基础上新增两补丁——注册 clock 翻倍的 120Hz mode、
  modeset 时按刷新率自动切 DDIC 档位（BD00=120Hz / BD05=60Hz）。已实测
  120Hz 正常显示。

## 补丁（按顺序应用）

| 补丁 | 内容 | 来源 |
|---|---|---|
| `0001` | i915 DSI 保留固件显示状态 | northws/matebook-e-oled-fix（v7.2） |
| `0002` | DRR-WXX OLED 0023 累积补丁（DPMS 软熄屏等） | northws/matebook-e-oled-fix（v7.2） |
| `0003` | 注册 120Hz 变体 mode | 本仓新增 |
| `0004` | BD 档位按 mode 刷新率自动选择 | 本仓新增 |

0001/0002 针对 Linux v7.2，实测可干净应用到 Ubuntu 7.3.0-23 的
`linux-source-7.3.0` 源码（仅行偏移）。

## 构建与安装

详见 [scripts/build-and-install.sh](scripts/build-and-install.sh)，要点：

1. 从目标机拉 `/boot/config-<release>` 与
   `linux-headers-<release>/Module.symvers` 到构建机。
2. 解压 `linux-source-7.3.0` 到支持符号链接的文件系统（exFAT 不行）。
3. 放 `.config`，按序打补丁，装 `pahole`（否则 `CONFIG_DEBUG_INFO_BTF_MODULES`
   被关，模块 `struct module` 大小不匹配、加载被拒）。
4. `make olddefconfig && make modules_prepare && make M=drivers/gpu/drm/i915`。
5. 手动把 `include/generated/utsrelease.h` 的 `UTS_RELEASE` 改为目标内核
   release（如 `7.3.0-23-generic`），重编，修正 vermagic。
6. 安装到 `/lib/modules/<release>/updates/dkms/i915.ko`，`depmod`，
   `update-initramfs`；黑名单 `xe`，GRUB 保持 `quiet splash`，重启验证。

## 目录

```text
patches/   0001–0004 补丁
docs/      120Hz 实现方案
scripts/   构建与安装脚本
```

## 注意事项

- 安装错误的显示模块可能导致黑屏。操作前准备可用的备份内核与
  nomodeset 启动项（或保留原版 i915.ko 以便回滚）。

## 上游出处与许可证

- 补丁 `0001`、`0002` 来自
  [northws/matebook-e-oled-fix](https://github.com/northws/matebook-e-oled-fix)
  （`patches/v7.2/`，其中 `0001` 的基础补丁源自
  [muyuawa/matebook-e-2023-linux](https://github.com/muyuawa/matebook-e-2023-linux)），
  均为 **GPL-2.0-only**，本仓原样收录、未作修改。
- 补丁 `0003`、`0004`、本仓的 README、文档与脚本为原创，遵循
  **MIT 许可证**（见根目录 `LICENSE`）。
- 补丁针对的 Linux 内核源码本身为 **GPL-2.0-only**。
- 详见 [`patches/NOTICE.md`](patches/NOTICE.md)。
