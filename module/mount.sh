#!/system/bin/sh

TARGET_CONFIG="/odm/etc/camera/config/oplus_camera_config"
SOURCE_CONFIG="$MODDIR/config/oplus_camera_config"
TARGET_FEATURE="/odm/etc/camera/config/camera_unit_feature_config.protobuf"
SOURCE_FEATURE="$MODDIR/config/camera_unit_feature_config.protobuf"
LOG="$MODDIR/mount.log"
EXPECTED_MODEL="PFZM10"
EXPECTED_DISPLAY="PFZM10_16.0.0.202(CN01)"
ORIGINAL_CONFIG_SHA="b83584ada10b15007648b4965733197ca51c1f74311b66124b956c383b243cb0"
PATCHED_CONFIG_SHA="e46999e5cec713018b234ba9ce6da0c1f3b3d8c0350bb8b5596740c25c0a0a4d"
ORIGINAL_FEATURE_SHA="b2282aef77902fb5e320a47a44a848c5708b3e5da75928a61f04d6b9b3656b6d"
PATCHED_FEATURE_SHA="64494a7806ee74a2a3b4e57239b0291c9cc470a311f0841a653f8e4f2e795a2b"

: > "$LOG"

log_line() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> "$LOG"
}

hash_file() {
  sha256sum "$1" 2>/dev/null | awk '{print $1}'
}

fail_safe() {
  log_line "ERROR: $*"
  touch "$MODDIR/disable"
  exit 1
}

rollback_fail() {
  umount "$TARGET_FEATURE" >/dev/null 2>&1
  umount "$TARGET_CONFIG" >/dev/null 2>&1
  fail_safe "$*"
}

clone_attrs() {
  ATTR_TARGET="$1"
  ATTR_SOURCE="$2"
  ATTR_UID="$(stat -c '%u' "$ATTR_TARGET" 2>/dev/null)"
  ATTR_GID="$(stat -c '%g' "$ATTR_TARGET" 2>/dev/null)"
  ATTR_MODE="$(stat -c '%a' "$ATTR_TARGET" 2>/dev/null)"
  ATTR_CONTEXT="$(ls -Zd "$ATTR_TARGET" 2>/dev/null | awk '{print $1}')"

  [ -n "$ATTR_UID" ] || return 1
  [ -n "$ATTR_GID" ] || return 1
  [ -n "$ATTR_MODE" ] || return 1
  [ -n "$ATTR_CONTEXT" ] || return 1
  chown "$ATTR_UID:$ATTR_GID" "$ATTR_SOURCE" || return 1
  chmod "$ATTR_MODE" "$ATTR_SOURCE" || return 1
  chcon "$ATTR_CONTEXT" "$ATTR_SOURCE" || return 1
}

[ "$KSU" = "true" ] || fail_safe "KernelSU environment marker is missing"
[ "$(getprop ro.product.model)" = "$EXPECTED_MODEL" ] || fail_safe "unexpected device model"
[ "$(getprop ro.build.display.id)" = "$EXPECTED_DISPLAY" ] || fail_safe "unexpected firmware"
[ -f "$TARGET_CONFIG" ] || fail_safe "target camera config is missing"
[ -f "$SOURCE_CONFIG" ] || fail_safe "patched camera config is missing"
[ -f "$TARGET_FEATURE" ] || fail_safe "target feature config is missing"
[ -f "$SOURCE_FEATURE" ] || fail_safe "patched feature config is missing"

TARGET_CONFIG_SHA="$(hash_file "$TARGET_CONFIG")"
SOURCE_CONFIG_SHA="$(hash_file "$SOURCE_CONFIG")"
TARGET_FEATURE_SHA="$(hash_file "$TARGET_FEATURE")"
SOURCE_FEATURE_SHA="$(hash_file "$SOURCE_FEATURE")"

[ "$TARGET_CONFIG_SHA" = "$ORIGINAL_CONFIG_SHA" ] || fail_safe "unexpected camera config SHA-256: $TARGET_CONFIG_SHA"
[ "$SOURCE_CONFIG_SHA" = "$PATCHED_CONFIG_SHA" ] || fail_safe "unexpected patched camera config SHA-256: $SOURCE_CONFIG_SHA"
[ "$TARGET_FEATURE_SHA" = "$ORIGINAL_FEATURE_SHA" ] || fail_safe "unexpected feature config SHA-256: $TARGET_FEATURE_SHA"
[ "$SOURCE_FEATURE_SHA" = "$PATCHED_FEATURE_SHA" ] || fail_safe "unexpected patched feature config SHA-256: $SOURCE_FEATURE_SHA"

clone_attrs "$TARGET_CONFIG" "$SOURCE_CONFIG" || fail_safe "cannot clone camera config attributes"
clone_attrs "$TARGET_FEATURE" "$SOURCE_FEATURE" || fail_safe "cannot clone feature config attributes"
mount --bind "$SOURCE_CONFIG" "$TARGET_CONFIG" >> "$LOG" 2>&1 || rollback_fail "camera config bind mount failed"
mount --bind "$SOURCE_FEATURE" "$TARGET_FEATURE" >> "$LOG" 2>&1 || rollback_fail "feature config bind mount failed"

ACTIVE_CONFIG_SHA="$(hash_file "$TARGET_CONFIG")"
ACTIVE_FEATURE_SHA="$(hash_file "$TARGET_FEATURE")"
[ "$ACTIVE_CONFIG_SHA" = "$PATCHED_CONFIG_SHA" ] || rollback_fail "camera config post-mount hash mismatch: $ACTIVE_CONFIG_SHA"
[ "$ACTIVE_FEATURE_SHA" = "$PATCHED_FEATURE_SHA" ] || rollback_fail "feature config post-mount hash mismatch: $ACTIVE_FEATURE_SHA"

CONFIG_CONTEXT="$(ls -Zd "$TARGET_CONFIG" 2>/dev/null | awk '{print $1}')"
FEATURE_CONTEXT="$(ls -Zd "$TARGET_FEATURE" 2>/dev/null | awk '{print $1}')"
log_line "OK: camera config active, sha256=$ACTIVE_CONFIG_SHA, context=$CONFIG_CONTEXT"
log_line "OK: feature config active, sha256=$ACTIVE_FEATURE_SHA, context=$FEATURE_CONTEXT"
