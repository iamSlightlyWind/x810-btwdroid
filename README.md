# X810 BTWDroid

Arch Linux ARM GNOME rootfs and guarded installer for the Samsung Galaxy Tab
S9+ Wi-Fi (SM-X810, `gts9pwifi`). The installer formats the existing
`linuxroot` filesystem. It saves the four Android boot images to the host,
seeds verified copies into the new rootfs, and writes the verified Linux set to
`boot`, `init_boot`, `vendor_boot`, and `dtbo`. It does not write GPT,
userdata, recovery, vbmeta, or firmware, and does not reboot.

## Hardware compatibility

Status key: ✅ confirmed on the tablet · 🟡 partial, limited, or awaiting a specific validation · ❌ not working/unavailable · ❓ not tested.

| Component | Status | X810 status |
|---|:---:|---|
| Display | ✅ | 2800×1752 AMOLED panel initializes at boot; recovery runs before GDM |
| Desktop | ✅ | GDM, GNOME on Wayland |
| GPU / rendering | ✅ | Adreno 740 hardware acceleration |
| Touchscreen | ✅ | FTS1BA90A touch aligns across the 2800×1752 panel |
| S Pen | 🟡 | No S Pen to test |
| Book keyboard cover | ✅ | EF-DX815 works |
| Wi-Fi | ✅ | WCN6855/ath11k |
| Bluetooth | ✅ | Mouse and earbuds tested working |
| Speakers | ✅ | Built-in speakers play audio through the X810 AudioReach/UCM and PipeWire setup |
| OS keyring | ✅ | GNOME Keyring Secret Service is installed, socket-activated, and integrated with GDM PAM |
| Microphones | 🟡 | Same shared ALSA/UCM/ADSP path; Arch capture not yet verified |
| Cameras | ✅ | Both cameras work |
| Hardware video decode | ✅ | Verified working and recognizable by Moonlight |
| Qualcomm NPU / HTP | ❌ | CDSP remains disabled; no Linux QNN/HTP runtime is integrated |
| Motion sensors / auto-rotation | ✅ | Motion sensors work with GNOME auto-rotate |
| Battery / charging | 🟡 | Finicky. Direct charging works, but USB hub power passthrough charges slowly and may not charge. Charging bypass doesn't work |
| Fast Charging | ✅ | PD and PPS negotiate correctly; requires enabling fast charging in Tab Companion |
| USB-C / powered USB hub | ✅ | USB devices work |
| External monitor | ✅ | HDMI/Type-C monitors work |
| Haptics | ✅ | Physical tablet vibration works through the kernel haptics path |
| Suspend / resume | 🟡 | Explicit GNOME suspend is enabled and defaults to s2idle; deep suspend remains unverified and lid-close suspend stays disabled |
| Fingerprint reader | ❌ | Not working |
| Charging bypass | ❌ | No safe, verified Linux control is available |

## Install

With the tablet already in TWRP and attached to a Linux host:

```sh
python3 tools/x810-install doctor
python3 tools/x810-install install --plan-only
python3 tools/x810-install install
```

The Python installer fetches the latest GitHub release, verifies its manifest,
checksum, and rootfs contents, then prompts for a new account and explicit
format confirmation. If no staged Android set exists in the old rootfs, it
requires an additional explicit confirmation before treating the current boot
partitions as Android. `--no-update` selects an already cached release.

## Build and test

The shared port layout keeps the public installer in `tools/` and the internal
build orchestration in `rootfs/`:

```sh
rootfs/build-rootfs.sh
```

It stages a fresh tree in `work/rootfs`, builds and audits the minimal GNOME /
GDM profile, then prepares `out/rootfs.tar.zst` and its release manifest.
GitHub Actions mirrors Fedora's job graph: `publication_identity`,
`build_port_update`, `plan`, kernel-module preparation, `resolve_rootfs`,
`build_rootfs`, `publish_full_set`, and `prune_old_releases`. The updater job
builds the Arch packages and `update.zip`; independently, the rootfs job builds
its own package copies while constructing the image. Only the final publisher
waits for both outputs. Arch has no kernel build stage because it uses the
matching X810 modules from the Fedora kernel release. The final release
contains both rootfs and Tab Companion update assets, and older Arch releases
are pruned only after the aggregate is verified. The build does not access
Windstation. See [docs/INSTALL.md](docs/INSTALL.md) for local tests.

GitHub Actions restores/saves the signed bootstrap, Arch builder package
archives, makepkg source downloads, and rolling target-rootfs package archives.
The target pacman cache is mounted outside `work/rootfs`; each build still runs
a full `-Syu` against current signed repositories, and only cached packages
matching installed versions are retained for reuse. Rootfs and sync-database
caches are removed before release, so no cache is shipped in the image.

The image includes GNOME Settings, GNOME Terminal, Brave, Bluetooth, and Tab
Companion. No build-time user, SSH key, Wi-Fi credentials, or Tailscale state
is part of the public rootfs.

Boot kernel output is routed to the framebuffer console (`tty0`) and systemd
service status is enabled. A text login is available on VT3
(`Ctrl`+`Alt`+`F3`) without disabling GDM;
switch back to GNOME with `Ctrl`+`Alt`+`F1` or `F2`.

Arch explicitly enables suspend using s2idle as the default because a prior
deep-suspend attempt hung and another failed resume timed out initializing the
UFS PHY, forcing the root filesystem read-only. Hibernate and hybrid-sleep
remain unavailable. Fedora keeps all system sleep targets masked; its opt-in
IPCC IRQ candidate is not a verified deep-suspend fix. Arch s2idle still needs
supervised on-device wake testing before it can be called confirmed.
