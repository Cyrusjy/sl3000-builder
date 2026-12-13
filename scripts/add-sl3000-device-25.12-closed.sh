#!/bin/bash
# =============================================================
# SL-3000 (eMMC) · 25.12 · 闭源 mt_wifi 版设备注入
# 用法：在 openwrt 源码根目录执行（dts 已复制到 target/linux/mediatek/dts/）
#
# 和开源版 add-sl3000-device-25.12.sh 的差异：
#   1) filogic.mk 的 DEVICE_PACKAGES 换成闭源无线包
#   2) dts 的 &wifi 节点换成 mediatek,wbsys + mediatek,mtd-eeprom
#   3) 其余（02_network MAC）不变
# =============================================================
set -e

FILOGIC_MK="target/linux/mediatek/image/filogic.mk"
NETWORK_SCRIPT="target/linux/mediatek/filogic/base-files/etc/board.d/02_network"
DTS="target/linux/mediatek/dts/mt7981b-sl-3000-emmc.dts"

[ -f "$DTS" ] || { echo "[FATAL] 找不到 $DTS，先把 dts 复制进来"; exit 1; }

# ---------- 1. filogic.mk：闭源设备定义 ----------
if ! grep -q "Device/sl_3000-emmc" "$FILOGIC_MK"; then
cat >> "$FILOGIC_MK" << 'EOF'

define Device/sl_3000-emmc
  DEVICE_VENDOR := SL
  DEVICE_MODEL := 3000
  DEVICE_VARIANT := eMMC
  DEVICE_DTS := mt7981b-sl-3000-emmc
  DEVICE_DTS_DIR := ../dts
  SUPPORTED_DEVICES := sl,3000-emmc
  DEVICE_PACKAGES := kmod-mt_wifi warp luci-app-mtwifi-cfg \
	f2fsck losetup mkf2fs kmod-fs-f2fs kmod-mmc
  IMAGE/sysupgrade.bin := sysupgrade-tar | append-metadata
endef
TARGET_DEVICES += sl_3000-emmc
EOF
echo "[OK] filogic.mk 添加 sl_3000-emmc（闭源无线包）"
fi

# ---------- 2. dts：&wifi 换 wbsys ----------
python3 - "$DTS" << 'PYEOF'
import sys, re
p = sys.argv[1]
s = open(p).read()
new = ('&wifi {\n'
       '\tcompatible = "mediatek,wbsys";\n'
       '\t/* 闭源驱动用 mtd-eeprom 读完整 Factory，不用 4 KiB nvmem cell */\n'
       '\tmediatek,mtd-eeprom = <&factory_nor 0>;\n'
       '\tstatus = "okay";\n'
       '};')
s2, n = re.subn(r'&wifi\s*\{[\s\S]*?\n\};', new, s, count=1)
if n != 1:
    print("[FATAL] 未找到/未替换 &wifi 块"); sys.exit(1)
open(p, 'w').write(s2)
print("[OK] dts &wifi → mediatek,wbsys + mtd-eeprom")
PYEOF

# ---------- 3. 02_network 补 MAC（与开源版一致） ----------
if ! grep -q "sl,3000-emmc)" "$NETWORK_SCRIPT"; then
  python3 - "$NETWORK_SCRIPT" << 'PYEOF'
import sys
path = sys.argv[1]
with open(path) as f:
    content = f.read()
anchor = """	zhao,7981r128)
		lan_mac=$(mtd_get_mac_binary "Factory" 0x04)
		wan_mac=$(macaddr_add "$lan_mac" 1)
		label_mac=$lan_mac
		;;
"""
mac_block = """	sl,3000-emmc)
		lan_mac=$(mmc_get_mac_binary factory 0x04)
		wan_mac=$(macaddr_add "$lan_mac" -2)
		label_mac=$lan_mac
		;;
"""
if anchor in content:
    content = content.replace(anchor, anchor + mac_block, 1)
    print("[OK] 02_network 添加 sl,3000-emmc MAC")
else:
    print("[WARN] 未找到 zhao,7981r128 锚点，请手工补")
    sys.exit(1)
with open(path, "w") as f:
    f.write(content)
PYEOF
else
  echo "[SKIP] 02_network 已有 sl,3000-emmc"
fi

echo ""
echo "===== 验证 ====="
grep -n "sl_3000-emmc\|sl,3000-emmc" "$FILOGIC_MK" "$NETWORK_SCRIPT" || echo "未找到，检查失败"
grep -n "mediatek,wbsys\|mtd-eeprom" "$DTS" || echo "dts wifi 未替换，检查失败"
