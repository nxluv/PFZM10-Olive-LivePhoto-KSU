# 制作与来源说明

本仓库中的设备分析、兼容性判断、配置修改方案、KernelSU 模块脚本、Windows 自动安装器、校验流程、文档和发布打包由 OpenAI Codex 完成。

两份配置载荷源自目标 PFZM10 固件并经过最小修改。仓库不包含 OPPO 相机 APK、共享库、boot 镜像或完整固件，也不代表 OPPO 或 KernelSU 官方立场。

相机配置容器格式和 AES key 的研究核对参考了 Kill3rEz 的 `oplus-camera-config-dump`；少量 OPlus live-photo vendor-tag 名称与 Weverses 的 `OPCameraPro` 交叉核对。本仓库未复制上述项目的可执行代码。详见 `module/NOTICE.md`。
