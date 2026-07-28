# Headless Sunshine on NVIDIA — no dummy HDMI plug, GPU/VRAM all the way

## What this actually does, in plain language

*No jargon in this section. If you want the technical summary instead, it starts
at [The short technical version](#the-short-technical-version).*

**The situation.** You have a computer with a decent graphics card sitting
somewhere in your house, not plugged into any monitor. You want to use it from
an iPad — the whole desktop, on the tablet, whether you are at home or out.

Simple enough to describe. Two things get in the way.

### Problem 1 — a computer will not draw anything if it cannot find a monitor

Computers are lazy about this. If nothing reports back as a screen, the machine
never bothers to draw a picture at all. No picture means nothing to send to the
iPad.

The usual fix is to buy a **fake monitor** — a small plug, a few dollars, that
goes into the HDMI port purely to tell the computer "there's a screen here",
when there is nothing there at all.

**This project does not use that plug.** Instead it tells the graphics card
directly: *trust me, a screen is attached*. The card then draws the desktop into
its own memory. That screen **exists only inside the graphics card** — it has no
physical form anywhere — but everything works exactly as if it were real.

Why bother: nothing to buy, no port used up, and nothing that can work loose and
leave you walking over to the machine to reseat it.

### Problem 2 — the graphics card has to do the squeezing, not the main processor

Moving video across a network means squeezing it down first, like zipping a file
before you email it. Two things in the computer can do that job: the **main
processor**, or the **graphics card**.

The graphics card has a dedicated chip built for exactly this. It is far faster
and barely breaks a sweat. The main processor in this machine is old — hand it
that job and the picture stutters while the machine heats up.

**And here is the trap that cost hours.** The settings file says, in plain text,
"use the graphics card". The machine can be using the processor anyway, because
one system file is missing. Nothing complains. Nothing warns you. It writes a
single line in a log nobody reads and quietly switches over. Everything looks
like it is working — it is just slow and hot for no visible reason.

So this project ships a health check that **refuses to believe the settings
file**. It looks for two independent pieces of evidence instead: what the
software actually loaded, and whether the graphics card is genuinely busy.

### So what is this repository?

It started as a copy of one machine's settings — useful to exactly one person.

It is now a **tool that walks somebody else to the same place**, in three parts:

1. **Before you start — a list of questions to answer, not commands to paste.**
   Things like *"can this particular graphics card squeeze video at all?"* and
   *"does the installer actually include the file that makes it work?"* You go
   and look each one up. Every question on that list comes from a real mistake
   that has already been made once.
2. **While installing — scripts that put the files in place**, plus the health
   check that proves it really worked.
3. **Once it works — something that writes the manual for you.** This part
   solves a problem everyone in this field has. A manual written once and never
   updated does not go blank; it starts **lying to you confidently**. It
   describes a machine that no longer exists, and you believe it, because it is
   your own handwriting.

   So this tool reads the machine as it is *right now* and writes a fresh manual
   from it — leaving gaps exactly where the machine cannot answer for you:
   *why did you choose this?*, *what has broken here before?* Those gaps are the
   most valuable part when you come back in six months.

### About privacy

Your manual contains your machine's name, its addresses on the network, and its
hardware ID. So it is **never uploaded**. It stays on your machine only.

If you do want to show it to someone, there is a switch: it swaps every
identifying detail for a stand-in word first. The example manual in this
repository was made exactly that way.

### In one sentence

**This turns a computer with no monitor into a desktop you can pick up from an
iPad anywhere, with the graphics card doing the heavy lifting instead of the
processor, and no extra hardware to buy — and then it writes and maintains the
manual for you.**

---

## The short technical version

A working, reproducible configuration for running [Sunshine](https://github.com/LizardByte/Sunshine)
as a **GPU-rendered remote desktop host** on a headless Linux box, streamed to
[Moonlight](https://moonlight-stream.org/) clients (here: an iPad 10th gen over Tailscale).

Two things make this build different from the usual guides:

1. **No dummy HDMI dongle.** The display exists only inside the GPU. There is no
   physical monitor, no EDID emulator plug, no `CustomEDID` blob — the NVIDIA X
   driver is told to believe a digital flat panel is attached, and the framebuffer
   for it is allocated in **VRAM**.
2. **The GPU does the whole pipeline.** VRAM holds the framebuffer, the NVIDIA DDX
   driver renders into it, and **NVENC** (`h264_nvenc` / `hevc_nvenc`) encodes the
   stream. The CPU is never asked to render or to encode — which matters, because
   the host CPU here is an i3-4150 that would fall over doing software H.264.

This is a **builder**, not a config dump. The configuration here is real — copied
out of a working host's `/etc` and `~/.config` on 2026-07-28 with the stack
verified live — but every identifier is a placeholder, and the repo's job is to
get *your* host to the same place and then **write your runbook for you**:

```bash
DRY_RUN=1 ./scripts/install.sh   # preview, then run for real
./scripts/healthcheck.sh         # 7 assertions that it is really on the GPU
./scripts/gen-runbook.sh         # probe the host, fill in the runbook template
```

The generated runbook is gitignored. It holds your hostname, addresses and MAC,
and it is for you. To publish one, `gen-runbook.sh --redact` swaps every
identifier for a placeholder — which is exactly how the committed example was
made. See [The runbook builder](#the-runbook-builder).

> **Thai version of this document: [`README-th.md`](README-th.md).**
> **Driving this with an agent?** Read [`AGENTS.md`](AGENTS.md) first.
> A long, real, filled-in runbook is at [`runbook/example-th.md`](runbook/example-th.md) (Thai).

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

Every identifier belonging to the original host was replaced before publishing.
If a value below appears anywhere in this repo, it is a placeholder — not
something that exists.

| Placeholder | What it stood for | How to fill it in |
|---|---|---|
| `YOUR_USER` | The Linux account Sunshine and xfce run as | `install.sh` substitutes the invoking user automatically |
| `YOUR_HOSTNAME` | The host's hostname | `install.sh` substitutes `hostname` automatically |
| `YOUR_TAILNET_IP` | The host's Tailscale address | `install.sh` substitutes `tailscale ip -4` when Tailscale is present |
| `CLIENT_TAILNET_IP` | The iPad's Tailscale address | Documentation only — nothing reads it |
| `192.168.1.x`, `192.168.1.10/.11` | LAN addresses the DHCP lease landed on | Edit `csrf_allowed_origins` by hand |
| `.a` `.b` `.c` `.d` | Distinct last octets in the "the IP moved again" war stories | Documentation only |
| `YOUR_WEBUI_USER` | The Sunshine web-UI login name | Set with `sunshine --creds` |
| `YOUR_SUDO_GROUP` | The group granting passwordless sudo | Your own sudoers setup |
| `YOUR_NIC_MAC`, `YOUR_USB_WIFI_IFACE` | The wired NIC's MAC, and the USB WiFi interface name (which embeds its own MAC) | Documentation only |

`/run/user/1000` and `user@1000.service` are also rewritten by `install.sh` to the
target user's real UID.

The Xorg `BusID`, the resolution, the LAN entries in `csrf_allowed_origins`, and
the `xrandr` output name in `apps.json` are **not** placeholders — they are this host's real, working values, and you must
change them to match your own hardware. See [Installation](#installation).

---

## Verified state

Captured 2026-07-28 with the stack running and `scripts/healthcheck.sh` passing.

| Component | Value |
|---|---|
| Host | `YOUR_HOSTNAME`, Ubuntu 26.04, kernel 7.0.0-28-generic |
| CPU | Intel i3-4150 — *cannot* do software encode at usable quality |
| GPU | NVIDIA GeForce GTX 1650 SUPER (Turing TU116), 4 GB VRAM |
| Driver | 595.71.05 (`nvidia-595-open`), CUDA 13.2 |
| Sunshine | 2026.516.143833 (Ubuntu **26.04** `.deb`) |
| Display server | Xorg :0, NVIDIA DDX, virtual output `DFP-0` → reported as `DVI-D-0` |
| Resolution | **1552×1072** (see [Choosing a resolution](#choosing-a-resolution)) |
| Desktop | xfce4 |
| Capture | `capture = x11` |
| Encoder | `encoder = nvenc` → `Found H.264 encoder: h264_nvenc [nvenc]` ✅ |
| GPU residency | `Xorg` 78 MiB + `sunshine` 192 MiB of VRAM held |
| Audio | PipeWire + WirePlumber + pipewire-pulse, user units, linger on. Sunshine virtual sinks present; default sink `sink-sunshine-stereo`, RUNNING ✅ |
| Transport | Tailscale, host `YOUR_TAILNET_IP` |
| Client | iPad 10th gen (2360×1640), Moonlight iOS |
| Boot target | `multi-user.target` — **no display manager, no desktop at boot** |

The single most important line in the whole system is this one:

```
Info: Found H.264 encoder: h264_nvenc [nvenc]
```

If it ever reads `libx264 [software]`, the GPU is not being used and the design
has silently failed. See [the trap](#2-gpu-encode-and-the-trap-that-silently-disables-it).

---

## Architecture

```
┌────────────────────────┐
│  iPad 10th gen         │  Moonlight (iOS)
│  2360×1640             │  tailnet CLIENT_TAILNET_IP
└───────────┬────────────┘
            │  H.264 / UDP   video 47998 · control 47999 · audio 48000
            │  over Tailscale (WireGuard).  Direct when on the same LAN,
            │  DERP-relayed when out of the house — the real bandwidth ceiling.
            ▼
┌───────────────────────────────────────────────────────────────────┐
│ YOUR_HOSTNAME     tailnet YOUR_TAILNET_IP  (stable — use this)    │
│                   LAN 192.168.1.x         (DHCP — do NOT use)     │
│                                                                   │
│  ┌─────────────────────────────────────────────────────────────┐  │
│  │ desktop-sunshine.service   Sunshine 2026.516.143833          │  │
│  │   capture = x11   ────── reads pixels from ────┐             │  │
│  │   encoder = nvenc                              │             │  │
│  └───────────────┬────────────────────────────────┼─────────────┘  │
│                  │ NVENC (h264_nvenc)             │                │
│                  ▼                                ▼                │
│  ┌──────────────────────────┐   ┌──────────────────────────────┐  │
│  │ GTX 1650 SUPER — 4 GB    │   │ desktop-xorg.service          │  │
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

An X server will not start a screen with nothing plugged in, and Sunshine cannot
capture a screen that does not exist. The common workarounds are a **dummy HDMI
dongle** (a plug with an EDID chip in it, ~$5, occupies a port, has to be
physically present) or a **`CustomEDID`** blob dumped from a real monitor.

This build uses neither. `etc/X11/xorg.conf.d/10-nvidia-headless.conf` does it
with three NVIDIA driver options:

```
Option "ConnectedMonitor"  "DFP-0"
Option "ModeValidation"    "DFP-0: AllowNonEdidModes, NoEdidMaxPClkCheck, NoMaxPClkCheck,
                            NoHorizSyncCheck, NoVertRefreshCheck, NoVirtualSizeCheck,
                            NoTotalSizeCheck, NoDFPNativeResolutionCheck, NoMaxSizeCheck,
                            NoWidthAlignmentCheck"
Option "MetaModes"         "DFP-0: 1552x1072R +0+0"
```

- **`ConnectedMonitor "DFP-0"`** forces the driver to treat digital flat panel 0 as
  connected regardless of hotplug detect. That is the entire "no dummy plug" trick.
  Some documentation calls this option deprecated on newer drivers; it is
  **verified working on 595.71.05** on this exact hardware.
- With no monitor there is no EDID, so every mode the driver would normally
  validate against the EDID has to be waived — that is the long `ModeValidation`
  list. `AllowNonEdidModes` alone is not enough; each check refuses the mode for
  its own reason.
- The mode itself comes from a hand-supplied **`Modeline`** produced by
  `cvt -r`, so no EDID and no `CustomEDID` file is needed anywhere.
- **`AllowEmptyInitialConfiguration "true"`** lets Xorg come up even if the driver
  still decides nothing is attached.
- **`BusID "PCI:1:0:0"`** pins Xorg to the NVIDIA card. This box also has an Intel
  iGPU at `00:02.0`; without the pin, Xorg can grab the Intel device and NVENC
  becomes unreachable while everything still *looks* fine.

The `Virtual 1552 1072` line in the `Screen` section sizes the framebuffer, which
the NVIDIA driver allocates **in VRAM**. `nvidia-smi` shows Xorg holding ~78 MiB —
that is the desktop itself living on the graphics card.

**The multiple-of-8 rule.** NVIDIA rejects modes whose horizontal active is not a
multiple of 8. The previous resolution on this host, 1180×820, is not — it needed
`NoWidthAlignmentCheck` *and* a hand-edited `hactive`. The current 1552×1072 is a
multiple of 8 in both dimensions, so `cvt -r 1552 1072 60` gives a clean Modeline
with no hand editing. `scripts/gen-modeline.sh` does this arithmetic for you.

### 2. GPU encode, and the trap that silently disables it

`config/sunshine/sunshine.conf` is deliberately tiny:

```ini
capture = x11
encoder = nvenc
min_log_level = info
csrf_allowed_origins = https://YOUR_TAILNET_IP:47990, …
```

- **`capture = x11`** — on NVIDIA the speed order is NvFBC > KMS > X11, and X11 is
  the slowest of the three. It is chosen anyway because it is the most compatible,
  and because it was the value that fixed the original failure (below). For a
  desktop-productivity workload it is entirely adequate; there is no reason to
  churn it until latency is actually a complaint.
- **`encoder = nvenc`** — hardware H.264/HEVC on the GPU's dedicated encode block.
- **`csrf_allowed_origins`** — Sunshine ≥ v2026.516 rejects web-UI requests from
  any origin not listed here. Every address you might type must be present:
  tailnet IP, hostname, `localhost`, and any LAN IP the DHCP lease might land on.

> #### ⚠️ The trap: `encoder = nvenc` does not guarantee GPU encode
>
> If `libnvidia-encode.so.1` is missing, Sunshine logs `Cannot load
> libnvidia-encode.so.1` → `Encoder [nvenc] failed` and **silently falls back to
> `libx264` on the CPU**. Ports still listen, resolution is still right, capture
> still works, streaming still "works" — just at a fraction of the quality with
> the CPU pinned.
>
> This happens when the driver was installed **compute-only** (e.g.
> `libnvidia-compute-595` for CUDA/LLM work) rather than via the full driver
> metapackage. The fix is to install the encode libraries at the *matching*
> driver version:
>
> ```bash
> sudo apt-get install -y libnvidia-encode-595 libnvidia-decode-595
> ```
>
> **Always verify by log, never by config:**
> ```bash
> grep -a 'Found H.264 encoder' ~/.config/sunshine/sunshine.log
> #  want:  Found H.264 encoder: h264_nvenc [nvenc]
> #  bad:   Found H.264 encoder: libx264 [software]
> ```
> `scripts/healthcheck.sh` asserts this, plus that the `sunshine` process appears
> in `nvidia-smi`'s process list — the second, independent proof that the encode
> is really happening on the GPU.

### 3. Headless by default, desktop on demand

Three systemd units in `etc/systemd/system/`:

| Unit | Runs as | Job |
|---|---|---|
| `desktop-xorg.service` | root | `Xorg :0` with the headless config. Root because it needs `/dev/tty0` and mode probing on `/dev/dri`. |
| `desktop-xfce.service` | `YOUR_USER` | `startxfce4` on `:0`. Waits (up to 30 s) for the `/tmp/.X11-unix/X0` socket before starting. |
| `desktop-sunshine.service` | `YOUR_USER` | `/usr/bin/sunshine`. Sleeps 5 s so xfce has settled before capture binds. |

The design decisions worth keeping:

- **All three are `disabled`, not `enabled`.** The machine boots to
  `multi-user.target` — a CLI. The desktop stack is started only when someone
  actually wants to stream, saving roughly 500 MiB of RAM the rest of the time.
  `gui-on` starts it; passwordless sudo makes that a one-word command.
- **`PartOf=desktop-xorg.service`** on xfce and sunshine means stopping Xorg
  cascades to both. `gui-off` therefore only has to stop one unit.
- **`XDG_RUNTIME_DIR` and `DBUS_SESSION_BUS_ADDRESS` are set explicitly** in the
  user units. Without them Sunshine cannot reach PipeWire and the stream is
  silent. `loginctl enable-linger` guarantees `/run/user/1000` and the PipeWire
  user session exist from boot, before anyone logs in.
- **The Sunshine package's own user unit is left disabled on purpose.**
  `/usr/lib/systemd/user/app-dev.lizardbyte.app.Sunshine.service` is bound to
  `graphical-session.target`, which this host does not have (no display manager).
  Enabling it will fight the system unit here. Leave it alone.
- **`uhid` is force-loaded** by `etc/modules-load.d/60-sunshine.conf` so Sunshine
  can emulate a DualSense gamepad.

---

## Repository layout

```
.
├── README.md                     ← this file
├── README-th.md                  ← Thai translation
├── AGENTS.md                     ← how an agent should drive this repo
├── etc/
│   ├── X11/
│   │   ├── xorg.conf.d/
│   │   │   └── 10-nvidia-headless.conf   ← the no-dummy-plug virtual display
│   │   └── Xwrapper.config               ← allowed_users=console, needs_root_rights=yes
│   ├── modules-load.d/
│   │   └── 60-sunshine.conf              ← load uhid for gamepad emulation
│   └── systemd/system/
│       ├── desktop-xorg.service
│       ├── desktop-xfce.service
│       └── desktop-sunshine.service
├── config/sunshine/
│   ├── sunshine.conf                     ← capture/encoder/CSRF
│   └── apps.json                         ← Sunshine app entries
├── shell/
│   └── gui-functions.sh                  ← gui-on / gui-off / gui-status / gui-log / gui-restart
├── scripts/
│   ├── install.sh                        ← lay config onto a host (substitutes, backs up, never enables)
│   ├── healthcheck.sh                    ← 7-section assertion of a healthy stack
│   ├── gen-modeline.sh                   ← compute resolution + Modeline for a client
│   └── gen-runbook.sh                    ← probe the host, fill in the runbook template
├── runbook/
│   ├── template.md                       ← runbook skeleton, {{TOKEN}} slots + FILL prompts
│   ├── template-th.md                    ← same, Thai
│   ├── example-generated.md               ← raw generator output, redacted (what you get before FILL)
│   ├── example-th.md                     ← a mature runbook after months of use (Thai)
│   └── RUNBOOK.md                        ← YOUR generated runbook (gitignored)
└── docs/
    ├── build-plan-template.md            ← R1–R7 research requirements, before you install
    ├── build-plan-example-th.md          ← the reference build's plan, worked example
    └── build-plan.md                     ← YOUR filled-in plan (gitignored)
```

**Not in this repo, deliberately:**

- `runbook/RUNBOOK*.md` and `docs/build-plan.md` — the filled-in versions carry
  your hostname, addresses, and MAC. They stay on your machine.
- `~/.config/sunshine/sunshine_state.json` (web-UI password hash, salt, and the
  certificate of every paired client) and `~/.config/sunshine/credentials/` (the
  pairing CA key).

All are in `.gitignore`.

---

## Dependencies

On a fresh Ubuntu 26.04 host, matching the driver series to whatever you have
installed (`595` here):

```bash
# X server + NVIDIA display driver + input
sudo apt-get install -y xserver-xorg-core xserver-xorg-video-nvidia-595 \
                        xserver-xorg-input-libinput x11-xserver-utils

# THE ONES THAT ARE EASY TO MISS — without these, NVENC silently falls back to CPU
sudo apt-get install -y libnvidia-encode-595 libnvidia-decode-595

# Desktop
sudo apt-get install -y xfce4 xfce4-terminal

# Audio (user session)
sudo apt-get install -y pipewire wireplumber pipewire-pulse
```

**Sunshine must be the Ubuntu 26.04 `.deb`.** The 24.04 build links against
`libminiupnpc.so.17`; 26.04 ships `.so.21`, so the 24.04 package dies at startup.

```bash
wget https://github.com/LizardByte/Sunshine/releases/latest/download/sunshine-ubuntu-26.04-amd64.deb
sudo apt-get install -y ./sunshine-ubuntu-26.04-amd64.deb
```

The streaming user must be in the `video`, `input`, and `render` groups so
Sunshine can inject keyboard and mouse events.

---

## Installation

```bash
git clone <this-repo> ~/sunshine-headless-vram
cd ~/sunshine-headless-vram

DRY_RUN=1 ./scripts/install.sh     # preview every change first
sudo ./scripts/install.sh
```

`install.sh` copies the configs into place (backing up anything it overwrites to
`<file>.bak-<timestamp>`), runs `daemon-reload`, appends the `source` line for the
shell helpers to `~/.bashrc`, and enables linger. It **does not** install
packages and **does not** `systemctl enable` anything — headless-by-default is
the point.

Then adapt three things to your machine:

1. **`BusID`** in `10-nvidia-headless.conf` — find yours with `lspci | grep -i nvidia`
   and convert `01:00.0` → `PCI:1:0:0`.
2. **Resolution** — `Modeline`, `MetaModes`, `Modes`, and `Virtual` must all agree.
   Use `./scripts/gen-modeline.sh <client-width> <client-height> [scale]`.
3. **`csrf_allowed_origins`** in `sunshine.conf` — your tailnet IP, hostname, and
   plausible LAN IPs.

Finally:

```bash
source ~/.bashrc
gui-on
./scripts/healthcheck.sh

# set the web-UI login, then pair the client
sudo -u "$USER" env HOME="$HOME" sunshine --creds <username> <password>
```

Pair from Moonlight by adding the host's **tailnet** IP, then complete pairing in
the web UI at `https://<tailnet-ip>:47990`.

---

## The runbook builder

A runbook written once and never regenerated becomes a liability — it describes a
machine that no longer exists, confidently. So this repo generates yours from the
live host instead.

### Before you install: the research pass

[`docs/build-plan-template.md`](docs/build-plan-template.md) is a **requirements
document, not a checklist of commands**. Copy it to `docs/build-plan.md`
(gitignored) and answer R1–R7 by actually looking things up:

| | Question you must answer by searching |
|---|---|
| R1 | What can this exact GPU SKU's encode block do — which codecs, which generation, is it fused off? |
| R2 | Which package provides `libnvidia-encode.so.1`, and does your chosen metapackage pull it? |
| R3 | Is the fastest capture backend available on a consumer card without patching? |
| R4 | What is the client's native panel resolution, and what host resolution does that imply? |
| R5 | Which distro build of the host software links against the libraries you actually have? |
| R6 | What is the **relayed** bandwidth of your transport — not the direct-path figure? |
| R7 | Does the host have a stable address to pair against? |

Every one of those has a real failure behind it. R2 in particular cost the
reference build hours: a compute-only driver install gives working CUDA, working
`nvidia-smi`, and no encoder — and the fallback to CPU encoding announces itself
in exactly one log line.

A worked example is in [`docs/build-plan-example-th.md`](docs/build-plan-example-th.md) (Thai).

### After it works: generate

```bash
./scripts/gen-runbook.sh              # -> runbook/RUNBOOK.md     (English)
./scripts/gen-runbook.sh --lang th    # -> runbook/RUNBOOK-th.md
./scripts/gen-runbook.sh --redact     # every identifier -> placeholder
```

It probes the host — CPU, GPU, driver, PCI address converted to Xorg `BusID`
form, Xorg config vs. live resolution, Sunshine version, configured *and actually
loaded* encoder, unit states, ports, audio, network, firewall, package versions —
and embeds a full `healthcheck.sh` run. Run it with the stack up.

Two things it will not do:

- **It will not run `sunshine --version`.** Any second Sunshine process truncates
  the running service's log, including the encoder lines. Version comes from `dpkg`.
- **It will not invent prose.** The template leaves `FILL` blocks where a fact
  cannot be probed — why this resolution, what has bitten you here, what is still
  unverified. Those are the parts worth reading in six months, and only you can
  write them. The script tells you how many are left.

### Redaction

`--redact` rewrites the output in the same placeholder vocabulary the configs use:
hostname, username, NIC MAC, tailnet and RFC1918 addresses, `wlx…` interface names
(which embed their own MAC), and **other machines' tailnet names**, which otherwise
arrive via the health-check output. That last one is easy to miss — your runbook
can leak somebody else's device name without mentioning your own.

[`runbook/example-th.md`](runbook/example-th.md) is what a mature runbook looks
like: 570 lines, organised by what breaks rather than by what exists, with a
section listing what was proven *not* to be the cause of a past failure. Read it
before writing your own.

---

## Daily operation

Source `shell/gui-functions.sh` from `~/.bashrc` (the installer does this) and:

| Command | Effect |
|---|---|
| `gui-on` | Start Xorg → xfce → Sunshine, wait 8 s, print status |
| `gui-off` | Stop `desktop-xorg`; xfce and Sunshine cascade down via `PartOf=` |
| `gui-status` | Units, resolution, listening ports, capture/encoder, GPU usage |
| `gui-restart` | Restart Sunshine only — leaves Xorg and xfce running. The most-used command. |
| `gui-log [n]` | Last `n` (default 30) lines of all `desktop-*` units this boot |

These are **shell functions**, so they exist only in an interactive shell. In a
script, call `systemctl start desktop-xorg desktop-xfce desktop-sunshine` directly.
`gui-on: command not found` means the shell has not sourced `.bashrc`.

Ports: **47984** (HTTPS), **47989** (HTTP), **47990** (web UI), **48010** (RTSP),
plus UDP **47998** video / **47999** control / **48000** audio during a session.

---

## Choosing a resolution

The host's virtual display should be a clean fraction of the client's panel, so
Moonlight scales it by a simple factor and you get no black bars and no blurry
resampling.

The iPad 10th gen is 2360×1640.

| Host resolution | Scale on iPad | Trade-off |
|---|---|---|
| 1180×820 | exactly **2×** integer | Pixel-perfect, largest UI, least workspace. Width is not a multiple of 8 → needs a hand-edited `hactive`. |
| **1552×1072** ← current | ≈1.52× | ~1.7× the workspace of 1180×820, UI elements ~0.76× the size. Both dimensions multiples of 8, so `cvt -r` gives a clean Modeline. Aspect 1.448 vs the iPad's 1.439. |
| 1920×1320 | ≈1.23× | Most workspace, elements ~0.61× — too small to read comfortably on a 10.9″ panel. |

1552×1072 is the arithmetic midpoint of the other two, rounded to multiples of 8.
DPI stays at 96 with no OS-level scaling.

To compute your own:

```bash
./scripts/gen-modeline.sh 2360 1640 2      # integer 2x  → 1180x820
./scripts/gen-modeline.sh 2360 1640 1.52   # current     → 1552x1080
```

It prints the `Monitor`, `MetaModes`, `Modes`, and `Virtual` lines ready to paste.
Change **all four** together or Xorg will start at the wrong size — then restart
the whole stack (`gui-off && gui-on`), not just Sunshine.

---

## Client settings (Moonlight)

The binding constraint is **not** the host and **not** the LAN. On a wired gigabit
link at home, the local network is irrelevant. Away from home, the traffic goes
through a **Tailscale DERP relay**, which community reports put at roughly
**2–15 Mbps** — below even a cheap USB WiFi adapter.

| Setting | Value | Why |
|---|---|---|
| Bitrate | **4000 kbps** (drop to 2000–3000 if it stutters) | A mostly-static desktop compresses far better than a game |
| FPS | **30** | Plenty for editors and terminals |
| Codec | **H.264** | Broadest compatibility; HEVC saves bandwidth if the client supports it (`hevc_nvenc` is available on the host) |
| Mouse mode | **Touchscreen / remote-desktop** | This is a desktop, not a game |

Check which path a live session is actually taking:

```bash
tailscale status | grep -i ipad
#  "direct 192.168.1.x:41641"  → peer-to-peer, full speed
#  "relay \"xxx-derp\""          → DERP-relayed, capped
```

Raising the ceiling would mean running your own DERP server or having a
well-connected node to act as a Peer Relay. Neither exists here, so DERP is
accepted as the ceiling and the bitrate is tuned to fit under it.

> ⚠️ **Always point Moonlight at the tailnet IP** (`YOUR_TAILNET_IP`), never at a
> LAN IP. This host's DHCP lease has been observed at `.c`, `.a`, `.d`, and
> `.b`. Pairing against a stale LAN IP produces the confusing failure where
> Moonlight hangs on the pairing screen with no error while the web UI reports
> pairing succeeded.

---

## Health check

```bash
./scripts/healthcheck.sh
```

Seven sections, exit code 1 if anything fails:

1. All three units active (if not, it says so and exits 0 — stopped is a normal state)
2. Resolution matches what the Xorg config asks for; a virtual output is connected
3. All four Sunshine ports listening
4. **`h264_nvenc [nvenc]`, not `libx264 [software]`**; capture backend is X11
5. `sunshine` and `Xorg` both hold VRAM in `nvidia-smi` — independent proof of GPU work
6. PipeWire user units active, linger enabled
7. Tailnet IP present; paired peers listed

Healthy output ends with `All checks passed.`

---

## Troubleshooting

### Log lines that look like errors but are not

| Message | Reality |
|---|---|
| `Couldn't release NvFBC context from current thread` | Emitted while probing encoders at startup. [LizardByte#363](https://github.com/LizardByte/Sunshine/issues/363) — safe to ignore. |
| `Could not open codec [av1_nvenc]` / `Provided device doesn't support required NVENC features` | Turing TU116 has no AV1 encoder. Correct hardware behaviour; H.264/HEVC are used. |
| `cuda::cuda_t doesn't support any format other than AV_PIX_FMT_NV12` | Part of the same probe. |
| `// Testing for available encoders, this may generate errors… //` | Sunshine saying so itself. |

### Symptom → cause

| Symptom | Check |
|---|---|
| 🔴 `Found H.264 encoder: libx264 [software]` | `libnvidia-encode-<ver>` is missing — install it and `gui-restart`. Looks fine, runs on CPU. |
| Moonlight cannot find the host | `ss -tuln \| grep 47989`. Did you run `gui-on`? |
| Moonlight hangs on pairing, web UI says it succeeded | Wrong IP — use the tailnet IP, not a stale LAN IP |
| Web UI 401, or the browser refuses | Wrong credentials, or your origin is missing from `csrf_allowed_origins` |
| `gui-on: command not found` | Shell functions live in `.bashrc`; `source ~/.bashrc`, or use `systemctl` in scripts |
| `gui-on` stops to ask for a sudo password | Passwordless sudo is gone; run `sudo -v` first |
| Connects but the screen is black | `DISPLAY=:0 xrandr` shows the right size? Is xfce4-session alive? Is the encoder nvenc? |
| `Initial Ping Timeout` returns | Is `capture` still `x11`? Is there a `Creating encoder [h264_nvenc]` in the session log? |
| Stuttering / poor image away from home | `tailscale status \| grep ipad` — if it says `relay`, you are under the DERP cap. Lower bitrate to 2000–3000, 30 fps, H.264. |
| No audio | `systemctl --user is-active pipewire wireplumber pipewire-pulse`; `pactl list short sinks`; confirm the Sunshine unit sets `XDG_RUNTIME_DIR` and `DBUS_SESSION_BUS_ADDRESS` |
| Blurry, or black bars on the client | The mode got rounded (e.g. 1180 → 1184). Check the Modeline and `NoWidthAlignmentCheck`. |
| Xorg will not start | `/var/log/desktop-xorg.log` — usually a wrong `BusID` or a rejected mode |
| After a reboot `gui-on` does nothing | `journalctl -u desktop-xorg -b \| tail -40` — often `user@1000.service` not up yet |

### Where the logs are

```bash
~/.config/sunshine/sunshine.log             # look here first
/var/log/desktop-xorg.log                   # display / resolution problems

sudo journalctl -u desktop-sunshine -f      # Sunshine, live
sudo journalctl -b -u 'desktop-*' --no-pager   # the whole stack, time-ordered
```

> ⚠️ **Sunshine truncates `sunshine.log` every time a Sunshine process starts.**
> Running `sunshine --version` (or any second instance) while the service is up
> will wipe the running service's log. Use `systemctl show desktop-sunshine` or
> `dpkg -l sunshine` to read the version instead. If you do wipe it, a
> `gui-restart` regenerates the encoder lines.

---

## Maintenance

### Updating Sunshine

Download the new **Ubuntu 26.04** `.deb`, `apt-get install ./…`, then `gui-restart`
and run the health check. `~/.config/sunshine/` is not touched by the upgrade, so
credentials and paired clients survive.

### Updating the NVIDIA driver — the highest-risk operation here

A driver update can:

- remove `libnvidia-encode-<old>` and not install the matching new one → **silent
  fallback to CPU encode**;
- change the DDX version so the Xorg config no longer loads;
- wipe an `nvidia-patch` if one is ever applied for NvFBC.

After **any** driver change: `gui-off && gui-on && ./scripts/healthcheck.sh`, and
read section 4 of the output specifically.

### Log growth

`sunshine.log` has no rotation. It is small (tens of KB) but unbounded across long
uptimes; truncate it if it ever matters:

```bash
: > ~/.config/sunshine/sunshine.log && gui-restart
```

### Full rebuild

This stack has been torn down twice by unrelated system work. To rebuild: install
[Dependencies](#dependencies), then `sudo ./scripts/install.sh`, then restore
`sunshine_state.json` from a private backup, or re-pair the clients.

---

## Security notes

- **This repo is published, so it carries no real identifiers.** Addresses,
  hostname, username, and the NIC MAC were replaced with the
  [placeholders](#placeholders) above. If you fork this and commit your own
  filled-in copies of `/etc` and `~/.config`, you are putting your host's
  addresses and MAC into a public repository — keep those in a private repo.
- **Version numbers here are a dated snapshot, not a live inventory.** The
  "Verified state" table records what was running on 2026-07-28 on one machine;
  it says nothing about what any host is running today. Treat it as a worked
  example, and keep your own host patched regardless of what this file says.
- **Never commit** `sunshine_state.json` (web-UI password hash + salt + paired
  client certificates) or `credentials/` (pairing CA key). Both are in
  `.gitignore`; this repo has been checked and contains neither.
- Sunshine binds all four TCP ports to `0.0.0.0`, but **ufw is active** on this
  host and permits only the `tailscale0` interface plus SSH from the LAN subnet.
  The web UI is therefore reachable over the tailnet only — which is the intent.
  If you deploy this elsewhere, replicate that firewall posture; an unfirewalled
  Sunshine web UI on a LAN is a remote-desktop login prompt for the whole subnet.
- The web UI serves a self-signed certificate. Browser warnings are expected;
  verify the fingerprint rather than training yourself to click through.
- `gui-on`/`gui-off` depend on passwordless sudo. That is a deliberate local
  convenience on a single-user box, not a pattern to copy onto a shared machine.

---

## Audit findings, 2026-07-28

A review of the live host alongside these files. Nothing here breaks streaming;
they are drift and papercuts, listed so they are not rediscovered from scratch.

| # | Finding | Impact | Status in this repo |
|---|---|---|---|
| 1 | ~~`apps.json` → "Low Res Desktop" targeted a nonexistent `HDMI-1`.~~ | — | **Fixed 2026-07-28.** Two bugs, not one: the output name was wrong (this host has `DVI-D-0`), *and* the `undo` restored `1920x1200` — so if it had ever run, it would have left the desktop at the wrong size and broken the client's scaling. Now `DVI-D-0` with `undo` restoring the configured `1552x1072R`. The output name is host-specific; change it for yours. |
| 2 | `apps.json` → "Steam Big Picture" is present but Steam is not installed. | Dead entry in the client's app list. | Left as-is at the operator's request — Steam is not used here, and the entry is harmless. |
| 3 | The old `~/.bashrc` `gui-status` printed `expect 1180x820`, stale since the resolution moved to 1552×1072 on 2026-07-28. | Misleading health output. | **Fixed** — `shell/gui-functions.sh` reads the expected size out of the Xorg config instead of hardcoding it. |
| 4 | `/etc/X11/xorg.conf.d/10-nvidia-headless.conf.bak-20260727` is sitting in the live config directory. | Harmless — Xorg only auto-reads `*.conf`, and the unit passes `-config` explicitly anyway. Still clutter. | Excluded via `.gitignore`. |
| 5 | `runbook/example-th.md` still describes 1180×820 throughout. | The runbook contradicts the running system. | Kept verbatim as a historical document; this README is authoritative on resolution. |
| 6 | `sunshine.log` has no rotation. | Unbounded growth over long uptimes. | Documented under [Maintenance](#maintenance). |
| 7 | ~~Boot persistence never tested.~~ | — | **Closed 2026-07-28.** The host rebooted on 2026-07-26, nine days after the units were written; the stack came up 97 seconds later, on demand. That is both halves proven at once: the units survive a reboot, and they did *not* auto-start, which is the intended behaviour. |
| 8 | ~~End-to-end audio never confirmed.~~ | — | **Closed 2026-07-28.** Confirmed working by the operator during a real session, and corroborated on the host: Sunshine's virtual sinks exist and `sink-sunshine-stereo` is the default sink in state `RUNNING` — not the `auto_null` fallback the earlier notes described. |

Everything else checked clean: three units active, 1552×1072 live and matching the
config, four ports listening, `h264_nvenc [nvenc]` confirmed, `Xorg` (78 MiB) and
`sunshine` (192 MiB) both resident in VRAM, PipeWire up with linger enabled, ufw
restricted to the tailnet, and the packaged Sunshine user unit correctly disabled.

---

## Rejected approaches

Recorded so they are not relitigated.

| Approach | Why not |
|---|---|
| **Dummy HDMI dongle** | The whole point of this build. Costs a port, needs physical access, and `ConnectedMonitor` does the same job in software. |
| **`CustomEDID`** (the common guide's method) | Unnecessary once `ConnectedMonitor` + an explicit `Modeline` + relaxed `ModeValidation` are in place. One fewer binary blob to carry. |
| **NvFBC capture** (fastest option) | NVIDIA locks NvFBC to Quadro/datacenter cards. A GTX 1650 SUPER needs [`keylase/nvidia-patch`](https://github.com/keylase/nvidia-patch), which is wiped by every driver update. `capture = x11` is fast enough for a desktop; this is also the most likely cause of the original "video encoder never starts" failure. |
| **A display manager (lightdm/gdm)** | Would start a desktop at boot, defeating headless-by-default. `lightdm` is not installed; the default target is `multi-user.target`. |
| **Sunshine's packaged user unit** | Bound to `graphical-session.target`, which does not exist without a display manager. Leave it disabled. |
| **VNC / xrdp** | CPU rendering — the opposite of this design's requirement. |
| **Parsec** | No iOS client. |
| **RustDesk** | Weaker pipeline for this use case. |
| **Blaming the network** | Already disproved. The original `Initial Ping Timeout` failure had audio UDP flowing while video (47998) and control (47999) carried nothing — because the server never created a video encoder at all. Audio-off, lower bitrate, ufw, and bypassing Tailscale were each tested and each changed nothing. `capture = x11` fixed it immediately. |

---

## References

- [Sunshine (LizardByte)](https://github.com/LizardByte/Sunshine) — host software
- [Moonlight](https://moonlight-stream.org/) — clients
- [LizardByte/Sunshine#363](https://github.com/LizardByte/Sunshine/issues/363) — the benign NvFBC context message
- [keylase/nvidia-patch](https://github.com/keylase/nvidia-patch) — NvFBC unlock, if ever needed
- [NVIDIA Linux driver README — Xorg options](https://download.nvidia.com/XFree86/Linux-x86_64/595.71.05/README/xconfigoptions.html) — `ConnectedMonitor`, `ModeValidation`, `MetaModes`
- [Tailscale DERP relay servers](https://tailscale.com/kb/1232/derp-servers) — the real bandwidth ceiling away from home
- [`runbook/example-th.md`](runbook/example-th.md) — the long-form Thai operations runbook
