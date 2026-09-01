# Changelog

## v0.3.1-ksu1 — 2026-09-01

- 将已验证的 PFZM10 OLive v0.3.0 载荷移植为 KernelSU 原生模块。
- 移除 Magisk `util_functions.sh` 和 `magisk --clone-attr` 依赖。
- 增加 KernelSU `customize.sh` 专机、固件、相机和载荷哈希检查。
- 使用 `skip_mount` 与手动 bind mount，兼容标准 `post-fs-data` 和 late-load 模式。
- 增加启动后哈希、权限、SELinux 上下文和挂载结果验证；失败时自动停用。
- 增加 Windows 守卫式一键安装器：设备检测、模式恢复、条件检查、精确口令、KSU 安装与自动重启。
- 增加中文安装、验证、回退与故障处理文档。
