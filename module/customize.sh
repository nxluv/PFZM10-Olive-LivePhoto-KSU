#!/system/bin/sh

EXPECTED_MODEL="PFZM10"
EXPECTED_DISPLAY="PFZM10_16.0.0.202(CN01)"
EXPECTED_CAMERA_SHA="0261b6a8a5adc5c2958869525f505f6faed97f80e9bc24ecd50bee6cbc40dc9f"
ORIGINAL_CONFIG_SHA="b83584ada10b15007648b4965733197ca51c1f74311b66124b956c383b243cb0"
PREVIOUS_CONFIG_SHA="4ae06cfe15baf38ee9b86000a171a79f8ccfc39ccc291e5fbda6f82b0c3d4aa0"
PATCHED_CONFIG_SHA="e46999e5cec713018b234ba9ce6da0c1f3b3d8c0350bb8b5596740c25c0a0a4d"
ORIGINAL_FEATURE_SHA="b2282aef77902fb5e320a47a44a848c5708b3e5da75928a61f04d6b9b3656b6d"
PATCHED_FEATURE_SHA="64494a7806ee74a2a3b4e57239b0291c9cc470a311f0841a653f8e4f2e795a2b"
TARGET_CONFIG="/odm/etc/camera/config/oplus_camera_config"
TARGET_FEATURE="/odm/etc/camera/config/camera_unit_feature_config.protobuf"
CAMERA_APK="/product/app/OplusCamera/OplusCamera.apk"

hash_file() {
  sha256sum "$1" 2>/dev/null | awk '{print $1}'
}

[ "$KSU" = "true" ] || abort "! 此安装包仅支持 KernelSU；请勿交给 Magisk 或 Recovery"
[ "$BOOTMODE" = "true" ] || abort "! KernelSU 模块必须在 Android 启动状态下安装"
[ "$ARCH" = "arm64" ] || abort "! CPU 架构应为 arm64，当前为 $ARCH"

MODEL="$(getprop ro.product.model)"
DISPLAY="$(getprop ro.build.display.id)"

ui_print "- KernelSU: ${KSU_VER:-unknown} (userspace ${KSU_VER_CODE:-unknown}, kernel ${KSU_KERNEL_VER_CODE:-unknown})"
ui_print "- 设备型号: $MODEL"
ui_print "- 固件版本: $DISPLAY"

[ "$MODEL" = "$EXPECTED_MODEL" ] || abort "! 专机模块拒绝安装：型号应为 $EXPECTED_MODEL，当前为 $MODEL"
[ "$DISPLAY" = "$EXPECTED_DISPLAY" ] || abort "! 专机模块拒绝安装：固件应为 $EXPECTED_DISPLAY，当前为 $DISPLAY"
[ -f "$CAMERA_APK" ] || abort "! 找不到官方相机 APK"
[ -f "$TARGET_CONFIG" ] || abort "! 找不到 ODM 相机配置"
[ -f "$TARGET_FEATURE" ] || abort "! 找不到相机单元功能表"
[ -f "/product/lib64/liblivephoto.frc.jni.so" ] || abort "! 缺少官方实况照片运行库"

CAMERA_SHA="$(hash_file "$CAMERA_APK")"
CONFIG_SHA="$(hash_file "$TARGET_CONFIG")"
FEATURE_SHA="$(hash_file "$TARGET_FEATURE")"

[ "$CAMERA_SHA" = "$EXPECTED_CAMERA_SHA" ] || abort "! 官方相机版本不匹配，拒绝安装：$CAMERA_SHA"
if [ "$CONFIG_SHA" != "$ORIGINAL_CONFIG_SHA" ] && [ "$CONFIG_SHA" != "$PREVIOUS_CONFIG_SHA" ] && [ "$CONFIG_SHA" != "$PATCHED_CONFIG_SHA" ]; then
  abort "! ODM 配置哈希不匹配，拒绝安装：$CONFIG_SHA"
fi
if [ "$FEATURE_SHA" != "$ORIGINAL_FEATURE_SHA" ] && [ "$FEATURE_SHA" != "$PATCHED_FEATURE_SHA" ]; then
  abort "! 相机单元功能表哈希不匹配，拒绝安装：$FEATURE_SHA"
fi

if ! pm list features 2>/dev/null | grep -q '^feature:oplus.software.gallery.olive$'; then
  abort "! 系统相册未声明 OLive 能力"
fi

set_perm_recursive "$MODPATH" 0 0 0755 0644
set_perm "$MODPATH/customize.sh" 0 0 0755
set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
set_perm "$MODPATH/late-load.sh" 0 0 0755
set_perm "$MODPATH/mount.sh" 0 0 0755
set_perm "$MODPATH/action.sh" 0 0 0755
set_perm "$MODPATH/uninstall.sh" 0 0 0755

ui_print "- 全部校验通过：将以 systemless bind mount 覆盖两份 ODM 配置"
ui_print "- 不写 boot、vendor_boot、vbmeta、super、odm 或 userdata 分区"
ui_print "- 同时支持 KernelSU 标准模式与 late-load 模式"
ui_print "- 重启后生效；停用或卸载模块并重启即可回退"
