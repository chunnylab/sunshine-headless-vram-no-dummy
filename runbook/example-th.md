> ℹ️ **เอกสารนี้เป็น snapshot ของ 2026-07-19** เก็บไว้เป็นตัวอย่างว่า runbook ที่โตเต็มที่
> หน้าตาเป็นอย่างไร ข้อค้างที่เขียนไว้ในนี้ (รอดรีบูต, เสียง end-to-end) **ถูกปิดไปแล้ว
> เมื่อ 2026-07-28** — ดูตาราง "ผลการตรวจระบบ" ใน README เป็นหลัก

# RUNBOOK — Remote Desktop: iPad 10th gen → YOUR_HOSTNAME (headless NVIDIA + Sunshine)

> **เอกสารนี้คือคู่มือปฏิบัติการ (runbook) ของระบบที่ "ทำงานได้แล้ว"**
> คู่กับ [`../docs/build-plan-example-th.md`](../docs/build-plan-example-th.md) ซึ่งเก็บ *ประวัติการดีบัก/เหตุผลที่เลือกทาง*
> — ไฟล์นี้ตอบว่า **"ระบบตอนนี้เป็นยังไง และต้องทำอะไรเมื่อจะแก้/อัปเดต/มันพัง"**
>
> สร้าง: 2026-07-18 | เครื่อง: `YOUR_HOSTNAME` | ผู้ใช้ระบบ: `YOUR_USER` (uid 1000)
> สถานะ: ✅ **ใช้งานได้จริง** ยืนยัน 2026-07-18 13:50 (stream 4.5 นาที ผ่าน Tailscale ไม่มี error)
>
> 🔨 **REBUILT 2026-07-19** — stack เดิมถูก teardown หมด (ระหว่าง session) สร้างใหม่ทั้งหมด + ตรวจพบ root cause ใหม่: **`libnvidia-encode.so.1` หาย** (เครื่องติดตั้ง driver compute-only สำหรับ CUDA → NVENC fallback เป็น `libx264 [software]` โดยเงียบ ๆ). รายละเอียดดู §0 ข้อ 5 + §3.3 (ใหม่). สถานะปัจจุบัน: headless default + ใช้ `gui-on` เปิด, encoder ยืนยัน `h264_nvenc [nvenc]` + `hevc_nvenc` แล้ว
> 🌐 **เครือข่าย 2026-07-19:** wired Gigabit `enp3s0` (192.168.1.x, MAC `YOUR_NIC_MAC`) เป็น primary — USB WiFi ถูกถอดออก (`lsusb` ว่าง). LAN IP ยัง churn ตาม DHCP (.c/.d/.b/.a เคยเจอทั้งหมด). ใช้ iPad **นอกบ้านเป็นหลัก** → bottleneck จริง = DERP relay (~2–15 Mbps) ไม่ใช่ local NIC. Bitrate ตั้ง ~3–4 Mbps

---

## 0. อ่านตรงนี้ก่อน (สำหรับ agent และคนที่กลับมาอ่านทีหลัง)

**สิ่งที่ต้องรู้ 5 ข้อ ก่อนแตะอะไรก็ตาม:**

1. 🟢 **default = headless CLI** — 3 unit `disabled` (ไม่ขึ้นเองหลังรีบูต) ใช้ **`gui-on` / `gui-off` / `gui-status` / `gui-log` / `gui-restart`** (shell functions ใน `~/.bashrc`) เปิดปิดเอง — ประหยัด ~500 MiB RAM เมื่อไม่ใช้ (เปลี่ยนจากรอบ 2026-07-18 ที่ auto-start). **สั่งงานด้วย `systemctl`/alias เท่านั้น อย่าใช้ `pkill`** ดู [§4](#4-วิธีสั่งงาน-operations)
2. 🟡 **`capture = x11` คือค่าที่ทำให้มันทำงาน** อย่าเปลี่ยนเป็น `nvfbc` โดยไม่อ่าน [§7.3](#73-nvfbc--ทำไมถึงยังไม่ใช้)
3. 🟡 **ความละเอียด 1180×820 เปราะ** — ต้องมี `NoWidthAlignmentCheck` ไม่งั้น Xorg ไม่ยอมรับ ดู [§3.1](#31-etcx11xorgconfd10-nvidia-headlessconf)
4. 🟢 **log บางอันที่ดูน่ากลัวเป็นเรื่องปกติ** อย่าไล่ผิดทาง ดู [§8.1](#81-log-ที่ดู-error-แต่ไม่ใช่ปัญหา-ignore-ได้)
5. 🔑 **เช็คว่า encoder เป็น `[nvenc]` ไม่ใช่ `[software]`** — ถ้าเครื่องติดตั้ง driver compute-only จะขาด `libnvidia-encode.so.1` → NVENC fallback เป็น `libx264 [software]` (CPU encode!) เงียบ ๆ แก้ด้วย `apt install libnvidia-encode-595 libnvidia-decode-595` ดู [§3.3](#33-libnvidia-encode-บทเรียนใหม่-2026-07-19)

---

## ⚡ Quick Start (สำหรับ user — ใช้งานประจำวัน)

### ตื่นมาเช้า อยากใช้ desktop จาก iPad
```bash
# บน Linux (SSH เข้ามา หรือที่คอนโซล):
gui-on          # เปิด stack + รอ + แสดง status (ต้องเห็น h264_nvenc [nvenc])
```
แล้วบน iPad: เปิด Moonlight → เลือกเครื่อง `YOUR_TAILNET_IP` → เข้าใช้

### เลิกใช้
```bash
gui-off         # ปิด → กลับ headless CLI, คืน ~500 MiB RAM
```
*(หรือไม่ต้องปิดเลยก็ได้ ถ้าจะใช้บ่อย — stack ทิ้งไว้กิน RAM นิดหน่อย)*

### ครั้งแรกหลัง rebuild — ต้อง pair iPad ก่อน (ทำครั้งเดียว)
1. บน Linux: `gui-on`
2. บน iPad เปิดเบราว์เซอร์ → `https://YOUR_TAILNET_IP:47990` → login `YOUR_WEBUI_USER` / `<รหัส web UI>` → (ถ้าลืมรหัส รีเซ็ตตาม §5)
3. แอป Moonlight → Add PC `YOUR_TAILNET_IP` → กด pair → ใส่ PIN 4 หลักที่ปรากฏบน web UI
4. ตั้งค่า stream ใน Moonlight: **bitrate 4000 kbps, 30 fps, H.264, Touchscreen mouse mode**

> 🔑 ใช้ **tailnet IP `YOUR_TAILNET_IP` เท่านั้น** ใน Moonlight — อย่าใช้ LAN IP (DHCP เปลี่ยนบ่อย เคยทำให้ pair ค้าง §5.1)

### เช็คสุขภาพด่วน
```bash
gui-status      # services + resolution + ports + encoder + GPU ในครั้งเดียว
```
**สิ่งที่ต้องเห็น:** 3 services `active` + `current 1180 x 820` + 4 ports + `Found H.264 encoder: h264_nvenc [nvenc]` + sunshine PID ใน nvidia-smi

### ปัญหาด่วน → ดู §8.2
- "ภาพกระตุกมาก" → โดน DERP cap ลด bitrate (§7.5)
- "จอดำ" → เช็ค encoder nvenc (§3.3) / xfce ยังอยู่ไหม
- "gui-on: command not found" → `source ~/.bashrc` ก่อน

---

## 1. ระบบนี้คืออะไร (Architecture)

```
┌──────────────┐   Moonlight (iPadOS)
│  iPad gen 10 │   tailnet CLIENT_TAILNET_IP
│  2360×1640   │   LAN     192.168.1.x (DHCP - เปลี่ยนได้)
└──────┬───────┘
       │  H.264 over UDP  (video 47998 / control 47999 / audio 48000)
       │  ผ่าน Tailscale (ยืนยันแล้วว่าใช้ได้) หรือ LAN ตรง
       ▼
┌────────────────────────────────────────────────────────┐
│ YOUR_HOSTNAME   tailnet YOUR_TAILNET_IP (คงที่ - ใช้อันนี้)│
│                                                        │
│  Sunshine 2026.516.143833  (user: YOUR_USER)     │
│    capture = x11  ──── จับภาพจาก ───┐                  │
│    encoder = nvenc (h264_nvenc)     │                  │
│         │ encode ด้วย GPU           │                  │
│         ▼                           ▼                  │
│  GTX 1650 SUPER (595.71.05)   Xorg :0 @ 1180×820       │
│                                 └─ xfce4 desktop       │
│                                 └─ จอเสมือน DFP-0      │
│                                    (ไม่มีจอจริง/dummy) │
└────────────────────────────────────────────────────────┘
```

**ทำไม 1180×820:** = 2360÷2 × 1640÷2 → Moonlight บน iPad ขยาย **integer 2×** พอดีเป๊ะ
→ เต็มจอ ไม่มีขอบดำ, aspect ตรง, ตัวอักษรอ่านสบายโดยไม่ต้องตั้ง OS scaling

**ทำไม Moonlight/Sunshine:** เป็นทางเลือกเดียวที่ทำ GPU-accelerated streaming เข้า iPadOS ได้
(Parsec ไม่มีบน iOS / RustDesk pipeline ด้อยกว่า / VNC-xrdp เป็น CPU render ผิดข้อกำหนด)

---

## 2. Inventory — ของทั้งหมดที่ถูกแตะบนเครื่อง

| # | สิ่งที่ทำ | ตำแหน่ง | รอดรีบูตไหม |
|---|---|---|---|
| 1 | Xorg headless config | `/etc/X11/xorg.conf.d/10-nvidia-headless.conf` | ✅ ไฟล์อยู่ |
| 2 | Xwrapper config | `/etc/X11/Xwrapper.config` (`allowed_users=console`) | ✅ ไฟล์อยู่ |
| 3 | Sunshine (apt package) | `sunshine 2026.516.143833` (Ubuntu 26.04 deb) | ✅ ติดตั้งถาวร |
| 4 | **libnvidia-encode/decode** (ทำให้ NVENC ทำงาน — §3.3) | `libnvidia-encode-595` `libnvidia-decode-595` | ✅ apt (หายถ้าอัปเดต driver §9.2) |
| 5 | Xorg + NVIDIA DDX driver | `xserver-xorg-core` `xserver-xorg-video-nvidia-595` `xserver-xorg-input-libinput` | ✅ apt |
| 6 | xfce4 desktop | `xfce4` `xfce4-terminal` | ✅ apt |
| 7 | Sunshine config | `~/.config/sunshine/sunshine.conf` | ✅ ไฟล์อยู่ |
| 8 | Sunshine state (creds + paired clients) | `~/.config/sunshine/sunshine_state.json` | ✅ ไฟล์อยู่ |
| 9 | systemd unit — Xorg | `/etc/systemd/system/desktop-xorg.service` | 🔨 `disabled` (headless default §6) |
| 10 | systemd unit — xfce4 | `/etc/systemd/system/desktop-xfce.service` | 🔨 `disabled` |
| 11 | systemd unit — Sunshine | `/etc/systemd/system/desktop-sunshine.service` | 🔨 `disabled` |
| 12 | **gui-on/off/status/restart/log aliases** | `~/.bashrc` (~บรรทัด 134, shell functions) | ✅ ไฟล์อยู่ (interactive shell เท่านั้น) |
| 13 | linger (ให้ `/run/user/1000` + PipeWire มีตั้งแต่ boot) | `loginctl enable-linger YOUR_USER` | ✅ เปิดอยู่แล้วเดิม |

**ของที่ "ไม่ได้" ทำ (ตั้งใจ) — อย่าไปหาว่ามีอยู่:**
- ❌ ไม่ได้ใช้ **CustomEDID** (คู่มือ Mark Hamilton ใช้ แต่เราเลี่ยงได้ ดู §3.1)
- ❌ ไม่ได้ patch driver ด้วย `nvidia-patch` (ยังไม่ต้อง เพราะยังไม่ใช้ NvFBC)
- ❌ ไม่ได้แตะ firewall/ufw เพิ่ม (ของเดิมพอ)
- ❌ ไม่ได้เปิด display manager (`lightdm` ยัง `disabled`, default target = `multi-user.target`)
- ❌ **ไม่ได้ใช้ user unit ที่ package Sunshine แถมมา** (`/usr/lib/systemd/user/app-dev.lizardbyte.app.Sunshine.service`) เพราะมันผูกกับ `graphical-session.target` ซึ่งเครื่องนี้ไม่มี (ไม่มี display manager) — เราเขียน system unit เองแทน **ปล่อยตัวนั้น disabled ไว้ อย่าไปเปิด จะชนกัน**

**groups ของ `YOUR_USER` (มีครบอยู่แล้วตั้งแต่ต้น ไม่ได้แก้):**
`video`(44) `input`(995) `render`(991) — จำเป็นต่อการ inject เมาส์/คีย์บอร์ด

---

## 3. ไฟล์คอนฟิกทั้งหมด (ของจริง คัดลอกไปใช้ได้)

### 3.1 `/etc/X11/xorg.conf.d/10-nvidia-headless.conf`

```
Section "ServerLayout"
    Identifier     "layout"
    Screen      0  "nvidia-screen"
EndSection

Section "Monitor"
    Identifier     "monitor"
    # hand-written from `cvt -r 1184 820 60`, hactive pulled back to 1180
    Modeline       "1180x820_60"  68.00  1180 1232 1264 1344  820 823 833 844 +hsync -vsync
    Option         "DPMS" "false"
EndSection

Section "Device"
    Identifier     "nvidia"
    Driver         "nvidia"
    BusID          "PCI:1:0:0"
    Option         "AllowEmptyInitialConfiguration" "true"
    Option         "ConnectedMonitor" "DFP-0"
    Option         "ModeValidation" "DFP-0: AllowNonEdidModes, NoEdidMaxPClkCheck, NoMaxPClkCheck, NoHorizSyncCheck, NoVertRefreshCheck, NoVirtualSizeCheck, NoTotalSizeCheck, NoDFPNativeResolutionCheck, NoMaxSizeCheck, NoWidthAlignmentCheck"
    Option         "MetaModes" "DFP-0: 1180x820_60 +0+0"
EndSection

Section "Screen"
    Identifier     "nvidia-screen"
    Device         "nvidia"
    Monitor        "monitor"
    DefaultDepth    24
    SubSection     "Display"
        Depth       24
        Modes      "1180x820_60"
        Virtual     1180 820
    EndSubSection
EndSection
```

**อธิบายทีละบรรทัดที่สำคัญ:**

| ตัวเลือก | ทำไมต้องมี |
|---|---|
| `BusID "PCI:1:0:0"` | เครื่องมี **2 GPU** (Intel iGPU ที่ `00:02.0` + NVIDIA ที่ `01:00.0`) ถ้าไม่ระบุ Xorg อาจไปจับ Intel แล้วไม่มี NVENC |
| `ConnectedMonitor "DFP-0"` | **หลอกว่ามีจอต่ออยู่** ทั้งที่ไม่มีจอจริงและไม่ใช้ dummy HDMI — นี่คือตัวแทน CustomEDID |
| `AllowEmptyInitialConfiguration` | ให้ Xorg ยอมสตาร์ททั้งที่ไม่เจอจอตอน boot |
| `AllowNonEdidModes` | ยอมใช้ Modeline ที่เราเขียนเอง (ไม่มี EDID ให้อ้าง) |
| 🔑 **`NoWidthAlignmentCheck`** | **สำคัญที่สุด** — 1180 **ไม่ใช่ผลคูณของ 8** ปกติ NVIDIA จะปฏิเสธ ตัวนี้คือตัวปลดล็อก |
| `DPMS "false"` | กันจอเสมือนหลับแล้ว capture ดำ |

> ⚠️ **บทเรียนที่เสียเวลาไปแล้ว:** `cvt 1180 820 60` จะคืนค่าเป็น **1184**×820 เสมอ (มันปัดขึ้นเป็นผลคูณของ 8 อัตโนมัติ)
> **ห้ามใช้ output ของ `cvt` ตรงๆ** ไม่งั้นจะได้ 1184 ซึ่งทำให้ integer-scale บน iPad พังเป็น 1.99× → ภาพเบลอ/มีขอบ
> วิธีที่ใช้: เอา timing ของ `cvt -r 1184 820 60` มาแล้ว **แก้เลข hactive ตัวแรกเป็น 1180 เอง** ส่วน blanking ปล่อยตามเดิม

### 3.2 `~/.config/sunshine/sunshine.conf`

```ini
# capture=x11 = the value that makes it work (proven 2026-07-18)
# encoder=nvenc = GPU encode on GTX 1650 SUPER (h264_nvenc / hevc_nvenc)
capture = x11
encoder = nvenc
min_log_level = info

# CSRF — Sunshine >= v2026.516 requires this for web UI from non-localhost.
# Include tailnet + hostname + likely LAN IPs (DHCP churns .a/.b/.c/.d)
csrf_allowed_origins = https://YOUR_TAILNET_IP:47990, https://YOUR_HOSTNAME:47990, https://localhost:47990, https://192.168.1.x:47990, https://192.168.1.x:47990, https://192.168.1.x:47990, https://192.168.1.x:47990
```

| ค่า | ทำไม |
|---|---|
| `capture = x11` | **ตัวที่ทำให้ระบบทำงาน** ช้าสุดแต่เข้ากันได้กว้างสุด — ดู §7.3 ก่อนคิดจะเปลี่ยน |
| `encoder = nvenc` | บังคับใช้ GPU encode (ตรงข้อกำหนดว่าต้อง GPU-rendered) — **⚠️ ต้องมี libnvidia-encode ด้วย ไม่งั้น fallback เป็น software ดู §3.3** |
| `min_log_level = info` | รอบ 2026-07-19 เริ่มที่ `info` เลย (รอบก่อนใช้ `debug` ทำให้ log โต ~3 MB/3 ชม. §9.3) |
| `csrf_allowed_origins` | Sunshine ≥ v2026.516 เพิ่ม CSRF protection **ถ้าไม่ใส่ จะเข้า web UI จาก IP อื่นนอกจาก localhost ไม่ได้** |

### 3.3 libnvidia-encode — บทเรียนใหม่ 2026-07-19 (root cause ของ "ใช้ CPU แทน GPU")

🔑 **อาการ:** resolution/ports/capture ถูกหมด แต่ `gui-status` ขึ้น `Found H.264 encoder: libx264 [software]` ไม่ใช่ `h264_nvenc [nvenc]` → **CPU i3-4150 รับภาระ encode** (ผิดจุดประสงค์หลัก)

**สาเหตุ:** เครื่องนี้ติดตั้ง NVIDIA driver **แบบ compute-only** (`libnvidia-compute-595` สำหรับ CUDA/LLM) — **ไม่มี encode libs** ที่ NVENC ต้องการ. log จริง:
```
Error: [h264_nvenc] Cannot load libnvidia-encode.so.1
Error: [h264_nvenc] The minimum required Nvidia driver for nvenc is 570.0 or newer   ← ข้อความหลอก (driver 595 เกิน 570 แต่หาไลบรารีไม่เจอ)
Info: Encoder [nvenc] failed → fallback libx264 [software]
```

**แก้:** ติดตั้ง encode/decode libs (ต้องตรงเวอร์ชัน driver 595):
```bash
sudo apt-get install -y libnvidia-encode-595 libnvidia-decode-595
sudo systemctl restart desktop-sunshine
```

**วิธียืนยันว่าใช้ GPU จริง (ต้องทำทุกครั้งหลัง rebuild/install driver):**
```bash
grep 'Found H.264 encoder' ~/.config/sunshine/sunshine.log | tail -1
# ต้องเห็น:  Found H.264 encoder: h264_nvenc [nvenc]
# ถ้าเห็น:   Found H.264 encoder: libx264 [software]  ← พัง ติดตั้ง libnvidia-encode
nvidia-smi --query-compute-apps=pid,process_name --format=csv,noheader
# ต้องเห็น sunshine process อยู่ในลิสต์ = GPU ถูกใช้จริง
```

> 💡 **Packages เต็มที่ต้องติดตั้งบนเครื่อง compute-only** (รอบ 2026-07-19 ติดทั้งหมดนี้):
> `xserver-xorg-core xserver-xorg-video-nvidia-595 xserver-xorg-input-libinput libnvidia-encode-595 libnvidia-decode-595 xfce4 xfce4-terminal x11-xserver-utils`
> (รอบ 2026-07-18 ครบเพราะใช้ `nvidia-driver-595` metapackage; รอบ 2026-07-19 เครื่องกลับเป็น compute-only เลยขาด)

---

## 4. วิธีสั่งงาน (Operations)

> 🔨 **เปลี่ยน 2026-07-19: default = headless CLI** — 3 unit `disabled` (ไม่ขึ้นเองหลังรีบูต) ใช้ alias ใน `~/.bashrc` เปิด/ปิดเอง:
> | คำสั่ง | ทำอะไร |
> |---|---|
> | `gui-on` | `start` 3 unit + รอ 8 วิ + แสดง status (resolution/ports/encoder/GPU) |
> | `gui-off` | `stop desktop-xorg` (xfce+sunshine ตายตามเอง via `PartOf=`) → คืนเป็น headless CLI |
> | `gui-status` | แสดง services/resolution/ports/encoder/GPU ในครั้งเดียว |
> | `gui-restart` | restart เฉพาะ sunshine (ไม่แตะ xorg/xfce) |
> | `gui-log [N]` | `journalctl -u desktop-* -b` 50/`N` บรรทัดสุดท้าย |
>
> ⚠️ **alias เป็น shell function** อยู่ใน `~/.bashrc` (~บรรทัด 134) — ทำงานใน interactive shell เท่านั้น. ใน script/non-interactive ใช้ `systemctl` ตรง ๆ
> 🔑 **passwordless sudo มีอยู่** (`YOUR_SUDO_GROUP` sudoers) จึงไม่ต้องใส่รหัส. ถ้าวันหนึ่ง sudo กลับมาถามรหัส → alias จะหยุดถามรหัสตรงกลาง (ใช้ `sudo -v` ก่อนได้)

### 4.1 สตาร์ททั้ง stack

```bash
gui-on
# เทียบเท่าถ้าใน non-interactive shell:
sudo systemctl start desktop-xorg desktop-xfce desktop-sunshine
```
ไม่ต้องหน่วงเวลาเอง — unit จัดลำดับให้แล้ว (`desktop-xorg` → `desktop-xfce` → `desktop-sunshine`)
โดย `desktop-xfce` มี `ExecStartPre` รอ socket `/tmp/.X11-unix/X0` จริงๆ (สูงสุด 30 วิ) และ `desktop-sunshine` หน่วง 5 วิให้ desktop นิ่ง

### 4.2 restart เฉพาะ Sunshine (ใช้บ่อยสุด — ไม่ต้องแตะ Xorg/xfce)

```bash
gui-restart
# เทียบเท่า: sudo systemctl restart desktop-sunshine
```
ใช้หลังแก้ `sunshine.conf` ทุกครั้ง

### 4.3 หยุดทั้งหมด

```bash
sudo systemctl stop desktop-xorg     # xfce+sunshine ตายตามเอง (PartOf)
```

> `desktop-xfce` และ `desktop-sunshine` ตั้ง `PartOf=desktop-xorg.service` ไว้ → หยุด/รีสตาร์ท Xorg ตัวเดียว ตัวลูกจะถูกจัดการให้อัตโนมัติ **ไม่ต้อง `pkill` เอง**
> ⚠️ **ห้ามใช้ `pkill -f sunshine` หรือ `pkill xfce4-session`** — เคยทำให้เกิดปัญหาเพราะมันฆ่าทุก process ที่มีคำนั้นในบรรทัดคำสั่ง (รวมถึงคำสั่ง `grep` ที่กำลังใช้ดีบักอยู่) ใช้ `systemctl` แทนเสมอ

### 4.3.1 หมายเหตุการออกแบบ unit

| ประเด็น | เหตุผล |
|---|---|
| Xorg เป็น system unit รันด้วย **root** | `/etc/X11/Xwrapper.config` = `allowed_users=console` และ Ubuntu 26.04 ไม่มี setuid `Xorg.wrap`; `/dev/tty0` เป็น mode 600 → non-root เปิด VT ไม่ได้ |
| xfce/sunshine ใช้ `User=YOUR_USER` | ต้องเป็นเจ้าของ `~/.config/sunshine` และต้องได้ group `input`/`video`/`render` (มีเป็น static ใน `/etc/group` แล้ว ไม่ใช่ dynamic logind group) |
| `Wants=` + `After=user@1000.service` | `/run/user/1000` ถูกสร้างโดย user manager — ถ้าไม่ผูกไว้ ตอน boot อาจสตาร์ทก่อนแล้วพัง **เฉพาะตอน boot** (ทดสอบด้วยการ start ธรรมดาจะไม่เจอบั๊กนี้) |
| `Environment=DISPLAY=:0` | Sunshine ต้องรู้ว่าจะ capture จอไหน |
| `Environment=XDG_RUNTIME_DIR=/run/user/1000` | จำเป็นตอนเปิด audio (PipeWire/Pulse) ใน Phase 2 |

### 4.4 Health check (คำสั่งเดียวจบ)

`gui-status` ใน shell ทำให้หมด หรือรันตรง ๆ:

```bash
echo "--- services (ต้อง active ทั้ง 3) ---"; systemctl is-active desktop-xorg desktop-xfce desktop-sunshine
echo "--- enabled at boot (ต้อง disabled ทั้ง 3 — headless default!) ---"; systemctl is-enabled desktop-xorg desktop-xfce desktop-sunshine
echo "--- resolution (ต้องได้ 1180x820) ---"; DISPLAY=:0 xrandr | grep -E 'Screen|connected'
echo "--- ports (ต้องเห็น 47984/47989/47990/48010) ---"; ss -tuln | grep -E '4798[49]|47990|48010'
echo "--- capture+encoder (ต้องเห็น X11 + h264_nvenc [nvenc] — ถ้าเป็น [software] ดู §3.3) ---"
grep -iE 'Screencasting|Found H.264|Found HEVC' ~/.config/sunshine/sunshine.log | tail -3
echo "--- GPU ใช้จริงไหม (ต้องเห็น sunshine process) ---"; nvidia-smi --query-compute-apps=pid,process_name --format=csv,noheader
echo "--- GPU ---"; nvidia-smi --query-gpu=name,driver_version,utilization.gpu --format=csv,noheader
```

**ผลลัพธ์ที่ถือว่าปกติ:**
```
Screen 0: ... current 1180 x 820 ...
DVI-D-0 connected primary 1180x820+0+0
tcp LISTEN 0.0.0.0:47984 / 47989 / 47990 / 48010
Info: Screencasting with X11
Info: Found H.264 encoder: h264_nvenc [nvenc]
```

---

## 5. การ pair เครื่องใหม่ (เช่น iPad เครื่องที่สอง)

**พอร์ต:** TCP `47984`(https) `47989`(http) `47990`(web UI) `48010`(RTSP) | UDP `47998`(video) `47999`(control) `48000`(audio)
*(UDP จะเปิดเฉพาะตอนมี session เท่านั้น — ไม่เห็นใน `ss` ตอน idle ถือว่าปกติ)*

**วิธีที่ 1 — web UI (ปกติใช้อันนี้):**
เปิด **`https://YOUR_TAILNET_IP:47990`** (tailnet — แนะนำ) → login user `YOUR_WEBUI_USER` → ใส่ PIN

> 🔑 **ใน Moonlight ให้เพิ่ม host เป็น tailnet IP `YOUR_TAILNET_IP` เท่านั้น อย่าใช้ LAN IP** — ดูเหตุผลใน §5.1

**วิธีที่ 2 — ผ่าน API (ใช้ตอน web UI มีปัญหา/headless ล้วน):**
ต้องรัน **ขณะที่ Moonlight เปิด dialog PIN ค้างอยู่** — ใช้ retry loop กันพลาดจังหวะ
```bash
TMPPASS='<web-ui-password>'
for i in $(seq 1 20); do
  r=$(curl -sk -u "YOUR_WEBUI_USER:$TMPPASS" -X POST https://localhost:47990/api/pin \
      -H 'Content-Type: application/json' -d '{"pin":"NNNN","name":"ipad-10th"}')
  echo "$r"; echo "$r" | grep -q '"status":true' && break; sleep 2
done
```

**รีเซ็ตรหัส web UI:**
```bash
sudo -u YOUR_USER env HOME=/home/YOUR_USER sunshine --creds YOUR_WEBUI_USER '<รหัสใหม่>'
# ต้อง restart sunshine หลังตั้ง (ดู §4.2)
```

> 🔑 **รหัส web UI เก็บเป็น hash+salt ใน `sunshine_state.json` — กู้คืนไม่ได้ ลืมแล้วต้องตั้งใหม่อย่างเดียว**
>
> 🐛 **กับดักที่เคยเจอจริง (2026-07-18):** rebuild เครื่องใหม่แล้วเบราว์เซอร์ยัง autofill **รหัสเก่า** เพราะมันจำตาม origin (`https://192.168.1.x:47990`) ซึ่ง host:port ไม่เปลี่ยน → เบราว์เซอร์คิดว่าเว็บเดิม
> **แก้:** ลบ saved password ของ origin นั้นในเบราว์เซอร์/iPad ทิ้ง แล้วพิมพ์เอง — ไม่ใช่ปัญหาที่ server

### 5.1 ⚠️ LAN IP ของเครื่องนี้ไม่คงที่ — เคยทำพังมาแล้วหลายครั้ง

**ประวัติ IP:** `192.168.1.a` → `.b` → `.c` → `.d`(USB WiFi) → `.c`(wired) (DHCP lease 7 วัน ไม่มี reservation). **NIC เองก็ flip-flop**: wired `enp3s0` เป็น primary ปกติ แต่เคยสลับไป USB WiFi `YOUR_USB_WIFI_IFACE` (192.168.1.x) ช่วงสั้น ๆ 2026-07-19 แล้วกลับเป็น wired (USB WiFi ถูกถอดออก).

**ครั้งที่ 1 (ก่อน 2026-07-18):** IP ย้าย `.a`→`.b` ทำให้ `csrf_allowed_origins` ที่ยังชี้ `.a` พัง เข้า web UI ไม่ได้
**ครั้งที่ 2 (2026-07-19 หลังรีบูต):** IP ย้าย `.b`→`.c` ทำให้ Moonlight บน iPad ที่จำ `.b` ไว้ **ค้างหน้า pairing แบบไม่มี error** — ขณะที่ web UI ขึ้น "paired สำเร็จ" เพราะ server รับ PIN ผ่าน tailnet ได้ตามปกติ **สองฝั่งคุยกันคนละที่อยู่**

อาการนี้หลอกมาก เพราะดูเหมือน Sunshine พังทั้งที่ server ปกติดีทุกอย่าง

**วิธีป้องกัน (เรียงตามความสำคัญ):**
1. 🔑 **ใน Moonlight ใช้ tailnet IP `YOUR_TAILNET_IP` เสมอ** — ไม่เปลี่ยนตาม DHCP และใช้ได้ทั้งในบ้าน/นอกบ้าน ไม่ต้องมี 2 host. **นี่คือเหตุผลที่ไม่ต้องสนใจ LAN IP เลย ถ้าใช้ tailnet**
2. **ตั้ง DHCP reservation ที่ router** ให้ MAC ของ `enp3s0` = **`YOUR_NIC_MAC`** ได้ **`192.168.1.x`** (ค่าที่เอกสาร/config อ้างอยู่)
3. `csrf_allowed_origins` ใส่ทั้ง tailnet + hostname + LAN IP ที่เป็นไปได้ เผื่อไว้เสมอ (ปัจจุบันใส่ .c/.d/.b/.a ครบ — ดู §3.2)

**เช็ก IP/NIC ปัจจุบันเร็วๆ:** `ip -4 addr show enp3s0 | grep inet` (wired) หรือ `ip route | grep default` (ดูว่า interface ไหนเป็น default)

---

## 6. Persistence (systemd)

**สร้างแล้ว 3 unit** ที่ `/etc/systemd/system/` — 🔨 **`disabled` ทั้งหมดโดยตั้งใจ (รอบ 2026-07-19, headless default)** มี `[Install] WantedBy=multi-user.target` แต่ **ไม่ได้ `systemctl enable`** → boot เข้า CLI, ใช้ `gui-on` เปิดเอง (รอบ 2026-07-18 เคย enabled ทั้งหมด แต่เปลี่ยนเพื่อประหยัด RAM). ถ้าต้องการกลับเป็น auto-start: `sudo systemctl enable desktop-xorg desktop-xfce desktop-sunshine`:

```
desktop-xorg.service      Xorg :0 @ 1180x820        (root)
  └─ desktop-xfce.service      startxfce4           (YOUR_USER)  Requires+PartOf xorg
  └─ desktop-sunshine.service  sunshine             (YOUR_USER)  Requires+PartOf xorg
```

ทั้งคู่ตั้ง `Requires=` + `PartOf=desktop-xorg.service` → Xorg ล้ม/ถูกหยุด ตัวลูกถูกเก็บกวาดให้เอง
ทุกตัวมี `Restart=on-failure` (`RestartSec` 3–5 วิ)

### ✅ ทดสอบ start/stop แล้ว (2026-07-19 รอบ rebuild)
- `gui-on` (start ทั้ง 3) → active ครบ, ได้ 1180×820, ports ครบ, `Found H.264 encoder: h264_nvenc [nvenc]`, sunshine PID ใน `nvidia-smi` (GPU encode จริง)
- `gui-off` (stop desktop-xorg) → xfce+sunshine `inactive` ตาม (PartOf), RAM คืน
- `NRestarts=0` ทั้ง 3 หลัง `gui-on` = ขึ้นสำเ็บครั้งแรก ไม่ต้องกู้

### ⏳ ทดสอบรีบูตรอบใหม่ — **ยังไม่ได้ทดสอบ (2026-07-19)**
> รอบ 2026-07-18 (units enabled) ทดสอบรีบูตผ่าน แต่รอบ 2026-07-19 (units **disabled**, headless default) **ยังไม่ได้ทดสอบรีบูตจริง**. ก่อนถือว่า "reboot-verified" ต้องทำ checklist นี้:
1. `sudo reboot` → เข้า CLI ปกติ (ไม่ขึ้น desktop เอง)
2. `systemctl is-enabled desktop-xorg desktop-xfce desktop-sunshine` = `disabled` ทั้ง 3 ✅ (ยืนยัน headless default รอดรีบูต)
3. `systemctl is-active` ทั้ง 3 = `inactive`
4. `gui-on` → ต้อง active ครบ + 1180×820 + h264_nvenc (เหมือนตอน start ธรรมดา)
5. `tailscale status` → ยัง online ที่ `YOUR_TAILNET_IP`

🔑 **หลังแก้ unit ทุกครั้ง** เช็ค `NRestarts`:
```bash
systemctl show desktop-xorg desktop-xfce desktop-sunshine -p Id -p NRestarts
```
`NRestarts > 0` = dependency มาไม่ทันตอน boot ต้องแก้ลำดับ

**ถ้าวันหลังรีบูตแล้ว `gui-on` ไม่ขึ้น:** `sudo journalctl -u desktop-xorg -b --no-pager | tail -40` (มักเป็น BusID/mode หรือ `user@1000.service` มาไม่ทัน)

---

## 7. การตัดสินใจเชิงเทคนิค (ทำไมถึงเลือกแบบนี้)

### 7.1 ทำไม `capture = x11` ทั้งที่มันช้าที่สุด
ลำดับความเร็วบน NVIDIA คือ **NvFBC > KMS > X11** แต่ x11 เข้ากันได้กว้างที่สุด
เลือกเป็น baseline เพื่อ **พิสูจน์ว่าปัญหาเดิมอยู่ที่ capture method ไม่ใช่ network** — และมันพิสูจน์แล้วว่าใช่
ตอนนี้ยังไม่มีเหตุผลต้องรีบเปลี่ยน ถ้ายังไม่รู้สึกว่าหน่วง

### 7.2 ปัญหาเดิมคืออะไร (สรุปสั้น)
อาการเดิม: `Initial Ping Timeout` → `Hang detected` → Moonlight ขึ้น "network connection was lost"
packet capture เห็น audio UDP ไหลปกติ แต่ **video (47998) + control (47999) ไม่ไหลเลย**
**ความจริงคือ:** log session เดิม **ไม่มี `Creating encoder` ของ video เลย** มีแต่ Opus/audio
→ server ไม่ได้มีอะไรจะส่ง **ไม่ใช่ network กิน packet**
พอตั้ง `capture = x11` → log ขึ้น `Screencasting with X11` + `Creating encoder [h264_nvenc]` → หายทันที

### 7.3 NvFBC — ทำไมถึงยังไม่ใช้
**NvFBC ถูก NVIDIA ล็อกไว้เฉพาะการ์ดสาย Quadro/datacenter** — GTX 1650 SUPER เป็น consumer GPU **ใช้ไม่ได้ ถ้าไม่ patch driver**
- ต้องใช้ [`keylase/nvidia-patch`](https://github.com/keylase/nvidia-patch) → `patch-fbc.sh`
- ✅ ตรวจแล้วว่า driver **595.71.05** ของเราอยู่ในลิสต์ที่ patch รองรับ
- ⚠️ **แต่ patch จะถูกลบทุกครั้งที่ driver อัปเดต** ต้อง re-patch เอง → เพิ่มภาระ maintenance
- นี่คือเหตุผลที่เป็นไปได้มากที่สุดว่าทำไมรอบก่อน video capture ไม่เริ่ม (Sunshine เลือก NvFBC แล้ว init ไม่ผ่าน โดยไม่ fallback สะอาด)

### 7.4 สิ่งที่พิสูจน์แล้วว่า "ไม่ใช่" ต้นเหตุ — อย่ากลับไปโทษอีก
*(หมายเหตุ: ตารางนี้เกี่ยวกับ **อาการ crash `Initial Ping Timeout`** ของรอบก่อน — ไม่ใช่เรื่อง quality/bitrate ของการ stream ปกติ. bitrate **ยังคงสำคัญ** ต่อ quality นอกบ้าน ดู §7.5)*

| สงสัย | ผลพิสูจน์ |
|---|---|
| audio | ปิดสนิท (`PULSE_SERVER=/dev/null`) แล้วยัง timeout เหมือนเดิม ❌ |
| bitrate | ลดแล้วอาการ crash ไม่เปลี่ยน ❌ (แต่ bitrate ยังคงมีผลต่อ quality ปกติ §7.5) |
| host firewall (ufw) | เปิด `tailscale0` หมด, kernel log ไม่มี block ❌ |
| Tailscale | ปิดแล้วต่อ LAN ตรง ก็ fail เหมือนกัน ❌ |
| network instability / sub-router | เคยเป็นสมมติฐานรอง — **ตกไปแล้ว** เพราะ 2026-07-18 สตรีมผ่าน **tailnet** (`CLIENT_TAILNET_IP`) ได้ 4.5 นาทีต่อเนื่องไม่มีสะดุด ❌ |

### 7.5 🆕 Network / bitrate สำหรับ "ใช้นอกบ้านเป็นหลัก" (เพิ่ม 2026-07-19)

user ยืนยันว่าใช้ iPad **นอกบ้านเป็นหลัก** → ข้อจำกัดจริงไม่ใช่ local NIC (wired gigabit หรือ USB WiFi 72 Mbps) แต่คือ **Tailscale DERP relay**:
- DERP cap **~2–15 Mbps** (community reports; user หนึ่งต้อง limit ที่ 2 Mbps) — ต่ำกว่า USB WiFi ด้วยซ้ำ
- Peer Relays (GA) ช่วยได้แต่ต้องมี intermediate node ที่ well-connected — เราไม่มี → ยอมรับ DERP เป็น ceiling
- Nearest DERP ของเรา = Singapore (~34ms)

**การตั้งค่า (Moonlight client บน iPad):**
| ค่า | แนะนำ | เหตุผล |
|---|---|---|
| bitrate | **4000 kbps** (ลดเหลือ 2000-3000 ถ้ากระตุก) | static desktop compress ดีมาก ใช้น้อยกว่าเกม |
| fps | **30** | productive work ไม่ต้อง 60 |
| codec | **H.264** | broad compat; HEVC ประหยัด bandwidth กว่าแต่ iPad ต้องรองรับ + Sunshine ก็เจอ `hevc_nvenc` แล้ว |
| mouse mode | **Touchscreen/relative (remote-desktop mode)** | สำหรับใช้ desktop ไม่ใช่เกม |

**เช็คว่าใช้ path ไหนจริง** (รันตอน stream):
```bash
tailscale status | grep ipad      # ดูว่าเป็น "direct ..." หรือ "relay xxx-derp"
# direct = เร็วที่สุด; relay = ผ่าน DERP จะถูก cap
```

> 💡 ถ้าในอนาคตต้องการยก DERP ceiling: ตั้ง custom DERP server ของตัวเอง หรือหา node ที่ well-connected ทำ Peer Relay. แต่สำหรับ VSCode/ภาพนิ่ง ~3-4 Mbps ก็เพียงพอ

---

## 8. Troubleshooting

### 8.1 log ที่ดู error แต่ไม่ใช่ปัญหา (ignore ได้)

| ข้อความ | ความหมายจริง |
|---|---|
| `Couldn't release NvFBC context from current thread` | เด้งตอน Sunshine probe encoder ตอน startup — [LizardByte#363](https://github.com/LizardByte/Sunshine/issues/363) ยืนยันว่า **safe to ignore** |
| `Error: Could not open codec [av1_nvenc]` / `Provided device doesn't support required NVENC features` | GTX 1650 SUPER (Turing TU116) **ไม่มี AV1 encoder** — ถูกต้องตามฮาร์ดแวร์ ใช้ h264/hevc แทน |
| `cuda::cuda_t doesn't support any format other than AV_PIX_FMT_NV12` | ส่วนหนึ่งของการ probe |
| `// Testing for available encoders, this may generate errors. You can safely ignore those errors. //` | Sunshine บอกเองว่าให้ข้าม |

### 8.2 อาการ → วิธีไล่

| อาการ | เช็คอะไร |
|---|---|
| 🔴 **`Found H.264 encoder: libx264 [software]` (CPU encode!)** | 🔑 **libnvidia-encode หาย** — ติดตั้ง `libnvidia-encode-595 libnvidia-decode-595` แล้ว `gui-restart` (ดู §3.3). ระวัง: ดูเหมือนทำงานปกติแต่ CPU รับภาระแทน GPU |
| Moonlight หาเครื่องไม่เจอ | `ss -tuln \| grep 47989` มี process ไหม → §4.4 / แน่ใจว่าเครื่อง `gui-on` แล้ว? |
| **Moonlight ค้างหน้า pairing ไม่มี error แต่ web UI บอก paired สำเร็จ** | 🔑 **IP ไม่ตรงกัน** — Moonlight ชี้ LAN IP เก่า ดู §5.1 (ใช้ tailnet `YOUR_TAILNET_IP` แทน) |
| เจอเครื่องแต่ pair ไม่ได้ / web UI 401 | รหัส web UI ถูกไหม (§5) / CSRF origin ครอบคลุม IP ที่ใช้ไหม (§3.2) — รีเซ็ตรหัสถ้าลืม |
| 🔴 **`gui-on: command not found`** | alias เป็น shell function ใน `~/.bashrc` ซึ่งมี non-interactive guard → ทำงานเฉพาะ interactive shell. **แก้:** `source ~/.bashrc` หรือเปิด shell ใหม่, หรือใน script ใช้ `systemctl` ตรง ๆ (§4.1) |
| 🔴 **`gui-on` ไม่ขึ้น (sudo ถามรหัส)** | passwordless sudo (`YOUR_SUDO_GROUP` sudoers) หาย → alias จะหยุดถามรหัส. รัน `sudo -v` ก่อน หรือแก้ sudoers |
| ต่อได้แต่จอดำ | `DISPLAY=:0 xrandr` ได้ 1180×820 ไหม / xfce4-session ยังอยู่ไหม / encoder เป็น nvenc ไหม (§3.3) |
| `Initial Ping Timeout` กลับมา | 🔑 เช็คว่า `capture` ยังเป็น `x11` ไหม + มี `Creating encoder [h264_nvenc]` ใน session log ไหม |
| 🔴 **กระตุก/ภาพแย่มาก (ใช้นอกบ้าน)** | ตรวจ `tailscale status \| grep ipad` → ถ้าเป็น `relay "xxx-derp"` = โดน DERP cap (~2-15 Mbps). ลด Moonlight bitrate เหลือ 2000-3000 kbps, ลด fps, ใช้ H.264. ดู §7.5 |
| ไม่มีเสียง (วีดีโอเงียบ) | ตรวจ PipeWire: `systemctl --user is-active pipewire wireplumber pipewire-pulse` ต้อง active; `pactl list short sinks` ต้องเห็น sink (default `auto_null`). Sunshine unit ต้องมี `XDG_RUNTIME_DIR` + `DBUS_SESSION_BUS_ADDRESS` (§4.3.1) |
| ภาพเบลอ/มีขอบดำบน iPad | ความละเอียดเพี้ยนเป็น 1184 แล้ว — เช็ค Modeline + `NoWidthAlignmentCheck` (§3.1) |
| Xorg ไม่ยอมสตาร์ท | `/var/log/desktop-xorg.log` — มักเป็นเรื่อง BusID (`PCI:1:0:0`) หรือ mode ถูก reject |
| รีบูตแล้ว `gui-on` ไม่ทำงาน | `journalctl -u desktop-xorg -b \| tail -40` — มักเป็น `user@1000.service` มาไม่ทัน (เช็ค NRestarts §6) หรือ driver/Xorg config เปลี่ยน |

### 8.3 log อยู่ที่ไหน

```bash
~/.config/sunshine/sunshine.log                    # ตัวหลัก — ดูอันนี้ก่อนเสมอ
/var/log/desktop-xorg.log                          # Xorg (ปัญหาจอ/ความละเอียด)

sudo journalctl -u desktop-sunshine -f             # Sunshine ตามเวลาจริง
sudo journalctl -u desktop-xfce -b --no-pager      # xfce4 ตั้งแต่ boot ล่าสุด
sudo journalctl -u desktop-xorg -b --no-pager      # Xorg unit
sudo journalctl -b -u 'desktop-*' --no-pager       # ทั้ง stack รวมกัน เรียงตามเวลา
```
*(`-b` = boot ปัจจุบัน, `-b -1` = boot ก่อนหน้า — มีประโยชน์มากเวลาไล่ว่าทำไม boot ที่แล้วไม่ขึ้น)*

---

## 9. Maintenance

### 9.1 อัปเดต Sunshine
🔴 **ห้ามใช้ .deb ของ Ubuntu 24.04 เด็ดขาด** — เครื่องนี้เป็น **Ubuntu 26.04** ถ้าใช้ผิดจะพังทันทีด้วย
`libminiupnpc.so.17: cannot open shared object file` ([LizardByte#5058](https://github.com/LizardByte/Sunshine/issues/5058))
ต้องใช้ **`sunshine-ubuntu-26.04-amd64.deb`** เท่านั้น (26.04 เริ่มรองรับตั้งแต่ v2026.516.143833 / PR #5051)

```bash
cd /tmp
curl -sLO https://github.com/LizardByte/Sunshine/releases/download/<TAG>/sunshine-ubuntu-26.04-amd64.deb
sudo apt-get install -y ./sunshine-ubuntu-26.04-amd64.deb
# แล้ว restart ตาม §4.2 + health check §4.4
```
`~/.config/sunshine/` ไม่ถูกแตะตอนอัปเกรด → creds และ paired clients อยู่ครบ
**สำรองก่อนอัปเกรดก็ดี:** `cp -a ~/.config/sunshine ~/sunshine-config-backup-$(date +%F)`

### 9.2 อัปเดต NVIDIA driver — ⚠️ จุดเสี่ยงสูงสุดของระบบนี้
driver ปัจจุบัน **595.71.05** หลังอัปเดตทุกครั้งต้อง:
1. เช็คว่า Xorg ยังขึ้นที่ **1180×820** (`DISPLAY=:0 xrandr`) — driver ใหม่อาจเข้มกับ mode validation ขึ้น
2. 🔑 **เช็คว่า encoder เป็น `h264_nvenc [nvenc]` ไม่ใช่ `libx264 [software]`** (§4.4) — driver update อาจถอด `libnvidia-encode-595` ออกหรือเปลี่ยน version, ถ้าหายให้ `apt install libnvidia-encode-<newver>` (§3.3)
3. 🔑 **เช็ค `libnvidia-encode.so.1` ยังอยู่**: `find /usr/lib -name 'libnvidia-encode.so.1'` — ถ้าไม่เจอ = NVENC พัง
4. ถ้าเคย patch NvFBC ไว้ **ต้อง re-patch** (patch หายทุกครั้งที่อัปเดต)

### 9.3 ระบบถูก teardown อีก (เคยเกิดแล้ว 2 ครั้ง) — ติดตั้งทุกอย่างใหม่
ถ้า Sunshine/Xorg stack หายหมด (เหมือนที่เกิดก่อน rebuild 2026-07-19) ติดตั้ง packages เต็ม (เครื่องนี้ driver เป็น **compute-only** จึงขาดหลายตัว):
```bash
sudo apt-get install -y \
  xserver-xorg-core xserver-xorg-video-nvidia-595 xserver-xorg-input-libinput \
  libnvidia-encode-595 libnvidia-decode-595 \
  xfce4 xfce4-terminal x11-xserver-utils
# Sunshine (Ubuntu 26.04 เท่านั้น):
curl -sLo /tmp/sunshine.deb https://github.com/LizardByte/Sunshine/releases/download/v2026.516.143833/sunshine-ubuntu-26.04-amd64.deb
sudo apt-get install -y /tmp/sunshine.deb
```
แล้วสร้าง config + units ใหม่ตาม §3 + §6 (config verbatim อยู่ใน §3.1, units ตาม §6)

### 9.4 log โตเกิน
`min_log_level = debug` ทำให้ `sunshine.log` โต **~3 MB ใน ~3 ชั่วโมง**
รอบ 2026-07-19 **เริ่มที่ `info` เลย** ใน `sunshine.conf` (ไม่ต้องลดทีหลัง). ถ้าต้องการ debug ชั่วคราว → เปลี่ยนเป็น `debug` แล้ว `gui-restart`, เสร็จแล้วเปลี่ยนกลับ:
```ini
min_log_level = info   # ค่าปกติ; debug = ชั่วคราวตอนไล่ปัญหา
```

### 9.5 เปลี่ยนความละเอียด
แก้ **3 จุดใน `10-nvidia-headless.conf` ให้ตรงกันทั้งหมด**: `Modeline`, `MetaModes`, `Modes`+`Virtual`
แล้ว `gui-off` → `gui-on` (restart Xorg)
- ถ้าความกว้างใหม่**เป็นผลคูณของ 8** → ใช้ output จาก `cvt -r <W> <H> 60` ได้ตรงๆ
- ถ้า**ไม่ใช่** → ต้องแก้เลข hactive เอง + คง `NoWidthAlignmentCheck` ไว้ (ดูวิธีใน §3.1)

---

## 10. งานที่เหลือ (Roadmap) — อัปเดต 2026-07-19

| ลำดับ | งาน | สถานะ |
|---|---|---|
| ✅ | systemd units (headless default + alias) + verify start/stop | **ทำแล้ว** 2026-07-19 |
| ✅ | `encoder = nvenc` ทำงานจริง (หลังติดตั้ง libnvidia-encode) | **ทำแล้ว** 2026-07-19 (§3.3) |
| ✅ | `min_log_level = info` | **ทำแล้ว** (เริ่มที่ info เลย) |
| 🟡 1 | **audio** — PipeWire units active แล้ว, env vars ใส่ใน unit แล้ว, **แต่ยังไม่ได้ยืนยัน end-to-end กับ stream จริง** (ต้อง pair + เล่นเสียงจาก iPad) | รอทดสอบจริง |
| 🟡 2 | **ทดสอบรีบูตรอบใหม่** (boot → CLI, gui-on ทำงาน) — checklist ใน §6 | ยังไม่ได้ทดสอบ |
| 🟡 3 | **pair + stream จริงจาก iPad** (ต้องทำจากตัวเครื่อง iPad) — เช็ค DERP vs direct, tune bitrate | รอ user ทำจาก iPad |
| 🟢 4 | ลอง `capture = kms` (+ `setcap cap_sys_admin+ep`) เทียบ latency — **ระวัง: KMS อาจชนกับ X11 session ที่รันอยู่** | ทำถ้า x11 ช้าเกินรับได้ |
| 🟢 5 | ลอง NvFBC (ต้อง patch driver §7.3) | ทำถ้า x11 ช้าเกินรับได้ |
| 🟢 6 | custom DERP server หรือ Peer Relay เพื่อยก DERP ceiling นอกบ้าน | ทำถ้า 3-4 Mbps ไม่พอ |

---

## 11. Sources

- Sunshine capture methods & setup — [LizardByte docs](https://docs.lizardbyte.dev/projects/sunshine/latest/md_docs_2getting__started.html)
- Ubuntu 26.04 deb dependency issue — [LizardByte#5058](https://github.com/LizardByte/Sunshine/issues/5058)
- NvFBC log เป็น benign — [LizardByte#363](https://github.com/LizardByte/Sunshine/issues/363)
- NvFBC consumer-GPU unlock — [keylase/nvidia-patch](https://github.com/keylase/nvidia-patch)
- iPad 10th gen specs — [Apple](https://support.apple.com/en-us/111840)
- แนวทาง headless NVIDIA ต้นทาง — [markhamilton.info](https://markhamilton.info/headless-nvidia-4k120hz-streaming-on-ubuntu-24-04/) *(เราดัดแปลง: ใช้ ConnectedMonitor แทน CustomEDID)*

> ⚠️ **หมายเหตุเรื่องหลักฐาน:** เอกสารแผนรุ่นก่อนเคยอ้าง [LizardByte#4908](https://github.com/LizardByte/Sunshine/issues/4908) ว่าเป็นอาการเดียวกัน — **อ้างผิด**
> อิชชูนั้นเป็นเคส **AMD RX 6600 + Mesa regression บน Arch**, capture = KMS, ปิดแบบ *closed as not planned*
> อย่าใช้อ้างอิงอีก
