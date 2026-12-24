# Article Design Specification & Checkpoint: ZX Spectrum Next UART Tutorial

## 0. Introduction & How to Use This File (For Human & AI Contributors)

**What this file is:**
`ARTICLE_DESIGN.md` is the living architectural blueprint, technical reference sheet, verification suite, and human–AI collaboration log for an open-source tutorial teaching hobbyists how to use the ZX Spectrum Next's UART serial ports via its DB9 joystick connector.

**What to do with it (Instructions for AI Assistants):**
If you are an AI assistant invoked to work on this repository, treat this document as your single source of truth:
1. **Check Current Phase Status (Section 7):** Identify which phase is currently active (e.g., Phase 2: Article & Code Generation, Phase 3: Hardware Verification & Errata, or Phase 4: MIDI Series Continuation).
2. **Follow the Editorial & Technical Rules (Sections 1–5):** Adhere strictly to the "Hybrid Retro-Maker" magazine voice, the 3.3V electrical safety warnings, the ZX Spectrum Next KS3 hardware anchor, and the planned section structure. Do not invent register addresses or deviate from the verified hardware reference in Section 4.
3. **Run the Phase Verification & Unit Tests (Section 6):** Before marking any phase complete (or whenever asked to audit Section 4), execute the verification checks defined for that phase so every register bit, prescaler value, and code deliverable is proven against canonical sources and deterministic assertions.
4. **Output Formatting for Web / Chat Interfaces:**
   * **Preferred (Tool-Enabled Environments):** Generate deliverables directly as downloadable files (e.g., `ARTICLE_DESIGN.md`, `README.md`, `uart_term.bas`, `uart_term.asm`).
   * **Fallback (Text-Only Web / Chat Interfaces):** When running in a web chat interface without direct file download tools, output Markdown files directly as plain formatted text without wrapping the entire document in an outer code fence (as web chat parsers prematurely close outer fences when encountering inner code blocks or Markdown tables).
5. **Maintain Attribution Transparency (Sections 2 & 8):** When you finish generating or updating deliverables for your assigned phase, you **must** append an entry to **Section 8 (AI Collaboration & Token Attribution Log)** crediting your exact model name/version, the date, a best-faith estimate of tokens consumed, and a summary of your contributions alongside the human author's direction.

---

## 1. Project Metadata & Repository Plan
* **Working Title:** *Talking to the Outside World: Exploring Serial Communication on the ZX Spectrum Next*
* **License / Distribution:** Open-source educational guide & code repository hosted freely on GitHub.
* **Target Hardware Anchor:** **ZX Spectrum Next Kickstarter 3 (Issue 5 / 5A)** (Artix-7 `XC7A35T`, dual SD card slots, core 3.03.03; with backward compatibility noted for KS1/Issue 2 and KS2/Issue 4 cores).
* **Host Test Platform:** Raspberry Pi 5 running Linux (Raspberry Pi OS / Debian-based CLI).
* **Planned Repository File Tree:**
  * `README.md` — Main magazine-style tutorial article.
  * `src/uart_term.bas` — Complete, runnable NextBASIC bidirectional serial terminal.
  * `src/uart_term.asm` — Complete, commented Z80 assembly bidirectional serial terminal (`sjasmplus` / standard Z80 syntax).
  * `tests/verify_prescalers.py` — Standalone script implementing Test 1B prescaler and MIDI tolerance checks *(optional helper for contributors)*.
  * `ARTICLE_DESIGN.md` — This design specification, technical reference, verification suite, and human–AI collaboration log.

---

## 2. Human–AI Collaboration & Attribution Policy
This repository openly documents how AI assistants and human domain expertise collaborate to produce high-quality technical and hobbyist writing:

* **Transparency Statement (To be included prominently in `README.md`):** Both `README.md` and `ARTICLE_DESIGN.md` must clearly state that the tutorial and code were created through an iterative collaboration between a **human author/editor** (providing project direction, hardware goals, editorial standards, and iterative feedback) and **AI assistants** (assisting with technical synthesis, structuring, drafting, verification audits, and code generation).
* **Mandatory Attribution Log for All Phases:** Every LLM that contributes to this repository across Phase 1, Phase 2, or later revisions **must update Section 8 (AI Collaboration & Token Attribution Log)** of `ARTICLE_DESIGN.md` before concluding its phase. Each entry must record:
  1. The **Phase / Deliverable** worked on.
  2. The **exact model name and version** (as specifically as known to the model; note if an internal build hash is not exposed).
  3. The **date** of the contribution.
  4. A **best-faith estimate of tokens consumed** (broken down into input/context tokens and output tokens, clearly labeled as an estimate if exact telemetry is unavailable).
  5. A brief **summary of human direction vs. AI contribution** for that phase.

---

## 3. Editorial Vision & Tone Guidelines
* **Format:** Self-contained **hobbyist magazine feature article** (narrative-first progression: Architecture → Language/Software Interface → Hands-On Hardware Lab → Advanced/Assembly Expansion).
* **Voice ("Hybrid Retro-Maker"):** A balanced blend of modern retro-maker clarity (*The MagPi* / *HackSpace*) and playful, tinkering enthusiasm from classic 1980s UK Spectrum magazines (*Your Sinclair* / *CRASH*).
* **Audience Strategy:** Welcoming to hardware/Spectrum newcomers while rewarding seasoned Z80 veterans—achieved by keeping the main narrative brisk and tucking deep technical theory and math into visual **Magazine Sidebars**.
* **Assembly Philosophy:** Users should not fear Z80 assembly. Show both NextBASIC and clean, practical Z80 assembly so readers understand *how* to prototype in BASIC and *why* assembly unlocks full hardware speed.
* **GitHub Markdown Conventions:**
  * Use GitHub Alerts (`> [!WARNING]`, `> [!TIP]`, `> [!NOTE]`) to render distinct visual callout boxes and magazine sidebars.
  * Use clean ASCII diagrams for DB9 pin faces and crossover wiring.

---

## 4. Verified Technical Reference Data (Knowledge Base)

### A. Joystick Port UART Pinout (`NextReg 0x0B` I/O Mode)
When Joystick I/O mode is enabled via `NextReg 0x0B`, the DB9 joystick port maps serial signals as follows:

| **DB9 Pin** | **UART Signal** | **Direction (from Next)** | **Electrical & Functional Notes** |
| :--- | :--- | :--- | :--- |
| **Pin 7** | **Tx** (Transmit) | Output | 3.3V TTL logic level. |
| **Pin 9** | **Rx** (Receive) | Input | 3.3V TTL logic only (**strictly not 5V tolerant**). |
| **Pin 6** | **CTS_n** (Clear to Send) | Input | Active-low hardware flow control (active **only** when hardware flow control is enabled); 3.3V logic only (**not 5V tolerant**). |
| **Pin 8** | **GND** (Ground) | Common | Shared signal ground reference. |
| **Pin 5** | **+5V** | Power Out | Standard DB9 +5V power rail (**leave disconnected** in FTDI lab). |

* **Hardware Constraints & Rules:**
  * **3.3V Strict Limit:** Joystick input lines are 3.3V TTL and **not 5V tolerant** (earlier board references cite a 3.3V `74HC157D` multiplexer; verify the exact IC part number against the KS3 Issue 5 / 5A schematic during Phase 3). Only connect verified 3.3V TTL adapters or proper level shifters (never 5V TTL or raw RS-232).
  * **Single-Port / Single-UART Limit:** `NextReg 0x0B` routes **one UART** to **one joystick port** at a time. You cannot route UART0 and UART1 to the two joystick ports simultaneously.
  * **No RTS Output:** Only `CTS_n` (input) is mapped in Joystick I/O mode; hardware `RTS` output is unavailable.
  * **Joystick Pause:** While Joystick I/O mode is active, keyboard-emulated joystick modes (Sinclair/Cursor) on that port produce no readings, though pin states remain readable on Kempston ports (`0x1F` / `0x37`). After leaving I/O mode, normal joystick operation resumes after roughly **64 scan lines**.

### B. `NextReg 0x0B` (Joystick I/O Mode Register) Bit Layout
* **Read/Write** — Soft-reset default is **`0x01`**.
* **Bit `7`:** I/O mode enable (`1` = enable I/O mode, `0` = normal joystick operation).
* **Bit `6`:** Reserved — **must be `0`**.
* **Bits `5:4`:** I/O mode selector:
  * `00` = bit bang
  * `01` = clock
  * `10` = **UART on Left joystick port**
  * `11` = **UART on Right joystick port**
* **Bits `3:1`:** Reserved — **must be `0`**.
* **Bit `0`:** Parameter — in UART mode:
  * `0` = redirect **ESP / UART0** to the selected joystick port
  * `1` = redirect **Pi / UART1** to the selected joystick port

| **Value** | **Binary** | **Routing** |
| :--- | :--- | :--- |
| **`0xA1`** *(lab default)* | `%1010_0001` | **UART1 (Pi)** → Left Joystick |
| **`0xB1`** | `%1011_0001` | **UART1 (Pi)** → Right Joystick |
| `0xA0` | `%1010_0000` | UART0 (ESP) → Left Joystick *(see contention warning below)* |
| `0xB0` | `%1011_0000` | UART0 (ESP) → Right Joystick *(see contention warning below)* |

> [!WARNING]
> **UART0 / ESP Wi-Fi Contention:** On a standalone ZX Spectrum Next with an ESP Wi-Fi module installed, routing **UART0 (`bit 0 = 0`)** can collide with traffic from the ESP module. Prefer **UART1 (`0xA1` / `0xB1`, with `Port 0x153B` = `0x40`)** when no internal Raspberry Pi Zero accelerator is installed. If you must use UART0, hold the ESP in reset via `NextReg 0x02` bit `7` (asserts reset to the expansion bus and ESP Wi-Fi).

### C. UART Control & Data I/O Ports (`0x133B` – `0x163B`)
* **Port Decoding Prerequisite:** Internal UART ports `0x133B`–`0x163B` require **`NextReg 0x83` bit `4` = `1`** (soft-reset default is `1`, so it is normally enabled unless cleared by legacy software).
* **`Port 0x133B` (UART Tx & Status):**
  * **Read (Status):**
    * Bit `0`: `1` = RX buffer contains at least one unread byte *(verify exact FIFO depth—256 bytes in classic specs—against KS3 core 3.03.03 docs/bench testing)*.
    * Bit `1`: `1` = TX is currently busy transmitting (there is no TX buffer; always wait for Bit `1` = `0` before writing).
    * Bit `2`: `1` = RX buffer is full.
  * **Write (Tx):** Immediately transmits 1 byte over the selected UART.
* **`Port 0x143B` (UART Rx & Lower 14 Bits of Baud Prescaler):**
  * **Read (Rx):** Pops and returns the next byte from the RX buffer. **If the buffer is empty, `0` is returned immediately** (non-blocking).
  * **Write (Prescaler `[13:0]`):** Writes the lower 14 bits of the **17-bit baud prescaler** ($\text{Prescaler} = F_{sys} / \text{Baud Rate}$) in two 7-bit writes (`bit 7 = 0` for bits `[6:0]`, `bit 7 = 1` for bits `[13:7]`). Defaults to **115,200 baud** at boot.
* **`Port 0x153B` (UART Control & Upper 3 Bits of Baud Prescaler):**
  * **Bit `6`:** Selects which UART `0x133B`–`0x163B` communicate with (`0` = UART0 / ESP, `1` = UART1 / Pi). **Must match bit `0` of `NextReg 0x0B`** (write `0x40` for UART1, `0x00` for UART0).
  * **Bit `4`:** `1` to update bits `[2:0]` on write.
  * **Bits `2:0`:** Most significant 3 bits **`[16:14]`** of the **17-bit prescaler** (only needed for slower baud rates where $F_{sys} / \text{baud} > 16{,}383$, such as 1,200 baud).
* **`Port 0x163B` (UART Frame — Hard-Reset Default `0x18` = 8N1):**
  * Bit `7`: `1` = immediately reset Tx/Rx modules and flush FIFOs.
  * *Verify remaining bit definitions directly against the full SpecNext Wiki `UART_Frame` page before Phase 2 publishing:*
    * Bit `5`: `1` = enable hardware flow control (`CTS_n` only in joystick mode).
    * Bits `4:3`: Data bits (`11` = 8 bits, `10` = 7 bits, `01` = 6 bits, `00` = 5 bits).
    * Bit `2`: Parity enable (`0` = none, `1` = enabled).
    * Bit `1`: Parity type (`0` = even, `1` = odd).
    * Bit `0`: Stop bits (`0` = 1 stop bit, `1` = 2 stop bits).

### D. Video Timing Clock Table (`NextReg 0x11` Bits `2:0`) for Custom Baud Math

| **`NextReg 0x11` `[2:0]`** | **Video Mode** | **System Clock ($F_{sys}$)** | **Prescaler @ 115,200** | **Prescaler @ 31,250 (MIDI)** |
| :--- | :--- | :--- | :--- | :--- |
| `%000` (0) | Base VGA (HDMI compat.) | `28,000,000 Hz` | `243` *(0.023%)* | `896` *(0.0000%)* |
| `%001` (1) | VGA Setting 1 (HDMI compat.) | `28,571,429 Hz` | `248` *(0.006%)* | `914` *(0.0313%)* |
| `%010` (2) | VGA Setting 2 | `29,464,286 Hz` | `256` *(0.091%)* | `943` *(0.0151%)* |
| `%011` (3) | VGA Setting 3 | `30,000,000 Hz` | `260` *(0.160%)* | `960` *(0.0000%)* |
| `%100` (4) | VGA Setting 4 | `31,000,000 Hz` | `269` *(0.036%)* | `992` *(0.0000%)* |
| `%101` (5) | VGA Setting 5 | `32,000,000 Hz` | `278` *(0.080%)* | `1024` *(0.0000%)* |
| `%110` (6) | VGA Setting 6 | `33,000,000 Hz` | `286` *(0.160%)* | `1056` *(0.0000%)* |
| `%111` (7) | HDMI | `27,000,000 Hz` | `234` *(0.160%)* | `864` *(0.0000%)* |

### E. Hands-On Lab Wiring & Raspberry Pi 5 Commands
* **Recommended Software Defaults (Standalone KS3 without Pi Zero Accelerator):**
  * Route **UART1** to Left Joystick: `NextReg 0x0B = 0xA1` and `Port 0x153B = 0x40`.
  * Keep hardware flow control **disabled** (`Port 0x163B` bit `5` = `0`) when using a 3-wire TX/RX/GND cable—otherwise a floating `Pin 6` (`CTS_n`) can stall transmission indefinitely.
  * *(If using UART0 instead, set `NextReg 0x0B = 0xA0`, `Port 0x153B = 0x00`, and hold the ESP Wi-Fi module in reset via `NextReg 0x02` bit `7`.)*
* **Crossover Wiring (Next DB9 Female $\leftrightarrow$ 3.3V FTDI Adapter):**
  * Next Pin 7 (`Tx`) → FTDI `RX`
  * Next Pin 9 (`Rx`) → FTDI `TX`
  * Next Pin 8 (`GND`) → FTDI `GND`
  * Next Pin 5 (`+5V`), Pin 6 (`CTS_n`), & FTDI `VCC` → **Unconnected** *(in 3-wire mode)*
* **Raspberry Pi 5 CLI Setup (`/dev/ttyUSB0`):**
  * Configure raw 8N1 at 115,200 baud: `stty -F /dev/ttyUSB0 115200 cs8 -cstopb -parenb raw -echo`
  * Receive stream: `cat /dev/ttyUSB0`
  * Transmit text: `echo -n "HELLO NEXT" > /dev/ttyUSB0`

---

## 5. Detailed Section-by-Section Article Blueprint (`README.md`)
1. **Colophon / Collaboration Note (Top of `README.md`)**
   * Prominent, transparent note explaining that the article and code were co-created through a human–AI collaboration, pointing readers to `ARTICLE_DESIGN.md` for the full design spec, verification suite, and model attribution log.
2. **Title, Subtitle & Magazine Lead-In**
   * Engaging hook framing serial I/O as the easiest gateway for hardware tinkering on the Spectrum Next KS3—from talking to a Raspberry Pi 5 today to building custom 31,250 baud MIDI gear tomorrow.
3. **Part 1: Inside the Spectrum Next's Serial Architecture**
   * Dual FPGA UARTs (`UART0` / ESP and `UART1` / Pi) on the KS3—and why **UART1** is the clean choice for standalone labs without ESP Wi-Fi contention.
   * How `NextReg 0x0B` routes one UART out through a DB9 Joystick port without opening the case (plus the single-port/single-UART rule and `0x0B` reserved bit `6` = `0`).
   * **Magazine Sidebar 1 (`> [!NOTE]`): *Serial 101 — UARTs, Crossovers, and 8N1*** (concise beginner primer on async serial, TX/RX crossover, baud rate, and 8N1 framing).
   * **Magazine Sidebar 2 (`> [!WARNING]`): *The Golden Rule of 3.3V*** (explaining the non-5V-tolerant 3.3V joystick input limit and verifying the FTDI 3.3V jumper).
4. **Part 2: Speaking UART in NextBASIC**
   * Plain-English guide to `NextReg 0x0B` and ports `0x153B`, `0x143B`, `0x133B`, and `0x163B` (including `NextReg 0x83` bit `4` and empty `0x143B` reads returning `0`).
   * Short 2–3 line NextBASIC micro-examples (configuring routing, polling status bits, sending/receiving a single byte, and cleanly restoring `NextReg 0x0B` on exit).
   * **Magazine Sidebar 3 (`> [!TIP]`): *Under the Hood — Calculating Custom Baud Rates*** (explaining the 115,200 boot default, the $F_{sys} / \text{baud}$ formula, the `NextReg 0x11` video clock table, two-step 7-bit writes to `Port 0x143B`, and the upper 3 bits `[16:14]` in `Port 0x153B`).
5. **Part 3: Hands-On Lab — Connecting to a Raspberry Pi 5**
   * Bill of Materials (Spectrum Next KS3, DB9 female connector/breakout, 3.3V FTDI adapter, DuPont wires, Raspberry Pi 5).
   * Pinout table + **ASCII Wiring Diagram** showing the DB9 female pin face and FTDI crossover connections (noting `CTS_n` left unconnected with flow control off).
   * Raspberry Pi 5 terminal setup (`dmesg`/`ls /dev/ttyUSB*`, `dialout` group note, `stty`, `cat`, and `echo`).
   * Complete, annotated **NextBASIC Terminal Program** (`src/uart_term.bas`) with a block-by-block walkthrough, including restoring `NextReg 0x0B` when quitting (and mentioning the ~64 scan-line joystick resume delay).
   * "First Contact" verification steps & "What Went Wrong?" troubleshooting checklist (including `NextReg 0x83` bit `4`, UART0 vs. UART1 mismatch, and `CTS_n` flow control).
6. **Part 4: Going Further — Z80 Assembly & Preparing for MIDI**
   * Why drop into Z80 assembly (eliminating BASIC polling overhead, avoiding RX FIFO overruns, deterministic timing).
   * Complete, annotated **Z80 Assembly Serial Terminal** (`src/uart_term.asm`) showing `NEXTREG` setup, port I/O (`BC` register addressing), fast polling loops, and clean `NextReg 0x0B` restoration on exit.
   * **MIDI Preview:** How to adapt this exact lab for 31,250 baud MIDI (setting `NextReg 0x11`-aware prescaler values + brief overview of a 3.3V-safe 5-pin DIN optocoupler circuit).

---

## 6. Phase Verification & Unit Test Suite (On-Demand Audit Protocol)
Every phase has objective acceptance criteria ("unit tests") that can be run on demand by any human contributor or LLM session to prove that our technical foundation and deliverables are bug-free.

### Phase 1 Unit Test: Section 4 Fact & Math Verification Audit
* **How to Run on Demand:** Prompt any LLM with *"Run the Phase 1 Section 4 Verification Audit from `ARTICLE_DESIGN.md`"* or execute the Python assertion snippet below locally.
* **Test 1A — Canonical Documentation Cross-Check:** Verify every claim in Section 4 against official ZX Spectrum Next specifications:

| **Section 4 Claim** | **Canonical Source / Reference** | **Expected Verified Fact** |
| :--- | :--- | :--- |
| DB9 UART Pinout (`Pin 7=Tx`, `Pin 9=Rx`, `Pin 6=CTS_n`, `Pin 8=GND`) | ZX Spectrum Next Register Reference (`NextReg 0x0B`) | Pin 7 = Tx (Out), Pin 9 = Rx (In), Pin 6 = CTS_n (In, active only with hw flow control), Pin 8 = GND, Pin 5 = +5V; no RTS output. |
| 3.3V Input Limit (`74HC157D` note) | ZX Spectrum Next Board Schematics (verify Issue 5/5A PDF in Phase 3) | Joystick inputs are 3.3V TTL and strictly **not 5V tolerant**; verify exact mux part number on Issue 5/5A board. |
| `NextReg 0x0B` Bit Layout | ZX Spectrum Next Register Reference (`0x0B`) | Soft-reset = `0x01`; Bit `7` = enable I/O mode; Bit `6` = reserved (`0`); Bits `5:4` = mode (`10`=UART Left, `11`=UART Right); Bits `3:1` = reserved (`0`); Bit `0` = UART select (`0`=UART0/ESP, `1`=UART1/Pi). |
| UART I/O Ports (`0x133B`–`0x163B`) | ZX Spectrum Next `ports.txt` & Wiki (`UART_Frame`) | `0x133B` = Tx/Status (Bit 0 Rx avail, Bit 1 Tx busy, Bit 2 Rx full); `0x143B` = Rx (returns `0` if empty) / Prescaler `[13:0]`; `0x153B` = Control (Bit 6 UART select, Bit 4 + Bits 2:0 Prescaler `[16:14]`); `0x163B` = Frame (hard reset `0x18` = 8N1; verify full bit table on Wiki). |
| Video Timing Clocks (`NextReg 0x11`) | ZX Spectrum Next Register Reference (`0x11`) | Modes `0..7` correspond to `28.000`, `28.571429`, `29.464286`, `30.000`, `31.000`, `32.000`, `33.000`, and `27.000` MHz (Modes `0` and `1` are HDMI compatible). |

* **Test 1B — Executable Prescaler & MIDI Tolerance Assertion (Python 3):**
Run this one-liner to verify all 16 prescaler values in Section 4D and confirm every mode stays well within the MIDI 1.0 baud tolerance ($\pm 1\%$ of `31,250` baud):

```bash
python3 -c '
rows = [
    (28000000, 243, 896), (28571429, 248, 914), (29464286, 256, 943), (30000000, 260, 960),
    (31000000, 269, 992), (32000000, 278, 1024), (33000000, 286, 1056), (27000000, 234, 864)
]
max_115 = 0.0
max_midi = 0.0
for i, (f, p115, p3125) in enumerate(rows):
    assert round(f / 115200) == p115, f"Mode {i} 115200 mismatch"
    assert round(f / 31250) == p3125, f"Mode {i} MIDI mismatch"
    max_115 = max(max_115, abs((f / p115) - 115200) / 115200 * 100)
    max_midi = max(max_midi, abs((f / p3125) - 31250) / 31250 * 100)
assert max_midi < 0.1, f"MIDI error too high: {max_midi:.4f}%"
print(f"ALL SECTION 4D PRESCALER TESTS PASSED (max 115200 err = {max_115:.3f}%, max MIDI err = {max_midi:.4f}%)")
'
```

### Phase 2 Unit Tests: Static & Syntax Validation (Pre-Hardware)
* **Test 2A — NextBASIC Static Audit (`src/uart_term.bas`):**
  * Verify strictly ascending line numbers (`10`, `20`, ...).
  * Verify `REG 11, $A1` (or `$B1` for Right; `$A0` only if holding ESP in reset), `OUT $153B, $40` (matching `NextReg 0x0B` bit `0`), status polling `(IN $133B AND 1)` and `(IN $133B AND 2)`, RX read `IN $143B`, TX write `OUT $133B, ...`, and **exit teardown restoring `NextReg 0x0B`**.
* **Test 2B — Z80 Assembler Compilation & Opcode Audit (`src/uart_term.asm`):**
  * Assemble cleanly with zero warnings/errors: `sjasmplus --nologo --msg=war src/uart_term.asm`
  * Verify generated binary contains exact Z80N `NEXTREG $0B, $A1` opcode (`ED 91 0B A1`) (or matching selected port/UART constant), `BC` port loads for `$133B`, `$143B`, and `$153B`, and exit teardown restoring `NextReg 0x0B`.
* **Test 2C — Markdown Blueprint & Consistency Lint (`README.md`):**
  * Verify presence of the top Colophon / Human–AI Collaboration notice, all 3 Magazine Sidebars (`> [!NOTE]`, `> [!WARNING]`, `> [!TIP]`), the DB9 ASCII wiring diagram, UART1/ESP contention warning, and zero contradictions with Section 4.

### Phase 3 Unit Tests: Hardware-in-the-Loop Bench Tests
* **Test 3A — FTDI Local Loopback Test (Raspberry Pi 5 Only):**
  * Short FTDI `TX` to FTDI `RX` with a DuPont jumper, run `stty -F /dev/ttyUSB0 115200 cs8 -cstopb -parenb raw -echo`, and confirm `echo -n "LOOPBACK_OK" > /dev/ttyUSB0` appears intact on `cat /dev/ttyUSB0`.
* **Test 3B — Bidirectional Next $\leftrightarrow$ Pi 5 Link Test:**
  * Confirm typing on Next prints cleanly in Pi's `cat /dev/ttyUSB0`, and `echo -n "HELLO NEXT" > /dev/ttyUSB0` prints cleanly on the Next screen in both `.bas` and `.asm` terminals.
* **Test 3C — 1,024-Byte Burst Stress Test:**
  * At 115,200 baud (8N1), 256 bytes take only ~22.2 ms and can fit completely inside an empty 256-byte RX FIFO. Send a **1,024-byte** continuous payload from Pi 5 (`head -c 1024 /dev/zero | tr '\0' 'A' > /dev/ttyUSB0`) to reliably demonstrate RX FIFO overflow in NextBASIC vs. zero-drop throughput in Z80 assembly.
* **Test 3D — Schematic & FIFO Verification:**
  * Confirm the KS3 Issue 5 / 5A joystick mux IC part number (`74HC157D` or revision equivalent) and verify actual RX FIFO depth on core 3.03.03.

### Phase 4 Unit Tests: MIDI Timing & Framing Validation
* **Test 4A — Dynamic `NextReg 0x11` Prescaler Calculation Test:**
  * Confirm Z80 MIDI init routine reads `NextReg 0x11` bits `[2:0]`, selects the matching prescaler from Section 4D, and writes low (`bit 7 = 0`) and high (`bit 7 = 1`) 7-bit halves to `Port 0x143B` (clearing `Port 0x153B` bits `[2:0]` if previously set for slow baud rates).
* **Test 4B — 3-Byte MIDI Message Framing Test:**
  * Transmit/receive a standard MIDI Note-On message (`0x90 0x3C 0x7F` — Channel 1, Middle C, Velocity 127) at 31,250 baud (8N1) without framing errors or stuck notes.

---

## 7. Project Roadmap & Phase Handoff Status
* **Phase 1 — Technical Discovery, Editorial Structuring, Verification Suite, Technical Audit & Design Specification:** **COMPLETE (audited & revised Dec 24, 2026).**
* **Phase 2 — Full Article Drafting & Companion Code Generation:** **NEXT ACTIVE PHASE.**
  * *Deliverables:* `README.md` (following Section 5), `src/uart_term.bas`, `src/uart_term.asm`, passing Phase 2 unit tests (Section 6), full wiki cross-check of `0x163B` bits, and an updated Section 8 entry in `ARTICLE_DESIGN.md`.
* **Phase 3 — Hardware Verification & Field Errata (Planned):**
  * *Scope:* Executing Phase 3 bench tests (3A–3D) on physical ZX Spectrum Next KS3 and Raspberry Pi 5 hardware, adding real-world wiring photos/diagrams to supplement ASCII art, and documenting any practical hardware quirks discovered during testing.
* **Phase 4 — Series Continuation: The MIDI Interface Installment (Planned):**
  * *Scope:* Spinning off a follow-up tutorial (`MIDI_INTERFACE.md` or Part 2 of the series) covering the 31,250 baud prescaler configuration, building a 3.3V-safe 5-pin DIN optocoupler circuit, writing interrupt-driven Z80 assembly routines for MIDI playback and recording, and passing Phase 4 unit tests.

---

## 8. AI Collaboration & Token Attribution Log

### Phase 1: Technical Discovery, Editorial Structuring, Verification Suite & Design Specification
* **Date:** December 24, 2026
* **AI Model & Version:** **Gemini 3 Flash** (Google Gemini web/app conversational model; exact internal build hash not exposed to model runtime).
* **Estimated Token Usage (Phase 1 Cumulative):**
  * **Input / Context Tokens (across 25 conversational turns):** ~25,000 tokens *(estimated)*
  * **Output Tokens Generated:** ~22,500 tokens *(estimated)*
  * **Total Estimated Tokens (Phase 1):** **~47,500 tokens** *(best-faith estimate; exact billing/telemetry counters are not accessible to the model)*
* **Collaboration Breakdown:**
  * **Human Author:** Defined the core hardware experiment (ZX Spectrum Next KS3 Joystick UART $\leftrightarrow$ 3.3V FTDI $\leftrightarrow$ Raspberry Pi 5), established the long-term MIDI project context, set the hobbyist magazine vision, decided on sidebar structure, selected KS3 hardware focus, mandated first-class Z80 assembly inclusion, established the open AI-attribution policy, named the design document `ARTICLE_DESIGN.md`, structured the multi-phase roadmap and LLM handoff preamble, resolved web UI formatting rules, and mandated per-phase unit tests and on-demand verification audits.
  * **AI Assistant (Gemini 3 Flash):** Verified Spectrum Next UART register/port specifications (`NextReg 0x0B`, `NextReg 0x11`, ports `0x133B`–`0x163B`) and 3.3V hardware limits (`74HC157D`), ran Python verification checks on all video clock prescalers and MIDI baud tolerances, drafted initial NextBASIC and Linux CLI test workflows, co-designed the magazine-style article outline, designed the Phase 1–4 unit test suite, and compiled this design specification and checkpoint document.

### Phase 1 (Revision): Technical Audit, Errata Pass & Updated Specification
* **Date:** December 24, 2026
* **AI Model & Version:** **Google Gemini Helium** *(exact model version and internal build hash are not exposed to the model runtime).*
* **Estimated Token Usage (Audit & Revision Pass):**
  * **Input / Context Tokens (including uploaded `ARTICLE_DESIGN.md` and canonical web/register lookup results):** ~18,000 tokens *(estimated)*
  * **Output Tokens Generated (audit report + updated `ARTICLE_DESIGN.md`):** ~7,500 tokens *(estimated)*
  * **Total Estimated Tokens (Phase 1 Revision):** **~25,500 tokens** *(best-faith estimate; exact billing/telemetry counters are not accessible to the model)*
* **Collaboration Breakdown:**
  * **Human Author:** Requested a full design analysis, fact verification of Section 4, flaw identification, improvement suggestions, and an updated downloadable `ARTICLE_DESIGN.md` incorporating the audit fixes.
  * **AI Assistant (Google Gemini):** Cross-checked Section 4 against official/community ZX Spectrum Next references (`explorer.specnext.dev/registers`, `ZXSpectrumNextTests/ports.txt`, SpecNext Wiki) and re-ran Python prescaler/error assertions; corrected the self-contradicting `NextReg 0x0B` bit layout (`bit 7` enable, `bit 6` reserved `0`, `bits 5:4` mode, `bit 0` UART select, soft-reset `0x01`, ~64 scan-line resume delay); switched the recommended standalone lab default from UART0 to **UART1** (`0xA1` / `0x153B = 0x40`) to prevent ESP Wi-Fi contention (or hold ESP in reset via `NextReg 0x02` bit `7`); documented the full **17-bit prescaler** (`0x153B` bits `2:0`), non-blocking `0` empty reads on `0x143B`, `NextReg 0x83` bit `4`, and Mode `%001` HDMI compatibility; added `CTS_n` 3-wire guidance and `NextReg 0x0B` exit teardown; flagged `74HC157D` part-number, RX FIFO depth, and full `0x163B` bit-table verification for follow-up; updated Test 1A/1B/2A/2B, expanded Test 3C to a **1,024-byte** burst, and added Test 3D.

### Phase 2: Full Article Drafting & Companion Code Generation
* *(Pending — to be completed, verified against Section 6, and logged by the Phase 2 LLM contributor.)*

### Phase 3: Hardware Verification & Field Errata
* *(Planned — to be completed after physical bench testing on ZX Spectrum Next KS3 & Raspberry Pi 5.)*

### Phase 4: Series Continuation — The MIDI Interface Installment
* *(Planned — follow-up tutorial covering 31,250 baud MIDI hardware and Z80 routines.)*
