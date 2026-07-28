# RUNBOOK — เครื่อง Sunshine แบบ headless `{{HOSTNAME}}`

<!--
  สร้างโดย scripts/gen-runbook.sh เมื่อ {{GENERATED_AT}}

  ทุกจุดที่คั่นด้วย <!-- FILL --> คือคำถามที่รอให้คุณ (หรือ agent ที่ตั้งเครื่องนี้) เติม
  ตัว generator probe ฮาร์ดแวร์และสถานะ service ได้ แต่ไม่รู้ว่าทำไมคุณถึงเลือกแบบนั้น —
  และ "ทำไม" คือครึ่งหนึ่งของ runbook ที่ช่วยชีวิตคุณตอนตีสอง เติมส่วนนั้นเอง

  สร้างใหม่ทุกครั้งที่แก้ stack:  ./scripts/gen-runbook.sh
  ถ้าจะเอาไปเผยแพร่ ใช้ --redact ซึ่งจะแทนตัวระบุตัวตนทุกตัวด้วย placeholder
-->

> **สถานะ:** <!-- FILL: ใช้งานได้ / มีปัญหา / กำลัง rebuild — และตั้งแต่เมื่อไหร่ -->
> **ตรวจล่าสุด:** {{GENERATED_AT}}
> **สร้างโดย:** `scripts/gen-runbook.sh` — ห้ามแก้มือในหัวข้อที่กำกับว่า *(probed)*
> เพราะจะถูกเขียนทับรอบหน้า ส่วนที่เหลือเป็นของคุณ

---

## 0. อ่านตรงนี้ก่อน

<!-- FILL: 2–3 เรื่องที่เคยกัดคุณบนเครื่องนี้ เขียนตรง ๆ
     ตัวอย่างจากเครื่องอ้างอิง:
       - `encoder = nvenc` ใน config ไม่ได้แปลว่า NVENC ทำงานจริง ให้ดู `[nvenc]` ใน log
         อย่าดูจาก config
       - ชี้ client ไปที่ tailnet IP เท่านั้น LAN IP ย้ายมาแล้ว 4 ครั้ง และทุกครั้ง
         ทำ pairing พังแบบที่ดูเหมือนเป็นบั๊กของ Sunshine
-->

---

## 1. Quick start

```bash
gui-on                      # เปิด desktop stack
./scripts/healthcheck.sh    # ยืนยันว่ารันบน GPU จริง
gui-off                     # กลับสู่ headless CLI
```

ชี้ client ไปที่ **{{TAILNET_IP}}** · web UI ที่ **https://{{TAILNET_IP}}:47990**

---

## 2. ฮาร์ดแวร์ *(probed)*

| | |
|---|---|
| เครื่อง | `{{HOSTNAME}}` |
| OS | {{OS_NAME}} |
| Kernel | {{KERNEL}} |
| CPU | {{CPU_MODEL}} |
| RAM | {{RAM_TOTAL}} |
| GPU | {{GPU_NAME}} |
| VRAM | {{GPU_VRAM}} |
| Driver | {{GPU_DRIVER}} |
| ตำแหน่ง PCI ของ GPU | `{{GPU_BUSID_PCI}}` → Xorg `BusID "{{GPU_BUSID_XORG}}"` |

<!-- FILL: บล็อก encode ของ GPU ตัวนี้มี codec ที่ต้องใช้ครบไหม เป็นสถาปัตยกรรมรุ่นไหน
     และรุ่นนั้นตัดอะไรออกไปบ้าง (เช่น Turing TU116 ไม่มี AV1 encoder ดังนั้น error
     ของ av1_nvenc ใน log เป็นเรื่องปกติ) วิธีค้นหาดูที่ docs/build-plan.md ข้อ 1 -->

---

## 3. จอเสมือน *(probed)*

ไม่มีจอจริง ไม่มี dummy HDMI — จอถูกบังคับให้มีตัวตนโดย NVIDIA driver
และ framebuffer ของมันอยู่ใน VRAM

| | |
|---|---|
| Xorg config | `{{XORG_CONF_PATH}}` |
| output ที่บังคับให้มี | `{{CONNECTED_MONITOR}}` (X มองเห็นเป็น `{{OUTPUT_NAME}}`) |
| ความละเอียดใน config | {{RES_CONF}} |
| ความละเอียดจริงตอนนี้ | {{RES_LIVE}} |
| Modeline | `{{MODELINE}}` |

<!-- FILL: ทำไมถึงเลือกความละเอียดนี้ จอ client ขนาดเท่าไหร่ คิดเป็นสเกลกี่เท่า
     ความกว้างหารด้วย 8 ลงตัวไหม หรือต้องใช้ NoWidthAlignmentCheck + แก้ hactive มือ
     ถ้าเปลี่ยนเครื่อง client ใช้ scripts/gen-modeline.sh คำนวณใหม่ -->

---

## 4. Capture และ encode *(probed)*

| | |
|---|---|
| Sunshine | {{SUNSHINE_VERSION}} |
| `capture` | `{{CAPTURE}}` |
| `encoder` (ที่ตั้งไว้) | `{{ENCODER_CONF}}` |
| **encoder (ที่โหลดจริง)** | **{{ENCODER_ACTUAL}}** |
| client ที่ pair ไว้ | {{PAIRED_COUNT}} |

process บน GPU — ถ้าไม่มี `sunshine` ในลิสต์นี้ แปลว่า encode เกิดบน CPU
ไม่ว่า config จะเขียนว่าอะไรก็ตาม:

```
{{GPU_PROCS}}
```

<!-- FILL: ใช้ capture backend ตัวไหนและเพราะอะไร ถ้าไม่ได้ใช้ตัวที่เร็วที่สุดที่มี
     ให้บอกว่าอะไรทำให้ยอมรับตัวนี้ -->

---

## 5. Service *(probed)*

```
{{UNIT_STATES}}
```

พอร์ตที่ listen:

```
{{PORTS}}
```

เสียง: {{AUDIO_UNITS}} · linger: {{LINGER}}

<!-- FILL: unit เปิดตอนบูตหรือสั่งเองเมื่อต้องใช้ ถ้าสั่งเอง ให้เขียนตัวโต ๆ ไว้
     ไม่งั้นคุณในอนาคตจะรีบูตแล้วนึกว่ามันพัง -->

---

## 6. เครือข่าย *(probed)*

| | |
|---|---|
| Tailnet IP (คงที่) | **{{TAILNET_IP}}** |
| LAN interface | {{LAN_IFACE}} |
| LAN IP (DHCP — อย่าไปพึ่ง) | {{LAN_IP}} |
| Firewall | {{UFW_STATE}} |

<!-- FILL: ใช้ client จากที่ไหน — LAN เดียวกัน หรือนอกบ้าน ถ้านอกบ้าน relay คือ
     เพดานแบนด์วิดท์จริง ไม่ใช่ NIC บันทึกค่า bitrate/fps/codec ที่ลงตัวและเหตุผล -->

---

## 7. แพ็กเกจที่สำคัญ *(probed)*

```
{{PKG_TABLE}}
```

<!-- FILL: อันไหนบ้างที่ metapackage หลักไม่ได้ลงให้ ต้องลงเอง — พวกนั้นคือตัวที่
     การอัปเดต driver จะถอนออกเงียบ ๆ -->

---

## 8. ผล health check *(probed)*

เก็บตอนสร้างไฟล์นี้:

```
{{HEALTHCHECK}}
```

---

## 9. การใช้งาน

| คำสั่ง | ผล |
|---|---|
| `gui-on` | เปิด Xorg → desktop → Sunshine |
| `gui-off` | ปิด stack กลับสู่ headless CLI |
| `gui-status` | unit, ความละเอียด, พอร์ต, encoder, GPU |
| `gui-restart` | restart เฉพาะ Sunshine |
| `gui-log [n]` | log n บรรทัดล่าสุดของทุก unit ใน stack |

pair เครื่องใหม่:

```bash
# 1. ตั้งรหัส web UI (ทำครั้งเดียว หรือตอนรีเซ็ต)
sudo -u {{USERNAME}} env HOME=/home/{{USERNAME}} sunshine --creds <user> <password>
# 2. ที่ client เพิ่มเครื่องด้วย TAILNET IP: {{TAILNET_IP}}
# 3. ยืนยัน pairing ที่ https://{{TAILNET_IP}}:47990
```

<!-- FILL: อะไรที่เฉพาะกับ client — รายการ app, ความละเอียดต่อเครื่อง, ปัญหา input -->

---

## 10. Troubleshooting

| อาการ | ตรวจอะไร |
|---|---|
| บรรทัด encoder ขึ้น `[software]` | encode library ของ driver เวอร์ชันนี้หาย — ลงใหม่แล้ว restart |
| client หาเครื่องไม่เจอ | stack เปิดอยู่ไหม พอร์ต listen ครบไหม |
| pairing ค้าง แต่ web UI บอกสำเร็จ | client ชี้ไปที่ address เก่า |
| ต่อได้แต่จอดำ | desktop session ยังอยู่ไหม ความละเอียดปกติไหม encoder โหลดไหม |
| ไม่มีเสียง | audio user unit active ไหม unit ของ service export runtime dir กับ DBus address ไหม |
| Xorg ไม่ยอมสตาร์ท | `BusID` ผิด หรือ mode ถูกปฏิเสธ |

<!-- FILL: ทุกความล้มเหลวที่เคยเจอบนเครื่อง "นี้" โดยเขียนอาการแบบที่คุณเห็นครั้งแรก
     ไม่ใช่แบบที่เข้าใจทีหลัง เพราะคำแบบแรกคือคำที่คุณจะเอาไปค้นครั้งหน้า -->

### log อยู่ที่ไหน

```bash
~/.config/sunshine/sunshine.log       # ดูอันนี้ก่อน
/var/log/desktop-xorg.log             # ปัญหาเรื่องจอ
sudo journalctl -b -u 'desktop-*' --no-pager
```

> Sunshine จะ truncate log ทุกครั้งที่มี process Sunshine สตาร์ท อย่ารัน
> `sunshine --version` เพื่อดูเวอร์ชันขณะ service ทำงานอยู่ เพราะจะล้าง log ของ
> service ที่รันอยู่ ใช้ `dpkg -l sunshine` แทน

---

## 11. การดูแลรักษา

- **การอัปเดต driver คือจุดเสี่ยงสูงสุดของเครื่องนี้** อาจถอน encode library ออก
  แล้วทำให้ตกไปใช้ CPU encode เงียบ ๆ หลังแตะ driver ทุกครั้ง:
  `gui-off && gui-on && ./scripts/healthcheck.sh` แล้วอ่านหมวด encoder เป็นพิเศษ
- หลังแก้ stack **ทุกครั้ง** สร้าง runbook ใหม่: `./scripts/gen-runbook.sh`

<!-- FILL: ตารางของคุณเอง — ล้าง log, backup sunshine_state.json,
     สิ่งที่ต้องเช็คหลังอัปเกรด distro -->

---

## 12. งานที่ยังค้าง

<!-- FILL: อะไรที่ยังไม่ได้ยืนยัน เขียนตรง ๆ — คำว่า "น่าจะโอเค" คือจุดเริ่มที่ runbook
     เริ่มเน่า รูปแบบที่ใช้ได้ผล: เขียนข้ออ้าง เขียนว่าหลักฐานแบบไหนถึงจะปิดได้
     แล้วปิดเมื่อมีหลักฐานนั้นจริง ๆ เครื่องอ้างอิงแบก "stack รอดรีบูตไหม" กับ
     "เสียงทำงานจริงไหม" เป็นข้อค้างอยู่ 9 วัน แล้วปิดทั้งคู่ด้วยหลักฐานจริง —
     เวลาบูตที่ใหม่กว่าไฟล์ unit และ default sink ที่ไม่ใช่ค่า null
     ความมั่นใจของคนดูแลไม่ใช่หลักฐาน แต่ timestamp เป็น -->

---

*สร้างเมื่อ {{GENERATED_AT}} โดย `scripts/gen-runbook.sh` หัวข้อที่กำกับ *(probed)*
จะถูกเขียนทับตอนสร้างใหม่ — เขียนเนื้อหาของคุณไว้ที่อื่น*
