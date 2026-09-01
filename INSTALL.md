# 安装教程

## 推荐方式：Windows 一键安装

### 准备条件

1. 手机必须是 OPPO PFZM10，固件必须显示为 `PFZM10_16.0.0.202(CN01)`。
2. 手机已经安装并正常运行 KernelSU；仅有 Magisk、不存在 KernelSU 时安装器会拒绝继续。
3. 在开发者选项中开启“USB 调试”，用数据线连接电脑。
4. 手机弹出 USB 调试授权时，解锁屏幕并允许当前电脑。

### 操作步骤

1. 从 [GitHub Releases](https://github.com/nxlrxxzhan-web/PFZM10-Olive-LivePhoto-KSU/releases/latest) 下载 `PFZM10-Olive-LivePhoto-v0.3.1-KSU-AutoInstaller.zip`。
2. 完整解压 ZIP，不能直接在压缩包预览窗口中运行脚本。
3. 双击 `Install-PFZM10-Olive-KSU.cmd`。
4. 安装器只接受一台设备，并自动完成：
   - 检测 ADB、Recovery、sideload、fastboot 或 fastbootd 状态；
   - 必要时把手机重启回正常 Android；
   - 等待 `sys.boot_completed=1`；
   - 检查型号、固件、arm64、root、KernelSU `ksud`、相机 APK、ODM 配置、实况库和相册能力；
   - 核对电脑端与手机端模块 SHA-256。
5. 所有检查通过后，安装器会要求输入：

   ```text
   我无视风险刷入本模块
   ```

   必须逐字一致。输入错误时不会上传、安装或重启。
6. 口令正确后，安装器执行 `ksud module install`，确认模块目录生成，删除手机临时 ZIP，然后自动重启。

### 首次启动后的验证

1. 等待手机完全启动。
2. 打开 KernelSU Manager → 模块。
3. 确认“PFZM10 官方相机实况解锁（KernelSU）”处于启用状态。
4. 点击模块的“操作”按钮。两项 SHA-256 都应显示为预期值，并显示“状态：已生效”。
5. 打开官方相机后摄，拍摄一张实况照片；在 ColorOS 相册中确认能够播放动态片段和声音。
6. 关闭实况模式再拍一张普通照片，确认普通拍照没有回归异常。

## 备用方式：KernelSU Manager 直接安装

1. 下载 `PFZM10-Olive-LivePhoto-v0.3.1-KSU.zip`。
2. 打开 KernelSU Manager → 模块 → 从本地安装。
3. 选择下载的 ZIP，等待内置型号、固件和哈希检查结束。
4. 安装成功后重启。

KernelSU Manager 的模块安装控制台没有自由文本输入框，因此这种方式没有口令步骤。若需要严格执行口令门槛，应使用 Windows 一键安装器。

## 停用与卸载

- 临时停用：KernelSU Manager → 模块 → 关闭模块开关 → 重启。
- 完全卸载：KernelSU Manager → 模块 → 卸载 → 重启。

模块采用 systemless bind mount。停用或卸载后重启，两份运行时覆盖会消失，实际 ODM 文件从未被改写。

## 常见停止原因

- `ADB device is unauthorized`：解锁手机并允许 USB 调试 RSA 授权。
- `ADB device is offline`：重新插拔数据线，关闭后重新打开 USB 调试。
- `More than one Android device is connected`：只保留目标 PFZM10。
- `Wrong device model` / `Wrong firmware`：当前设备不属于该专机版本，安装被正确拒绝。
- `KernelSU ksud was not found`：当前不是可用的 KernelSU 环境。
- `Camera APK SHA-256 mismatch`：官方相机或固件与验证版本不一致。
- 重启后未生效：点击模块“操作”按钮查看哈希和 `mount.log`。启动验证失败时模块会自动创建 `disable` 标记，避免继续挂载不匹配配置。
