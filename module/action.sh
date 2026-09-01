#!/system/bin/sh

MODDIR=${0%/*}
TARGET_CONFIG="/odm/etc/camera/config/oplus_camera_config"
TARGET_FEATURE="/odm/etc/camera/config/camera_unit_feature_config.protobuf"
PATCHED_CONFIG_SHA="e46999e5cec713018b234ba9ce6da0c1f3b3d8c0350bb8b5596740c25c0a0a4d"
PATCHED_FEATURE_SHA="64494a7806ee74a2a3b4e57239b0291c9cc470a311f0841a653f8e4f2e795a2b"

hash_file() {
  sha256sum "$1" 2>/dev/null | awk '{print $1}'
}

ACTIVE_CONFIG_SHA="$(hash_file "$TARGET_CONFIG")"
ACTIVE_FEATURE_SHA="$(hash_file "$TARGET_FEATURE")"

echo "PFZM10 官方相机实况解锁 v0.3.1-ksu1"
echo "KernelSU: ${KSU_VER:-unknown}"
echo "相机配置 SHA-256: $ACTIVE_CONFIG_SHA"
echo "功能表 SHA-256: $ACTIVE_FEATURE_SHA"

if [ -f "$MODDIR/disable" ]; then
  echo "状态：模块已自动停用。"
elif [ "$ACTIVE_CONFIG_SHA" = "$PATCHED_CONFIG_SHA" ] && [ "$ACTIVE_FEATURE_SHA" = "$PATCHED_FEATURE_SHA" ]; then
  echo "状态：已生效。正在停止相机，下次打开将重新读取配置。"
  am force-stop com.oplus.camera >/dev/null 2>&1
else
  echo "状态：未生效。请查看 $MODDIR/mount.log 并重启。"
fi

[ -f "$MODDIR/mount.log" ] && {
  echo "--- mount.log ---"
  tail -n 20 "$MODDIR/mount.log"
}
