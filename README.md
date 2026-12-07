# Headless Sunshine on NVIDIA: no dummy HDMI plug, GPU/VRAM all the way

## What this actually does, in plain language

*No jargon in this section. If you want the technical summary instead, it starts at [The short technical version](#the-short-technical-version).*

Suppose you have a computer with a decent graphics card sitting somewhere in your house, not plugged into any monitor. You want to use its full desktop from an iPad, whether you are at home or out.

Simple enough to describe, until two things get in the way.

### Problem 1: a computer will not draw anything if it cannot find a monitor

If nothing reports back as a screen, the machine never draws a picture at all, leaving nothing to send to the iPad.

The usual fix is a fake monitor: a small HDMI plug that tells the computer a screen is attached when there is nothing there.

This project does not use that plug. Instead, it tells the graphics card directly to treat a screen as attached. The card draws the desktop into its own memory. That screen exists only inside the graphics card: it has no physical form, yet everything works as if a real display were connected. There is nothing to buy, no port used up, and nothing that can work loose.

### Problem 2: the graphics card has to do the squeezing, not the main processor

Moving video across a network means compressing it first. Either the main processor or the graphics card can do that job.

The graphics card has a dedicated chip built for video compression. It is far faster and barely heats up. The main processor in this machine is old; handing it that job makes the picture stutter while the machine runs hot.

Here is the trap that cost hours: the settings file can say "use the graphics card" while the machine uses the processor anyway because one system file is missing. Nothing complains or warns you. It writes a single line in a log nobody reads and quietly switches over. Everything looks like it works, just slow and hot for no obvious reason.

To catch that, this project ships a health check that refuses to trust the settings file. It looks for two independent pieces of evidence instead: what the software actually loaded, and whether the graphics card is genuinely busy.

### So what is this repository?

It started as a copy of one machine's settings, useful to one person. Now it is a tool that walks someone else to the same setup, in three parts:

1. Before you start, a list of questions to answer rather than commands to paste: things like whether your graphics card can encode video at all, and whether your driver package includes the encoder library. Every question comes from a real mistake already hit once.
2. While installing, scripts that put the files in place plus the health check that proves GPU encoding actually works.
3. Once it works, a generator that writes your manual from the live machine. A manual written once and never updated eventually describes a machine that no longer exists. This tool probes the machine as it is right now and writes a fresh manual, leaving gaps only where the machine cannot answer for you (why you chose this setup, or what broke before).

### About privacy

Your generated manual contains your machine's name, network addresses, and hardware ID, so it is never uploaded and stays local. If you want to share it, a flag swaps every identifying detail for a placeholder first. The example manual in this repository was made that way.

### In one sentence

This turns a monitorless Linux PC into a desktop you can reach from an iPad anywhere, with the graphics card handling rendering and video encoding, no dummy plug to buy, and a generated runbook that reflects the live host.

---

## The short technical version

A reproducible configuration for running [Sunshine](https://github.com/LizardByte/Sunshine) as a GPU-rendered remote desktop host on a headless Linux box, streamed to [Moonlight](https://moonlight-stream.org/) clients (here: an iPad 10th gen over Tailscale).

Two things separate this build from the usual guides. First, there is no dummy HDMI dongle: no physical monitor, no EDID emulator plug, and no `CustomEDID` blob. The NVIDIA X driver is configured to treat a digital flat panel as connected and allocates the framebuffer in VRAM. Second, the GPU handles the entire pipeline: VRAM holds the framebuffer, the NVIDIA DDX driver renders into it, and NVENC (`h264_nvenc` / `hevc_nvenc`) encodes the stream. The CPU never renders or encodes, which matters on a host with an i3-4150 that cannot handle software H.264.

This is a builder rather than a static config dump. The files come from a working host's `/etc` and `~/.config` captured on 2026-07-28 with the stack verified live, with every identifier replaced by a placeholder. The scripts get your host to the same state and generate your local runbook:

```bash
DRY_RUN=1 ./scripts/install.sh   # preview, then run for real
./scripts/healthcheck.sh         # 7 assertions that it is really on the GPU
./scripts/gen-runbook.sh         # probe the host, fill in the runbook template
```

The generated runbook is gitignored because it holds your hostname, addresses, and MAC. To publish one, `gen-runbook.sh --redact` swaps every identifier for a placeholder, which is how the committed example was produced. See [The runbook builder](#the-runbook-builder).

> Thai version of this document: [`README-th.md`](README-th.md).
> Driving this with an agent? Read [`AGENTS.md`](AGENTS.md) first.
> A filled-in runbook example is at [`runbook/example-th.md`](runbook/example-th.md) (Thai).

---

## Contents

- [What this actually does, in plain language](#what-this-actually-does-in-plain-language)
- [The short technical version](#the-short-technical-version)
- [Placeholders](#placeholders)
- [Verified state](#verified-state)
- [Architecture](#architecture)
- [How it works](#how-it-works)
  - [1. A display that exists only in VRAM](#1-a-display-that-exists-only-in-vram)
  - [2. GPU encode, and the trap that silently disables it](#2-gpu-encode-and-the-trap-that-silently-disables-it)
  - [3. Headless by default, desktop on demand](#3-headless-by-default-desktop-on-demand)
- [Repository layout](#repository-layout)
- [Dependencies](#dependencies)
- [Installation](#installation)
- [The runbook builder](#the-runbook-builder)
- [Daily operation](#daily-operation)
- [Choosing a resolution](#choosing-a-resolution)
- [Client settings (Moonlight)](#client-settings-moonlight)
- [Health check](#health-check)
- [Troubleshooting](#troubleshooting)
- [Maintenance](#maintenance)
- [Security notes](#security-notes)
- [Audit findings, 2026-07-28](#audit-findings-2026-07-28)
- [Rejected approaches](#rejected-approaches)
- [References](#references)

---

## Placeholders

Every identifier belonging to the original host was replaced before publishing. Any value below appearing in this repo is a placeholder.

| Placeholder | What it stood for | How to fill it in |
| :--- | :--- | :--- |
| `YOUR_USER` | The Linux account Sunshine and xfce run as | `install.sh` substitutes the invoking user automatically |
| `YOUR_HOSTNAME` | The host's hostname | `install.sh` substitutes `hostname` automatically |
| `YOUR_TAILNET_IP` | The host's Tailscale address | `install.sh` substitutes `tailscale ip -4` when Tailscale is present |
| `CLIENT_TAILNET_IP` | The iPad's Tailscale address | Documentation only; nothing reads it |
| `192.168.1.x`, `192.168.1.10/.11` | LAN addresses the DHCP lease landed on | Edit `csrf_allowed_origins` by hand |
| `.a` `.b` `.c` `.d` | Distinct last octets in DHCP lease notes | Documentation only |
| `YOUR_WEBUI_USER` | The Sunshine web-UI login name | Set with `sunshine --creds` |
| `YOUR_SUDO_GROUP` | The group granting passwordless sudo | Your own sudoers setup |
| `YOUR_NIC_MAC`, `YOUR_USB_WIFI_IFACE` | Wired NIC MAC and USB WiFi interface name (which embeds its MAC) | Documentation only |

`/run/user/1000` and `user@1000.service` are also rewritten by `install.sh` to the target user's real UID.

The Xorg `BusID`, the resolution, the LAN entries in `csrf_allowed_origins`, and the `xrandr` output name in `apps.json` are not placeholders; they are this host's working values and must be adjusted to match your hardware. See [Installation](#installation).

---

## Verified state

Captured 2026-07-28 with the stack running and `scripts/healthcheck.sh` passing.

| Component | Value |
| :--- | :--- |
| Host | `YOUR_HOSTNAME`, Ubuntu 26.04, kernel 7.0.0-28-generic |
| CPU | Intel i3-4150 (cannot do software encode at usable quality) |
| GPU | NVIDIA GeForce GTX 1650 SUPER (Turing TU116), 4 GB VRAM |
| Driver | 595.71.05 (`nvidia-595-open`), CUDA 13.2 |
| Sunshine | 2026.516.143833 (Ubuntu 26.04 `.deb`) |
| Display server | Xorg :0, NVIDIA DDX, virtual output `DFP-0` -> reported as `DVI-D-0` |
| Resolution | 1552x1072 (see [Choosing a resolution](#choosing-a-resolution)) |
| Desktop | xfce4 |
| Capture | `capture = x11` |
| Encoder | `encoder = nvenc` -> `Found H.264 encoder: h264_nvenc [nvenc]` ✅ |
| GPU residency | `Xorg` 78 MiB + `sunshine` 192 MiB of VRAM held |
| Audio | PipeWire + WirePlumber + pipewire-pulse, user units, linger on; default sink `sink-sunshine-stereo`, RUNNING ✅ |
| Transport | Tailscale, host `YOUR_TAILNET_IP` |
| Client | iPad 10th gen (2360x1640), Moonlight iOS |
| Boot target | `multi-user.target` (no display manager, no desktop at boot) |

The single most important line in the whole system is this one:

```
Info: Found H.264 encoder: h264_nvenc [nvenc]
```

If it ever reads `libx264 [software]`, the GPU is not being used and the setup has silently failed. See [the trap](#2-gpu-encode-and-the-trap-that-silently-disables-it).

---

## Architecture

```
┌────────────────────────┐
│  iPad 10th gen         │  Moonlight (iOS)
│  2360×1640             │  tailnet CLIENT_TAILNET_IP
└───────────┬────────────┘
            │  H.264 / UDP   video 47998 · control 47999 · audio 48000
            │  over Tailscale (WireGuard).  Direct when on the same LAN,
            │  DERP-relayed when out of the house – the real bandwidth ceiling.
            ▼
┌───────────────────────────────────────────────────────────────────┐
│ YOUR_HOSTNAME     tailnet YOUR_TAILNET_IP  (stable – use this)    │
│                   LAN 192.168.1.x         (DHCP – do NOT use)     │
│                                                                   │
│  ┌─────────────────────────────────────────────────────────────┐  │
│  │ desktop-sunshine.service   Sunshine 2026.516.143833          │  │
│  │   capture = x11   ────── reads pixels from ────┐             │  │
│  │   encoder = nvenc                              │             │  │
│  └───────────────┬────────────────────────────────┼─────────────┘  │
│                  │ NVENC (h264_nvenc)             │                │
│                  ▼                                ▼                │
│  ┌──────────────────────────┐   ┌──────────────────────────────┐  │
│  │ GTX 1650 SUPER – 4 GB    │   │ desktop-xorg.service          │  │
│  │  · framebuffer in VRAM   │◄──┤  Xorg :0 @ 1552×1072          │  │
│  │  · NVENC hardware encode │   │  Device: BusID PCI:1:0:0      │  │
│  └──────────────────────────┘   │  ConnectedMonitor "DFP-0"     │  │
│                                 │   → no physical monitor,      │  │
│                                 │     no dummy HDMI plug        │  │
│                                 └───────────┬──────────────────┘  │
│                                             │ PartOf=              │
│                                 ┌───────────▼──────────────────┐  │
│                                 │ desktop-xfce.service          │  │
│                                 │  xfce4 desktop session        │  │
│                                 └───────────────────────────────┘  │
│                                                                   │
│  All three units are DISABLED at boot. `gui-on` starts them.      │
└───────────────────────────────────────────────────────────────────┘
```

---

## How it works

### 1. A display that exists only in VRAM

An X server will not start a screen with nothing plugged in, and Sunshine cannot capture a screen that does not exist. Common workarounds are a dummy HDMI dongle (an EDID plug costing ~$5 that takes a port and requires physical access) or a `CustomEDID` blob dumped from a real monitor.

This build uses neither. `etc/X11/xorg.conf.d/10-nvidia-headless.conf` sets three NVIDIA driver options:

```
Option "ConnectedMonitor"  "DFP-0"
Option "ModeValidation"    "DFP-0: AllowNonEdidModes, NoEdidMaxPClkCheck, NoMaxPClkCheck,
                            NoHorizSyncCheck, NoVertRefreshCheck, NoVirtualSizeCheck,
                            NoTotalSizeCheck, NoDFPNativeResolutionCheck, NoMaxSizeCheck,
                            NoWidthAlignmentCheck"
Option "MetaModes"         "DFP-0: 1552x1072R +0+0"
```

- `ConnectedMonitor "DFP-0"` tells the driver to treat digital flat panel 0 as connected regardless of hotplug detect. Some docs mark it deprecated on newer drivers, yet it is verified working on driver 595.71.05 on this hardware.
- `ModeValidation` waives every EDID-based check because no monitor or EDID exists (`AllowNonEdidModes` alone is not enough).
- `Modeline` comes from `cvt -r`, so no EDID or `CustomEDID` file is needed.
- `AllowEmptyInitialConfiguration "true"` lets Xorg start even if the driver still reports nothing attached.
- `BusID "PCI:1:0:0"` pins Xorg to the NVIDIA card. This host also has an Intel iGPU at `00:02.0`; without the pin, Xorg can grab the Intel device and leave NVENC unreachable while everything appears to run.

The `Virtual 1552 1072` line in the `Screen` section sizes the framebuffer allocated in VRAM. `nvidia-smi` shows Xorg holding ~78 MiB, which is the desktop living on the graphics card.

The multiple-of-8 rule: NVIDIA rejects modes whose horizontal active width is not a multiple of 8. The previous resolution on this host (1180x820) was not, so it needed `NoWidthAlignmentCheck` and a hand-edited `hactive`. The current 1552x1072 is a multiple of 8 in both dimensions, so `cvt -r 1552 1072 60` produces a clean Modeline with no manual edits. `scripts/gen-modeline.sh` handles this math automatically.

### 2. GPU encode, and the trap that silently disables it

`config/sunshine/sunshine.conf` stays minimal:

```ini
capture = x11
encoder = nvenc
min_log_level = info
csrf_allowed_origins = https://YOUR_TAILNET_IP:47990, ...
```

- `capture = x11`: on NVIDIA, the speed order is NvFBC > KMS > X11, making X11 the slowest of the three. It is used here because it is the most compatible and fixed the original failure below. For desktop productivity work, it is fast enough.
- `encoder = nvenc`: hardware H.264/HEVC encoding on the GPU's dedicated encode block.
- `csrf_allowed_origins`: Sunshine >= v2026.516 rejects web-UI requests from any origin not listed here. Include every address you might open: tailnet IP, hostname, `localhost`, and any LAN IP your DHCP lease might receive.

> #### The trap: `encoder = nvenc` does not guarantee GPU encode
>
> If `libnvidia-encode.so.1` is missing, Sunshine logs `Cannot load libnvidia-encode.so.1` -> `Encoder [nvenc] failed` and silently falls back to `libx264` on the CPU. Ports still listen, resolution is right, capture works, and streaming connects, just at poor quality with the CPU maxed out.
>
> This happens when the driver was installed compute-only (such as `libnvidia-compute-595` for CUDA/LLM work) instead of the full driver metapackage. Install the encode libraries matching your driver version:
>
> ```bash
> sudo apt-get install -y libnvidia-encode-595 libnvidia-decode-595
> ```
>
> Verify by log rather than by config:
> ```bash
> grep -a 'Found H.264 encoder' ~/.config/sunshine/sunshine.log
> #  want:  Found H.264 encoder: h264_nvenc [nvenc]
> #  bad:   Found H.264 encoder: libx264 [software]
> ```
> `scripts/healthcheck.sh` checks both this log line and that `sunshine` appears in `nvidia-smi`'s process list as independent proof that encoding runs on the GPU.

### 3. Headless by default, desktop on demand

Three systemd units live in `etc/systemd/system/`:

| Unit | Runs as | Job |
| :--- | :--- | :--- |
| `desktop-xorg.service` | root | Runs `Xorg :0` with the headless config (needs root for `/dev/tty0` and `/dev/dri` mode probing). |
| `desktop-xfce.service` | `YOUR_USER` | Starts `startxfce4` on `:0`, waiting up to 30 s for `/tmp/.X11-unix/X0`. |
| `desktop-sunshine.service` | `YOUR_USER` | Runs `/usr/bin/sunshine` after a 5 s delay so xfce settles before capture binds. |

All three units stay `disabled` at boot. The machine boots to `multi-user.target` (CLI) and starts the desktop stack only on demand via `gui-on` (saving roughly 500 MiB of RAM when idle, with passwordless sudo making `gui-on` a single command). Both xfce and sunshine declare `PartOf=desktop-xorg.service`, so `gui-off` only needs to stop `desktop-xorg`.

The user units set `XDG_RUNTIME_DIR` and `DBUS_SESSION_BUS_ADDRESS` explicitly so Sunshine can reach PipeWire; `loginctl enable-linger` ensures `/run/user/1000` and the PipeWire user session exist from boot before anyone logs in. Sunshine's packaged user unit (`/usr/lib/systemd/user/app-dev.lizardbyte.app.Sunshine.service`) is left disabled because it binds to `graphical-session.target`, which does not exist without a display manager and would conflict with the system unit. Finally, `etc/modules-load.d/60-sunshine.conf` loads `uhid` so Sunshine can emulate a DualSense gamepad.

---

## Repository layout

```
.
├── README.md                     <- this file
├── README-th.md                  <- Thai translation
├── AGENTS.md                     <- how an agent should drive this repo
├── etc/
│   ├── X11/
│   │   ├── xorg.conf.d/
│   │   │   └── 10-nvidia-headless.conf   <- the no-dummy-plug virtual display
│   │   └── Xwrapper.config               <- allowed_users=console, needs_root_rights=yes
│   ├── modules-load.d/
│   │   └── 60-sunshine.conf              <- load uhid for gamepad emulation
│   └── systemd/system/
│       ├── desktop-xorg.service
│       ├── desktop-xfce.service
│       └── desktop-sunshine.service
├── config/sunshine/
│   ├── sunshine.conf                     <- capture/encoder/CSRF
│   └── apps.json                         <- Sunshine app entries
├── shell/
│   └── gui-functions.sh                  <- gui-on / gui-off / gui-status / gui-log / gui-restart
├── scripts/
│   ├── install.sh                        <- lay config onto a host (substitutes, backs up, never enables)
│   ├── healthcheck.sh                    <- 7-section assertion of a healthy stack
│   ├── gen-modeline.sh                   <- compute resolution + Modeline for a client
│   └── gen-runbook.sh                    <- probe the host, fill in the runbook template
├── runbook/
│   ├── template.md                       <- runbook skeleton, {{TOKEN}} slots + FILL prompts
│   ├── template-th.md                    <- same, Thai
│   ├── example-generated.md               <- raw generator output, redacted (what you get before FILL)
│   ├── example-th.md                     <- a mature runbook after months of use (Thai)
│   └── RUNBOOK.md                        <- YOUR generated runbook (gitignored)
└── docs/
    ├── build-plan-template.md            <- R1-R7 research requirements, before you install
    ├── build-plan-example-th.md          <- the reference build's plan, worked example
    └── build-plan.md                     <- YOUR filled-in plan (gitignored)
```

Excluded via `.gitignore`: `runbook/RUNBOOK*.md` and `docs/build-plan.md` (which hold your hostname, addresses, and MAC), plus `~/.config/sunshine/sunshine_state.json` (web-UI password hash, salt, paired client certs) and `~/.config/sunshine/credentials/` (pairing CA key).

---

## Dependencies

On a fresh Ubuntu 26.04 host, match the driver series to your installed version (`595` here):

```bash
# X server + NVIDIA display driver + input
sudo apt-get install -y xserver-xorg-core xserver-xorg-video-nvidia-595 \
                        xserver-xorg-input-libinput x11-xserver-utils

# Easy to miss: without these, NVENC silently falls back to CPU
sudo apt-get install -y libnvidia-encode-595 libnvidia-decode-595

# Desktop
sudo apt-get install -y xfce4 xfce4-terminal

# Audio (user session)
sudo apt-get install -y pipewire wireplumber pipewire-pulse
```

Sunshine must be the Ubuntu 26.04 `.deb`. The 24.04 build links against `libminiupnpc.so.17`, while 26.04 ships `.so.21`, so the 24.04 package crashes at startup.

```bash
wget https://github.com/LizardByte/Sunshine/releases/latest/download/sunshine-ubuntu-26.04-amd64.deb
sudo apt-get install -y ./sunshine-ubuntu-26.04-amd64.deb
```

Add the streaming user to the `video`, `input`, and `render` groups so Sunshine can inject keyboard and mouse events.

---

## Installation

```bash
git clone <this-repo> ~/sunshine-headless-vram
cd ~/sunshine-headless-vram

DRY_RUN=1 ./scripts/install.sh     # preview every change first
sudo ./scripts/install.sh
```

`install.sh` copies the configs into place (backing up any overwritten file to `<file>.bak-<timestamp>`), runs `daemon-reload`, appends the `source` line for the shell helpers to `~/.bashrc`, and enables linger. It does not install packages and does not `systemctl enable` anything.

Then adapt three values to your machine:
1. `BusID` in `10-nvidia-headless.conf`: run `lspci | grep -i nvidia` and convert `01:00.0` to `PCI:1:0:0`.
2. Resolution: `Modeline`, `MetaModes`, `Modes`, and `Virtual` must all match. Run `./scripts/gen-modeline.sh <client-width> <client-height> [scale]`.
3. `csrf_allowed_origins` in `sunshine.conf`: list your tailnet IP, hostname, and LAN IPs.

Finally:

```bash
source ~/.bashrc
gui-on
./scripts/healthcheck.sh

# set the web-UI login, then pair the client
sudo -u "$USER" env HOME="$HOME" sunshine --creds <username> <password>
```

Pair from Moonlight using the host's tailnet IP, then finish pairing in the web UI at `https://<tailnet-ip>:47990`.

---

## The runbook builder

A runbook written once and never regenerated eventually describes a machine that no longer exists. This repo generates yours directly from the live host.

### Before you install: the research pass

[`docs/build-plan-template.md`](docs/build-plan-template.md) is a requirements document rather than a command checklist. Copy it to `docs/build-plan.md` (gitignored) and answer R1-R7 by checking your hardware and distro:

| ID | Question to answer before installing |
| :--- | :--- |
| R1 | What can this exact GPU SKU's encode block do (which codecs, which generation, is it fused off)? |
| R2 | Which package provides `libnvidia-encode.so.1`, and does your chosen metapackage pull it? |
| R3 | Is the fastest capture backend available on a consumer card without patching? |
| R4 | What is the client's native panel resolution, and what host resolution does that imply? |
| R5 | Which distro build of the host software links against the libraries you actually have? |
| R6 | What is the relayed bandwidth of your transport (not the direct LAN figure)? |
| R7 | Does the host have a stable address to pair against? |

Every item reflects a real failure from the reference build. R2 in particular cost hours: a compute-only driver install gives working CUDA and `nvidia-smi` with no encoder, announcing the CPU fallback in a single log line.

A worked example is in [`docs/build-plan-example-th.md`](docs/build-plan-example-th.md) (Thai).

### After it works: generate

```bash
./scripts/gen-runbook.sh              # -> runbook/RUNBOOK.md     (English)
./scripts/gen-runbook.sh --lang th    # -> runbook/RUNBOOK-th.md
./scripts/gen-runbook.sh --redact     # every identifier -> placeholder
```

Run it with the stack up. It probes the CPU, GPU, driver, PCI address in Xorg `BusID` format, Xorg config vs. live resolution, Sunshine version, configured and actually loaded encoder, unit states, ports, audio, network, firewall, and package versions, then embeds a full `healthcheck.sh` run.

Two things it will not do:
- It never runs `sunshine --version`, because starting a second Sunshine process truncates the running service's log (including encoder lines). The version is read from `dpkg`.
- It never invents prose. The template leaves `FILL` blocks for things that cannot be probed (why you chose this resolution, what broke before, what remains unverified) and reports how many are left.

### Redaction

`--redact` replaces identifiers using the same placeholder vocabulary as the configs: hostname, username, NIC MAC, tailnet and RFC1918 addresses, `wlx...` interface names (which embed their MAC), and other machines' tailnet names that appear in health-check output.

[`runbook/example-th.md`](runbook/example-th.md) shows what a mature runbook looks like: 570 lines organized by what breaks rather than what exists, including a section listing what was ruled out during past incidents.

---

## Daily operation

Source `shell/gui-functions.sh` from `~/.bashrc` (done by the installer):

| Command | Effect |
| :--- | :--- |
| `gui-on` | Start Xorg -> xfce -> Sunshine, wait 8 s, print status |
| `gui-off` | Stop `desktop-xorg`; xfce and Sunshine cascade down via `PartOf=` |
| `gui-status` | Show units, resolution, listening ports, capture/encoder, GPU usage |
| `gui-restart` | Restart Sunshine only, leaving Xorg and xfce running (most-used command) |
| `gui-log [n]` | Show last `n` (default 30) lines of all `desktop-*` units from this boot |

These are shell functions and exist only in interactive shells. In scripts, call `systemctl start desktop-xorg desktop-xfce desktop-sunshine` directly. Seeing `gui-on: command not found` means `.bashrc` has not been sourced.

Ports used: 47984 (HTTPS), 47989 (HTTP), 47990 (web UI), 48010 (RTSP), plus UDP 47998 (video), 47999 (control), and 48000 (audio) during an active session.

---

## Choosing a resolution

The host's virtual display should be a clean fraction of the client's panel so Moonlight scales cleanly without black bars or blurry resampling.

The iPad 10th gen panel is 2360x1640:

| Host resolution | Scale on iPad | Trade-off |
| :--- | :--- | :--- |
| 1180x820 | 2x integer | Pixel-perfect, largest UI, least workspace. Width is not a multiple of 8, so it requires a hand-edited `hactive`. |
| 1552x1072 (current) | ~1.52x | ~1.7x the workspace of 1180x820, UI elements ~0.76x the size. Both dimensions are multiples of 8 (`cvt -r` gives a clean Modeline). Aspect 1.448 vs. the iPad's 1.439. |
| 1920x1320 | ~1.23x | Most workspace, elements ~0.61x (too small to read comfortably on a 10.9-inch screen). |

1552x1072 is the midpoint of the other two, rounded to multiples of 8. DPI stays at 96 with no OS-level scaling.

To compute your own:

```bash
./scripts/gen-modeline.sh 2360 1640 2      # integer 2x  -> 1180x820
./scripts/gen-modeline.sh 2360 1640 1.52   # current     -> 1552x1080
```

It prints the `Monitor`, `MetaModes`, `Modes`, and `Virtual` lines ready to paste. Update all four together or Xorg will start at the wrong size, then restart the full stack (`gui-off && gui-on`) instead of only Sunshine.

---

## Client settings (Moonlight)

The bottleneck is neither the host nor the LAN. On wired gigabit at home, local bandwidth is plenty. Away from home, traffic passes through a Tailscale DERP relay (typically 2-15 Mbps, slower than even a basic USB WiFi adapter).

| Setting | Value | Why |
| :--- | :--- | :--- |
| Bitrate | 4000 kbps (drop to 2000-3000 if it stutters) | A mostly static desktop compresses much better than a game |
| FPS | 30 | Enough for editors and terminals |
| Codec | H.264 | Broadest compatibility; HEVC saves bandwidth if the client supports it (`hevc_nvenc` is available on the host) |
| Mouse mode | Touchscreen / remote-desktop | Better suited for desktop work than game mode |

Check which path a live session is taking:

```bash
tailscale status | grep -i ipad
#  "direct 192.168.1.x:41641"  -> peer-to-peer, full speed
#  "relay \"xxx-derp\""        -> DERP-relayed, capped
```

Raising that ceiling requires running your own DERP server or a well-connected Peer Relay node. Without one, accept DERP as the ceiling and tune bitrate below it.

> Always point Moonlight at the tailnet IP (`YOUR_TAILNET_IP`), never at a LAN IP. This host's DHCP lease has moved across `.c`, `.a`, `.d`, and `.b`. Pairing against a stale LAN IP makes Moonlight hang on the pairing screen with no error while the web UI reports pairing succeeded.

---

## Health check

```bash
./scripts/healthcheck.sh
```

Seven sections, exiting with code 1 if anything fails:

1. All three units active (if stopped, it says so and exits 0 because stopped is normal)
2. Live resolution matches the Xorg config and a virtual output is connected
3. All four Sunshine ports listening
4. `h264_nvenc [nvenc]` loaded (not `libx264 [software]`), capture backend is X11
5. `sunshine` and `Xorg` both hold VRAM in `nvidia-smi`
6. PipeWire user units active, linger enabled
7. Tailnet IP present and paired peers listed

Healthy output ends with `All checks passed.`

---

## Troubleshooting

### Log lines that look like errors but are not

| Message | Reality |
| :--- | :--- |
| `Couldn't release NvFBC context from current thread` | Emitted while probing encoders at startup ([LizardByte#363](https://github.com/LizardByte/Sunshine/issues/363)); safe to ignore. |
| `Could not open codec [av1_nvenc]` / `Provided device doesn't support required NVENC features` | Turing TU116 has no AV1 encoder. Expected hardware behavior; H.264/HEVC are used. |
| `cuda::cuda_t doesn't support any format other than AV_PIX_FMT_NV12` | Part of the same probe. |
| `// Testing for available encoders, this may generate errors... //` | Sunshine's own notice before probing. |

### Symptom -> cause

| Symptom | Check |
| :--- | :--- |
| 🔴 `Found H.264 encoder: libx264 [software]` | `libnvidia-encode-<ver>` is missing: install it and run `gui-restart`. Looks fine, runs on CPU. |
| Moonlight cannot find the host | Check `ss -tuln \| grep 47989`. Did you run `gui-on`? |
| Moonlight hangs on pairing, web UI says it succeeded | Wrong IP: use the tailnet IP, not a stale LAN IP. |
| Web UI 401, or the browser refuses | Wrong credentials, or your origin is missing from `csrf_allowed_origins`. |
| `gui-on: command not found` | Shell functions live in `.bashrc`; run `source ~/.bashrc`, or call `systemctl` in scripts. |
| `gui-on` stops to ask for a sudo password | Passwordless sudo is not active; run `sudo -v` first. |
| Connects but the screen is black | Check `DISPLAY=:0 xrandr` size, whether `xfce4-session` is alive, and whether the encoder is `nvenc`. |
| `Initial Ping Timeout` returns | Verify `capture` is `x11` and check for `Creating encoder [h264_nvenc]` in the session log. |
| Stuttering or poor image away from home | Run `tailscale status \| grep ipad`: if it shows `relay`, you are under the DERP cap. Drop bitrate to 2000-3000 kbps at 30 fps H.264. |
| No audio | Check `systemctl --user is-active pipewire wireplumber pipewire-pulse`, `pactl list short sinks`, and confirm the Sunshine unit sets `XDG_RUNTIME_DIR` and `DBUS_SESSION_BUS_ADDRESS`. |
| Blurry or black bars on the client | The mode got rounded (e.g. 1180 -> 1184). Check the Modeline and `NoWidthAlignmentCheck`. |
| Xorg will not start | Check `/var/log/desktop-xorg.log`: usually a wrong `BusID` or rejected mode. |
| After a reboot `gui-on` does nothing | Check `journalctl -u desktop-xorg -b \| tail -40`: often `user@1000.service` is not up yet. |

### Where the logs are

```bash
~/.config/sunshine/sunshine.log             # look here first
/var/log/desktop-xorg.log                   # display / resolution problems

sudo journalctl -u desktop-sunshine -f      # Sunshine, live
sudo journalctl -b -u 'desktop-*' --no-pager   # the whole stack, time-ordered
```

> Note: Sunshine truncates `sunshine.log` every time any Sunshine process starts. Running `sunshine --version` (or any second instance) while the service is up wipes the running service's log. Use `systemctl show desktop-sunshine` or `dpkg -l sunshine` to check the version instead. If you wipe it by accident, `gui-restart` regenerates the encoder lines.

---

## Maintenance

### Updating Sunshine

Download the new Ubuntu 26.04 `.deb`, run `apt-get install ./<file>`, then run `gui-restart` and `./scripts/healthcheck.sh`. `~/.config/sunshine/` is untouched by upgrades, so credentials and paired clients survive.

### Updating the NVIDIA driver: the highest-risk operation here

A driver update can:

- remove `libnvidia-encode-<old>` without installing the matching new package, causing a silent fallback to CPU encode
- change the DDX version so the Xorg config fails to load
- wipe an `nvidia-patch` if one was applied for NvFBC

After any driver change, run `gui-off && gui-on && ./scripts/healthcheck.sh` and check section 4 of the output.

### Log growth

`sunshine.log` has no rotation. It stays small (tens of KB) but grows unbounded across long uptimes. Truncate it when needed:

```bash
: > ~/.config/sunshine/sunshine.log && gui-restart
```

### Full rebuild

This stack has been rebuilt twice after unrelated system changes. Install [Dependencies](#dependencies), run `sudo ./scripts/install.sh`, then restore `sunshine_state.json` from a private backup or re-pair your clients.

---

## Security notes

- No real identifiers are committed here. Addresses, hostname, username, and NIC MAC were replaced with the [placeholders](#placeholders) above. If you fork this repo and commit your own `/etc` and `~/.config` files, keep them in a private repo.
- Version numbers in the Verified state table are a snapshot from 2026-07-28 on one machine, not a live inventory. Keep your own host patched.
- Never commit `sunshine_state.json` (web-UI password hash, salt, paired client certs) or `credentials/` (pairing CA key). Both are in `.gitignore`.
- Sunshine binds all four TCP ports to `0.0.0.0`, while `ufw` on this host allows only `tailscale0` plus SSH from the LAN subnet so the web UI is reachable over the tailnet only. Replicate that firewall posture elsewhere; an unfirewalled Sunshine web UI on a LAN exposes a remote-desktop login to the whole subnet.
- The web UI uses a self-signed certificate. Browser warnings are expected; verify the fingerprint rather than clicking through blindly.
- `gui-on` and `gui-off` rely on passwordless sudo as a convenience on a single-user box. Do not copy that pattern onto a shared machine.

---

## Audit findings, 2026-07-28

A review of the live host alongside these files. None of these broke streaming; they are drift and minor issues recorded so they are not rediscovered later.

| # | Finding | Impact | Status in this repo |
| :--- | :--- | :--- | :--- |
| 1 | ~~`apps.json` -> "Low Res Desktop" targeted a nonexistent `HDMI-1`.~~ | - | Fixed 2026-07-28. Two bugs: the output name was wrong (this host has `DVI-D-0`), and `undo` restored `1920x1200`, which would have broken client scaling. Now `DVI-D-0` with `undo` restoring `1552x1072R`. Output name is host-specific; adjust for yours. |
| 2 | `apps.json` -> "Steam Big Picture" is present while Steam is not installed. | Dead entry in client app list. | Left as-is at the operator's request; harmless. |
| 3 | Old `~/.bashrc` `gui-status` printed `expect 1180x820`, stale since moving to 1552x1072 on 2026-07-28. | Misleading health output. | Fixed: `shell/gui-functions.sh` reads the expected size from the Xorg config instead of hardcoding it. |
| 4 | `/etc/X11/xorg.conf.d/10-nvidia-headless.conf.bak-20260727` sat in the live config directory. | Harmless (Xorg only auto-reads `*.conf` and the unit passes `-config` explicitly), still clutter. | Excluded via `.gitignore`. |
| 5 | `runbook/example-th.md` still describes 1180x820 throughout. | Runbook contradicts the running system. | Kept verbatim as a historical document; this README is authoritative on resolution. |
| 6 | `sunshine.log` has no rotation. | Unbounded growth over long uptimes. | Documented under [Maintenance](#maintenance). |
| 7 | ~~Boot persistence never tested.~~ | - | Closed 2026-07-28. Host rebooted on 2026-07-26, nine days after units were written; stack came up 97 seconds later on demand, confirming units survive reboot without auto-starting. |
| 8 | ~~End-to-end audio never confirmed.~~ | - | Closed 2026-07-28. Confirmed during a real session and on the host: Sunshine virtual sinks exist and `sink-sunshine-stereo` is the default sink in state `RUNNING`, not `auto_null`. |

Everything else checked clean: three units active, 1552x1072 live and matching config, four ports listening, `h264_nvenc [nvenc]` confirmed, `Xorg` (78 MiB) and `sunshine` (192 MiB) resident in VRAM, PipeWire up with linger enabled, ufw restricted to the tailnet, and the packaged Sunshine user unit disabled.

---

## Rejected approaches

Recorded so they are not revisited later.

| Approach | Why not |
| :--- | :--- |
| Dummy HDMI dongle | Defeats the point of this build: uses a port, needs physical access, and `ConnectedMonitor` does the same in software. |
| `CustomEDID` (common guide method) | Unnecessary once `ConnectedMonitor`, an explicit `Modeline`, and relaxed `ModeValidation` are in place. One fewer binary blob to manage. |
| NvFBC capture (fastest option) | NVIDIA locks NvFBC to Quadro/datacenter cards. A GTX 1650 SUPER needs [`keylase/nvidia-patch`](https://github.com/keylase/nvidia-patch), which every driver update wipes. `capture = x11` is fast enough for desktop use and avoided the original "video encoder never starts" failure. |
| Display manager (lightdm/gdm) | Starts a desktop at boot, defeating headless-by-default. `lightdm` is not installed; default target is `multi-user.target`. |
| Sunshine's packaged user unit | Bound to `graphical-session.target`, which does not exist without a display manager. Leave it disabled. |
| VNC / xrdp | CPU rendering, the opposite of this design. |
| Parsec | No iOS client. |
| RustDesk | Weaker streaming pipeline for this use case. |
| Blaming the network | Already disproved. During the original `Initial Ping Timeout` failure, audio UDP flowed while video (47998) and control (47999) carried nothing because the server never created a video encoder. Turning audio off, lowering bitrate, disabling ufw, and bypassing Tailscale changed nothing; `capture = x11` fixed it immediately. |

---

## References

- [Sunshine (LizardByte)](https://github.com/LizardByte/Sunshine) - host software
- [Moonlight](https://moonlight-stream.org/) - clients
- [LizardByte/Sunshine#363](https://github.com/LizardByte/Sunshine/issues/363) - the benign NvFBC context message
- [keylase/nvidia-patch](https://github.com/keylase/nvidia-patch) - NvFBC unlock, if ever needed
- [NVIDIA Linux driver README, Xorg options](https://download.nvidia.com/XFree86/Linux-x86_64/595.71.05/README/xconfigoptions.html) - `ConnectedMonitor`, `ModeValidation`, `MetaModes`
- [Tailscale DERP relay servers](https://tailscale.com/kb/1232/derp-servers) - the real bandwidth ceiling away from home
- [`runbook/example-th.md`](runbook/example-th.md) - the long-form Thai operations runbook
