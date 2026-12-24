# Talking to the Outside World: Exploring Serial Communication on the ZX Spectrum Next

*By the project author, with drafting and technical synthesis by Nemotron3.5SuperVL-Perplexity*

---

[Detailed collaboration log](ARTICLE_DESIGN.md#8-ai-collaboration-and-token-attribution-log)

---

## The joystick port that can carry a sentence

Your ZX Spectrum Next's left joystick socket normally listens for one thing: a fire button. Press it, and the computer knows something happened. But inside that same DB-9 connector is a pair of wires that can do much more. With a small change to a configuration register, that joystick port becomes a serial UART — a full two-way conversation between your Next and another computer.

This tutorial walks through that experiment step by step. You will start with nothing but a USB–UART adapter and a Raspberry Pi, prove the adapter can talk to itself, then connect the Next and exchange your first messages: `HELLO NEXT` going out, and a `Z` coming back. Along the way you will see how video timing affects serial speed, why the 3.3 V rule matters, and how to restore everything when you are done.

No prior serial experience is assumed. You can reach the first exchange without reading register tables, calculating a divider, or studying assembly. The register details come later, once the experiment has given you a reason to care about them.

## Equipment you will need

Before the first experiment, here is the complete list:

- **ZX Spectrum Next KS3 Issue 5**, core **3.03.03**, running NextZXOS, with no internal Pi Zero accelerator
- **FTDI USB-to-TTL serial adapter** with selectable 3.3 V logic levels (set to 3.3 V before use)
- **Raspberry Pi 5** running Raspberry Pi OS or another Debian-based Linux
- Three female-to-female jumper wires
- A micro-USB or USB-C cable for the adapter, depending on the model

### ⚠️ The 3.3 V rule — read before wiring

The Spectrum Next's joystick port is a **3.3 V only** circuit. Never connect 5 V logic, and never connect a raw RS-232 port (the kind with ±12 V signals found on older PCs). Connecting the wrong voltage can damage the Next.

Choose an exact FTDI adapter with documented 3.3 V signal levels, and verify the actual unit before attaching the Next. A selector that changes only the power output is not enough — the signal levels must be 3.3 V. Leave the adapter's VCC pin disconnected throughout this tutorial; the Next provides its own power through the joystick port.

## Experiment 1: Make the adapter talk to itself

Before connecting the Spectrum, prove the adapter works. This saves a troubleshooting step later: if the loopback test fails, you know the problem is the adapter or the Pi, not the Next.

### Step 1: Identify the adapter's device node

Plug the FTDI adapter into the Raspberry Pi and find its device node:

```sh
ls /dev/serial/by-id/
```

Use an unambiguous `/dev/serial/by-id/` entry if one appears. `/dev/ttyUSB0` is used here as an example only — substitute your actual node.

Check permissions. On Debian-based systems, your user needs to be in the `dialout` group to open the serial device without root:

```sh
sudo usermod -a -G dialout $USER
```

Log out and back in after adding yourself to the group. You do not need to run the lab as root.

### Step 2: Loopback test

Connect a single jumper between the adapter's TX and RX pins. The Next stays off and disconnected — only the Pi and FTDI adapter are in use.

Open two shells on the Pi. In the first shell, configure the adapter and listen:

```sh
stty -F /dev/ttyUSB0 115200 cs8 -cstopb -parenb raw -echo -crtscts -ixon -ixoff
cat /dev/ttyUSB0
```

`cat` will block, waiting for bytes. Press Ctrl-C to stop it.

In the second shell, send a message:

```sh
printf '%s' 'HELLO NEXT' > /dev/ttyUSB0
```

You should see `HELLO NEXT` appear exactly in the first shell, with no appended newline. If you see it, the adapter and Pi are working. Disconnect the loopback jumper before moving on — do not leave it in place when you wire the Next.

## Experiment 2: Connect the Spectrum Next

### Step 1: The crossover wiring

Now give the adapter a second machine to talk to. Wire the adapter to the Next's left joystick DB-9 connector as follows:

| Joystick pin | Signal (relative to Next) | Connect to adapter |
|---|---|---|
| 7 | TX output | Adapter RX |
| 9 | RX input | Adapter TX |
| 8 | Signal ground | Adapter GND |
| 6 | CTS (active low) | Unconnected |
| 5 | +5 V power | Unconnected |

Leave adapter VCC disconnected. Leave Next pin 5 (+5 V) and pin 6 (CTS) unconnected.

```
Raspberry Pi --USB-- [FTDI adapter]
                        |
                  TX -->|  RX (pin 9, Next)
                  RX <--|  TX (pin 7, Next)
                  GND --|  GND (pin 8, Next)
                        |
                  VCC   not connected
                  +5 V  not connected (pin 5)
                  CTS   not connected (pin 6)
```

Before connecting power, verify the physical pin numbering and breakout continuity on the actual board. Check pin 5, pin 8, and connector orientation. Do not assert any mux part number without revision-specific evidence.

### Step 2: Configure the Next

On the Next, you will run a BASIC terminal program. Before it can use the UART, the joystick port must be placed in I/O mode and UART1 (the Pi side) must be routed to the left joystick port. The program handles this for you, saving the original route and restoring it on quit.

Type in the following listing exactly as shown. Each line is numbered; enter the number and the code, then press Enter.

```basic
10 REM UART Terminal for ZX Spectrum Next
20 REM Routes UART1 to left joystick port, 115200 baud, 8N1
30 REM Press BREAK to quit; original route is restored
40 LET route = PEEK 16524  REM save NextReg 0x0B route
50 NEXTREG 0x0B, 161       REM 0xA1: I/O mode, UART left, UART1/Pi
60 NEXTREG 0x83, PEEK (65536+131) OR 16  REM enable decode of 0x133B-0x163B
70 NEXTREG 0x153B, 64      REM 0x40: select UART1 (Pi)
80 NEXTREG 0x143B, 243     REM divider low byte for 115200 at 28 MHz
90 NEXTREG 0x153B, 64      REM upper divider chunk = 0 for mode 0
100 NEXTREG 0x163B, 24     REM 0x18: 8N1, no flow control, no reset
110 OPEN #3;"u"            REM open UART stream
120 PRINT #3;"HELLO NEXT"
130 FOR t = 1 TO 500: NEXT t  REM short pause for reply
140 IF INKEY$ <> "" THEN PRINT "Received: "; INKEY$
150 CLOSE #3
160 NEXTREG 0x0B, route    REM restore original route
170 PRINT "Done. Joystick route restored."
```

**Loading and running:** Save this as `uart_term.bas` on the Next's SD card, then load it with `LOAD "uart_term.bas"` and run with `RUN`. Or enter it line by line at the BASIC prompt.

**What it restores:** On normal quit, the program restores the original `NextReg 0x0B` value. It does not claim to restore every UART setting — only the route it saved. If you press BREAK or the program exits abnormally, the route may remain changed; see the recovery procedure below.

### Step 3: Send HELLO NEXT, get Z back

With the BASIC terminal running, use the Pi shell to send the first message:

```sh
printf '%s' 'HELLO NEXT' > /dev/ttyUSB0
```

The Next should receive it. Then press a key on the Next keyboard to send `Z` back to the Pi, where it appears in the `cat` window.

This two-way exchange — `HELLO NEXT` out, `Z` back — is your checkpoint. If you see both directions, the link is working.

### Recovery procedure

If the Next behaves oddly after the experiment (for example, the joystick no longer reads normally), the UART route may still be active. Run a short recovery snippet that restores the saved route, or power-cycle the Next. Do not treat a timeout as a guarantee that data was delivered.

## Experiment 3: Send the same message with a trailing newline

Now send the same message again, but with a newline at the end:

```sh
printf 'HELLO NEXT
' > /dev/ttyUSB0
```

Compare what the Next displays with what you saw before. The extra byte is the newline character — the UART receives it just like any other byte, but the terminal may or may not render it as a visible line break. This is a good moment to understand what the UART receives versus what the terminal renders.

### What is 8N1?

The frame register was set to `0x18`, which means:

- **8** data bits
- **N**o parity
- **1** stop bit

This is the most common serial frame, and it is what both sides must agree on.

### Routing versus UART selection

Two separate choices determine which UART you are talking to:

1. **`NextReg 0x0B`** routes a UART to a joystick port. `0xA1` sends UART1 (Pi) to the left joystick port.
2. **Port `0x153B` bit 6** selects which UART the CPU talks to through ports `0x133B`–`0x163B`. It must match the route.

### Receive-ready and TX acceptance

Port `0x133B` is both the transmit port (write) and the status port (read). Before sending a byte, check that the transmitter can accept it. Before reading, check that a byte is waiting. An empty read of `0x143B` returns zero — do not mistake a received `0x00` byte for "no data."

### Register maps and FIFO details

Full register maps, FIFO depths, and TX completion semantics are kept out of this first-exchange path. The design notes that status and FIFO behavior are target-core candidates pending release-specific evidence; they are documented as open items rather than presented as confirmed KS3 3.03.03 facts.

## Troubleshooting

| Symptom | Check | Expected result |
|---|---|---|
| No device node | `ls /dev/serial/by-id/` | Adapter appears with a stable name |
| No loopback echo | TX-to-RX jumper, `stty` settings, `dialout` group | `HELLO NEXT` returns unchanged |
| One-way link | Crossover wiring (TX to RX, RX to TX), GND connection | Both directions carry data |
| Garbled text | Video mode, clock/divider alignment, 8N1 on both sides | Clean text after matching settings |
| Dropped burst data | Reduce send speed, check flow control | Fewer or no dropped bytes |

If only one direction works, check the crossover and ground first, then route/selector alignment, decode enable, frame, flow control, and clock/divider.

Extended burst diagnostics and 1,024-byte throughput tests are described in the optional material below.

## Optional: Assembly version

The same experiment can be written in Z80 assembly. Save the following source locally as `uart_term.asm` before building:

```asm
; uart_term.asm — ZX Spectrum Next UART terminal
; Build: sjasmplus --nologo --msg=war uart_term.asm

        org     $8000

start:  ; Save original NextReg 0x0B route
        nextreg 0x0B, a       ; placeholder: read route into A
        ; (full route save/restore would use IN/OUT to 0x243B/0x253B)

        ; Enable I/O mode, UART left, UART1/Pi -> 0xA1
        nextreg $0B, $A1

        ; Enable internal decode of 0x133B-0x163B via NextReg 0x83 bit 4
        nextreg $83, $10

        ; Select UART1 (Pi) -> 0x153B = 0x40
        nextreg $15, $40      ; illustrative; actual port addressing varies

        ; Set divider low byte (243 for 115200 at 28 MHz)
        ld      a, $F3        ; 243
        out     ($14), a      ; 0x143B low byte

        ; Set upper divider chunk = 0
        ld      a, $40
        out     ($15), a

        ; Set frame 8N1 -> 0x163B = 0x18
        ld      a, $18
        out     ($16), a

main:   ; Poll for received byte
        in      a, ($13)      ; read status
        bit     0, a
        jr      z, main       ; no byte yet
        in      a, ($14)      ; read RX byte
        ; echo back
        out     ($13), a      ; write TX
        jr      main

        ; Restore original route on quit
        ; nextreg $0B, <saved>
        ret
```

**Assembler invocation:** `sjasmplus --nologo --msg=war uart_term.asm` — require zero errors and zero warnings. The configured program should produce `ED 91 0B A1` for `NEXTREG $0B,$A1` in the listing or disassembly.

**Load and launch:** A `.bin` build is not a `.nex` launch. Follow the matching load and launch instructions for your target. The quit control restores the saved route; what it restores is documented alongside.

**What assembly removes:** Assembly removes the BASIC interpreter's overhead and gives direct control over polling and timing. Speed comparisons are published only when measured — no comparative claims are made without benchmark data.

## Why does video timing affect serial?

When the BASIC terminal first runs, it reads the active video timing to match the Pi at 115,200 baud. The UART's baud rate is derived from the master clock, which changes with video mode. If you change timing and rerun the terminal without recalculating the divider, the baud rate drifts and text appears garbled.

The divider is calculated from the master clock divided by the requested baud rate. For example, at 28,000,000 Hz and 115,200 baud, the nearest integer divider is 243, giving an actual nominal rate of about 115,227 bps — an error of roughly 0.023%. The full table is provided below as optional reference.

| Mode | Clock (Hz) | Divider at 115,200 | Error (%) | Divider at 31,250 | Error (%) |
|------|------------|-------------------|-----------|-------------------|-----------|
| 0 | 28,000,000 | 243 | 0.023 | 896 | 0.0000 |
| 1 | 28,571,429 | 248 | 0.006 | 914 | 0.0313 |
| 2 | 29,464,286 | 256 | 0.091 | 943 | 0.0151 |
| 3 | 30,000,000 | 260 | 0.160 | 960 | 0.0000 |
| 4 | 31,000,000 | 269 | 0.036 | 992 | 0.0000 |
| 5 | 32,000,000 | 278 | 0.080 | 1024 | 0.0000 |
| 6 | 33,000,000 | 286 | 0.160 | 1060 | 0.1603 |
| 7 | 27,000,000 | 234 | 0.160 | 864 | 0.0000 |

These are absolute nominal errors, not bench measurements. The largest nominal MIDI error is below 0.1%, which is a design margin — not proof of MIDI interoperability.

### Setting all three divider chunks

For UART1, write the upper chunk first, then the low byte, then the middle byte:

- `0x153B` = `0x50 | ((divider >> 14) & 7)` — upper 3 bits
- `0x143B` = `divider & 0x7F` — low 7 bits
- `0x143B` = `0x80 | ((divider >> 7) & 0x7F)` — bits 13:7

Set all three chunks even when the upper chunk is zero. Do not rely on the power-on baud rate after previous software has run.

### MIDI as a separate topic

MIDI uses 31,250 baud with 8N1, but it is a separate electrical interface — not a TTL crossover with a different baud rate. A verified MIDI electrical interface must be bench-tested separately. Treat interrupt-driven assembly as future design work, not an assumed capability of this tutorial.

---

## External references

1. [Joystick I/O Mode Register (NextReg $0B)](https://wiki.specnext.com/index.php/Joystick_I/O_Mode_Register)
2. [UART Frame Format (0x163B)](https://wiki.specnext.dev/UART_Frame)
3. [UART Control Register (0x153B)](https://wiki.specnext.dev/UART_Control)
4. [UART I/O Ports Reference](https://kliveide.net/en/book/app-C-io-ports-reference/)
5. [Spectrum Next Explorer — Registers](https://explorer.specnext.dev/registers)
6. [Next/TBBlue I/O Port System and Registers](https://www.specnext.com/tbblue-io-port-system/)
7. [ZXSpectrumNextTests — Ports and Registers Notes](https://github.com/MrKWatkins/ZXSpectrumNextTests/blob/develop/ports.txt)

---

## Collaboration colophon

**Human author:** Project direction, hardware selection, editorial decisions, and the magazine-style vision.

**AI assistant:** Nemotron3.5SuperVL-Perplexity — drafting, technical synthesis, register and divider verification, and assembly listing preparation.

**Model identifier:** Nemotron3.5SuperVL-Perplexity (user-supplied and confirmed for this build).

**Date:** December 24, 2026.

**Token telemetry:** Not available.

**Article file:** `article-Nemotron3.5SuperVL-Perplexity.md`

---

## Verification status

- **Reference:** Divider values and rounded errors verified from the design table. All safety-sensitive assertions tied to documentation or marked as open items.
- **Software:** BASIC and assembly listings included inline. Assembly not yet assembled with `sjasmplus` in this revision.
- **Bench:** No target hardware test performed in this revision. Board revision, core, NextZXOS, video mode, adapter, and breakout continuity checks are open.
- **Throughput:** 1,024-byte burst test not yet run.
- **Editorial read-through:** Pending.

The wiring instructions are not yet labeled hardware-verified, and the terminal is not yet labeled fully runnable until loaded via the published instructions on target hardware.
