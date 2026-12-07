> [!WARNING]
> **AI 的能力不等于你的技术能力。若无法独立理解、验证代码及处理故障，请勿贸然使用 AI 进行系统级开发，更不要借助 AI 干扰专业开发者的工作。**
>
> **本项目完全由 AI 开发，人类仅提供思路与需求，并配合完成设备实测及部分验证。**

# PFZM10 OLive LivePhoto for KernelSU

面向 OPPO Reno8 Pro+（PFZM10）指定 ColorOS 16 固件的 KernelSU 原生模块，用于启用官方相机已有的 OLive 实况照片链路，并修复实况视频 NV12/NV21 色度顺序错误。

> 本项目的设备分析、兼容性判断、配置修改方案、KernelSU 生命周期脚本、Windows 自动安装器、验证流程、文档和发布打包均由 **OpenAI Codex** 完成。

## 下载

- [下载 Windows 一键安装包](https://github.com/nxluv/PFZM10-Olive-LivePhoto-KSU/releases/latest/download/PFZM10-Olive-LivePhoto-v0.3.1-KSU-AutoInstaller.zip)
- [下载 KernelSU 模块 ZIP](https://github.com/nxluv/PFZM10-Olive-LivePhoto-KSU/releases/latest/download/PFZM10-Olive-LivePhoto-v0.3.1-KSU.zip)
- [查看最新 Release](https://github.com/nxluv/PFZM10-Olive-LivePhoto-KSU/releases/latest)

第一次使用建议下载一键安装包，并按[完整安装教程](INSTALL.md)操作。

## 唯一受支持的组合

- 设备：OPPO Reno8 Pro+ / `PFZM10` / `OP60F9L1`
- SoC：MediaTek MT6895
- 固件：`PFZM10_16.0.0.202(CN01)`
- 系统：Android 16 / ColorOS 16
- 官方相机：`com.oplus.camera 6.020.326`
- Root 方案：KernelSU
- CPU 架构：`arm64`

安装脚本会逐项核对型号、固件、架构、KernelSU、相机 APK、两份配置哈希、官方实况运行库和相册 OLive 能力。任意条件不一致都会停止安装。

## 实际改动

模块只修改两份相机配置的运行时视图：

- `/odm/etc/camera/config/oplus_camera_config`
- `/odm/etc/camera/config/camera_unit_feature_config.protobuf`

主要启用项：

1. `com.oplus.preview.yuv.format.nv12 = 1`
2. `com.oplus.camera.livephoto.support = 1`
3. `com.oplus.camera.livephoto.audio.sample.rate = 48000`
4. `com.oplus.camera.livephoto.clear.video = 1`
5. 在官方相机 `photo_mode/common` 中注册已有的 `com.oplus.camera.feature.live_photo` 入口

模块通过 `skip_mount`、`post-fs-data.sh` / `late-load.sh` 和受控 bind mount 工作，不依赖 Magisk，也不需要 OverlayFS metamodule。它不会执行 `fastboot flash`，不会写 boot、vendor_boot、vbmeta、super、odm 或 userdata 分区。

## 仓库结构

- `module/`：完整 KernelSU 模块源码和配置载荷
- `installer/`：Windows 自动检测、安装和重启脚本
- `dist/`：与 GitHub Release 相同的可下载成品
- `docs/VALIDATION.md`：构建与校验记录
- `INSTALL.md`：完整安装、验证、回退和故障处理教程

## 已验证范围

此前的 PFZM10 实机验证确认后摄 OLive 可被 ColorOS 相册识别和播放，包含 3072×4096 JPEG 封面、HEVC 动态片段和 48 kHz 单声道 AAC；关闭实况后普通照片回归正常。当前 KernelSU 版已完成 ZIP 结构、脚本语法、载荷哈希、内外包一致性及无设备失败保护验证。

KernelSU 版首次实机安装仍需要在目标手机连接后完成；未验证前摄、其他固件、其他机型或第三方相册兼容性。详见[验证记录](docs/VALIDATION.md)。

## 完整性

```text
210c306edf9d46deb1a9698bcad3188403ffdfe861f7d3ab1c90f1c13aefde3d  PFZM10-Olive-LivePhoto-v0.3.1-KSU.zip
e2c7b55ba1331260089043d60d3990775eff8e2d4380a5820c20b25792df38ec  PFZM10-Olive-LivePhoto-v0.3.1-KSU-AutoInstaller.zip
```

## 依据

- [KernelSU Module Guide](https://kernelsu.org/guide/module.html)
- [KernelSU `ksud module install` CLI](https://github.com/tiann/KernelSU/blob/main/userspace/ksud/src/cli.rs)

本仓库不是 OPPO 或 KernelSU 官方项目。原始相机配置格式、厂商名称与相关商标归各自权利人所有；仓库不包含相机 APK、SO、boot 镜像或完整固件。
