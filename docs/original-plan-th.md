# Remote Desktop: iPad (10th gen) → YOUR_HOSTNAME (headless Linux + NVIDIA)

> **ไฟล์นี้คือ single source of truth ของงาน remote desktop นี้** — อ่าน/แก้ได้ตลอด กัน agent (และคน) ลืม
> สร้าง: 2026-07-18 | ปรับปรุงล่าสุด: 2026-07-19
> เครื่อง: `YOUR_HOSTNAME` (Linux, NVIDIA GTX 1650 SUPER, i3-4150) — ดู [[homelab-architecture]]
> Memory ที่เกี่ยวข้อง: `sunshine-headless-setup.md` (บทเรียน+gotchas จากรอบก่อน)
>
> 🔨 **UPDATE 2026-07-19:** stack ถูก teardown หมด → rebuild ใหม่ทั้งหมด (สำเร็จ).
> - **บทเรียนใหม่:** เครื่องติดตั้ง driver compute-only → ขาด `libnvidia-encode.so.1` → NVENC fallback เป็น software encode โดยเงียบ (ดู runbook §3.3)
> - **Network เปลี่ยน:** USB WiFi เป็น primary, wired ปิด. ใช้ iPad **นอกบ้านเป็นหลัก** → bottleneck จริง = **DERP relay (~2–15 Mbps)** ไม่ใช่ WiFi (72 Mbps). Bitrate ~3–4 Mbps
> - **Mode เปลี่ยน:** default = headless CLI + `gui-on`/`gui-off` alias (ไม่ auto-start ตอน boot แล้ว — ประหยัด RAM)

---

## 1. เป้าหมาย & ข้อจำกัด (Goal & Constraints)

- **เป้าหมาย:** remote เข้า Linux แบบ desktop ที่ render ด้วย **GPU** (offload CPU i3-4150 ที่อ่อน) ควบคุมจาก **iPad gen 10**
- **Client หลัก:** iPad 10th gen (iPadOS) ผ่าน **Moonlight**
- **เส้นทางหลัก:** remote จากนอกบ้านผ่าน **Tailscale** — stack: `iPad → Tailscale → router main → sub-router → Linux(wired enp3s0)`
- **ข้อจำกัดตายตัว:**
  - ❌ ไม่มีจอจริง และ **ไม่ใช้ dummy HDMI** (เคสไม่ฟิต) → ต้องใช้ virtual display
  - ✅ ต้อง GPU-rendered (ไม่เอา CPU software render แบบ VNC/xrdp)

---

## 2. ข้อเท็จจริงฮาร์ดแวร์ (Hardware facts — ยืนยันแล้ว)

### จอ iPad 10th gen (A14, 2022)
| ค่า | สเปค |
|---|---|
| Resolution | **2360 × 1640 px** |
| ขนาด | 10.9" Liquid Retina |
| ความละเอียด | 264 PPI |
| Aspect ratio | 59:41 (~1.439, ใกล้ 4:3) |
| Refresh | 60 Hz |

### Host resolution ที่เลือก = **1180 × 820**
- = 2360÷2 × 1640÷2 → Moonlight บน iPad **integer-scale 2×** พอดี → เต็มจอ ไม่มีขอบดำ, aspect ตรง, ตัวอักษรขนาดสบายตา (ไม่ต้องตั้ง OS scaling)
- ตั้งผ่าน NVIDIA **MetaMode + Modeline** (ไม่พึ่ง EDID mode) — ดูรายละเอียดใน memory `sunshine-headless-setup.md`

---

## 3. เทคโนโลยีที่เลือก & เหตุผล (Decision)

**Moonlight + Sunshine** — เพราะเป็น **ตัวเดียว**ที่ทำ GPU-accelerated streaming เข้า **iOS/iPadOS** ได้ในปี 2026:
- **Parsec** → ไม่รองรับ iOS (ติดตั้งบน iPad ไม่ได้) ❌
- **RustDesk** → GPU/NVENC pipeline ยังไม่ดีเท่า, latency/quality แพ้ Moonlight ❌
- **VNC / xrdp / NoMachine** → CPU-bound หรือไม่ได้ใช้ NVENC เต็มที่ ❌ (ผิดข้อจำกัด GPU)
- **Moonlight+Sunshine** → open-source, NVENC (h264/hevc), 4K120 ได้, latency ต่ำสุด ✅

**สรุป: ยึด Sunshine/Moonlight ต่อ — ต้องแก้ให้ทำงาน ไม่ใช่เปลี่ยนเครื่องมือ**

---

## 4. ประวัติ & สิ่งที่ตัดออกแล้ว (ผลจาก session 2026-07-18)

Video streaming **ทำงานได้ดี** (คุมเมาส์/คีย์บอร์ดได้) — แต่พอเจอปัญหาก็ขึ้น:
`Error: Initial Ping Timeout` (~30s) → `Fatal: Hang detected! ... core dumped` → Moonlight ขึ้น "RTSP handshake failed" / "network connection was lost"

**Packet capture:** server→iPad ยิง UDP ~3000 แพ็กเก็ต (audio 48000) แต่ iPad→server กลับมา ~20 แพ็กเก็ต — **video (47998) & control (47999) ไม่ไหลเลย**

### ❌ ตัดออกแล้ว (พิสูจน์แล้ว — อย่ากลับไปโทษอีก):
- **audio** — ปิดสนิท (`PULSE_SERVER=/dev/null`) แล้วยัง timeout+crash เหมือนเดิมทุกอย่าง
- **bitrate** — ลดแล้วไม่เปลี่ยน
- **host firewall (ufw)** — เปิด `tailscale0` หมด, kernel log ไม่มี block UDP streaming
- **Tailscale** — ปิด Tailscale ต่อ LAN ตรงก็ fail เหมือนกัน
- **hardcoded PIN / custom logic** — state สะอาด ไม่มี

---

## 5. 🎯 สมมติฐานนำ (LEADING HYPOTHESIS): Video Capture ไม่เริ่มตอน session

> ⚠️ **แก้ไข 2026-07-18 (verification pass):** หลักฐานข้อ 1–2 เดิมในเอกสารนี้ **อ้างผิด** — ตรวจสอบตัวจริงแล้วดังนี้

**หลักฐานที่ตกไป (อย่าใช้อ้างอีก):**
- ~~GitHub issue #4908 อาการตรงเป๊ะ~~ → อ่านตัวจริงแล้ว: เป็น **AMD RX 6600 + Mesa 26.0.1→26.0.3 regression บน Arch**, capture = **KMS ไม่ใช่ NvFBC** (NvFBC เป็นของ NVIDIA เท่านั้น), ปิดแบบ *closed as not planned / stale*, **ไม่มี workaround ในอิชชู** — ข้อความ "NvFBC confirmed as a source of problems" **ไม่มีอยู่จริง**
- ~~log `Couldn't release NvFBC context from current thread`~~ → [issue #363](https://github.com/LizardByte/Sunshine/issues/363) ยืนยันว่าเป็น log ที่เด้งตอน Sunshine probe encoder ตอน startup, **safe to ignore** ไม่ใช่สัญญาณว่าพัง

**หลักฐานที่ยังแข็ง (เก็บเอง — นี่คือฐานจริงของสมมติฐานนี้):**
1. session จริง **ไม่มี "Creating encoder" ของ video เลย** มีแต่ Opus/audio → video encode/capture ไม่เคยเริ่ม
2. packet capture: audio UDP (48000) ไหลปกติ แต่ video (47998) + control (47999) ไม่ไหลเลย → สอดคล้องกับข้อ 1 (server ไม่มีอะไรจะส่ง ไม่ใช่ network กิน packet)

**🆕 คำอธิบายใหม่ที่น่าจะเป็นต้นเหตุจริง — NvFBC ไม่ available บน consumer GPU:**
- **NvFBC ถูก NVIDIA ล็อกไว้เฉพาะ GPU สาย Quadro/datacenter** — GTX 1650 SUPER เป็น consumer GPU → ใช้ NvFBC ไม่ได้ **เว้นแต่ patch driver** ด้วย [`keylase/nvidia-patch`](https://github.com/keylase/nvidia-patch) → `patch-fbc.sh`
- ✅ ตรวจแล้ว: driver **595.71.05** ของเรา **อยู่ในลิสต์ที่ `patch-fbc.sh` รองรับ**
- → รอบก่อนที่ video capture ไม่เริ่ม **อาจเพราะ NvFBC ถูกเลือกแต่ init ไม่สำเร็จ** โดยไม่ fallback สะอาด

### capture methods (NVIDIA Linux) — performance: NvFBC > KMS > X11
| Method | เร็ว | หมายเหตุ |
|---|---|---|
| `nvfbc` | เร็วสุด | proprietary GPU framebuffer capture — **ต้อง patch driver ก่อน** (consumer GPU ถูกล็อก) → `patch-fbc.sh`; รองรับ 595.71.05 ✅ |
| `kms` | เร็ว | ต้อง `setcap cap_sys_admin+ep`; **อาจไม่ทำงานถ้ามี X11 session active** (เรารัน Xorg :0 อยู่ → ต้องทดสอบ) |
| `x11` | ช้าสุด | เสถียร/รองรับกว้างสุด — ใช้เป็น baseline พิสูจน์ทฤษฎี |

**ตั้งค่าใน `sunshine.conf`:** `capture = x11` (หรือ `kms` / `nvfbc`)

---

## 6. สมมติฐานรอง (SECONDARY): Network instability

ยังเป็นไปได้ (แต่ลำดับรองจากข้อ 5):
- Moonlight ขึ้น "network connection was lost" กลางการ pair
- LAN ping ไป iPad: 0% loss แต่ **jitter สูงถึง 46ms** (mdev 8.4ms) ผ่าน WiFi
- user เพิ่ง**เปลี่ยน network topology (ย้าย router + เพิ่ม sub-router)** ก่อนปัญหาเริ่ม
- **ต้องเช็ค:** sub-router เป็น bridge/repeater/AP mode แบบไหน? มี packet loss ตอนโหลดหนักไหม (ไม่ใช่แค่ idle ping)? ลอง client แบบต่อสาย LAN ล้วน?

---

## 7. แผนดำเนินการ (PLAN — ทำตามลำดับ)

> # ✅ แก้ได้แล้ว (2026-07-18 13:50) — งานดีบักในไฟล์นี้จบแล้ว
>
> **สาเหตุจริง = capture method** ตั้ง `capture = x11` แล้วหายทันที
> ยืนยัน: stream ผ่าน **Tailscale** (iPad `CLIENT_TAILNET_IP`) ต่อเนื่อง 4.5 นาที
> log ขึ้น `CLIENT CONNECTED` + `Creating encoder [h264_nvenc]` **ไม่มี `Initial Ping Timeout`, ไม่มี `Hang detected`**
> → สมมติฐานรอง "network instability" (§6) **ตกไป** — เส้นทาง Tailscale/sub-router ไม่ใช่ปัญหา
>
> 👉 **ไฟล์นี้เป็นบันทึกประวัติการดีบักแล้ว — สำหรับการใช้งาน/ดูแล/อัปเดต ให้ไปที่ [`remote-ipad-gen10-runbook.md`](remote-ipad-gen10-runbook.md)**
>
> 🔴 **งานค้างสำคัญ: ยังไม่มี systemd unit — รีบูตแล้ว stack ตายหมด** (ดู runbook §6)

<details>
<summary>บันทึกสถานะระหว่างทาง (2026-07-18 12:31)</summary>

> ### 📍 สถานะปัจจุบัน (2026-07-18 12:31) — Phase 0 เสร็จ, รอเทส Phase 1
> - ✅ Xorg `:0` รันอยู่ที่ **1180×820 เป๊ะ** (`/etc/X11/xorg.conf.d/10-nvidia-headless.conf`)
>   - **ไม่ได้ใช้ CustomEDID** — ใช้ `ConnectedMonitor "DFP-0"` + `ModeValidation` + hand-written Modeline แทน (ไม่ต้องหาไฟล์ EDID)
>   - ⚠️ **gotcha ใหม่:** 1180 **ไม่ใช่ผลคูณของ 8** → `cvt` ปัดเป็น 1184 เสมอ **ต้องใส่ `NoWidthAlignmentCheck`** ใน ModeValidation ถึงจะผ่าน
> - ✅ xfce4 รันบน `:0`
> - ✅ Sunshine **2026.516.143833** (deb ของ 26.04) ติดตั้งแล้ว, ports 47984/47989/47990/48010 listening
> - ✅ **`capture = x11` → log ขึ้น `Screencasting with X11` + `Found H.264 encoder: h264_nvenc` + `hevc_nvenc`**
>   → **video encoder เริ่มได้แล้ว ซึ่งคือสิ่งที่หายไปตอน session ที่พัง** (สัญญาณดีมากต่อสมมติฐานข้อ 5)
> - ⏳ **ยังไม่ยืนยัน** จนกว่าจะ pair จาก iPad จริงแล้วไม่เจอ Initial Ping Timeout
> - หมายเหตุ: ตอนนี้รันแบบ **manual (nohup) ยังไม่ทำ systemd service** — ตั้งใจ เพื่อให้ log สะอาด/รีสตาร์ทง่ายระหว่างทดสอบ จะทำ service หลัง Phase 1 ผ่าน
> - web UI creds: user `YOUR_WEBUI_USER` (รหัสอยู่ใน scratchpad ของ session)

</details>

### Phase 0 — Rebuild baseline (สภาพเครื่องตอนนี้ = สะอาด/ถอด Sunshine หมดแล้ว)
- [ ] สร้าง headless display stack ใหม่ตามคู่มือ **Mark Hamilton** (`markhamilton.info/headless-nvidia-4k120hz-streaming-on-ubuntu-24-04`) + memory `sunshine-headless-setup.md`
  - Xorg :0 (root) + CustomEDID + **MetaMode/Modeline 1180×820** + xfce4 + Sunshine ผ่าน `desktop.service`
  - โหลด `uinput`, ทำ groups `input,video,render` เป็น static (usermod) — จำเป็นต่อ input injection
- [ ] ติดตั้ง Sunshine — **ต้องเป็น `sunshine-ubuntu-26.04-amd64.deb` เท่านั้น**
  - ⚠️ deb ของ 24.04 **พังทันทีบน Ubuntu 26.04**: `libminiupnpc.so.17: cannot open shared object file` ([issue #5058](https://github.com/LizardByte/Sunshine/issues/5058))
  - stable ล่าสุด (ตรวจ 2026-07-18) = **v2026.516.143833** — เป็นเวอร์ชันแรกที่มี build ของ Ubuntu 26.04 (PR #5051) และมี **critical security fix** (GHSA-ph75-mgxh-mv57) + CSRF protection ใหม่

### Phase 1 — 🎯 ทดสอบ capture method (จุดชี้ขาด — ทำก่อนเลย)
- [ ] ตั้ง **`capture = x11`** ใน `~/.config/sunshine/sunshine.conf` (baseline เสถียรสุด)
- [ ] Pair + **สตรีมวิดีโอล้วน** → **เห็นภาพ desktop + ไม่ Initial Ping Timeout?**
  - ✅ ได้ → **ยืนยันว่าเป็น capture method** (ไม่ใช่ network!) → ไป Phase 2
  - ❌ ยัง timeout → เป็น network/อื่น → ไป Phase 3 (network)
- [ ] ถ้า x11 เวิร์ก ลองไต่ขึ้น: `capture = kms` (setcap cap_sys_admin) เพื่อ performance ดีขึ้น (ระวัง X11 active อาจชน)

### Phase 2 — Optimize (หลังวิดีโอเวิร์ก)
- [ ] เทียบ latency/CPU: x11 vs kms vs nvfbc
- [ ] ค่อยเพิ่ม **audio** กลับ (PipeWire: launch Sunshine ด้วย `XDG_RUNTIME_DIR=/run/user/1000` + `DBUS_SESSION_BUS_ADDRESS=...`) แล้วเทสต์ว่าไม่ทำให้พัง
- [ ] tune bitrate ต่อ host (LAN สูง / Tailscale ต่ำ ~5-8 Mbps)

### Phase 3 — Network (ถ้า Phase 1 ยัง fail แม้เปลี่ยน capture)
- [ ] ตรวจ sub-router mode (bridge vs NAT/repeater) — double-NAT ทำ hole-punch พัง
- [ ] วัด packet loss ตอนโหลด (iperf3 UDP) ไม่ใช่แค่ ping idle
- [ ] ทดสอบ client ต่อสาย LAN ล้วน เทียบ WiFi

---

## 8. Cheat-sheet (คำสั่ง/ค่าที่ใช้บ่อย)

```bash
# capture method — ตัวแปรสำคัญสุดที่จะลอง
#   ~/.config/sunshine/sunshine.conf:
#   capture = x11          # baseline เสถียร
#   capture = kms          # + sudo setcap cap_sys_admin+ep $(which sunshine)
#   capture = nvfbc        # เร็วสุด แต่คือตัวที่สงสัยว่าพัง

# csrf (ต้องมีถ้าจะเข้า web UI :47990 จาก LAN/Tailscale — IP ปัจจุบัน .b)
#   csrf_allowed_origins = https://192.168.1.x:47990, https://YOUR_TAILNET_IP:47990, https://YOUR_HOSTNAME:47990, https://localhost:47990

# Headless PIN pairing ผ่าน API (ได้ผลชัวร์ ไม่ต้องพึ่ง web UI/ไม่มี CSRF):
#   ต้องรันตอน Moonlight เปิด dialog PIN ค้างอยู่ (pending) — ใช้ retry loop กันพลาดจังหวะ
TMPPASS='<web-ui-password>'
for i in $(seq 1 20); do
  r=$(curl -sk -u "YOUR_WEBUI_USER:$TMPPASS" -X POST https://localhost:47990/api/pin \
      -H 'Content-Type: application/json' -d '{"pin":"NNNN","name":"ipad-10th"}')
  echo "$r"; echo "$r" | grep -q '"status":true' && break; sleep 2
done
#   ตั้ง/รีเซ็ต web creds:  sudo -u YOUR_USER env HOME=/home/YOUR_USER sunshine --creds YOUR_WEBUI_USER <pass>

# ports: TCP 47984(https) 47989(http) 47990(webUI) 48010(rtsp) | UDP 47998(video) 47999(control) 48000(audio)
# IPs: LAN wired enp3s0 = 192.168.1.x | tailnet = YOUR_TAILNET_IP (YOUR_HOSTNAME) | iPad tailnet = CLIENT_TAILNET_IP / LAN 192.168.1.x
# logs: /tmp/desktop-sunshine.log (loop+session), ~/.config/sunshine/sunshine.log, /var/log/desktop-xorg.log
```

---

## 9. คำถาม/การตัดสินใจที่ค้างอยู่ (Open questions)

- [ ] capture=kms ใช้ร่วมกับ Xorg :0 ที่รันอยู่ได้ไหม หรือต้องปิด X? (docs บอก KMS อาจไม่ทำงานถ้า X11 active)
- [ ] ถ้า x11 capture เวิร์กแต่ช้า จะยอมรับได้ไหม หรือดั้นด้นทำ nvfbc/kms ให้ได้
- [ ] audio: ค่อยเพิ่มทีหลัง (Phase 2) — ยืนยันแล้วว่าไม่ใช่ต้นเหตุ crash

---

## 10. Sources
- iPad 10th gen specs — [Apple](https://support.apple.com/en-us/111840), [Wikipedia](https://en.wikipedia.org/wiki/IPad_(10th_generation))
- Sunshine issue #4908 (video UDP timeout / audio works) — [GitHub](https://github.com/LizardByte/Sunshine/issues/4908)
- Sunshine capture methods (nvfbc/kms/x11) — [LizardByte docs](https://docs.lizardbyte.dev/projects/sunshine/latest/md_docs_2getting__started.html), [DeepWiki](https://deepwiki.com/qiin2333/foundation-sunshine/4.1.2-linux-capture-methods)
- Mark Hamilton headless NVIDIA guide — [markhamilton.info](https://markhamilton.info/headless-nvidia-4k120hz-streaming-on-ubuntu-24-04/)
- Remote desktop for iPad comparison (Moonlight only GPU option for iOS) — [SuperRenders](https://superrendersfarm.com/article/moonlight-parsec-rdp-remote-desktop-gpu-rendering-2026)
