# Notes for an agent working in this repo

This repo is a **builder**, not a config dump. It carries the configuration
shape, the tooling, and the hard-won knowledge for standing up a headless
Sunshine host that renders and encodes entirely on an NVIDIA GPU — no dummy HDMI
plug, no CPU encoding. Nothing here describes a machine that must exist; every
identifier is a placeholder.

## The order of work

1. **Research before installing.** Read [`docs/build-plan-template.md`](docs/build-plan-template.md),
   copy it to `docs/build-plan.md` (gitignored), and answer R1–R7 **by searching
   the web** for the actual hardware and packaging facts. Record the source for
   each answer. Do not infer a GPU's encoder capabilities from its price bracket
   or its family name — check the SKU. Most of the expensive failures behind this
   repo were assumptions that a two-minute search would have killed.
2. **Install.** `DRY_RUN=1 ./scripts/install.sh` first, then for real. It
   substitutes placeholders (user, hostname, tailnet IP, UID) automatically and
   backs up anything it overwrites. It deliberately does not enable the units.
3. **Adapt.** `BusID`, resolution, and the LAN entries in `csrf_allowed_origins`
   are host-specific and must be changed by hand. `./scripts/gen-modeline.sh`
   computes a valid resolution and Modeline from the client's panel size.
4. **Verify.** `./scripts/healthcheck.sh` must exit 0. Read section 4 of its
   output specifically — a stack can be fully "running" while encoding on the CPU.
5. **Generate the runbook.** `./scripts/gen-runbook.sh` (add `--lang th` for Thai).
6. **Fill in the FILL blocks.** The generator probes facts; it cannot write down
   why a choice was made. Sections 0 and 12 — "what has bitten you here" and
   "what is still unverified" — are the ones that pay off later.

## Rules

- **Never commit real identifiers.** Hostnames, addresses, MACs, usernames, and
  tailnet peer names stay out of git. `runbook/RUNBOOK*.md` and
  `docs/build-plan.md` are gitignored precisely so the filled-in versions can
  hold real values safely. To publish one, use `gen-runbook.sh --redact`.
- **Never commit secrets.** `sunshine_state.json` holds the web-UI password hash,
  its salt, and the certificate of every paired client. `credentials/` holds the
  pairing CA key. Both are gitignored; do not add either, in any form, including
  excerpts.
- **Do not run `sunshine --version`** while the service is up. Any second Sunshine
  process truncates the running service's log — including the encoder lines you
  need to verify the build. Use `dpkg -l sunshine`.
- **Verify GPU encode from the log, never from the config.** `encoder = nvenc`
  being present proves nothing; the log line naming the encoder that was actually
  loaded is the only evidence, and `nvidia-smi` showing the process holding VRAM
  is the corroborating second source.
- **Do not enable the systemd units** unless the operator asks. Headless-by-default
  with an on-demand toggle is a deliberate design choice, not an oversight.
- If a probe cannot determine something, say so in the output. A visible
  `(not available)` is worth more than a plausible guess.

## Where things are

| Path | What it is |
|---|---|
| `etc/`, `config/` | Configuration templates carrying placeholders |
| `shell/gui-functions.sh` | `gui-on` / `gui-off` / `gui-status` / `gui-log` / `gui-restart` |
| `scripts/install.sh` | Lay config onto a host, substituting placeholders |
| `scripts/healthcheck.sh` | 7-section assertion that the stack is really on the GPU |
| `scripts/gen-modeline.sh` | Resolution + Modeline arithmetic (multiple-of-8 rule) |
| `scripts/gen-runbook.sh` | Probe the host, fill the runbook template |
| `runbook/template.md`, `template-th.md` | Runbook skeletons with `{{TOKEN}}` slots |
| `runbook/example-generated.md` | Raw `gen-runbook.sh --redact` output — what the generator produces before anyone answers a FILL prompt |
| `runbook/example-th.md` | A real, filled-in runbook after months of use (redacted) — read it for depth |
| `docs/build-plan-template.md` | The R1–R7 research requirements |
| `docs/build-plan-example-th.md` | The reference build's plan, as a worked example |

The two Thai examples are the most useful things in the repo for calibrating
*how much detail a good runbook carries*. Read `runbook/example-th.md` before
writing one — it is a genuine operational document, not a demo.
