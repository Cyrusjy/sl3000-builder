# 司络 SL-3000 (MT7981B + MT7976CN) · ImmortalWrt 25.12 云编译

独立仓库，只编 SL-3000，不跟红米 AX6000 混。

- **芯片**：MediaTek MT7981B（Filogic 820）+ MT7976CN（5G）
- **存储**：1G RAM（按 512M 保守配置，首刷后 `free -m` 实测）+ 32M SPI NOR（BL2/U-Boot）+ 128G eMMC（系统）
- **源码**：`chasey-dev/immortalwrt-mt798x-rebase` @ `25.12`（内核 6.12）
- **无线**：开源 mt76（`kmod-mt7915e` 5G + `kmod-mt7981-firmware` 2.4G），校准 eeprom 走 NOR Factory

## 目录结构

```
.github/workflows/build-sl3000.yml   # 云编译流水线
config/sl3000.config                 # 设备 .config（25.12 新式设备符号）
scripts/add-sl3000-device-25.12.sh   # 注入 filogic.mk 设备定义 + 02_network MAC
devices/.../dts/mt7981b-sl-3000-emmc.dts   # 设备树
devices/.../files/README.md          # 二进制校准文件放置说明
```

## 用法

Actions → `Build SL-3000 (25.12)` → **Run workflow**，默认 `source_ref=25.12` 直接跑。
产物走 `out/`（release + artifact），先确认 manifest 实测里 `kmod-mt7915e` / `kmod-mt7981-firmware` 都是 `[y]`。

## 刷机

`sl_3000-emmc-squashfs-sysupgrade.bin`，经 U-Boot + GPT 刷入 eMMC（不影响原厂 NOR 引导，首次建议先备份）。

## 首次运行前

需要把 wuhanhao456/sl3000-openwrt 的适配文件补齐（详见 `devices/.../files/README.md` 与主 README 的「二进制」章节）：
- `mt7981_eeprom_mt7976_dbdc.bin` → `devices/mediatek_filogic/diy/files/lib/firmware/mediatek/`
- `spinor_fip_by.bin` / `mmcblk0_GPT_bydd.bin` / `nl_wr8103-sysbackup-ssh.bin` → 刷机用
