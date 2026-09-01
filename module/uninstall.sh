#!/system/bin/sh

# This module never writes /odm. Bind mounts disappear on reboot.
am force-stop com.oplus.camera >/dev/null 2>&1
