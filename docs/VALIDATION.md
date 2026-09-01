# PFZM10 OLive LivePhoto v0.3.1 KernelSU 交付验证

验证日期：2026-09-01

## 结论

- 已把原 v0.3.0 的 Magisk 专用安装/挂载层改为 KernelSU 原生模块。
- 相机二进制载荷未改动，沿用已验收的 v0.3.0 配置内容。
- 模块使用 `skip_mount` 和受控 bind mount，不依赖 Magisk，也不要求 OverlayFS metamodule。
- 同时提供 `post-fs-data.sh` 与 `late-load.sh`，覆盖 KernelSU 标准启动和 late-load 流程。
- Windows 自动安装器完成设备检测、模式恢复、刷写条件检查、精确口令校验、KSU 安装、落盘确认和自动重启。
- 不包含 `fastboot flash`，不写 boot、vendor_boot、vbmeta、super、odm 或 userdata 分区。

## 目标限定

- 型号：`PFZM10`
- 固件：`PFZM10_16.0.0.202(CN01)`
- 架构：`arm64`
- 官方相机 APK SHA-256：`0261b6a8a5adc5c2958869525f505f6faed97f80e9bc24ecd50bee6cbc40dc9f`
- 模块 ID：`pfzm10_olive_livephoto`
- 制作：`OpenAI Codex`
- 版本：`v0.3.1-ksu1` / `versionCode=4`

任何型号、固件、相机、ODM 配置、实况运行库或相册能力不匹配都会拒绝安装。启动时若目标哈希、权限、SELinux 上下文或 bind mount 验证失败，模块会记录 `mount.log` 并创建 `disable` 标记。

## 载荷完整性

- `config/oplus_camera_config`：`e46999e5cec713018b234ba9ce6da0c1f3b3d8c0350bb8b5596740c25c0a0a4d`
- `config/camera_unit_feature_config.protobuf`：`64494a7806ee74a2a3b4e57239b0291c9cc470a311f0841a653f8e4f2e795a2b`

## 交付件

- KernelSU 模块：`PFZM10-Olive-LivePhoto-v0.3.1-KSU.zip`
  - 大小：25016 bytes
  - SHA-256：`210c306edf9d46deb1a9698bcad3188403ffdfe861f7d3ab1c90f1c13aefde3d`
- Windows 一键安装包：`PFZM10-Olive-LivePhoto-v0.3.1-KSU-AutoInstaller.zip`
  - SHA-256：`e2c7b55ba1331260089043d60d3990775eff8e2d4380a5820c20b25792df38ec`

## 自动安装流程

1. 查找 `adb` / `fastboot`，只接受一台设备。
2. 若设备位于 Recovery/sideload 或 fastboot/fastbootd，执行对应的 `adb reboot` 或 `fastboot reboot` 返回 Android；不会刷写任何镜像。
3. 等待 Android 启动完成，检查 PFZM10、指定固件、arm64、root、KernelSU `ksud`、相机与配置哈希、实况库和相册 OLive 能力。
4. 仅在用户逐字输入 `我无视风险刷入本模块` 后继续。
5. 上传模块并复核手机端 SHA-256，调用 `ksud module install`，确认模块目录生成，删除临时 ZIP，然后重启。

KernelSU Manager 的模块安装控制台不提供自由文本输入框，因此直接在 Manager 中选 ZIP 安装时不能执行第 4 步；模块内部的设备、固件与哈希检查仍然会执行。要强制保留口令门槛，应使用 Windows 一键安装包。

## 已完成验证

- PowerShell AST 语法检查：通过。
- KernelSU shell 脚本 `bash -n`：通过。
- 所有模块文本文件 LF 换行检查：通过。
- KSU ZIP 根目录结构、必需文件和正斜杠路径检查：通过。
- 无 Recovery `META-INF`：通过。
- 无 `/data/adb/magisk`、`magisk --clone-attr` 或 `fastboot flash` 依赖：通过。
- 两份载荷 SHA-256 固定值检查：通过。
- 安装器内嵌 ZIP 哈希检查：通过。
- 无设备场景失败保护实测：在第 1 步安全停止，无上传、安装或重启。

## 尚未执行

验证时 `adb devices -l` 和 `fastboot devices` 均无设备，因此没有在手机上实际安装、重启和复测前后摄/相册。此项不是包结构或脚本错误，而是当前没有可操作目标；连接已授权的 PFZM10 后运行一键安装器即可进入实机检查流程。

## 规范依据

- KernelSU Module Guide：<https://kernelsu.org/guide/module.html>
- KernelSU `ksud module install <ZIP>` CLI：<https://github.com/tiann/KernelSU/blob/main/userspace/ksud/src/cli.rs>
