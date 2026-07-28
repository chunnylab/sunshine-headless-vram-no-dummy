# Build plan — requirements to establish before touching the machine

Copy this to `docs/build-plan.md` (gitignored) and fill it in for your host.
A worked example, from the reference build, is in
[`build-plan-example-th.md`](build-plan-example-th.md) (Thai).

This is deliberately written as **research first, install second**. Almost every
failure in the reference build came from assuming a hardware capability instead
of looking it up: an encoder that does not exist on that silicon, a driver
package that ships compute libraries but not encode libraries, a resolution the
driver silently refuses. Each of those cost hours. Each was a five-minute search.

If an agent is driving this, the searches below are not optional colour — they
are the inputs that determine what gets installed. **Do the research, record the
answer and where it came from, then act.**

---

## R1 — What can the GPU's encode block actually do?

**Search for:** the GPU's model name plus "NVENC support matrix"; NVIDIA's own
video-encode support matrix page; the chip's architecture (Turing, Ampere, Ada, …)
and the codecs that generation's encoder supports.

Record:

| Question | Answer | Source |
|---|---|---|
| GPU model and chip | | |
| Architecture / generation | | |
| Has a hardware encode block at all? | | |
| H.264 encode? | | |
| HEVC encode? | | |
| AV1 encode? | | |
| Simultaneous-session limit on consumer cards? | | |

> The reference host is a GTX 1650 SUPER — Turing **TU116**, which has NVENC but
> **no AV1 encoder**. Knowing that in advance turns a scary-looking
> `Could not open codec [av1_nvenc]` in the log into an expected line rather than
> a bug hunt.
>
> Watch for the trap in the *other* direction too: some low-end cards of an
> otherwise-capable generation have the encode block fused off entirely. Confirm
> for your exact SKU, not the family.

## R2 — Does the driver packaging include the encode libraries?

**Search for:** your distribution's NVIDIA driver package layout; what
`libnvidia-encode` provides; whether the metapackage you plan to install pulls it.

Record:

| Question | Answer | Source |
|---|---|---|
| Driver version you will install | | |
| Package that provides `libnvidia-encode.so.1` | | |
| Is it pulled in by the metapackage you chose? | | |
| Package providing the Xorg DDX driver | | |

> This is the single highest-value item on the page. A **compute-only** driver
> install (the shape you get when the machine was previously set up for CUDA or
> local LLMs) gives you working `nvidia-smi`, working CUDA, and **no encoder**.
> Sunshine then falls back to `libx264` on the CPU and never says anything louder
> than one line in a log nobody reads.

## R3 — Can this card do the fastest capture path?

**Search for:** NvFBC availability on consumer GeForce cards; whether a driver
patch is required; whether that patch survives driver updates.

Record:

| Question | Answer | Source |
|---|---|---|
| Is the fastest capture backend available unpatched? | | |
| If not, what patches it, and what wipes the patch? | | |
| What is the fallback, and is it fast enough for your workload? | | |

> The reference build settled on X11 capture — the slowest of the three options —
> because it is the most compatible and entirely adequate for desktop work. Decide
> this consciously; do not discover it.

## R4 — What is the client's native panel, exactly?

**Search for:** the client device's screen resolution in **points and pixels**,
its aspect ratio, and its physical size.

Record:

| Question | Answer | Source |
|---|---|---|
| Client device | | |
| Native resolution (px) | | |
| Aspect ratio | | |
| Physical screen size | | |
| Chosen host resolution | | |
| Scale factor that implies | | |

Then run `./scripts/gen-modeline.sh <width> <height> <scale>` — it applies the
multiple-of-8 rule and emits a Modeline you can paste.

> Two constraints fight here. An **integer** scale factor gives a pixel-perfect
> image but the least usable desktop area. More host resolution gives more room
> but smaller elements, and on a 10-inch panel that runs out fast. The reference
> build ended up between the two, at 1.52×.
>
> Separately: NVIDIA rejects modes whose width is not a multiple of 8 unless you
> both relax mode validation *and* hand-edit the horizontal active. Choosing
> multiple-of-8 dimensions up front removes that whole class of problem.

## R5 — Which host build do you need for this distro?

**Search for:** the host software's releases page and which distribution builds
it publishes; the shared libraries each build links against.

Record:

| Question | Answer | Source |
|---|---|---|
| Distro and release | | |
| Matching host package | | |
| Any library-version mismatch to avoid? | | |

> The reference host runs Ubuntu 26.04, where the 24.04 package dies at startup
> on a `libminiupnpc` soname mismatch. Nothing warns you; the service just fails.

## R6 — How will the client reach the host?

**Search for:** the bandwidth characteristics of whatever overlay network or
tunnel you will use — specifically its **relayed** path, not its direct path.

Record:

| Question | Answer | Source |
|---|---|---|
| Transport (LAN / VPN / overlay network) | | |
| Direct-path bandwidth | | |
| **Relayed-path bandwidth** | | |
| Which one will you actually be on, most of the time? | | |
| Resulting bitrate / fps / codec target | | |

> Answer the "most of the time" question honestly. The reference build has a
> gigabit wired NIC, which is completely irrelevant, because the client is
> normally out of the house and therefore on a relay capped at a small fraction
> of it. The host was never the bottleneck.

## R7 — Address stability

| Question | Answer |
|---|---|
| Does the host have a stable address the client can always use? | |
| Does the LAN address change (DHCP without reservation)? | |
| Which address will you pair against? | |

> Pairing against an address that later moves produces one of the most
> misleading failures in this whole system: the client hangs on the pairing
> screen with no error, while the host's web UI reports that pairing succeeded.

---

## Decisions to lock before installing

- [ ] Host resolution and scale factor (R4)
- [ ] Capture backend (R3)
- [ ] Codec (R1) and bitrate/fps target (R6)
- [ ] Address the client pairs against (R7)
- [ ] Boot behaviour: desktop stack enabled at boot, or started on demand?
- [ ] Firewall posture: which interfaces may reach the host's ports?

## Verification gates — do not call it done before all of these pass

- [ ] `./scripts/healthcheck.sh` exits 0
- [ ] The log says the **hardware** encoder was found, not the software one
- [ ] The host process appears in `nvidia-smi`'s process list
- [ ] Live resolution matches the Xorg config exactly
- [ ] A real client pairs and streams
- [ ] Audio is confirmed with actual playback, not just "the units are active"
- [ ] Reboot, then confirm the documented start procedure still works

## Then, and only then

```bash
./scripts/gen-runbook.sh          # or --lang th
```

Fill in every `FILL` block it leaves behind — especially §0 and §12. The probed
facts are the easy half; what you learned is the half that will still be useful
in six months.
