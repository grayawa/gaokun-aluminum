# gaokun-aluminum

Experimental Googlebook OS / Aluminium port for Huawei MateBook E Go (gaokun3, SC8280XP).

## Status

Preflight only. No bootable image yet. Do not flash any intermediate artifact.

## Inputs

- Hardware base: [gaokun3-dev/gaokun-android v1.0.0](https://github.com/gaokun3-dev/gaokun-android/releases/tag/v1.0.0), Android 17.
- Donor: Quartz ARM64 Googlebook recovery, build CL3B.260622.276.R2 (16560795), supplied locally by the builder.
- Reference: [AluminumDSU](https://github.com/danbyumagic/AluminumDSU). Its OnePlus-specific vendor and DSU changes are not directly applicable.

## Plan

1. Download and verify upstream boot and super images; inspect logical partitions.
2. Extract Quartz system, system_ext and product, preserving filesystem metadata.
3. Audit ISA, VINTF, init, SELinux and desktop hardware services against the gaokun vendor.
4. Repack logical partitions, respecting A/B metadata and capacity.
5. Adapt upstream EFI boot flow for an isolated USB disk. Never auto-select or erase internal storage.

Do not redistribute proprietary donor binaries. No changes to the upstream project are required.
