# Sunshine แบบ headless บน NVIDIA — ไม่ใช้ dummy HDMI, ใช้ GPU/VRAM ล้วน

## โปรเจคนี้ทำอะไร (อธิบายแบบไม่มีศัพท์เทคนิค)

*ส่วนนี้ไม่มีศัพท์เฉพาะเลย ถ้าอยากอ่านสรุปเชิงเทคนิคเลย ข้ามไปที่
[สรุปเชิงเทคนิค](#สรุปเชิงเทคนิค) ได้*

**สถานการณ์ตั้งต้น** คุณมีคอมพิวเตอร์เครื่องหนึ่งที่มีการ์ดจอดี วางอยู่ในบ้าน
แต่ **ไม่ได้ต่อจอ** แล้วคุณอยากใช้มันจาก iPad — เหมือนยกหน้าจอคอมทั้งเครื่อง
มาไว้บนแท็บเล็ต แล้วทำงานได้เลย ไม่ว่าจะอยู่ที่บ้านหรือออกไปข้างนอก

ฟังดูง่าย แต่มีสองอย่างขวางอยู่

### ปัญหาที่ 1 — คอมไม่ยอมวาดภาพ ถ้าหาจอไม่เจอ

คอมพิวเตอร์ค่อนข้าง "ขี้เกียจ" เรื่องนี้ ถ้าไม่มีอะไรรายงานตัวว่าเป็นจอ
มันจะไม่วาดภาพอะไรเลยตั้งแต่แรก ไม่มีภาพ ก็ไม่มีอะไรให้ส่งไปที่ iPad

วิธีที่คนทั่วไปแก้กันคือซื้อ **"จอปลอม"** — หัวเสียบเล็ก ๆ ราคาไม่กี่ร้อยบาท
เสียบเข้าช่อง HDMI เพื่อบอกคอมว่า "มีจออยู่ตรงนี้นะ" ทั้งที่ไม่มีอะไรอยู่ตรงนั้นเลย

**โปรเจคนี้ไม่ใช้หัวเสียบนั้น** แต่ไปบอกการ์ดจอตรง ๆ ว่า *เชื่อฉันเถอะ มีจอต่ออยู่*
แล้วการ์ดจอก็จะวาดหน้าจอเก็บไว้ในหน่วยความจำของตัวเอง จอนั้น
**มีอยู่แค่ในตัวการ์ดจอ** ไม่มีตัวตนจริงที่ไหนเลย — แต่ทุกอย่างทำงานเหมือนมีจอจริง

ทำแบบนี้ทำไม: ไม่ต้องซื้อของ ไม่กินช่องเสียบ และไม่มีอะไรที่จะหลวมหลุด
จนคุณต้องเดินไปเสียบใหม่ที่ตัวเครื่อง

### ปัญหาที่ 2 — ตัวที่บีบอัดภาพต้องเป็นการ์ดจอ ไม่ใช่ CPU

การส่งวิดีโอผ่านเน็ตต้องบีบอัดให้เล็กลงก่อน เหมือนบีบไฟล์ก่อนส่งอีเมล
งานนี้ในเครื่องมีสองตัวที่ทำได้: **CPU** (สมองหลักของเครื่อง) หรือ **การ์ดจอ**

การ์ดจอมีชิปที่สร้างมาเพื่องานนี้โดยเฉพาะ เร็วกว่ามากและแทบไม่เหนื่อย
ส่วน CPU ของเครื่องนี้เป็นรุ่นเก่า ถ้าโยนงานนี้ให้มัน ภาพจะกระตุกและเครื่องจะร้อน

**และนี่คือกับดักที่ทำให้เสียเวลาไปเป็นชั่วโมง** ในไฟล์ตั้งค่าเขียนไว้ชัด ๆ ว่า
"ให้ใช้การ์ดจอ" แต่เครื่องอาจกำลังใช้ CPU อยู่ก็ได้ เพราะไฟล์ระบบตัวหนึ่งหายไป
ไม่มีอะไรฟ้อง ไม่มีอะไรเตือน มันเขียนบันทึกไว้บรรทัดเดียวในไฟล์ที่ไม่มีใครเปิดอ่าน
แล้วเปลี่ยนไปใช้ CPU เงียบ ๆ ทุกอย่างดูเหมือนใช้งานได้ — แค่ช้าและร้อนโดยไม่มีสาเหตุ

โปรเจคนี้จึงมีเครื่องมือตรวจสุขภาพที่ **ไม่ยอมเชื่อไฟล์ตั้งค่า**
แต่ไปหาหลักฐานสองชั้นที่เป็นอิสระจากกันแทน: ซอฟต์แวร์โหลดตัวไหนขึ้นมาจริง
และการ์ดจอกำลังทำงานอยู่จริงหรือเปล่า

### แล้ว repo นี้คืออะไร

ตอนแรกมันคือสำเนาไฟล์ตั้งค่าของเครื่องเครื่องเดียว — มีประโยชน์กับคนคนเดียว

ตอนนี้มันคือ **เครื่องมือที่พาคนอื่นไปถึงจุดเดียวกัน** ประกอบด้วยสามส่วน:

1. **ก่อนเริ่ม — รายการคำถามที่ต้องหาคำตอบ ไม่ใช่คำสั่งให้ก๊อปวาง**
   เช่น *"การ์ดจอรุ่นนี้บีบอัดวิดีโอได้จริงไหม"* และ
   *"ตัวติดตั้งมีไฟล์ที่ทำให้มันทำงานมาให้ด้วยหรือเปล่า"* คุณต้องไปค้นหาคำตอบเอง
   ทุกคำถามในรายการนั้นมาจากความผิดพลาดจริงที่เคยเกิดขึ้นมาแล้ว
2. **ตอนติดตั้ง — สคริปต์ที่วางไฟล์ให้** พร้อมตัวตรวจสุขภาพที่พิสูจน์ว่าได้ผลจริง
3. **พอใช้งานได้แล้ว — ตัวที่เขียนคู่มือให้คุณ** ส่วนนี้แก้ปัญหาที่คนทำงานสายนี้
   เจอกันทุกคน คู่มือที่เขียนครั้งเดียวแล้วไม่เคยอัปเดต มันไม่ได้กลายเป็นหน้าว่าง
   แต่จะเริ่ม **โกหกคุณอย่างมั่นใจ** — มันบรรยายเครื่องที่ไม่มีอยู่แล้ว
   และคุณจะเชื่อมัน เพราะมันเป็นลายมือของคุณเอง

   เครื่องมือนี้จึงไปอ่านสภาพเครื่อง ณ ตอนนั้นจริง ๆ แล้วเขียนคู่มือใหม่ให้ —
   โดยเว้นช่องว่างไว้ตรงที่เครื่องตอบแทนคุณไม่ได้ เช่น *ทำไมถึงเลือกแบบนี้*
   หรือ *อะไรเคยพังตรงนี้บ้าง* ช่องว่างพวกนั้นแหละคือส่วนที่มีค่าที่สุด
   ตอนที่คุณกลับมาอ่านอีกหกเดือนข้างหน้า

### เรื่องความเป็นส่วนตัว

คู่มือของคุณมีชื่อเครื่อง ที่อยู่ในเครือข่าย และหมายเลขประจำอุปกรณ์อยู่ในนั้น
มันจึง **ไม่ถูกอัปโหลดขึ้นไปไหนเลย** เก็บอยู่ในเครื่องคุณเท่านั้น

แต่ถ้าอยากเอาไปให้คนอื่นดู มีสวิตช์ให้เปิด — มันจะสลับรายละเอียดที่ระบุตัวตน
ทุกตัวเป็นคำแทนก่อน ตัวอย่างคู่มือที่อยู่ใน repo นี้ก็สร้างด้วยวิธีนั้น

### สรุปเป็นประโยคเดียว

**โปรเจคนี้เปลี่ยนคอมที่ไม่มีจอ ให้กลายเป็นเดสก์ท็อปที่หยิบมาใช้จาก iPad ได้ทุกที่
โดยให้การ์ดจอทำงานหนักแทน CPU และไม่ต้องซื้ออุปกรณ์เสริมอะไรเลย —
แล้วมันยังเขียนและดูแลคู่มือให้คุณด้วย**

---

## สรุปเชิงเทคนิค

คอนฟิกที่ใช้งานจริงและทำซ้ำได้ สำหรับรัน [Sunshine](https://github.com/LizardByte/Sunshine)
เป็น **remote desktop ที่เรนเดอร์ด้วย GPU** บนเครื่อง Linux ที่ไม่มีจอ แล้วสตรีมไปยัง
[Moonlight](https://moonlight-stream.org/) (ในที่นี้คือ iPad รุ่นที่ 10 ผ่าน Tailscale)

สองอย่างที่ทำให้ build นี้ต่างจากคู่มือทั่วไป:

1. **ไม่ใช้ dummy HDMI dongle** — จอมีอยู่แค่ในตัว GPU เท่านั้น ไม่มีจอจริง ไม่มีปลั๊ก
   EDID emulator ไม่มีไฟล์ `CustomEDID` เราสั่งให้ NVIDIA X driver "เชื่อ" ว่ามีจอ
   digital flat panel ต่ออยู่ แล้ว framebuffer ของจอนั้นถูกจองไว้ใน **VRAM**
2. **GPU ทำงานทั้ง pipeline** — VRAM เก็บ framebuffer, NVIDIA DDX driver เรนเดอร์ลงไป
   และ **NVENC** (`h264_nvenc` / `hevc_nvenc`) เป็นตัว encode สตรีม CPU ไม่ต้องเรนเดอร์
   และไม่ต้อง encode เลย — เรื่องนี้สำคัญมาก เพราะ CPU ของเครื่องนี้คือ i3-4150
   ซึ่งถ้าต้อง encode H.264 ด้วยซอฟต์แวร์จะเอาไม่อยู่

นี่คือ **builder** ไม่ใช่ที่เก็บคอนฟิก คอนฟิกในนี้เป็นของจริง — คัดลอกจาก `/etc` และ
`~/.config` ของเครื่องที่ใช้งานได้จริงเมื่อ 2026-07-28 พร้อมตรวจสถานะสดแล้ว — แต่ตัวระบุ
ตัวตนทุกตัวเป็น placeholder และหน้าที่ของ repo นี้คือพาเครื่อง **ของคุณ** ไปให้ถึงจุดเดียวกัน
แล้ว **เขียน runbook ให้คุณเอง**:

```bash
DRY_RUN=1 ./scripts/install.sh   # ดูก่อน แล้วค่อยรันจริง
./scripts/healthcheck.sh         # ตรวจ 7 หมวดว่ารันบน GPU จริง
./scripts/gen-runbook.sh         # probe เครื่อง แล้วเติมลง template ของ runbook
```

runbook ที่สร้างออกมาถูก gitignore ไว้ เพราะมีชื่อเครื่อง ที่อยู่ และ MAC ของคุณอยู่ —
มันเป็นของคุณ ถ้าจะเผยแพร่ ใช้ `gen-runbook.sh --redact` ซึ่งจะแทนตัวระบุตัวตนทุกตัวด้วย
placeholder — และนั่นคือวิธีที่ example ใน repo นี้ถูกสร้างขึ้นมา
ดู [ตัวสร้าง runbook](#ตัวสร้าง-runbook)

> **ฉบับภาษาอังกฤษ: [`README.md`](README.md)**
> **ให้ agent เป็นคนทำ?** อ่าน [`AGENTS.md`](AGENTS.md) ก่อน
> runbook จริงที่เขียนเต็มแล้วอยู่ที่ [`runbook/example-th.md`](runbook/example-th.md)

---

## สารบัญ

- [โปรเจคนี้ทำอะไร (อธิบายแบบไม่มีศัพท์เทคนิค)](#โปรเจคนี้ทำอะไร-อธิบายแบบไม่มีศัพท์เทคนิค)
- [สรุปเชิงเทคนิค](#สรุปเชิงเทคนิค)
- [Placeholders](#placeholders)
- [สถานะที่ตรวจสอบแล้ว](#สถานะที่ตรวจสอบแล้ว)
- [สถาปัตยกรรม](#สถาปัตยกรรม)
- [มันทำงานยังไง](#มันทำงานยังไง)
  - [1. จอที่มีอยู่แค่ใน VRAM](#1-จอที่มีอยู่แค่ใน-vram)
  - [2. GPU encode กับกับดักที่ทำให้มันเงียบ ๆ ไม่ทำงาน](#2-gpu-encode-กับกับดักที่ทำให้มันเงียบ-ๆ-ไม่ทำงาน)
  - [3. headless เป็นค่าเริ่มต้น เรียก desktop เมื่อต้องใช้](#3-headless-เป็นค่าเริ่มต้น-เรียก-desktop-เมื่อต้องใช้)
- [โครงสร้าง repo](#โครงสร้าง-repo)
- [Dependencies](#dependencies)
- [การติดตั้ง](#การติดตั้ง)
- [ตัวสร้าง runbook](#ตัวสร้าง-runbook)
- [การใช้งานประจำวัน](#การใช้งานประจำวัน)
- [การเลือกความละเอียด](#การเลือกความละเอียด)
- [การตั้งค่าฝั่ง Moonlight](#การตั้งค่าฝั่ง-moonlight)
- [Health check](#health-check)
- [Troubleshooting](#troubleshooting)
- [การดูแลรักษา](#การดูแลรักษา)
- [หมายเหตุด้านความปลอดภัย](#หมายเหตุด้านความปลอดภัย)
- [ผลการตรวจระบบ 2026-07-28](#ผลการตรวจระบบ-2026-07-28)
- [แนวทางที่ตัดทิ้งไปแล้ว](#แนวทางที่ตัดทิ้งไปแล้ว)
- [แหล่งอ้างอิง](#แหล่งอ้างอิง)

---

## Placeholders

ตัวระบุตัวตนทุกอย่างของเครื่องต้นทางถูกแทนที่ก่อนเผยแพร่ ถ้าเจอค่าด้านล่างนี้ที่ไหนใน repo
แปลว่ามันคือ placeholder ไม่ใช่ของที่มีอยู่จริง

| Placeholder | แทนอะไร | ใส่ค่าจริงยังไง |
|---|---|---|
| `YOUR_USER` | บัญชี Linux ที่ Sunshine และ xfce รันอยู่ | `install.sh` แทนที่ด้วยผู้ใช้ที่เรียกสคริปต์ให้อัตโนมัติ |
| `YOUR_HOSTNAME` | ชื่อเครื่อง | `install.sh` แทนที่ด้วย `hostname` ให้อัตโนมัติ |
| `YOUR_TAILNET_IP` | ที่อยู่ Tailscale ของเครื่อง host | `install.sh` แทนที่ด้วย `tailscale ip -4` ให้ถ้ามี Tailscale |
| `CLIENT_TAILNET_IP` | ที่อยู่ Tailscale ของ iPad | มีไว้ในเอกสารเท่านั้น ไม่มีโค้ดไหนอ่าน |
| `192.168.1.x`, `192.168.1.10/.11` | LAN IP ที่ DHCP เคยแจกให้ | แก้ `csrf_allowed_origins` เอง |
| `.a` `.b` `.c` `.d` | เลข octet สุดท้ายที่ต่างกัน ในเรื่องเล่า "IP ย้ายอีกแล้ว" | มีไว้ในเอกสารเท่านั้น |
| `YOUR_WEBUI_USER` | ชื่อผู้ใช้สำหรับ login web UI ของ Sunshine | ตั้งด้วย `sunshine --creds` |
| `YOUR_SUDO_GROUP` | กลุ่มที่ให้สิทธิ์ passwordless sudo | ตามที่ตั้ง sudoers ของคุณเอง |
| `YOUR_NIC_MAC`, `YOUR_USB_WIFI_IFACE` | MAC ของ NIC แบบมีสาย และชื่อ interface USB WiFi (ซึ่งมี MAC ฝังอยู่ในชื่อ) | มีไว้ในเอกสารเท่านั้น |

`/run/user/1000` และ `user@1000.service` ก็ถูก `install.sh` เขียนใหม่ให้เป็น UID จริง
ของผู้ใช้เป้าหมายเช่นกัน

ส่วน `BusID` ของ Xorg, ความละเอียด, รายการ LAN ใน `csrf_allowed_origins`
และชื่อ output ของ `xrandr` ใน `apps.json` **ไม่ใช่** placeholder — เป็นค่าจริงที่ใช้งานได้ของเครื่องต้นทาง และคุณต้องแก้ให้ตรงกับ
ฮาร์ดแวร์ของตัวเอง ดู [การติดตั้ง](#การติดตั้ง)

---

## สถานะที่ตรวจสอบแล้ว

เก็บข้อมูลเมื่อ 2026-07-28 ขณะ stack รันอยู่ และ `scripts/healthcheck.sh` ผ่านทั้งหมด

| ส่วนประกอบ | ค่า |
|---|---|
| เครื่อง | `YOUR_HOSTNAME`, Ubuntu 26.04, kernel 7.0.0-28-generic |
| CPU | Intel i3-4150 — encode ด้วยซอฟต์แวร์ *ไม่ไหว* |
| GPU | NVIDIA GeForce GTX 1650 SUPER (Turing TU116), VRAM 4 GB |
| Driver | 595.71.05 (`nvidia-595-open`), CUDA 13.2 |
| Sunshine | 2026.516.143833 (`.deb` ของ Ubuntu **26.04**) |
| Display server | Xorg :0, NVIDIA DDX, จอเสมือน `DFP-0` → รายงานเป็น `DVI-D-0` |
| ความละเอียด | **1552×1072** (ดู [การเลือกความละเอียด](#การเลือกความละเอียด)) |
| Desktop | xfce4 |
| Capture | `capture = x11` |
| Encoder | `encoder = nvenc` → `Found H.264 encoder: h264_nvenc [nvenc]` ✅ |
| หน่วยความจำบน GPU | `Xorg` 78 MiB + `sunshine` 192 MiB ของ VRAM |
| เสียง | PipeWire + WirePlumber + pipewire-pulse (user units, เปิด linger) — virtual sink ของ Sunshine ขึ้นครบ default sink = `sink-sunshine-stereo` สถานะ RUNNING ✅ |
| การเชื่อมต่อ | Tailscale, host `YOUR_TAILNET_IP` |
| Client | iPad รุ่นที่ 10 (2360×1640), Moonlight iOS |
| Boot target | `multi-user.target` — **ไม่มี display manager ไม่มี desktop ตอนบูต** |

บรรทัดที่สำคัญที่สุดของทั้งระบบคือบรรทัดนี้:

```
Info: Found H.264 encoder: h264_nvenc [nvenc]
```

ถ้าวันไหนมันขึ้นเป็น `libx264 [software]` แปลว่า GPU ไม่ได้ถูกใช้ และดีไซน์ทั้งหมดนี้
ล้มเหลวไปเงียบ ๆ แล้ว — ดู [กับดัก](#2-gpu-encode-กับกับดักที่ทำให้มันเงียบ-ๆ-ไม่ทำงาน)

---

## สถาปัตยกรรม

```
┌────────────────────────┐
│  iPad รุ่นที่ 10        │  Moonlight (iOS)
│  2360×1640             │  tailnet CLIENT_TAILNET_IP
└───────────┬────────────┘
            │  H.264 / UDP   วิดีโอ 47998 · control 47999 · เสียง 48000
            │  ผ่าน Tailscale (WireGuard) — อยู่ LAN เดียวกันจะต่อ direct
            │  ออกนอกบ้านจะวิ่งผ่าน DERP relay ซึ่งคือเพดานแบนด์วิดท์จริง
            ▼
┌───────────────────────────────────────────────────────────────────┐
│ YOUR_HOSTNAME     tailnet YOUR_TAILNET_IP  (คงที่ — ใช้อันนี้)    │
│                   LAN 192.168.1.x         (DHCP — อย่าใช้)        │
│                                                                   │
│  ┌─────────────────────────────────────────────────────────────┐  │
│  │ desktop-sunshine.service   Sunshine 2026.516.143833          │  │
│  │   capture = x11   ────── อ่าน pixel จาก ────┐                │  │
│  │   encoder = nvenc                           │                │  │
│  └───────────────┬─────────────────────────────┼────────────────┘  │
│                  │ NVENC (h264_nvenc)          │                   │
│                  ▼                             ▼                   │
│  ┌──────────────────────────┐   ┌──────────────────────────────┐  │
│  │ GTX 1650 SUPER — 4 GB    │   │ desktop-xorg.service          │  │
│  │  · framebuffer อยู่ใน VRAM│◄──┤  Xorg :0 @ 1552×1072          │  │
│  │  · NVENC encode ด้วย HW  │   │  Device: BusID PCI:1:0:0      │  │
│  └──────────────────────────┘   │  ConnectedMonitor "DFP-0"     │  │
│                                 │   → ไม่มีจอจริง               │  │
│                                 │     ไม่มี dummy HDMI          │  │
│                                 └───────────┬──────────────────┘  │
│                                             │ PartOf=              │
│                                 ┌───────────▼──────────────────┐  │
│                                 │ desktop-xfce.service          │  │
│                                 │  xfce4 desktop session        │  │
│                                 └───────────────────────────────┘  │
│                                                                   │
│  ทั้ง 3 unit เป็น DISABLED ตอนบูต — สั่ง `gui-on` ถึงจะขึ้น         │
└───────────────────────────────────────────────────────────────────┘
```

---

## มันทำงานยังไง

### 1. จอที่มีอยู่แค่ใน VRAM

X server จะไม่ยอมสร้าง screen ถ้าไม่มีอะไรเสียบอยู่ และ Sunshine ก็ capture จอที่ไม่มีอยู่จริง
ไม่ได้ ทางแก้ที่คนทั่วไปใช้คือ **dummy HDMI dongle** (ปลั๊กที่มีชิป EDID อยู่ข้างใน ราคาไม่กี่
ร้อยบาท กินพอร์ต และต้องมีตัวจริงเสียบอยู่) หรือ **`CustomEDID`** ที่ dump มาจากจอจริง

build นี้ไม่ใช้ทั้งสองอย่าง — `etc/X11/xorg.conf.d/10-nvidia-headless.conf` ทำด้วย
option ของ NVIDIA driver 3 ตัว:

```
Option "ConnectedMonitor"  "DFP-0"
Option "ModeValidation"    "DFP-0: AllowNonEdidModes, NoEdidMaxPClkCheck, NoMaxPClkCheck,
                            NoHorizSyncCheck, NoVertRefreshCheck, NoVirtualSizeCheck,
                            NoTotalSizeCheck, NoDFPNativeResolutionCheck, NoMaxSizeCheck,
                            NoWidthAlignmentCheck"
Option "MetaModes"         "DFP-0: 1552x1072R +0+0"
```

- **`ConnectedMonitor "DFP-0"`** บังคับให้ driver ถือว่า digital flat panel ตัวที่ 0 ต่ออยู่
  โดยไม่สนใจผลการ hotplug detect — นี่คือหัวใจของ "ไม่ต้องมี dummy plug" ทั้งหมด
  เอกสารบางที่บอกว่า option นี้ deprecated บน driver ใหม่ แต่ **ยืนยันแล้วว่าใช้ได้จริง
  บน 595.71.05** กับฮาร์ดแวร์ชุดนี้
- เมื่อไม่มีจอก็ไม่มี EDID ดังนั้นทุกการตรวจสอบที่ปกติ driver จะเทียบกับ EDID ต้องถูกยกเว้น
  ทั้งหมด — นั่นคือที่มาของรายการ `ModeValidation` ที่ยาวเหยียด ใส่แค่ `AllowNonEdidModes`
  ตัวเดียวไม่พอ เพราะแต่ละ check ปฏิเสธ mode ด้วยเหตุผลของตัวเอง
- ตัว mode มาจาก **`Modeline`** ที่เราใส่เอง (สร้างด้วย `cvt -r`) จึงไม่ต้องมี EDID และ
  ไม่ต้องมีไฟล์ `CustomEDID` ที่ไหนเลย
- **`AllowEmptyInitialConfiguration "true"`** ทำให้ Xorg ขึ้นได้แม้ driver จะยังตัดสินว่า
  ไม่มีอะไรต่ออยู่
- **`BusID "PCI:1:0:0"`** ล็อก Xorg ไว้ที่การ์ด NVIDIA เครื่องนี้มี Intel iGPU อยู่ที่
  `00:02.0` ด้วย ถ้าไม่ล็อก Xorg อาจไปจับ Intel แทน แล้ว NVENC จะเอื้อมไม่ถึง
  ทั้งที่ทุกอย่าง *ดูเหมือน* ปกติดี

บรรทัด `Virtual 1552 1072` ในส่วน `Screen` เป็นตัวกำหนดขนาด framebuffer ซึ่ง NVIDIA driver
จะจองไว้ **ใน VRAM** — `nvidia-smi` แสดงว่า Xorg ถือไว้ ~78 MiB นั่นคือตัว desktop เอง
ที่อาศัยอยู่บนการ์ดจอ

**กฎหารด้วย 8 ลงตัว** — NVIDIA ปฏิเสธ mode ที่ความกว้าง (horizontal active) หารด้วย 8 ไม่ลงตัว
ความละเอียดเดิมของเครื่องนี้คือ 1180×820 ซึ่ง 1180 หารไม่ลง จึงต้องใช้ทั้ง
`NoWidthAlignmentCheck` **และ** แก้ `hactive` ด้วยมือ ส่วน 1552×1072 ปัจจุบันหารลงตัวทั้ง
สองด้าน `cvt -r 1552 1072 60` จึงให้ Modeline ที่สะอาดโดยไม่ต้องแก้มือ —
`scripts/gen-modeline.sh` คำนวณให้ทั้งหมด

### 2. GPU encode กับกับดักที่ทำให้มันเงียบ ๆ ไม่ทำงาน

`config/sunshine/sunshine.conf` สั้นมากโดยตั้งใจ:

```ini
capture = x11
encoder = nvenc
min_log_level = info
csrf_allowed_origins = https://YOUR_TAILNET_IP:47990, …
```

- **`capture = x11`** — บน NVIDIA ลำดับความเร็วคือ NvFBC > KMS > X11 และ X11 ช้าที่สุด
  ในสามอัน แต่เลือกใช้เพราะเข้ากันได้กว้างที่สุด และเพราะมันคือค่าที่แก้ปัญหาเดิมได้จริง
  (ดูด้านล่าง) สำหรับงาน desktop ทั่วไปถือว่าเพียงพอ ยังไม่มีเหตุผลต้องรีบเปลี่ยนจนกว่า
  จะรู้สึกหน่วงจริง ๆ
- **`encoder = nvenc`** — encode H.264/HEVC ด้วยบล็อกฮาร์ดแวร์เฉพาะบน GPU
- **`csrf_allowed_origins`** — Sunshine ตั้งแต่ v2026.516 จะปฏิเสธ request เข้า web UI
  จาก origin ที่ไม่อยู่ในลิสต์นี้ ต้องใส่ให้ครบทุกที่อยู่ที่อาจพิมพ์: tailnet IP, hostname,
  `localhost` และ LAN IP ทุกตัวที่ DHCP อาจแจกให้

> #### ⚠️ กับดัก: ตั้ง `encoder = nvenc` ไม่ได้แปลว่าใช้ GPU encode จริง
>
> ถ้า `libnvidia-encode.so.1` หายไป Sunshine จะขึ้น log ว่า `Cannot load
> libnvidia-encode.so.1` → `Encoder [nvenc] failed` แล้ว **ตกไปใช้ `libx264` บน CPU
> เงียบ ๆ** พอร์ตยัง listen ครบ ความละเอียดยังถูก capture ยังทำงาน สตรีมยัง "ใช้ได้" —
> แค่คุณภาพตกฮวบและ CPU ขึ้นเต็ม
>
> เกิดขึ้นเมื่อ driver ถูกติดตั้งแบบ **compute-only** (เช่น `libnvidia-compute-595`
> สำหรับงาน CUDA/LLM) แทนที่จะเป็น metapackage เต็ม วิธีแก้คือติดตั้ง encode library
> ให้ *ตรงเวอร์ชัน* กับ driver:
>
> ```bash
> sudo apt-get install -y libnvidia-encode-595 libnvidia-decode-595
> ```
>
> **ตรวจจาก log เสมอ อย่าตรวจจาก config:**
> ```bash
> grep -a 'Found H.264 encoder' ~/.config/sunshine/sunshine.log
> #  ต้องได้:  Found H.264 encoder: h264_nvenc [nvenc]
> #  ถ้าเจอ:   Found H.264 encoder: libx264 [software]  ← พัง
> ```
> `scripts/healthcheck.sh` ตรวจข้อนี้ให้ พร้อมตรวจว่า process `sunshine` โผล่ในรายการ
> process ของ `nvidia-smi` ด้วย — เป็นหลักฐานชิ้นที่สองที่ยืนยันว่า encode เกิดบน GPU จริง

### 3. headless เป็นค่าเริ่มต้น เรียก desktop เมื่อต้องใช้

systemd unit 3 ตัวใน `etc/systemd/system/`:

| Unit | รันในนาม | หน้าที่ |
|---|---|---|
| `desktop-xorg.service` | root | `Xorg :0` ด้วยคอนฟิก headless — ต้องเป็น root เพราะต้องใช้ `/dev/tty0` และ probe mode บน `/dev/dri` |
| `desktop-xfce.service` | `YOUR_USER` | `startxfce4` บน `:0` รอ socket `/tmp/.X11-unix/X0` ได้สูงสุด 30 วินาทีก่อนเริ่ม |
| `desktop-sunshine.service` | `YOUR_USER` | `/usr/bin/sunshine` หน่วง 5 วินาทีให้ xfce นิ่งก่อน capture จะ bind |

การออกแบบที่ควรรักษาไว้:

- **ทั้งสามตัวเป็น `disabled` ไม่ใช่ `enabled`** — เครื่องบูตเข้า `multi-user.target`
  ซึ่งเป็น CLI ล้วน stack ของ desktop จะขึ้นเฉพาะตอนที่จะสตรีมจริง ๆ ประหยัด RAM
  ไปประมาณ 500 MiB ในเวลาที่เหลือ สั่งขึ้นด้วย `gui-on` (ทำได้คำเดียวเพราะมี
  passwordless sudo อยู่แล้ว)
- **`PartOf=desktop-xorg.service`** บน xfce และ sunshine ทำให้การหยุด Xorg ลามไปหยุด
  ทั้งคู่ `gui-off` จึงหยุด unit เดียวพอ
- **ตั้ง `XDG_RUNTIME_DIR` และ `DBUS_SESSION_BUS_ADDRESS` ไว้ชัดเจน** ใน user unit
  ถ้าไม่มี Sunshine จะเอื้อมไม่ถึง PipeWire แล้วสตรีมจะเงียบสนิท ส่วน
  `loginctl enable-linger` รับประกันว่า `/run/user/1000` และ PipeWire user session
  มีอยู่ตั้งแต่บูต ก่อนที่ใครจะ login
- **ปล่อย user unit ที่มากับแพ็กเกจ Sunshine ให้ disabled ไว้โดยตั้งใจ** —
  `/usr/lib/systemd/user/app-dev.lizardbyte.app.Sunshine.service` ผูกกับ
  `graphical-session.target` ซึ่งเครื่องนี้ไม่มี (ไม่มี display manager) ถ้าเปิดจะไปชนกับ
  system unit ของเรา **อย่าไปแตะ**
- **บังคับโหลดโมดูล `uhid`** ผ่าน `etc/modules-load.d/60-sunshine.conf` เพื่อให้ Sunshine
  จำลอง gamepad DualSense ได้

---

## โครงสร้าง repo

```
.
├── README.md                     ← ฉบับภาษาอังกฤษ
├── README-th.md                  ← ไฟล์นี้
├── AGENTS.md                     ← วิธีที่ agent ควรใช้ repo นี้
├── etc/
│   ├── X11/
│   │   ├── xorg.conf.d/
│   │   │   └── 10-nvidia-headless.conf   ← จอเสมือนแบบไม่ใช้ dummy plug
│   │   └── Xwrapper.config               ← allowed_users=console, needs_root_rights=yes
│   ├── modules-load.d/
│   │   └── 60-sunshine.conf              ← โหลด uhid สำหรับจำลอง gamepad
│   └── systemd/system/
│       ├── desktop-xorg.service
│       ├── desktop-xfce.service
│       └── desktop-sunshine.service
├── config/sunshine/
│   ├── sunshine.conf                     ← capture / encoder / CSRF
│   └── apps.json                         ← รายการ app ของ Sunshine
├── shell/
│   └── gui-functions.sh                  ← gui-on / gui-off / gui-status / gui-log / gui-restart
├── scripts/
│   ├── install.sh                        ← วางคอนฟิก (แทน placeholder, สำรองไฟล์เดิม, ไม่ enable unit)
│   ├── healthcheck.sh                    ← ตรวจสุขภาพ stack 7 หมวด
│   ├── gen-modeline.sh                   ← คำนวณความละเอียด + Modeline จากขนาดจอ client
│   └── gen-runbook.sh                    ← probe เครื่อง แล้วเติมลง template ของ runbook
├── runbook/
│   ├── template.md                       ← โครง runbook มีช่อง {{TOKEN}} + จุด FILL
│   ├── template-th.md                    ← อันเดียวกัน ภาษาไทย
│   ├── example-generated.md               ← ผลดิบจาก generator ที่ redact แล้ว (หน้าตาก่อนเติม FILL)
│   ├── example-th.md                     ← runbook ที่โตเต็มที่หลังใช้งานมาหลายเดือน
│   └── RUNBOOK.md                        ← runbook ของ "คุณ" (gitignore)
└── docs/
    ├── build-plan-template.md            ← requirement R1–R7 ที่ต้องหาคำตอบก่อนติดตั้ง
    ├── build-plan-example-th.md          ← แผน build ของเครื่องอ้างอิง เป็นตัวอย่าง
    └── build-plan.md                     ← แผนที่ "คุณ" เติมเอง (gitignore)
```

**สิ่งที่ไม่อยู่ใน repo นี้โดยตั้งใจ:**

- `runbook/RUNBOOK*.md` และ `docs/build-plan.md` — ฉบับที่เติมค่าจริงแล้วมีชื่อเครื่อง
  ที่อยู่ และ MAC ของคุณอยู่ เก็บไว้ในเครื่องเท่านั้น
- `~/.config/sunshine/sunshine_state.json` (hash รหัสผ่าน web UI, salt และใบรับรองของ
  client ทุกเครื่องที่ pair ไว้) และ `~/.config/sunshine/credentials/` (CA key สำหรับ pairing)

ทั้งหมดอยู่ใน `.gitignore` แล้ว

---

## Dependencies

บนเครื่อง Ubuntu 26.04 ที่ยังไม่ได้ตั้งอะไร โดยเลข driver ต้องตรงกับที่ติดตั้งไว้
(ที่นี่คือ `595`):

```bash
# X server + NVIDIA display driver + input
sudo apt-get install -y xserver-xorg-core xserver-xorg-video-nvidia-595 \
                        xserver-xorg-input-libinput x11-xserver-utils

# สองตัวนี้ลืมง่ายที่สุด — ถ้าไม่มี NVENC จะตกไปใช้ CPU เงียบ ๆ
sudo apt-get install -y libnvidia-encode-595 libnvidia-decode-595

# Desktop
sudo apt-get install -y xfce4 xfce4-terminal

# เสียง (user session)
sudo apt-get install -y pipewire wireplumber pipewire-pulse
```

**Sunshine ต้องเป็น `.deb` ของ Ubuntu 26.04 เท่านั้น** — ตัวของ 24.04 link กับ
`libminiupnpc.so.17` ส่วน 26.04 มี `.so.21` ทำให้แพ็กเกจ 24.04 ตายตั้งแต่ตอนสตาร์ท

```bash
wget https://github.com/LizardByte/Sunshine/releases/latest/download/sunshine-ubuntu-26.04-amd64.deb
sudo apt-get install -y ./sunshine-ubuntu-26.04-amd64.deb
```

ผู้ใช้ที่รัน Sunshine ต้องอยู่ในกลุ่ม `video`, `input` และ `render` เพื่อให้ inject
คีย์บอร์ดกับเมาส์ได้

---

## การติดตั้ง

```bash
git clone <repo นี้> ~/sunshine-headless-vram
cd ~/sunshine-headless-vram

DRY_RUN=1 ./scripts/install.sh     # ดูก่อนว่าจะแตะอะไรบ้าง
sudo ./scripts/install.sh
```

`install.sh` จะคัดลอกคอนฟิกไปวาง (สำรองไฟล์ที่ทับเป็น `<ไฟล์>.bak-<เวลา>`), สั่ง
`daemon-reload`, เพิ่มบรรทัด `source` ของ shell helper ลง `~/.bashrc` และเปิด linger
มัน **ไม่ติดตั้งแพ็กเกจ** และ **ไม่ `systemctl enable` อะไรทั้งสิ้น** เพราะ
headless-by-default คือหัวใจของดีไซน์นี้

จากนั้นแก้ 3 อย่างให้ตรงกับเครื่องของคุณ:

1. **`BusID`** ใน `10-nvidia-headless.conf` — หาด้วย `lspci | grep -i nvidia`
   แล้วแปลง `01:00.0` เป็น `PCI:1:0:0`
2. **ความละเอียด** — `Modeline`, `MetaModes`, `Modes` และ `Virtual` ต้องตรงกันทั้งสี่จุด
   ใช้ `./scripts/gen-modeline.sh <กว้าง> <สูง> [สเกล]` ช่วยคำนวณ
3. **`csrf_allowed_origins`** ใน `sunshine.conf` — ใส่ tailnet IP, hostname และ LAN IP
   ที่เป็นไปได้ของคุณเอง

สุดท้าย:

```bash
source ~/.bashrc
gui-on
./scripts/healthcheck.sh

# ตั้งรหัส web UI แล้วค่อย pair เครื่อง client
sudo -u "$USER" env HOME="$HOME" sunshine --creds <username> <password>
```

ฝั่ง Moonlight ให้ Add PC ด้วย **tailnet IP** ของเครื่อง แล้วยืนยัน pairing ที่
web UI `https://<tailnet-ip>:47990`

---

## ตัวสร้าง runbook

runbook ที่เขียนครั้งเดียวแล้วไม่เคยสร้างใหม่จะกลายเป็นภาระ เพราะมันจะบรรยายเครื่องที่
ไม่มีอยู่แล้วอย่างมั่นใจ repo นี้จึงสร้าง runbook ของคุณจากเครื่องจริงแทน

### ก่อนติดตั้ง: รอบค้นข้อมูล

[`docs/build-plan-template.md`](docs/build-plan-template.md) เป็น **เอกสาร requirement
ไม่ใช่รายการคำสั่ง** ให้คัดลอกไปเป็น `docs/build-plan.md` (gitignore) แล้วตอบ R1–R7
ด้วยการค้นหาจริง ๆ

| | คำถามที่ต้องหาคำตอบด้วยการค้น |
|---|---|
| R1 | บล็อก encode ของ GPU รุ่นนี้ (SKU นี้เป๊ะ ๆ) ทำอะไรได้ — codec ไหน สถาปัตยกรรมอะไร ถูกตัดออกไหม |
| R2 | แพ็กเกจไหนให้ `libnvidia-encode.so.1` และ metapackage ที่เลือกดึงมันมาด้วยไหม |
| R3 | capture backend ที่เร็วที่สุดใช้ได้บนการ์ด consumer โดยไม่ต้อง patch ไหม |
| R4 | จอ client มีความละเอียดจริงเท่าไหร่ และแปลว่า host ควรตั้งเท่าไหร่ |
| R5 | build ของ distro ไหนที่ link กับ library ที่คุณมีจริง |
| R6 | แบนด์วิดท์ของเส้นทาง **relay** เป็นเท่าไหร่ — ไม่ใช่ตัวเลขของ direct |
| R7 | เครื่อง host มีที่อยู่ที่คงที่ให้ pair ไหม |

ทุกข้อมีความล้มเหลวจริงอยู่เบื้องหลัง โดยเฉพาะ R2 ที่ทำให้เครื่องอ้างอิงเสียเวลาเป็นชั่วโมง —
การติดตั้ง driver แบบ compute-only ให้ CUDA ที่ทำงานได้ `nvidia-smi` ที่ทำงานได้
และไม่มี encoder เลย ส่วนการตกไปใช้ CPU encode ประกาศตัวเองผ่าน log แค่บรรทัดเดียว

ตัวอย่างที่เขียนเต็มแล้วอยู่ที่ [`docs/build-plan-example-th.md`](docs/build-plan-example-th.md)

### หลังใช้งานได้แล้ว: สร้าง

```bash
./scripts/gen-runbook.sh              # -> runbook/RUNBOOK.md     (อังกฤษ)
./scripts/gen-runbook.sh --lang th    # -> runbook/RUNBOOK-th.md
./scripts/gen-runbook.sh --redact     # แทนตัวระบุตัวตนทุกตัวด้วย placeholder
```

มัน probe เครื่องให้ — CPU, GPU, driver, ที่อยู่ PCI ที่แปลงเป็นรูปแบบ `BusID` ของ Xorg แล้ว,
ความละเอียดใน config เทียบกับของจริง, เวอร์ชัน Sunshine, encoder ที่ตั้งไว้ *และที่โหลดจริง*,
สถานะ unit, พอร์ต, เสียง, เครือข่าย, firewall, เวอร์ชันแพ็กเกจ — แล้วฝังผล `healthcheck.sh`
เต็ม ๆ ลงไปด้วย ให้รันตอน stack เปิดอยู่

สองอย่างที่มันจะไม่ทำ:

- **ไม่รัน `sunshine --version`** เพราะ process Sunshine ตัวที่สองจะ truncate log ของ
  service ที่รันอยู่ รวมถึงบรรทัด encoder ด้วย เวอร์ชันจึงมาจาก `dpkg`
- **ไม่แต่งเนื้อหาเอง** template จะทิ้งช่อง `FILL` ไว้ตรงที่ probe ไม่ได้ — ทำไมเลือก
  ความละเอียดนี้, อะไรเคยกัดคุณบนเครื่องนี้, อะไรยังไม่ได้ยืนยัน ส่วนพวกนั้นคือส่วนที่มีค่า
  เมื่อกลับมาอ่านอีกหกเดือน และมีแต่คุณที่เขียนได้ สคริปต์จะบอกว่าเหลือกี่จุด

### การ redact

`--redact` เขียนผลลัพธ์ใหม่ด้วยชุด placeholder เดียวกับที่คอนฟิกใช้: ชื่อเครื่อง, ชื่อผู้ใช้,
MAC ของ NIC, ที่อยู่ tailnet และ RFC1918, ชื่อ interface `wlx…` (ซึ่งมี MAC ฝังอยู่ในชื่อ)
และ **ชื่อเครื่องอื่นในทีลเน็ต** ที่ติดมากับผล health check ข้อสุดท้ายพลาดง่ายมาก —
runbook ของคุณอาจทำชื่ออุปกรณ์ของคนอื่นหลุดได้โดยที่ไม่ได้เอ่ยถึงเครื่องตัวเองเลย

[`runbook/example-th.md`](runbook/example-th.md) คือหน้าตาของ runbook ที่โตเต็มที่ —
570 บรรทัด จัดหมวดตาม "อะไรพัง" ไม่ใช่ "มีอะไรบ้าง" และมีหัวข้อที่ลิสต์สิ่งที่พิสูจน์แล้วว่า
**ไม่ใช่** ต้นเหตุของความล้มเหลวครั้งก่อน อ่านอันนี้ก่อนเขียนของตัวเอง

---

## การใช้งานประจำวัน

`source shell/gui-functions.sh` จาก `~/.bashrc` (ตัวติดตั้งทำให้แล้ว) จากนั้น:

| คำสั่ง | ผลลัพธ์ |
|---|---|
| `gui-on` | สตาร์ท Xorg → xfce → Sunshine, รอ 8 วินาที แล้วแสดงสถานะ |
| `gui-off` | หยุด `desktop-xorg` — xfce กับ Sunshine ดับตามผ่าน `PartOf=` |
| `gui-status` | สถานะ unit, ความละเอียด, พอร์ตที่ listen, capture/encoder, การใช้ GPU |
| `gui-restart` | restart เฉพาะ Sunshine ไม่แตะ Xorg/xfce — คำสั่งที่ใช้บ่อยที่สุด |
| `gui-log [n]` | log `n` บรรทัดล่าสุด (ค่าเริ่มต้น 30) ของทุก unit `desktop-*` ใน boot นี้ |

ทั้งหมดเป็น **shell function** จึงมีอยู่เฉพาะใน interactive shell ถ้าเขียนเป็น script
ให้เรียก `systemctl start desktop-xorg desktop-xfce desktop-sunshine` ตรง ๆ
ถ้าเจอ `gui-on: command not found` แปลว่า shell ยังไม่ได้ source `.bashrc`

พอร์ต: **47984** (HTTPS), **47989** (HTTP), **47990** (web UI), **48010** (RTSP)
และระหว่างสตรีมจะมี UDP **47998** วิดีโอ / **47999** control / **48000** เสียง

---

## การเลือกความละเอียด

จอเสมือนของ host ควรเป็นสัดส่วนลงตัวกับจอของ client เพื่อให้ Moonlight ขยายด้วยตัวคูณ
ง่าย ๆ จะได้ไม่มีขอบดำและไม่เบลอจากการ resample

iPad รุ่นที่ 10 คือ 2360×1640

| ความละเอียด host | สเกลบน iPad | ข้อแลกเปลี่ยน |
|---|---|---|
| 1180×820 | **2×** พอดีเป๊ะ | คมที่สุด ตัวอักษรใหญ่สุด พื้นที่ทำงานน้อยสุด — ความกว้างหารด้วย 8 ไม่ลง ต้องแก้ `hactive` มือ |
| **1552×1072** ← ปัจจุบัน | ~1.52× | พื้นที่ทำงาน ~1.7 เท่าของ 1180×820, ขนาดองค์ประกอบ ~0.76 เท่า หารด้วย 8 ลงตัวทั้งสองด้าน `cvt -r` จึงให้ Modeline สะอาด อัตราส่วน 1.448 เทียบ iPad 1.439 |
| 1920×1320 | ~1.23× | พื้นที่เยอะสุด แต่องค์ประกอบเหลือ ~0.61 เท่า — เล็กเกินกว่าจะอ่านสบายบนจอ 10.9 นิ้ว |

1552×1072 คือค่ากึ่งกลางเลขคณิตของอีกสองค่า ปัดให้หารด้วย 8 ลงตัว DPI คงไว้ที่ 96
ไม่ใช้ scaling ของ OS

คำนวณของตัวเอง:

```bash
./scripts/gen-modeline.sh 2360 1640 2      # 2 เท่าพอดี → 1180x820
./scripts/gen-modeline.sh 2360 1640 1.52   # ค่าปัจจุบัน  → 1552x1080
```

สคริปต์จะพิมพ์บรรทัด `Monitor`, `MetaModes`, `Modes` และ `Virtual` ให้พร้อมวาง
ต้องแก้ **ครบทั้งสี่จุด** ไม่งั้น Xorg จะขึ้นด้วยขนาดที่ผิด — แล้ว restart ทั้ง stack
(`gui-off && gui-on`) ไม่ใช่แค่ Sunshine

---

## การตั้งค่าฝั่ง Moonlight

ข้อจำกัดจริง **ไม่ใช่** ตัว host และ **ไม่ใช่** LAN — อยู่บ้านต่อสาย gigabit เครือข่าย
ในบ้านไม่ใช่ประเด็นเลย แต่พอออกนอกบ้าน ทราฟฟิกจะวิ่งผ่าน **Tailscale DERP relay**
ซึ่งรายงานจากผู้ใช้ทั่วไปอยู่ที่ราว **2–15 Mbps** — ต่ำกว่า USB WiFi ถูก ๆ เสียอีก

| ค่า | แนะนำ | เหตุผล |
|---|---|---|
| Bitrate | **4000 kbps** (ลดเหลือ 2000–3000 ถ้ากระตุก) | desktop ที่ภาพนิ่งเป็นส่วนใหญ่ compress ได้ดีกว่าเกมมาก |
| FPS | **30** | พอเหลือเฟือสำหรับ editor และ terminal |
| Codec | **H.264** | เข้ากันได้กว้างสุด ส่วน HEVC ประหยัดแบนด์วิดท์กว่าถ้า client รองรับ (host มี `hevc_nvenc` อยู่แล้ว) |
| โหมดเมาส์ | **Touchscreen / remote-desktop** | นี่คือ desktop ไม่ใช่เกม |

เช็คว่า session จริงวิ่งทางไหน:

```bash
tailscale status | grep -i ipad
#  "direct 192.168.1.x:41641"  → ต่อตรง เต็มความเร็ว
#  "relay \"xxx-derp\""          → ผ่าน DERP โดน cap
```

ถ้าจะยกเพดานนี้ต้องตั้ง DERP server เอง หรือมี node ที่เน็ตดีมาทำ Peer Relay
ซึ่งเราไม่มีทั้งคู่ จึงยอมรับ DERP เป็นเพดานแล้วปรับ bitrate ให้อยู่ใต้มันแทน

> ⚠️ **ชี้ Moonlight ไปที่ tailnet IP เสมอ** (`YOUR_TAILNET_IP`) ห้ามใช้ LAN IP
> เครื่องนี้เคยได้ DHCP เป็น `.c`, `.a`, `.d` และ `.b` การ pair กับ LAN IP เก่า
> จะทำให้เจออาการงงมาก คือ Moonlight ค้างหน้า pairing โดยไม่มี error ขณะที่ web UI
> รายงานว่า pair สำเร็จแล้ว

---

## Health check

```bash
./scripts/healthcheck.sh
```

ตรวจ 7 หมวด คืน exit code 1 ถ้ามีอะไรไม่ผ่าน:

1. unit ทั้งสามตัว active (ถ้ายังไม่ขึ้น จะบอกแล้วออกด้วย 0 เพราะ "หยุดอยู่" เป็นสถานะปกติ)
2. ความละเอียดตรงกับที่ Xorg config กำหนด และมี output เสมือนต่ออยู่
3. พอร์ต Sunshine ครบทั้งสี่
4. **`h264_nvenc [nvenc]` ไม่ใช่ `libx264 [software]`** และ capture เป็น X11
5. ทั้ง `sunshine` และ `Xorg` ถือ VRAM อยู่ใน `nvidia-smi` — หลักฐานอิสระว่า GPU ทำงานจริง
6. PipeWire user unit active และเปิด linger
7. มี tailnet IP และแสดงรายการ peer ที่ pair ไว้

ถ้าปกติ บรรทัดสุดท้ายจะเป็น `All checks passed.`

---

## Troubleshooting

### บรรทัด log ที่ดูเหมือน error แต่ไม่ใช่

| ข้อความ | ความจริง |
|---|---|
| `Couldn't release NvFBC context from current thread` | เด้งตอน Sunshine probe encoder ตอนสตาร์ท — [LizardByte#363](https://github.com/LizardByte/Sunshine/issues/363) ยืนยันว่าข้ามได้ |
| `Could not open codec [av1_nvenc]` / `Provided device doesn't support required NVENC features` | Turing TU116 ไม่มี AV1 encoder — ถูกต้องตามฮาร์ดแวร์ ใช้ H.264/HEVC แทน |
| `cuda::cuda_t doesn't support any format other than AV_PIX_FMT_NV12` | ส่วนหนึ่งของการ probe เดียวกัน |
| `// Testing for available encoders, this may generate errors… //` | Sunshine บอกเองว่าให้ข้าม |

### อาการ → สาเหตุ

| อาการ | ตรวจอะไร |
|---|---|
| 🔴 `Found H.264 encoder: libx264 [software]` | `libnvidia-encode-<ver>` หาย — ติดตั้งแล้ว `gui-restart` ดูเหมือนปกติแต่รันบน CPU |
| Moonlight หาเครื่องไม่เจอ | `ss -tuln \| grep 47989` — สั่ง `gui-on` แล้วหรือยัง |
| Moonlight ค้างหน้า pairing แต่ web UI บอกสำเร็จ | IP ผิด — ใช้ tailnet IP ไม่ใช่ LAN IP เก่า |
| Web UI ขึ้น 401 หรือเบราว์เซอร์ปฏิเสธ | รหัสผิด หรือ origin ไม่อยู่ใน `csrf_allowed_origins` |
| `gui-on: command not found` | function อยู่ใน `.bashrc` — `source ~/.bashrc` หรือใช้ `systemctl` ใน script |
| `gui-on` หยุดถามรหัส sudo | passwordless sudo หายไป — สั่ง `sudo -v` ก่อน |
| ต่อได้แต่จอดำ | `DISPLAY=:0 xrandr` ได้ขนาดถูกไหม / xfce4-session ยังอยู่ไหม / encoder เป็น nvenc ไหม |
| `Initial Ping Timeout` กลับมา | `capture` ยังเป็น `x11` ไหม / มี `Creating encoder [h264_nvenc]` ใน log ของ session ไหม |
| กระตุก ภาพแย่ ตอนอยู่นอกบ้าน | `tailscale status \| grep ipad` — ถ้าเป็น `relay` แปลว่าโดน DERP cap ลด bitrate เหลือ 2000–3000, 30 fps, H.264 |
| ไม่มีเสียง | `systemctl --user is-active pipewire wireplumber pipewire-pulse` / `pactl list short sinks` / unit ของ Sunshine ตั้ง `XDG_RUNTIME_DIR` กับ `DBUS_SESSION_BUS_ADDRESS` ไหม |
| ภาพเบลอ หรือมีขอบดำบน client | mode ถูกปัด (เช่น 1180 → 1184) — ตรวจ Modeline กับ `NoWidthAlignmentCheck` |
| Xorg ไม่ยอมสตาร์ท | `/var/log/desktop-xorg.log` — มักเป็น `BusID` ผิด หรือ mode ถูกปฏิเสธ |
| รีบูตแล้ว `gui-on` ไม่ทำงาน | `journalctl -u desktop-xorg -b \| tail -40` — มักเป็น `user@1000.service` มาไม่ทัน |

### log อยู่ที่ไหน

```bash
~/.config/sunshine/sunshine.log             # ดูอันนี้ก่อนเสมอ
/var/log/desktop-xorg.log                   # ปัญหาเรื่องจอ/ความละเอียด

sudo journalctl -u desktop-sunshine -f      # Sunshine ตามเวลาจริง
sudo journalctl -b -u 'desktop-*' --no-pager   # ทั้ง stack เรียงตามเวลา
```

> ⚠️ **Sunshine จะ truncate `sunshine.log` ทุกครั้งที่มี process Sunshine สตาร์ท**
> การรัน `sunshine --version` (หรือ instance ที่สองใด ๆ) ขณะ service ทำงานอยู่
> จะล้าง log ของ service ที่รันอยู่ ให้ดูเวอร์ชันจาก `systemctl show desktop-sunshine`
> หรือ `dpkg -l sunshine` แทน ถ้าเผลอล้างไปแล้ว สั่ง `gui-restart` เพื่อให้บรรทัด
> encoder กลับมา

---

## การดูแลรักษา

### อัปเดต Sunshine

โหลด `.deb` ของ **Ubuntu 26.04** ตัวใหม่ แล้ว `apt-get install ./…` จากนั้น `gui-restart`
และรัน health check — `~/.config/sunshine/` ไม่ถูกแตะตอนอัปเกรด รหัสและเครื่องที่ pair
ไว้จึงอยู่ครบ

### อัปเดต NVIDIA driver — จุดเสี่ยงสูงสุดของระบบนี้

การอัปเดต driver อาจ:

- ถอน `libnvidia-encode-<เก่า>` ออกโดยไม่ลงตัวใหม่ให้ → **ตกไปใช้ CPU encode เงียบ ๆ**
- เปลี่ยนเวอร์ชัน DDX จน Xorg config โหลดไม่ได้
- ล้าง `nvidia-patch` ทิ้ง ถ้าวันหนึ่งมีการ patch เพื่อใช้ NvFBC

หลังแตะ driver **ทุกครั้ง**: `gui-off && gui-on && ./scripts/healthcheck.sh`
แล้วอ่านผลหมวดที่ 4 เป็นพิเศษ

### log โตเกิน

`sunshine.log` ไม่มี rotation ขนาดยังเล็ก (หลักสิบ KB) แต่โตไม่มีเพดานถ้าเปิดทิ้งไว้นาน ๆ
ถ้าจำเป็น:

```bash
: > ~/.config/sunshine/sunshine.log && gui-restart
```

### สร้างใหม่ทั้งหมด

stack นี้เคยถูก teardown ไปแล้ว 2 ครั้งจากงานอื่นที่ไม่เกี่ยวกัน วิธี rebuild: ติดตั้ง
[Dependencies](#dependencies) แล้ว `sudo ./scripts/install.sh` จากนั้นกู้
`sunshine_state.json` จาก backup ส่วนตัว หรือ pair client ใหม่

---

## หมายเหตุด้านความปลอดภัย

- **repo นี้เผยแพร่สาธารณะ จึงไม่มีตัวระบุตัวตนจริงอยู่เลย** — ที่อยู่ IP, ชื่อเครื่อง,
  ชื่อผู้ใช้ และ MAC ของ NIC ถูกแทนที่ด้วย [placeholder](#placeholders) ข้างบนทั้งหมด
  ถ้าคุณ fork ไปแล้ว commit ไฟล์ `/etc` กับ `~/.config` ของตัวเองที่ใส่ค่าจริงลงไป
  เท่ากับเอาที่อยู่และ MAC ของเครื่องคุณขึ้น repo สาธารณะ — เก็บไว้ใน repo private แทน
- **เลขเวอร์ชันในนี้คือ snapshot ณ วันที่ระบุ ไม่ใช่สถานะปัจจุบัน** ตาราง "สถานะที่ตรวจสอบแล้ว"
  บันทึกสิ่งที่รันอยู่บนเครื่องหนึ่งเมื่อ 2026-07-28 ไม่ได้บอกอะไรเกี่ยวกับเครื่องไหนในวันนี้
  ให้อ่านเป็นตัวอย่าง และอัปเดตเครื่องของคุณตามปกติไม่ว่าไฟล์นี้จะเขียนว่าอะไร
- **ห้าม commit** `sunshine_state.json` (hash รหัสผ่าน web UI + salt + ใบรับรองของ client
  ที่ pair ไว้) และ `credentials/` (CA key สำหรับ pairing) — ทั้งคู่อยู่ใน `.gitignore`
  แล้ว และตรวจแล้วว่า repo นี้ไม่มีทั้งสองอย่าง
- Sunshine bind พอร์ต TCP ทั้งสี่ที่ `0.0.0.0` แต่เครื่องนี้ **เปิด ufw อยู่** และอนุญาต
  เฉพาะ interface `tailscale0` กับ SSH จาก subnet ของ LAN เท่านั้น web UI จึงเข้าถึงได้
  ทาง tailnet ทางเดียว ซึ่งตรงตามเจตนา ถ้านำไปติดตั้งที่อื่นให้ทำ firewall แบบเดียวกัน —
  Sunshine web UI ที่ไม่มี firewall บน LAN คือหน้า login remote desktop ที่เปิดให้ทั้ง subnet
- web UI ใช้ certificate แบบ self-signed เบราว์เซอร์เตือนเป็นเรื่องปกติ ให้ตรวจ fingerprint
  แทนที่จะฝึกตัวเองให้กดข้ามทุกครั้ง
- `gui-on`/`gui-off` พึ่ง passwordless sudo ซึ่งเป็นความสะดวกที่ตั้งใจให้กับเครื่องส่วนตัว
  ผู้ใช้คนเดียว ไม่ใช่แพตเทิร์นที่ควรยกไปใช้บนเครื่องที่ใช้ร่วมกัน

---

## ผลการตรวจระบบ 2026-07-28

ตรวจเทียบเครื่องจริงกับไฟล์ชุดนี้ ไม่มีข้อไหนทำให้สตรีมพัง เป็นเรื่อง drift และรอยตำหนิเล็ก ๆ
บันทึกไว้เพื่อไม่ให้ต้องมาไล่หาใหม่

| # | สิ่งที่พบ | ผลกระทบ | สถานะใน repo นี้ |
|---|---|---|---|
| 1 | ~~`apps.json` → "Low Res Desktop" ชี้ไป `HDMI-1` ที่ไม่มีอยู่จริง~~ | — | **แก้แล้ว 2026-07-28** เป็นบั๊กสองตัวไม่ใช่ตัวเดียว: ชื่อ output ผิด (เครื่องนี้คือ `DVI-D-0`) **และ** `undo` คืนค่าเป็น `1920x1200` ซึ่งถ้ามันเคยรันจริงจะทิ้งจอไว้ผิดขนาดและทำ scaling ฝั่ง client พัง ตอนนี้เป็น `DVI-D-0` และ `undo` คืนเป็น `1552x1072R` ตามที่ตั้งไว้ ชื่อ output ขึ้นกับเครื่อง ให้แก้ตามของตัวเอง |
| 2 | `apps.json` → "Steam Big Picture" มีอยู่ แต่ไม่ได้ติดตั้ง Steam | รายการค้างในลิสต์ app ฝั่ง client | คงไว้ตามเดิมตามที่ผู้ดูแลระบุ — ไม่ได้ใช้ Steam และรายการนี้ไม่มีผลเสีย |
| 3 | `gui-status` เดิมใน `~/.bashrc` พิมพ์ว่า `expect 1180x820` ซึ่งค้างมาตั้งแต่ก่อนเปลี่ยนความละเอียดเป็น 1552×1072 เมื่อ 2026-07-28 | ผลตรวจสุขภาพชวนเข้าใจผิด | **แก้แล้ว** — `shell/gui-functions.sh` อ่านค่าที่ควรเป็นจาก Xorg config แทนการ hardcode |
| 4 | มี `/etc/X11/xorg.conf.d/10-nvidia-headless.conf.bak-20260727` ค้างอยู่ในไดเรกทอรีคอนฟิกจริง | ไม่มีผล — Xorg อ่านอัตโนมัติเฉพาะไฟล์ `*.conf` และ unit ก็ส่ง `-config` ระบุไฟล์ตรง ๆ อยู่แล้ว แต่รกตา | กันไว้ด้วย `.gitignore` |
| 5 | `runbook/example-th.md` ยังเขียนว่า 1180×820 ทั้งฉบับ | runbook ขัดกับระบบที่รันอยู่จริง | เก็บไว้ตามต้นฉบับในฐานะเอกสารประวัติ — ให้ยึด README นี้เป็นหลักเรื่องความละเอียด |
| 6 | `sunshine.log` ไม่มี rotation | โตไม่มีเพดานเมื่อเปิดทิ้งไว้นาน | บันทึกไว้ในหัวข้อ [การดูแลรักษา](#การดูแลรักษา) |
| 7 | ~~ยังไม่เคยทดสอบว่ารอดรีบูต~~ | — | **ปิดแล้ว 2026-07-28** เครื่องรีบูตเมื่อ 2026-07-26 คือ 9 วันหลังเขียน unit และ stack ขึ้นหลังบูต 97 วินาที พิสูจน์สองอย่างพร้อมกัน: unit รอดรีบูต และ **ไม่ได้** auto-start เอง ซึ่งตรงตามที่ออกแบบไว้ |
| 8 | ~~ยังไม่เคยยืนยันเสียง end-to-end~~ | — | **ปิดแล้ว 2026-07-28** ผู้ใช้ยืนยันว่าเสียงทำงานเต็มที่ระหว่าง session จริง และตรวจซ้ำที่เครื่องพบว่า virtual sink ของ Sunshine ขึ้นครบ default sink = `sink-sunshine-stereo` สถานะ `RUNNING` ไม่ใช่ `auto_null` แบบที่บันทึกเดิมเขียนไว้ |

นอกจากนี้ตรวจแล้วสะอาดหมด: unit ทั้งสามตัว active, 1552×1072 ตรงกับคอนฟิกจริง,
พอร์ต listen ครบสี่, ยืนยัน `h264_nvenc [nvenc]`, ทั้ง `Xorg` (78 MiB) และ `sunshine`
(192 MiB) อยู่ใน VRAM จริง, PipeWire ขึ้นพร้อม linger, ufw จำกัดไว้ที่ tailnet
และ user unit ของแพ็กเกจ Sunshine ยัง disabled อย่างถูกต้อง

---

## แนวทางที่ตัดทิ้งไปแล้ว

บันทึกไว้เพื่อไม่ให้กลับมาถกซ้ำ

| แนวทาง | ทำไมถึงไม่เอา |
|---|---|
| **Dummy HDMI dongle** | นี่คือประเด็นหลักของ build นี้ — กินพอร์ต ต้องเข้าถึงเครื่องจริง ในขณะที่ `ConnectedMonitor` ทำงานเดียวกันได้ด้วยซอฟต์แวร์ |
| **`CustomEDID`** (วิธีของคู่มือทั่วไป) | ไม่จำเป็นเมื่อมี `ConnectedMonitor` + `Modeline` ที่ระบุเอง + `ModeValidation` ที่ผ่อนแล้ว ลด binary blob ที่ต้องพกไปอีกหนึ่งชิ้น |
| **NvFBC capture** (เร็วที่สุด) | NVIDIA ล็อก NvFBC ไว้เฉพาะการ์ดสาย Quadro/datacenter — GTX 1650 SUPER ต้องใช้ [`keylase/nvidia-patch`](https://github.com/keylase/nvidia-patch) ซึ่งถูกล้างทุกครั้งที่อัปเดต driver `capture = x11` เร็วพอสำหรับงาน desktop และนี่ยังเป็นสาเหตุที่เป็นไปได้มากที่สุดของอาการ "video encoder ไม่เริ่ม" รอบก่อน |
| **display manager (lightdm/gdm)** | จะสตาร์ท desktop ตอนบูต ซึ่งขัดกับ headless-by-default — เครื่องนี้ไม่ได้ติดตั้ง `lightdm` และ default target คือ `multi-user.target` |
| **user unit ที่มากับแพ็กเกจ Sunshine** | ผูกกับ `graphical-session.target` ซึ่งไม่มีเมื่อไม่มี display manager — ปล่อย disabled ไว้ |
| **VNC / xrdp** | เรนเดอร์ด้วย CPU ตรงข้ามกับข้อกำหนดของดีไซน์นี้ |
| **Parsec** | ไม่มี client บน iOS |
| **RustDesk** | pipeline ด้อยกว่าสำหรับการใช้งานแบบนี้ |
| **โทษเน็ต** | พิสูจน์แล้วว่าไม่ใช่ — อาการ `Initial Ping Timeout` รอบแรกมี audio UDP ไหลปกติ ขณะที่ video (47998) และ control (47999) ไม่มีอะไรเลย เพราะ server ไม่เคยสร้าง video encoder ตั้งแต่ต้น ทดสอบปิดเสียง ลด bitrate ปิด ufw และเลี่ยง Tailscale แล้วไม่มีอะไรเปลี่ยน พอตั้ง `capture = x11` ก็หายทันที |

---

## แหล่งอ้างอิง

- [Sunshine (LizardByte)](https://github.com/LizardByte/Sunshine) — ซอฟต์แวร์ฝั่ง host
- [Moonlight](https://moonlight-stream.org/) — ฝั่ง client
- [LizardByte/Sunshine#363](https://github.com/LizardByte/Sunshine/issues/363) — ข้อความ NvFBC context ที่ข้ามได้
- [keylase/nvidia-patch](https://github.com/keylase/nvidia-patch) — ปลดล็อก NvFBC ถ้าวันหนึ่งต้องใช้
- [NVIDIA Linux driver README — Xorg options](https://download.nvidia.com/XFree86/Linux-x86_64/595.71.05/README/xconfigoptions.html) — `ConnectedMonitor`, `ModeValidation`, `MetaModes`
- [Tailscale DERP relay servers](https://tailscale.com/kb/1232/derp-servers) — เพดานแบนด์วิดท์จริงเมื่ออยู่นอกบ้าน
- [`runbook/example-th.md`](runbook/example-th.md) — runbook ปฏิบัติการภาษาไทยฉบับเต็ม
