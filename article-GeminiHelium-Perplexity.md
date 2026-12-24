# Talking to the Outside World: Exploring Serial Communication on the ZX Spectrum Next

*By the project author, with AI drafting and audit support*

> **Collaboration Colophon:** This article was directed, edited, and shaped by the human author, who also oversees any hardware verification performed on the bench. Drafting, technical synthesis, and divider-math checks for this edition were performed with **GeminiHelium-Perplexity** (author-supplied identifier; exact runtime model version and token telemetry are unavailable). See the [Detailed collaboration log](ARTICLE_DESIGN.md#8-ai-collaboration-and-token-attribution-log) for earlier design passes, historical attribution records, and open verification gates.
>
> **License & Publication Status:** Author-approved licensing should be inserted prior to public release. This edition is a **pre-bench draft**—no target KS3 runtime execution, assembly compilation, or physical wiring measurements have been recorded for this build yet.

On the left side of a ZX Spectrum Next sits a familiar nine-pin socket that most of us treat purely as an invitation to play a game. Plug in a joystick, push left, tap fire, and the machine reacts. It feels like a simple, one-way conversation between a plastic switch and a classic computer.

Yet behind that DB-9 port, the Next can quietly switch roles. Flip a single control register, and the socket that normally listens for a fire button turns into a genuine serial doorway—one that lets a modern retro machine speak plain text across a desk to a Raspberry Pi. No Ethernet stack, no Wi-Fi pairing, no custom protocol: just two machines trading bytes over three copper wires and a shared sense of timing.

Before a single jumper wire touches the Next, though, we are going to build the bridge in stages so that every step proves the last one. First we will make the USB-to-serial adapter talk to itself. Then we will introduce it to the Spectrum Next using a short, self-contained BASIC terminal. Only after those two machines trade real messages will we peek under the hood at framing, status bits, Z80 assembly, and why your video timing quietly controls the speed of your serial port.

---

## Scope & Equipment

This walkthrough targets one specific setup:

- **Computer:** Standalone ZX Spectrum Next KS3 Issue 5 running core **3.03.03** (no internal Pi Zero accelerator) [ref-6].
- **Port:** UART1 routed through the **left** joystick DB-9 connector.
- **Host:** Raspberry Pi 5 running Raspberry Pi OS (or another Debian-based Linux system).
- **Adapter:** An **FTDI USB-to-TTL serial adapter with selectable 3.3 V logic**—verify the actual TX pin voltage on your unit before wiring it to the Next.
- **Bench basics:** A few female-to-female / male-to-female jumper wires, a multimeter for voltage and continuity checks, and a DB-9 breakout (explicitly check whether its labels show the mating face or the solder side).

> [!NOTE]
> **Serial 101**
> Asynchronous serial (UART) sends one byte at a time over a single wire without a separate clock line. Both sides simply agree in advance on the speed (baud rate, such as **115,200** bits per second) and the shape of each character (**8N1**: 8 data bits, no parity, 1 stop bit). Because TX on one side feeds RX on the other, the two devices form a simple crossover conversation anchored by a shared ground wire.

> [!WARNING]
> **The Golden Rule of 3.3 V**
> Treat ZX Spectrum Next joystick inputs as **3.3 V logic only**—never 5 V TTL and never raw RS-232. On an FTDI adapter, a jumper label or a 3.3 V power pin is **not** proof that TX and RX swing at 3.3 V; some selectors only change the power output. Select 3.3 V, measure the actual TX idle voltage with a multimeter before connecting the Next, and leave **adapter VCC disconnected**. Leave the Next's **+5 V (pin 5)** and **CTS (pin 6)** unconnected as well.

---

## Step 1: Make the Adapter Talk to Itself

Before inviting the Spectrum Next onto the desk, it pays to prove that the Raspberry Pi and the FTDI adapter can hold a conversation on their own. If loopback works, you know your USB cable, Linux device node, permissions, and `stty` settings are all healthy—so if anything stays silent later, you will know not to blame the Pi.

At this stage, **only the Raspberry Pi and the FTDI adapter are in use**. Leave the ZX Spectrum Next switched **off and disconnected**.

```text
Raspberry Pi --USB-- [FTDI adapter] --(jumper: TX to RX)    [Next: OFF / disconnected]
                                    (VCC: unconnected)
```

1. **Find your adapter's device node.** Plug the FTDI adapter into the Raspberry Pi and look for a stable name under `/dev/serial/by-id/` (preferred) or check `/dev/ttyUSB0`:

```sh
ls -l /dev/serial/by-id/ /dev/ttyUSB* 2>/dev/null
```

If Linux denies permission when you open the port, confirm your user is in the `dialout` group (`groups`), add it if needed (`sudo usermod -aG dialout "$USER"`), and log back in. You should not need to run this lab as `root`.

2. **Place a loopback jumper** directly between the adapter's TX and RX pins, leaving VCC unconnected.

3. **Open two terminal shells** on the Pi using the exact same verified device node (`/dev/ttyUSB0` below is an example). In the first shell, configure 115,200 8N1 raw mode and start listening:

```sh
stty -F /dev/ttyUSB0 115200 cs8 -cstopb -parenb raw -echo -crtscts -ixon -ixoff
cat /dev/ttyUSB0
```

In the second shell, send a short payload without an appended newline:

```sh
printf '%s' 'HELLO NEXT' > /dev/ttyUSB0
```

**Checkpoint:** You should see `HELLO NEXT` appear immediately in the first shell with no trailing newline. Notice that `cat` blocks while waiting for bytes—press `Ctrl-C` when you are ready to stop it, and close the reader before running any separate capture test.

---

## Step 2: Introduce the Spectrum Next

Now that the adapter has proven it can hear itself, remove the loopback jumper completely. It is time to give the FTDI adapter a second machine to talk to.

```text
Raspberry Pi --USB-- [FTDI adapter]                 [Next KS3 Left DB-9]
                      TX  -------------------------> RX  (pin 9)
                      RX  <------------------------- TX  (pin 7)
                      GND -------------------------- GND (pin 8)
                      VCC (not connected)            +5V (pin 5, not connected)
                                                     CTS (pin 6, not connected)
```

Before powering the Next on, run three quick bench checks beside the diagram:

- **Orientation:** Confirm pin 5, pin 7, pin 8, and pin 9 on your physical DB-9 breakout (verify whether its silkscreen shows the mating face or the solder side).
- **Continuity:** With power off, confirm GND (pin 8) reaches adapter GND, adapter TX reaches pin 9, and pin 7 reaches adapter RX—with no shorts to pin 5 (+5 V).
- **Voltage:** Confirm the FTDI adapter is set to 3.3 V logic and that its TX line measures ~3.3 V idle (not ~5 V) with VCC left unconnected.

| Next Left DB-9 Pin | Signal (relative to Next) | Three-Wire Lab Connection |
| ---: | :--- | :--- |
| 7 | TX output | To adapter RX |
| 9 | RX input | From adapter TX |
| 8 | Signal ground | To adapter GND |
| 6 | Active-low CTS input (hardware flow control) | Unconnected |
| 5 | +5 V power | Unconnected |

### The First-Contact BASIC Terminal

On the ZX Spectrum Next, boot into NextZXOS and enter the complete numbered listing below. Notice line 110: the program reads the active video timing register so it can pick the exact divider that matches the Raspberry Pi at 115,200 baud. We will unpack *why* video timing affects serial speed right after our first exchange.

```basic
10 REM UART1 Left-Joystick Terminal (115200 8N1)
20 REM Standalone KS3 Issue 5 / Core 3.03.03 (pre-bench draft)
30 LET saved0b = REG 11
40 LET saved83 = REG 131
50 IF (saved83 & 16) = 0 THEN REG 131, saved83 | 16
60 REG 11, 161
70 REM Select UART1 (bit 6 = 1) and enable upper divider write (bit 4 = 1)
80 LET mode = (REG 17) & 7
90 LET d = 243
100 IF mode = 1 THEN LET d = 248
110 IF mode = 2 THEN LET d = 256
120 IF mode = 3 THEN LET d = 260
130 IF mode = 4 THEN LET d = 269
140 IF mode = 5 THEN LET d = 278
150 IF mode = 6 THEN LET d = 286
160 IF mode = 7 THEN LET d = 234
170 LET lo = d & 127
180 LET hi = 128 | ((d >> 7) & 127)
190 LET top = (d >> 14) & 7
200 OUT 5435, 80 | top
210 OUT 5179, lo
220 OUT 5179, hi
230 OUT 5691, 24
240 PRINT "UART1 ready (115200 8N1). Mode "; mode; ", div "; d
250 PRINT "Press SHIFT+Q to quit and restore NextReg 0x0B."
260 LET s = IN 4923
270 IF (s & 1) = 0 THEN GO TO 320
280 LET b = IN 5179
290 IF b = 10 THEN PRINT : GO TO 320
300 IF b = 13 THEN GO TO 320
310 IF b >= 32 AND b <= 126 THEN PRINT CHR$ b;
320 LET k$ = INKEY$
330 IF k$ = "" THEN GO TO 260
340 IF k$ = "Q" THEN GO TO 390
350 LET s = IN 4923
360 IF (s & 2) <> 0 THEN GO TO 350
370 OUT 5179-256, CODE k$
380 GO TO 260
390 REG 11, saved0b
400 REG 131, saved83
410 PRINT : PRINT "Restored NextReg 0x0B="; saved0b; " and 0x83="; saved83
420 STOP
```

*(Port quick-reference for the decimal numbers above: `4923` = `0x133B` status/TX, `5179` = `0x143B` RX/divider, `5435` = `0x153B` control/upper divider, `5691` = `0x163B` frame. On line 370, `5179-256` equals `4923`, writing the outgoing byte to `0x133B`.)*

**How to run it and quit cleanly:**

1. Type `RUN` on the Next. You should see `UART1 ready (115200 8N1)` along with the active timing mode and divider.
2. On the Raspberry Pi, start your listener in shell 1 (`cat /dev/ttyUSB0`) using the same `stty` setup from Step 1.
3. In shell 2 on the Pi, send `HELLO NEXT`:

```sh
printf '%s' 'HELLO NEXT' > /dev/ttyUSB0
```

4. **Checkpoint:** `HELLO NEXT` should appear on the Spectrum Next screen. Now press lowercase **`z`** or uppercase **`Z`** on the Next keyboard (note that **`Q`**—`SHIFT+Q`—quits the program) and confirm `Z` appears in shell 1 on the Pi.

**Exit, restoration, and recovery:** Pressing `Q` restores the saved `NextReg 0x0B` (joystick routing) and `NextReg 0x83` (port decode enable) before stopping. It intentionally does **not** restore the UART1 divider, frame register (`0x163B`), or UART selector (`0x153B` bit 6). If you stop the program early with **Break** or encounter an abnormal exit, restore the route manually from the NextBASIC prompt with `REG 11, saved0b` (or `REG 11, 1` to return to the documented soft-reset value [ref-1]).

> **Verification note:** The BASIC listing above has not yet been entered and executed on a physical KS3 Issue 5 / core 3.03.03 board. Treat the two-way checkpoint as the expected behavior to verify on your target hardware.

---

## Step 3: Change One Thing — Newlines & What the UART Actually Sees

Once `HELLO NEXT` crosses the desk cleanly, try a tiny experiment: send the exact same phrase **with a trailing newline** from the Pi:

```sh
printf '%s\n' 'HELLO NEXT' > /dev/ttyUSB0
```

On the Next screen, the cursor drops to a new line. That tiny difference reveals a fundamental rule of serial communication: **the UART does not know what a "line" is**. It simply delivers bytes—here, ten printable ASCII characters followed by `0x0A` (Line Feed). Our BASIC terminal explicitly watched for byte `10` (`b = 10`) and turned it into a `PRINT` newline.

A few small details explain how the hardware coordinates that handoff:

- **Routing vs. selection:** `NextReg 0x0B` (`0xA1`) physically routes UART1 to the left joystick DB-9 connector [ref-1][ref-2]. Meanwhile, port `0x153B` bit 6 selects which UART the CPU talks to (`0x40` for UART1) [ref-4]. Both must agree on UART1.
- **Port decode enable:** `NextReg 0x83` bit 4 must be set for the CPU to decode ports `0x133B`–`0x163B` [ref-1]. Our program checks it, enables it if needed, and restores it on normal exit.
- **8N1 framing:** Writing `0x18` (decimal `24`) to `0x163B` explicitly sets 8 data bits, no parity, 1 stop bit, with hardware flow control disabled [ref-3]. (If you ever need to flush queued data deliberately, write `0x98` then `0x18`—note that bit 7 *holds* TX/RX in reset until cleared, discarding queued bytes.)
- **Reading safely:** Reading `0x143B` pops one received byte—and returns `0` if the receiver is empty. Always check `0x133B` bit 0 (receive-ready) first so a genuine received `0x00` byte is never mistaken for silence.
- **Sending conservatively:** Wait until `0x133B` bit 1 is clear before offering the next byte to `0x133B`. Do not treat bit 1 as "wire idle"; exact FIFO depths and TX-idle flags (such as bit 4 and overflow bit 2) remain open target-core checks for KS3 3.03.03 [ref-5][ref-6].

---

## Troubleshooting at the Bench

When a serial link stays quiet, test one layer at a time from the Pi outward:

- **No `/dev/ttyUSB*` or permission denied:** Run `lsusb` and `ls -l /dev/serial/by-id/`. Add your user to `dialout` and re-login rather than running as `root`.
- **No loopback on the FTDI adapter:** Confirm the jumper connects TX to RX on the adapter itself, both shells use the identical device node, and `stty` ran with `-echo -crtscts -ixon -ixoff`.
- **One-way link (only Pi→Next or only Next→Pi):** Double-check the crossover (TX→pin 9, RX←pin 7) and common ground (pin 8). Verify `NextReg 0x0B = 0xA1`, `0x153B` bit 6 = 1, `NextReg 0x83` bit 4 = 1, and `0x163B = 0x18`.
- **Garbled characters:** Almost always a baud-rate or video-timing mismatch. Verify both sides use `115200 8N1` and rerun the terminal after changing the Next's video mode.
- **Dropped characters during a fast burst:** NextBASIC is relatively slow at printing characters one by one. If you want to move faster data without BASIC interpreter overhead, try the Z80 assembly terminal below.

---

## Optional: The Same Experiment in Z80 Assembly

Running the same experiment in Z80 assembly strips away the BASIC interpreter's line parsing and variable lookups. You get direct 16-bit `IN`/`OUT` polling on `0x133B`–`0x163B` via `BC`, explicit 17-bit divider initialization (even when the upper chunk is zero), and clean entry/exit restoration of `NextReg 0x0B` and `0x83`.

Save the complete listing below locally as **`uart_term.asm`**. Assemble it with:

```sh
sjasmplus --nologo --msg=war uart_term.asm
```

This build produces a raw binary artifact (`uart_term.bin`) located at `0x8000`—**do not** launch a `.bin` file as if it were a `.nex` executable. From NextBASIC, load it into memory and call it with `LOAD "uart_term.bin" CODE 32768` followed by `LET r = USR 32768` (or verify the entry point in your own loader). Press **`Q`** to restore `NextReg 0x0B` and `0x83` and return cleanly.

```asm
; uart_term.asm — Z80 polling terminal for ZX Spectrum Next KS3 (UART1, left DB-9)
; Pre-bench draft: not yet assembled or executed on target KS3 3.03.03 hardware.
; Build: sjasmplus --nologo --msg=war uart_term.asm

        DEVICE ZXSPECTRUMNEXT
        ORG $8000

PORT_STATUS_TX  EQU $133B
PORT_RX_DIV     EQU $143B
PORT_CTRL_DIV   EQU $153B
PORT_FRAME      EQU $163B

REG_JOY_IO      EQU $0B
REG_VIDEO_MODE  EQU $11
REG_DECODE      EQU $83

Start:
        ; Save original NextReg 0x0B (routing) and 0x83 (port decode enable)
        LD      BC,$243B
        LD      A,REG_JOY_IO
        OUT     (C),A
        INC     B
        IN      A,(C)
        LD      (saved_0b),A

        DEC     B
        LD      A,REG_DECODE
        OUT     (C),A
        INC     B
        IN      A,(C)
        LD      (saved_83),A

        ; Ensure NextReg 0x83 bit 4 is set so 0x133B-0x163B decode internally
        OR      $10
        OUT     (C),A

        ; Route UART1 to left joystick connector (NextReg 0x0B = 0xA1)
        NEXTREG REG_JOY_IO,$A1

        ; Read active video timing (NextReg 0x11 & 7) and pick 115200 divider
        DEC     B
        LD      A,REG_VIDEO_MODE
        OUT     (C),A
        INC     B
        IN      A,(C)
        AND     $07
        LD      L,A
        LD      H,0
        ADD     HL,HL
        LD      DE,div_table_115200
        ADD     HL,DE
        LD      E,(HL)
        INC     HL
        LD      D,(HL)          ; DE = 17-bit divider (bits 16:14 in D bit 6:5:...)

        ; Write upper divider chunk (0x50 | ((div >> 14) & 7)) to 0x153B
        LD      A,D
        RLCA
        RLCA
        AND     $07
        OR      $50
        LD      BC,PORT_CTRL_DIV
        OUT     (C),A

        ; Write low 7 bits (bit 7 = 0) and middle 7 bits (bit 7 = 1) to 0x143B
        LD      BC,PORT_RX_DIV
        LD      A,E
        AND     $7F
        OUT     (C),A

        LD      A,E
        RLCA
        LD      A,D
        RLA
        AND     $7F
        OR      $80
        OUT     (C),A

        ; Explicitly set 8N1, no hardware flow control, TX/RX enabled
        LD      BC,PORT_FRAME
        LD      A,$18
        OUT     (C),A

MainLoop:
        ; Check RX ready (0x133B bit 0) before reading 0x143B
        LD      BC,PORT_STATUS_TX
        IN      A,(C)
        BIT     0,A
        JR      Z,CheckKey

        LD      BC,PORT_RX_DIV
        IN      A,(C)
        CP      $0A
        JR      Z,PrintNewline
        CP      $20
        JR      C,CheckKey
        CP      $7F
        JR      NC,CheckKey
        RST     16              ; Print printable ASCII character via ROM
        JR      CheckKey

PrintNewline:
        LD      A,$0D
        RST     16

CheckKey:
        ; Simple keyboard check via LAST_K ($5C08) for demo clarity
        LD      A,($5C08)
        OR      A
        JR      Z,MainLoop
        LD      E,A
        XOR     A
        LD      ($5C08),A

        LD      A,E
        CP      'Q'
        JR      Z,ExitClean

        ; Wait until 0x133B bit 1 is clear before offering TX byte
WaitTX:
        LD      BC,PORT_STATUS_TX
        IN      A,(C)
        BIT     1,A
        JR      NZ,WaitTX
        LD      A,E
        OUT     (C),A
        JR      MainLoop

ExitClean:
        ; Restore original NextReg 0x0B and 0x83
        LD      BC,$243B
        LD      A,REG_JOY_IO
        OUT     (C),A
        INC     B
        LD      A,(saved_0b)
        OUT     (C),A

        DEC     B
        LD      A,REG_DECODE
        OUT     (C),A
        INC     B
        LD      A,(saved_83)
        OUT     (C),A
        RET

saved_0b:       DB 0
saved_83:       DB 0

div_table_115200:
        DW 243, 248, 256, 260, 269, 278, 286, 234

        SAVEBIN "uart_term.bin", Start, $-Start
```

*(As with the BASIC terminal, this listing has not yet been assembled with `sjasmplus` or bench-tested on KS3 Issue 5 / core 3.03.03; no speed comparison is claimed until measured.)*

---

## Why Does Video Timing Affect Serial?

If you ever switch your Spectrum Next's display timing—say, from a VGA mode to HDMI timing—and suddenly watch clean `HELLO NEXT` messages turn into garbled symbols, the culprit is the master clock. The UART derives its bit timing from the **active video timing clock** (`NextReg 0x11 & 7`), **not** the Z80 CPU speed [ref-7].

> [!TIP]
> **Calculating Custom Baud Rates**
> Divide the active master clock (in Hz) by your target baud rate and round to the nearest integer: `divider = round(clock_hz / baud)`. The actual nominal baud rate is `clock_hz / divider`. Always write all three chunks of the 17-bit divider—even when the upper chunk (`0x153B` bits `2:0`) is zero—so stale upper bits from earlier software cannot corrupt the speed.

For example, in **mode 0** (28,000,000 Hz) at 115,200 baud, `28,000,000 / 115,200 ≈ 243.06`, giving a divider of **243** (0.023% nominal error). Switch to **mode 7** (27,000,000 Hz HDMI timing) without rerunning the terminal, and that old divider of 243 runs too slow (`27,000,000 / 243 = 111,111` baud—about 3.5% off), which garbles text. Rerunning the terminal reads the new mode and picks **234** (0.160% nominal error).

| Mode | Master Clock (Hz) | Divider @ 115,200 | Nominal Error (%) | Divider @ 31,250 | Nominal Error (%) |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | 28,000,000 | 243 | 0.023 | 896 | 0.0000 |
| 1 | 28,571,429 | 248 | 0.006 | 914 | 0.0313 |
| 2 | 29,464,286 | 256 | 0.091 | 943 | 0.0151 |
| 3 | 30,000,000 | 260 | 0.160 | 960 | 0.0000 |
| 4 | 31,000,000 | 269 | 0.036 | 992 | 0.0000 |
| 5 | 32,000,000 | 278 | 0.080 | 1024 | 0.0000 |
| 6 | 33,000,000 | 286 | 0.160 | 1056 | 0.0000 |
| 7 | 27,000,000 | 234 | 0.160 | 864 | 0.0000 |

### Looking Ahead: The MIDI Connection

That second divider column—**31,250 baud**—is classic MIDI speed, and every single timing mode hits it within 0.032% nominal error. Just remember that **MIDI is a separate electrical interface** (current loop with opto-isolation), *not* a 3.3 V TTL crossover cable with a different baud rate. Treat it as a future installment once your UART baseline is verified on the bench.

---

## Verification Status

| Check | Status |
| :--- | :--- |
| Divider table math (16 divisors & nominal errors) | Checked |
| BASIC terminal syntax & KS3 3.03.03 run | Not run |
| `uart_term.asm` assembly (`sjasmplus`) & run | Not run |
| FTDI 3.3 V voltage, DB-9 orientation & continuity | Not run |
| Bidirectional exchange (`HELLO NEXT` / `Z`) & 1,024-byte burst | Not run |
| Target-core TX-idle / RX-FIFO semantics | Open |

---

## External References

1. <a id="ref-1"></a>TBBlue register reference — [registers.txt](https://gitlab.com/thesmog358/tbblue/-/blob/master/docs/extra-hw/io-port-system/registers.txt)
2. <a id="ref-2"></a>ZX Spectrum Next Wiki — [Joystick I/O Mode Register](https://wiki.specnext.com/index.php/Joystick_I/O_Mode_Register)
3. <a id="ref-3"></a>ZX Spectrum Next Dev Wiki — [UART Frame](https://wiki.specnext.dev/UART_Frame)
4. <a id="ref-4"></a>ZX Spectrum Next Dev Wiki — [UART Control](https://wiki.specnext.dev/UART_Control)
5. <a id="ref-5"></a>KliveIDE implementation notes (comparison evidence) — [Next UART Internals](https://kliveide.net/en/under-the-hood/emulator-internals/next-uart/)
6. <a id="ref-6"></a>System/Next distribution (Issue 5 / core 3.03.03) — [specnext.com/latestdistro](https://www.specnext.com/latestdistro/)
7. <a id="ref-7"></a>ZX Spectrum Next Explorer — [Registers & Timing](https://explorer.specnext.dev/registers)
8. <a id="ref-8"></a>ZX Spectrum Next Dev Wiki — [Circuit Diagrams](https://wiki.specnext.dev/Circuit_Diagrams)
9. <a id="ref-9"></a>ZXSpectrumNextTests (legacy comparison notes) — [ports.txt](https://github.com/MrKWatkins/ZXSpectrumNextTests/blob/develop/ports.txt)
