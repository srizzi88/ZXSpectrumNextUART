# Talking to the Outside World: Exploring Serial Communication on the ZX Spectrum Next

Plug a classic nine-pin joystick into the left side of a ZX Spectrum Next and the socket does what it has done for forty years: it listens for up, down, left, right, and fire. Yet behind those same brass pins sits an FPGA that can quietly rewire the connector on command. With a single register write, a port built for arcade switches turns into a high-speed serial line capable of carrying plain sentences across your workbench to a Raspberry Pi [[1]](#ref-1)[[2]](#ref-2).

This feature walks through that transformation from first contact to low-level control. You will start by proving your USB serial adapter can talk to itself before the Spectrum Next is even switched on, then wire a three-wire crossover into the left DB-9 socket, run a short NextBASIC terminal to exchange live text with a Raspberry Pi 5, and finally look under the hood at why video timing governs serial speed—and how a compact Z80 assembly terminal removes the BASIC interpreter from the loop.

> **Collaboration colophon**
> - **Human author:** Project direction, hardware target selection, editorial decisions, and any physical bench verification performed.
> - **AI assistant:** Drafting, technical synthesis, and divider-arithmetic verification — Perplexity (`Gemini4Neon-Perplexity`, user-supplied identifier; exact runtime model identifier and input/output token telemetry are unavailable).
> - **Date:** December 24, 2026.
> - **Provenance:** [Detailed collaboration log](ARTICLE_DESIGN.md#8-ai-collaboration-and-token-attribution-log)

---

## What You Need on the Bench

Before touching a jumper wire, gather everything for the full build. This tutorial targets one specific hardware and firmware combination; Issue 5A boards, earlier KS1/KS2 revisions, and other FPGA cores belong in separate compatibility rows rather than implied support [[6]](#ref-6).

| Item | Target specification |
|---|---|
| **ZX Spectrum Next** | Standalone KS3 Issue 5, FPGA core **3.03.03**, **no** internal Pi Zero accelerator [[6]](#ref-6) |
| **Host computer** | Raspberry Pi 5 running Raspberry Pi OS (or another Debian-based Linux) |
| **USB–UART adapter** | FTDI USB-to-TTL serial adapter with selectable **3.3 V** logic levels |
| **Breakout & wiring** | DB-9 female breakout (to mate with the Next’s left joystick port) and female-to-female / male-to-female jumper wires |
| **Test tools** | Multimeter (for voltage and continuity checks before connecting power) |
| **Optional (assembly)** | `sjasmplus` Z80 cross-assembler on the Raspberry Pi or your workstation |

> [!WARNING]
> **The Golden Rule of 3.3 V**
>
> Treat the ZX Spectrum Next joystick pins as **3.3 V logic only**—never apply 5 V TTL signals and never connect raw RS-232 (which swings to ±12 V). Set your FTDI adapter to **3.3 V logic** and measure the adapter’s TX pin against GND with a multimeter before connecting the Next. A jumper label or a 3.3 V power pin alone is not proof that the signal lines are 3.3 V; some adapters only switch VCC while leaving TX at 5 V. Leave the adapter’s **VCC** pin completely disconnected, and leave the Next’s **+5 V (pin 5)** disconnected as well.

---

## Step 1: Make the Adapter Talk to Itself

Before introducing a second computer—and doubling the number of places a mistake can hide—prove that the Raspberry Pi and the FTDI adapter can complete a round trip on their own. **Only the Raspberry Pi and the FTDI adapter are in use here; keep the ZX Spectrum Next powered off and completely disconnected.**

Set the adapter’s voltage selector to 3.3 V, plug it into a USB port on the Raspberry Pi 5, and place a single jumper wire between the adapter’s **TX** and **RX** pins:

```text
Raspberry Pi --USB-- [FTDI adapter]
                         TX ---+
                               |  (loopback jumper)
                         RX ---+
                         GND      (unconnected)
                         VCC      (unconnected)

                     [ZX Spectrum Next: OFF & DISCONNECTED]
```

First, find the adapter’s Linux device node. `/dev/ttyUSB0` is used as an example below, but if your system provides an unambiguous `/dev/serial/by-id/` symlink, prefer that path:

```sh
ls -l /dev/serial/by-id/ /dev/ttyUSB*
```

Open two terminal windows on the Raspberry Pi. In the first window, configure the port for 115,200 baud, 8 data bits, no parity, 1 stop bit (8N1), raw mode, and no flow control, then start listening with `cat`:

```sh
stty -F /dev/ttyUSB0 115200 cs8 -cstopb -parenb raw -echo -crtscts -ixon -ixoff
cat /dev/ttyUSB0
```

`cat` will sit quietly and block while waiting for incoming bytes—that is expected, and you can stop it at any time with **Ctrl-C**. In the second window, transmit a short test string without a trailing newline:

```sh
printf '%s' 'LOOPBACK OK' > /dev/ttyUSB0
```

**Expected result:** `LOOPBACK OK` appears immediately in the first window with no extra newline appended.

- **No `/dev/ttyUSB0` device?** Unplug and replug the FTDI adapter, then check `dmesg | tail -n 20` to confirm the kernel detected it.
- **Permission denied?** Do not run the lab as `root`. Add your user to Debian’s `dialout` group (`sudo usermod -aG dialout "$USER"`), log out and back in, and retry.
- **Nothing printed in the reader window?** Stop `cat` with Ctrl-C, double-check that both terminals point to the exact same device node, and verify that the jumper firmly bridges TX to RX on the adapter.

Once loopback passes, **stop `cat` with Ctrl-C and remove the loopback jumper** before moving on.

---

## Step 2: Wire the Left Joystick Port and Say Hello

With the Pi’s side of the link proven, it is time to give the adapter a second machine to talk to. Inside the ZX Spectrum Next, `NextReg 0x0B` can reroute either UART0 or UART1 out through a joystick connector [[1]](#ref-1)[[2]](#ref-2). In this standalone lab we route **UART1** to the **left joystick port** using only three wires: transmit, receive, and ground.

### Three-Wire DB-9 Crossover

With the ZX Spectrum Next **powered off**, wire the FTDI adapter to a DB-9 female breakout for the Next’s left joystick socket. Notice the crossover: the adapter’s output (TX) feeds the Next’s input (RX), and the Next’s output (TX) feeds the adapter’s input (RX) [[2]](#ref-2).

```text
Raspberry Pi --USB-- [FTDI adapter]                 [Next Left DB-9]
                         TX -------------------------> Pin 9 (RX input)
                         RX <------------------------- Pin 7 (TX output)
                         GND ------------------------- Pin 8 (GND)
                         VCC (NC)                      Pin 5 (+5 V, NC)
                                                       Pin 6 (CTS, NC)
```

| Next Left DB-9 Pin | Signal (relative to Next) | Three-wire lab connection |
|---|---|---|
| **7** | TX output | Connect to FTDI adapter **RX** [[2]](#ref-2) |
| **9** | RX input | Connect to FTDI adapter **TX** [[2]](#ref-2) |
| **8** | Signal ground (GND) | Connect to FTDI adapter **GND** [[2]](#ref-2) |
| **6** | Active-low CTS input | **Not connected** (no hardware flow control) [[2]](#ref-2) |
| **5** | +5 V power | **Not connected** [[2]](#ref-2) |

Before plugging the breakout into the Next, perform three quick bench checks:

1. **Orientation:** Inspect the tiny molded pin numbers on the **mating face** of the DB-9 female breakout (and remember the **solder side** is its mirror image). Confirm pins 5, 7, 8, and 9 match the table above.
2. **Continuity:** With a multimeter in continuity mode, confirm each jumper wire reaches its intended DB-9 pin and that there is no short between pin 5 (+5 V) and pin 8 (GND).
3. **Voltage:** With the FTDI adapter plugged into the Pi (and still disconnected from the Next), measure FTDI **TX** to **GND**. Confirm it reads approximately **3.3 V** (idle-high TTL), not 5 V.

Once all three checks pass, connect the DB-9 breakout to the Next’s **left** joystick port and power on the Spectrum Next.

### The NextBASIC Terminal

Enter the following complete NextBASIC program on the Spectrum Next. When it starts, it saves your current joystick routing, ensures the UART I/O ports are decoded, routes UART1 to the left joystick port, and **reads the active video timing mode** to pick the exact clock divider that matches the Raspberry Pi at 115,200 baud [[1]](#ref-1)[[3]](#ref-3)[[4]](#ref-4)[[5]](#ref-5).

```basic
10 REM NextBASIC UART1 Left-Joystick Terminal (115200 8N1)
20 REM Press ~ (tilde) to quit cleanly and restore joystick routing
30 LET orig0b = REG 11
40 LET orig83 = REG 131
50 IF (orig83 BAND 16) = 0 THEN REG 131, orig83 BOR 16
60 REG 11, 161 : REM 0xA1 = I/O mode enabled, UART left, UART1
70 LET vmode = (REG 17) BAND 7
80 RESTORE 300
90 FOR i = 0 TO vmode : READ div : NEXT i
100 LET dhi = INT (div / 16384)
110 LET dmid = INT (div / 128) - (dhi * 128)
120 LET dlo = div - (INT (div / 128) * 128)
130 OUT 5435, 80 + dhi : REM 0x153B: select UART1 + divider bits 16:14
140 OUT 5179, dlo : REM 0x143B: divider bits 6:0 (bit 7 = 0)
150 OUT 5179, 128 + dmid : REM 0x143B: divider bits 13:7 (bit 7 = 1)
160 OUT 5691, 24 : REM 0x163B: 0x18 = 8N1, no flow control, not in reset
170 PRINT "UART1 terminal ready (mode "; vmode; ", div "; div; "). Press ~ to quit."
180 LET st = IN 4923 : REM 0x133B: UART status
190 IF (st BAND 1) <> 0 THEN LET b = IN 5179 : PRINT CHR$ b;
200 LET k$ = INKEY$
210 IF k$ = "" THEN GO TO 180
220 IF k$ = "~" THEN GO TO 260
230 IF (IN 4923 BAND 2) <> 0 THEN GO TO 230
240 OUT 4923, CODE k$
250 GO TO 180
260 REG 11, orig0b
270 IF (orig83 BAND 16) = 0 THEN REG 131, orig83
280 PRINT : PRINT "Restored NextReg 0x0B to "; orig0b; "."
290 STOP
300 DATA 243, 248, 256, 260, 269, 278, 286, 234
```

Save your work (`SAVE "uart_term.bas"`) and type `RUN`.

### First Two-Way Exchange

On the Raspberry Pi, start the reader in your first terminal window (using the same `stty` setup as before):

```sh
stty -F /dev/ttyUSB0 115200 cs8 -cstopb -parenb raw -echo -crtscts -ixon -ixoff
cat /dev/ttyUSB0
```

In your second Raspberry Pi terminal window, send a greeting to the Spectrum Next:

```sh
printf '%s' 'HELLO NEXT' > /dev/ttyUSB0
```

**Expected result:** `HELLO NEXT` appears on the Spectrum Next screen.

Now test the return path: press **Z** on the Spectrum Next keyboard.

**Expected result:** `Z` appears in the Raspberry Pi’s `cat` window.

### Quitting and Recovery

Press **`~` (tilde)** on the Spectrum Next to exit cleanly. The program restores `NextReg 0x0B` to its original value (and restores `NextReg 0x83` if it had to enable UART port decode). Note that restoring `NextReg 0x0B` does **not** restore every UART register—the CPU UART selector (`0x153B`), frame register (`0x163B`), and baud divider remain at the lab’s 115,200 8N1 settings.

If you interrupt the program with **BREAK** or exit abnormally, your left joystick port will remain in UART mode until you restore `NextReg 0x0B` manually in NextBASIC:

```basic
REG 11, orig0b
```

If `orig0b` is no longer in memory, write the documented soft-reset default `1` (`0x01`) [[1]](#ref-1)[[2]](#ref-2):

```basic
REG 11, 1
```

*(Note: The hardware routing reference notes that keyboard-emulated joystick modes are suppressed while joystick I/O mode is active, while Kempston readings remain available, and mentions a brief recovery delay after leaving I/O mode [[2]](#ref-2).)*

---

## Step 3: Change One Thing — What the Wire Carries vs. What the Screen Draws

Now change a single detail. With both terminals still running, send the same message from the Raspberry Pi, this time with a trailing newline (`\n`, byte `0x0A`):

```sh
printf '%s\n' 'HELLO NEXT' > /dev/ttyUSB0
```

Compare what appears on the Spectrum Next screen against the earlier `printf '%s'` test. On the wire, the UART simply received one extra byte (`0x0A`). It has no concept of lines, cursors, or fonts; it only delivers raw 8-bit values. How that extra byte looks—whether it moves the cursor, prints a symbol, or behaves differently from a Spectrum carriage return (`0x0D`)—depends entirely on how the terminal program renders `CHR$ b`.

> [!NOTE]
> **Serial 101**
>
> Asynchronous serial communication (**UART**) sends one byte at a time over a single wire with no shared clock line. Both ends agree in advance on the bit rate (**115,200 baud**) and the frame format (**8N1**: 1 start bit, 8 data bits, no parity bit, 1 stop bit). Because there is no clock wire, each side times the bits using its own local oscillator—which is why matching the baud rate closely matters so much.

### Four Concepts Behind the Listing

Even in a 30-line BASIC program, four hardware rules keep the link reliable:

1. **Routing vs. UART selection:** `NextReg 0x0B` (`0xA1`) connects UART1’s physical pins to the left joystick socket [[1]](#ref-1)[[2]](#ref-2), while port `0x153B` bit 6 (`0x40` / `0x50`) points the CPU’s UART registers (`0x133B`–`0x163B`) at UART1 [[4]](#ref-4). Both must select the same UART, and `NextReg 0x83` bit 4 must be set so the Next decodes those I/O ports internally [[1]](#ref-1).
2. **8N1 framing:** Writing `0x18` to `0x163B` explicitly selects 8 data bits, no parity, 1 stop bit, hardware flow control off, and ensures the UART is not held in reset (bit 7 of `0x163B` clears the FIFO and **holds** TX/RX in reset until cleared) [[3]](#ref-3).
3. **Status polling:** Before reading a byte, check `0x133B` **bit 0** (receive-ready). Before writing a byte to `0x133B`, wait until **bit 1** is clear [[1]](#ref-1). Do not treat bit 1 as proof that the last bit has left the wire; it only indicates whether the UART is ready to accept another byte.
4. **Empty reads return zero:** Reading `0x143B` when no data is waiting returns `0x00` [[1]](#ref-1). Always test `0x133B` bit 0 first so a legitimate received `0x00` byte is never confused with an empty buffer.

---

## Troubleshooting Near the Symptoms

| Symptom | What to check | Expected result |
|---|---|---|
| **No `/dev/ttyUSB*` device** | Run `dmesg \| tail -n 20` after plugging in the FTDI adapter | Kernel logs an FTDI USB serial converter attached to `ttyUSB0` (or similar) |
| **Loopback fails** | Verify both shells use the same device node and `groups` includes `dialout` | `LOOPBACK OK` echoes back with TX jumpered to RX |
| **One-way link only** | Check the TX/RX crossover and GND continuity; then verify `NextReg 0x0B` (`0xA1`), `0x153B` UART1 select, `NextReg 0x83` bit 4, `0x163B` (`0x18`), and `-crtscts` on Linux | Both `HELLO NEXT` (Pi → Next) and `Z` (Next → Pi) succeed |
| **Garbled text** | Check both sides are 115,200 8N1 and rerun the Next terminal if you changed video timing | Clean ASCII characters in both directions |
| **Dropped bytes in bursts** | Close any extra reader on the Pi; remember NextBASIC’s polling loop and `PRINT` routine add overhead between reads | Short messages arrive intact; for heavier traffic, try the Z80 assembly terminal below |

---

## Optional: The Same Experiment in Z80 Assembly

NextBASIC is ideal for first contact, but every trip around its polling loop parses line numbers, evaluates expressions, and calls the ROM `PRINT` routine. Writing the same terminal in Z80 assembly removes the interpreter overhead and talks directly to the 16-bit UART I/O ports (`$133B`–`$163B`) via the `BC` register pair. *(No speed multiplier is claimed here; publish comparative throughput numbers only after running a controlled 1,024-byte burst benchmark on target hardware.)*

Save the following complete listing locally as **`uart_term.asm`**:

```asm
; uart_term.asm — ZX Spectrum Next UART1 Left-Joystick Terminal (115200 8N1)
; Target: KS3 Issue 5, Core 3.03.03 (standalone, no Pi Zero)
; Build:  sjasmplus --nologo --msg=war uart_term.asm
; Output: uart_term.bin (load at 32768 / $8000, run with RANDOMIZE USR 32768)
; Quit:   Press ~ (tilde, ASCII 126) to restore NextReg $0B/$83 and return

        DEVICE ZXSPECTRUMNEXT
        ORG $8000

UART_STAT   EQU $133B
UART_DATA   EQU $143B
UART_CTRL   EQU $153B
UART_FRAME  EQU $163B
ROM_PRINT   EQU $0010           ; RST $10 print character in A
LAST_K      EQU $5C08           ; System variable: last key pressed

Start:
        ; 1. Save original NextReg $0B (Joystick I/O) and $83 (Decode enable)
        LD A, $0B
        CALL ReadNextReg
        LD (Saved0B), A

        LD A, $83
        CALL ReadNextReg
        LD (Saved83), A
        BIT 4, A                ; Ensure internal decode of $133B-$163B
        JR NZ, .decode_ok
        OR $10
        NEXTREG $83, A
.decode_ok:

        ; 2. Route UART1 to Left Joystick port ($A1)
        NEXTREG $0B, $A1

        ; 3. Read video timing mode (NextReg $11 & 7) and fetch 115200 divider
        LD A, $11
        CALL ReadNextReg
        AND $07
        ADD A, A                ; Word offset (mode * 2)
        LD HL, DivTable115200
        ADD A, L
        LD L, A
        JR NC, .no_carry
        INC H
.no_carry:
        LD E, (HL)              ; DE = 17-bit divider (fits in 16 bits here)
        INC HL
        LD D, (HL)

        ; 4. Program all three divider chunks for UART1
        ; Upper 3 bits (16:14) are 0 for all 115200 dividers; still write $50
        LD BC, UART_CTRL
        LD A, $50               ; Bit 6=1 (UART1), Bit 4=1 (write upper bits=0)
        OUT (C), A

        ; Low 7 bits (6:0), bit 7 = 0
        LD BC, UART_DATA
        LD A, E
        AND $7F
        OUT (C), A

        ; Middle 7 bits (13:7), bit 7 = 1
        LD A, E
        RLCA                    ; Bit 7 of E -> bit 0 of A (and Carry)
        AND $01
        LD H, A
        LD A, D
        RLCA                    ; Shift D left by 1
        AND $7E
        OR H
        OR $80                  ; Bit 7 = 1 selects divider bits 13:7
        OUT (C), A

        ; 5. Explicitly set frame to 8N1 ($18), no flow control, not in reset
        LD BC, UART_FRAME
        LD A, $18
        OUT (C), A

        ; Clear stale key before entering main loop
        XOR A
        LD (LAST_K), A

MainLoop:
        ; Poll RX: check $133B bit 0 before reading $143B
        LD BC, UART_STAT
        IN A, (C)
        BIT 0, A
        JR Z, CheckKey

        LD BC, UART_DATA
        IN A, (C)               ; Pop received byte
        RST $10                 ; Print character via ROM

CheckKey:
        LD A, (LAST_K)
        OR A
        JR Z, MainLoop
        LD E, A                 ; Save key in E
        XOR A
        LD (LAST_K), A          ; Consume key

        LD A, E
        CP '~'                  ; Tilde quits cleanly
        JR Z, Cleanup

WaitTx:
        ; Conservative TX check: wait until $133B bit 1 is clear
        LD BC, UART_STAT
        IN A, (C)
        BIT 1, A
        JR NZ, WaitTx

        LD A, E
        OUT (C), A              ; Write byte to $133B
        JR MainLoop

Cleanup:
        ; Restore NextReg $0B and $83 (UART selector, frame, divider remain)
        LD A, (Saved0B)
        NEXTREG $0B, A
        LD A, (Saved83)
        NEXTREG $83, A
        RET

; Read NextReg number in A -> returns value in A
ReadNextReg:
        LD BC, $243B
        OUT (C), A
        LD BC, $253B
        IN A, (C)
        RET

Saved0B:        DEFB 0
Saved83:        DEFB 0

; 115200 baud dividers for video timing modes 0..7
DivTable115200:
        DEFW 243, 248, 256, 260, 269, 278, 286, 234

        SAVEBIN "uart_term.bin", Start, $-Start
```

### Building and Running the Binary

Assemble `uart_term.asm` with `sjasmplus` (zero errors and zero warnings required):

```sh
sjasmplus --nologo --msg=war uart_term.asm
```

This produces a raw binary **`uart_term.bin`** (not a `.nex` executable). Copy `uart_term.bin` to your Next’s SD card, then load and launch it from NextBASIC:

```basic
LOAD "uart_term.bin" CODE 32768
RANDOMIZE USR 32768
```

Just like the BASIC version, press **`~`** to restore `NextReg 0x0B` and `NextReg 0x83` and return cleanly to NextBASIC.

---

## Why Does Video Timing Affect Serial?

Earlier, you noticed that both terminals read `NextReg 0x11` before setting the baud rate. On the ZX Spectrum Next, the UART’s baud generator does **not** run from your selected Z80 CPU speed (3.5 MHz, 7 MHz, 14 MHz, or 28 MHz); it divides the **master video clock** associated with the active video timing mode (`NextReg 0x11 & 7`) [[1]](#ref-1)[[5]](#ref-5).

Here is why that matters on the bench. Suppose your Next is running in **Mode 0** (28,000,000 Hz master clock). To hit 115,200 baud, the terminal programs a divider of:

$$\text{divider} = \text{round}\left(\frac{28,000,000}{115,200}\right) = 243 \quad \left(\frac{28,000,000}{243} \approx 115,226\text{ baud, }0.023\%\text{ error}\right)$$

Now suppose you switch to **Mode 7** (HDMI timing, 27,000,000 Hz) without rerunning the terminal. The old divider of 243 now yields:

$$\frac{27,000,000}{243} \approx 111,111\text{ baud}$$

That is a **3.55% drift**—enough to corrupt bytes into garbled text. Rerunning the terminal reads `NextReg 0x11` again, selects divider **234** for Mode 7 ($27,000,000 / 234 \approx 115,385$ baud, $0.160\%$ nominal error), and restores clean communication [[5]](#ref-5).

> [!TIP]
> **Calculating Custom Baud Rates**
>
> To program any custom baud rate on UART1, compute $\text{divider} = \text{round}(\text{MasterClock} / \text{TargetBaud})$, then write all **three** chunks—even when the upper bits are zero—so stale upper bits from previous software never linger [[4]](#ref-4):
> 1. `0x153B` ← `0x50 | ((divider >> 14) & 7)` (selects UART1 and writes bits 16:14)
> 2. `0x143B` ← `divider & 0x7F` (writes bits 6:0; bit 7 = 0)
> 3. `0x143B` ← `0x80 | ((divider >> 7) & 0x7F)` (writes bits 13:7; bit 7 = 1)

### Optional Reference: Master Clock and Nominal Divider Table

Modes 0 and 1 are noted as HDMI-compatible VGA timings, while Mode 7 is HDMI timing; do not infer the effective clock from cable type alone [[5]](#ref-5). Percentage errors below are absolute nominal calculations, not wire measurements.

| Video Mode (`NextReg 0x11 & 7`) | Master Clock (Hz) | Divider @ 115,200 | Nominal Error (%) | Divider @ 31,250 (MIDI) | Nominal Error (%) |
|---:|---:|---:|---:|---:|---:|
| 0 | 28,000,000 | 243 | 0.023 | 896 | 0.0000 |
| 1 | 28,571,429 | 248 | 0.006 | 914 | 0.0313 |
| 2 | 29,464,286 | 256 | 0.091 | 943 | 0.0151 |
| 3 | 30,000,000 | 260 | 0.160 | 960 | 0.0000 |
| 4 | 31,000,000 | 269 | 0.036 | 992 | 0.0000 |
| 5 | 32,000,000 | 278 | 0.080 | 1024 | 0.0000 |
| 6 | 33,000,000 | 286 | 0.160 | 1056 | 0.0000 |
| 7 | 27,000,000 | 234 | 0.160 | 864 | 0.0000 |

### Looking Ahead: MIDI Is More Than a Baud Rate

Notice the right-hand columns of the table: across every video timing mode, the Next’s UART can hit MIDI’s 31,250 baud within **0.0313%** nominal error [[5]](#ref-5). However, MIDI is **not** a 3.3 V TTL crossover with a different divider—it is a separate 5 mA opto-isolated current-loop electrical interface. Driving a synthesizer from the joystick UART requires a dedicated MIDI electrical interface and its own bench verification in a future installment.

---

## Verification Status & Licensing

- **Documentation & arithmetic:** Register layouts, routing values, and all 16 divider/error entries in the table above have been cross-checked against public Spectrum Next documentation and verified arithmetically (maximum nominal error 0.1603% at 115,200 baud and 0.0313% at 31,250 baud) [[1]](#ref-1)[[2]](#ref-2)[[3]](#ref-3)[[4]](#ref-4)[[5]](#ref-5).
- **Software & hardware bench status:** **Not yet run** in this build. Target NextZXOS BASIC entry/run, `sjasmplus` assembly of `uart_term.asm`, physical DB-9 orientation and 3.3 V multimeter checks, loopback, bidirectional terminal tests, KS3 core 3.03.03 TX/RX FIFO status semantics (where newer emulator accounts [[8]](#ref-8) and legacy port notes [[9]](#ref-9) differ), and 1,024-byte throughput benchmarks remain open release gates. Do not treat the wiring or terminal listings as hardware-verified until those bench checks are recorded.
- **Licensing:** Pending author-approved license statement before public release.

---

## External References

1. <a id="ref-1"></a>[TBBlue Register Reference (`registers.txt`)](https://gitlab.com/thesmog358/tbblue/-/blob/master/docs/extra-hw/io-port-system/registers.txt)
2. <a id="ref-2"></a>[SpecNext Wiki — Joystick I/O Mode Register](https://wiki.specnext.com/index.php/Joystick_I/O_Mode_Register)
3. <a id="ref-3"></a>[SpecNext Dev Wiki — UART Frame](https://wiki.specnext.dev/UART_Frame)
4. <a id="ref-4"></a>[SpecNext Dev Wiki — UART Control](https://wiki.specnext.dev/UART_Control)
5. <a id="ref-5"></a>[Spectrum Next Explorer — Registers](https://explorer.specnext.dev/registers)
6. <a id="ref-6"></a>[System/Next Distribution (Latest Distro)](https://www.specnext.com/latestdistro/)
7. <a id="ref-7"></a>[SpecNext Dev Wiki — Circuit Diagrams](https://wiki.specnext.dev/Circuit_Diagrams)
8. <a id="ref-8"></a>[Klive IDE — Next UART Internals (comparison reference)](https://kliveide.net/en/under-the-hood/emulator-internals/next-uart/)
9. <a id="ref-9"></a>[ZXSpectrumNextTests — `ports.txt` (legacy comparison reference)](https://github.com/MrKWatkins/ZXSpectrumNextTests/blob/develop/ports.txt)
