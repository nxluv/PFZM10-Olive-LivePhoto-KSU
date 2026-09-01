# PFZM10 OLive KernelSU 一键安装器

本包包含：

- `PFZM10-Olive-LivePhoto-v0.3.1-KSU.zip`：可由 KernelSU Manager 直接安装的模块。
- `Install-PFZM10-Olive-KSU.cmd`：Windows 一键入口。
- `Install-PFZM10-Olive-KSU.ps1`：实际检测和安装逻辑。

## 自动流程

1. 查找 Android platform-tools，并且只接受一台目标设备。
2. 如果手机处于 Recovery/sideload 或 fastboot/fastbootd，先执行对应的 `adb reboot` 或
   `fastboot reboot` 返回 Android；模块不能在这些模式中安装。
3. 等待 Android 启动完成，检查型号、固件、arm64、root、KernelSU `ksud`、相机 APK、
   两份配置哈希、实况运行库和相册 OLive 能力。
4. 要求输入完整口令：`我无视风险刷入本模块`。不完全一致时不上传、不安装、不重启。
5. 上传已校验的 ZIP，复核手机端 SHA-256，执行 `ksud module install`，确认模块目录已生成，
   删除临时 ZIP，最后自动重启。

双击 `.cmd` 即可。手机需要打开 USB 调试并授权电脑；KernelSU Manager 若弹出 root 授权，
应允许 `Shell`/ADB 获得本次安装所需的 root 权限。

## 实际写入范围

这里的“刷入”是安装 KernelSU systemless 模块，不是写分区。安装器不会执行
`fastboot flash`，也不会写入 boot、vendor_boot、vbmeta、super、odm 或 userdata。
模块停用/卸载并重启后，两份 bind mount 消失，实际 ODM 内容始终未改变。
