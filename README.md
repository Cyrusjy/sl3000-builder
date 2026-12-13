# 司络 SL-3000 (MT7981B + MT7976CN) · ImmortalWrt 25.12 云编译

独立仓库，只编 SL-3000。开源版 + 闭源版两个 workflow 并存；**闭源版已编译成功**（见文末 release），待真机刷入实测。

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


---

# 闭源无线版（build-sl3000-closed）

与上方开源自带 mt76 的版本**并存**，无线换成 **MTK 闭源 `mt_wifi 7.6.7.3`**。
驱动直接用 chasey-dev 源码树**自带的 `package/mtk`**（mt_wifi + conninfra + warp + wifi-profile），
配置写法参照 `tcpqueue/immortalwrt-openfi6c-25.12`（同基座 chasey-dev rebase、同内核 6.12、同芯片 MT7981B，已跑通）。

## 与开源版差异

| 项 | 开源版 | 闭源版 |
| --- | --- | --- |
| 无线驱动 | `kmod-mt7915e` + `kmod-mt7981-firmware` | `kmod-mt_wifi` 7.6.7.3 + `mt7981-fw-20260601` |
| dts `&wifi` | `nvmem-cells = <&eeprom_factory_0>` + `band@0/band@1` | `compatible = "mediatek,wbsys"` + `mediatek,mtd-eeprom = <&factory_nor 0>` |
| eeprom 读法 | 4 KiB nvmem cell | 整段 Factory mtd |
| 设备包 | `kmod-mt7915e ...` | `kmod-mt_wifi warp luci-app-mtwifi-cfg ...` |
| 额外步骤 | 无 | 无（直接用 chasey-dev 自带 `package/mtk`，不 sparse-clone 不 cp） |

**注意**：开源版配置里的 `CONFIG_TARGET_DEVICE_PACKAGES_...=""` 会清空设备包（含 `kmod-mt7915e`），
理论上开源版镜像里没有无线驱动。修法：删掉那行，或显式加 `CONFIG_PACKAGE_kmod-mt7915e=y` 等。

## 文件

- `config/sl3000-closed.config`
- `scripts/add-sl3000-device-25.12-closed.sh`
- `.github/workflows/build-sl3000-closed.yml`

## 使用

手动触发 `Build SL-3000 (25.12 · MTK 闭源)`（`source_ref=25.12`、`mtk_ref=25.12`）。

✅ **已编译成功**（2026-12-13，run #4）。Release：`sl3000-closed-20261213-974dbf4-r4`
刷机镜像 `immortalwrt-mediatek-filogic-sl_3000-emmc-squashfs-sysupgrade.bin`（17M）。
manifest 实测：`kmod-mt_wifi 6.12.118.7.6.7.3` / `kmod-conninfra` / `kmod-warp` / `kmod-mediatek_hnat` / `wifi-dats` / `luci-app-mtwifi-cfg` 全 `[y]`。
编译失败时先看 `logs/` 里 `mt_wifi` 相关行。
