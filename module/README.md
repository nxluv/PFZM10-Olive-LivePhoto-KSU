# PFZM10 官方相机 OLive 实况解锁（KernelSU）

这是针对以下唯一组合制作的专机 KernelSU 模块：

- 设备：OPPO PFZM10（Reno8 Pro+，MT6895）
- 固件：`PFZM10_16.0.0.202(CN01)`
- 官方相机：`com.oplus.camera 6.020.326`
- CPU 架构：`arm64`

模块只在启动阶段把两份经过校验的配置 bind mount 到：

- `/odm/etc/camera/config/oplus_camera_config`
- `/odm/etc/camera/config/camera_unit_feature_config.protobuf`

实际 ODM、boot、vendor_boot、vbmeta、super 和 userdata 分区都不会被写入。模块使用
`skip_mount` 和自己的启动脚本，不依赖 OverlayFS metamodule；同时提供
`post-fs-data.sh` 与 `late-load.sh`，适配 KernelSU 两种加载流程。

## 安装

推荐使用随附的 Windows 一键安装器。它会检测设备状态，必要时从 Recovery、sideload、
fastboot 或 fastbootd 返回 Android，验证 KernelSU 和固件哈希，并要求输入完整口令后才调用
`ksud module install`。

也可以在 KernelSU Manager 的“模块”页面中直接选择本 ZIP。KernelSU Manager 的模块安装
控制台不提供自由文本输入框，因此管理器内直接安装时没有口令步骤，但模块内部的型号、
固件、相机、配置与系统能力校验仍会全部执行。

## 生效与回退

安装成功后重启。停用或卸载模块并重启即可完全回退；启动脚本若发现任何哈希、权限、
SELinux 上下文或 bind mount 异常，会写入 `mount.log` 并自动创建 `disable` 标记。

## 变更范围

相机配置只增加以下四项：

1. `com.oplus.preview.yuv.format.nv12 = 1`
2. `com.oplus.camera.livephoto.support = 1`
3. `com.oplus.camera.livephoto.audio.sample.rate = 48000`
4. `com.oplus.camera.livephoto.clear.video = 1`

功能表只在 `photo_mode/common` 注册官方已有格式的
`com.oplus.camera.feature.live_photo` 主菜单入口。
