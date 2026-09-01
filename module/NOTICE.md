# Research and compatibility notice

The camera payload is unchanged from the fully validated PFZM10 OLive v0.3.0 build.
The KernelSU packaging and lifecycle scripts follow the official KernelSU module,
installer, WebUI and late-load documentation current at build time.

The camera-config container format and AES key were independently verified against
this device after consulting Kill3rEz's `oplus-camera-config-dump` research, distributed
under the PolyForm Noncommercial License 1.0.0. Minimal OPlus live-photo vendor-tag
names were cross-checked against Weverses' `OPCameraPro`; no executable code from either
project is included.
