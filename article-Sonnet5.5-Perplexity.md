# Talking to the Outside World: Exploring Serial Communication on the ZX Spectrum Next

> **Collaboration colophon.** Project direction, editorial decisions and any hardware verification: the human author. Drafting, technical synthesis and self-audit of this text: an AI assistant, model identifier **Sonnet5.5-Perplexity** (author-supplied, used as given). No compilation, Next runtime test or bench test was performed for this edition. [Detailed collaboration log](ARTICLE_BRIEF_UART.md#8-ai-collaboration-and-token-attribution-log)

Look at the left joystick socket on your Spectrum Next. For forty years, sockets like it have listened for one kind of sentence: *fire is down*, *stick is left*. Yet the Next's designers wired two serial UARTs into that same nine-pin connector. With one register write, a port built for arcade reflexes can carry a conversation.

So here is the experiment. A Raspberry Pi 5 sits on the desk with a small USB serial adapter. Three wires run from the adapter to the joystick port. If everything lines up, text typed on one machine appears on the other, and the Spectrum's joystick socket becomes a general-purpose window to the outside world. Along the way you will find out why a serial link cares which video mode your Next is in, a detail that trips up almost everyone the first time.

## Status of this edition

This is a **draft**. The instructions come from documentation and arithmetic, not from a bench session.

| Item | Status |
|---|---|
| Register routing, decode and frame layout | Taken from published documentation [[1]](#ref-1)[[2]](#ref-2)[[3]](#ref-3)[[4]](#ref-4); not bench-tested on the target |
| Divider table | Arithmetic re-checked for this edition; wire timing not measured |
| BASIC terminal | Listing written but **not yet entered or run** on NextZXOS |
| Z80 terminal | Listing written but **not yet assembled or run** |
| Wiring and pin numbering | **Not yet verified** on a physical board; do the continuity checks below |
| TX completion and FIFO sizes | Open question for this core; not relied on here |
| Licence | Author-approved licence text not yet supplied (see the end of the article) |

## What you need

The supported setup is one specific one. Other boards and cores may well work, but they are not claimed here.

> **Equipment box**
> - ZX Spectrum Next **KS3 Issue 5**, core **3.03.03** [[5]](#ref-5)
> - No internal Raspberry Pi Zero accelerator fitted
> - UART1, reached through the **left** joystick connector
> - Raspberry Pi 5 running Raspberry Pi OS (or another Debian-based Linux)
> - An **FTDI USB-to-TTL serial adapter** with a selectable **3.3 V logic level**
> - Three jumper wires and a DB-9 breakout or a suitable connector for the joystick port
> - A multimeter, for continuity and voltage checks
> - Issue 5A and older boards or cores are separate compatibility questions and are not implied

> [!NOTE]
> **Serial 101**
> A UART sends bytes one bit at a time over a single wire. There is no clock wire, so both ends must agree beforehand on speed (baud rate) and framing. This article uses 115,200 baud and *8N1*: eight data bits, no parity, one stop bit. Each direction has its own wire, so one machine's TX must reach the other's RX.

> [!WARNING]
> **The Golden Rule of 3.3 V**
> The Next's serial inputs are 3.3 V logic only. Never connect 5 V logic or raw RS-232 levels. A switch or jumper that changes only the adapter's *power* output is not enough: select 3.3 V and confirm that the **TX signal** really idles at about 3.3 V on your actual unit before the Next is anywhere near it. Leave the adapter's VCC pin disconnected for the whole article.

## Step 1: Make the adapter talk to itself

Before involving a 40-year-old computing tradition, prove that the Pi and the adapter can hear each other. A loopback test takes a minute, and if something fails later you will know the adapter and the Pi are not the culprits. In this step only the Pi and the FTDI adapter are in use. The Next stays off and disconnected.

Plug the adapter in, set it to 3.3 V, and look for its device node. A stable name under `/dev/serial/by-id/` is better than `ttyUSB0`, which can change; the examples below use `/dev/ttyUSB0` for brevity.

```sh
ls -l /dev/serial/by-id/
```

If you get "permission denied" later, your user probably isn't in the Debian `dialout` group. Add yourself with `sudo usermod -aG dialout $USER`, then log out and back in. You do not need to run anything as root.

Connect the jumper as in the first diagram.

```text
Raspberry Pi --USB-- [FTDI adapter]
                      TX o----+
                              |   jumper
                      RX o----+
                      GND o      (unused)
                      VCC o      (not connected)

ZX Spectrum Next: OFF, nothing attached
```

Measure TX with a multimeter against GND first. You should see roughly 3.3 V idle.

Open two shells. In the first, configure the port and start a reader:

```sh
stty -F /dev/ttyUSB0 115200 cs8 -cstopb -parenb raw -echo -crtscts -ixon -ixoff
cat /dev/ttyUSB0
```

`cat` will appear to hang. That is normal: it is waiting for bytes. Stop it later with Ctrl-C. In the second shell:

```sh
printf '%s' 'HELLO NEXT' > /dev/ttyUSB0
```

**Success:** `HELLO NEXT` appears in the first shell, with no newline after it. **If not:** check that the jumper joins TX and RX, that you used the same device node in both shells, and that nothing else has the port open. Remove the jumper before the next step.

## Step 2: Give the adapter a second machine

Now turn the Spectrum into the other end of the conversation. The wiring crosses over: what one side transmits, the other receives.

Power everything down before wiring. Connect the **left joystick** DB-9 as follows.

| Joystick pin | Signal (from the Next's view) | Connect to |
|---|---|---|
| 9 | RX input | Adapter **TX** |
| 7 | TX output | Adapter **RX** |
| 8 | Signal ground | Adapter **GND** |
| 6 | CTS input (active low, used only with hardware flow control) | Not connected |
| 5 | +5 V power | **Not connected** |

The Next has no RTS output on this connector. Adapter VCC stays disconnected.

```text
Raspberry Pi --USB-- [FTDI adapter]                     ZX Spectrum Next
                      TX  o---------------------------> pin 9  RX   |
                      RX  o<--------------------------- pin 7  TX   | left
                      GND o----------------------------- pin 8  GND | DB-9
                      VCC o   (not connected)           pin 5  +5 V (not connected)
                                                        pin 6  CTS  (not connected)
```

Pin numbering is easy to mirror by mistake. Whether you are looking at the socket or at your breakout's solder side matters, so label which face you are viewing. Before applying power, use the multimeter to check continuity of pins 7, 8 and 9 to their adapter wires, confirm that pin 5 is not connected to anything, and confirm pin 8 really is ground. The Next's schematic for your exact board revision is the final authority; the public schematic index lists KS1 and KS2 drawings, which are not a substitute for KS3 [[6]](#ref-6).

### Run the BASIC terminal

The short NextBASIC program below does four things: it checks that the port decode is enabled, reads the active video timing to match the Pi at 115,200 baud (more on that later), switches the left joystick socket to UART1, and then shuttles bytes between the keyboard and the screen. Type it in exactly, then `SAVE "uart_term.bas"`.

```basic
10 REM uart_term.bas - NextBASIC UART1 terminal
20 LET o=REG 11
30 LET v=REG 131: IF INT(v/16)-2*INT(v/32)=0 THEN PRINT "Port decode disabled": STOP
40 DIM m(8): FOR i=1 TO 8: READ m(i): NEXT i
50 LET t=REG 17: LET t=t-8*INT(t/8)
60 LET d=INT(m(t+1)/115200+.5)
70 LET a=INT(d/16384): LET b=INT(d/128)-128*a: LET e=d-128*INT(d/128)
80 REG 11,161
90 OUT 5435,80+a: OUT 5179,e: OUT 5179,128+b
100 OUT 5691,24
110 PRINT "Timing ";t;"  divider ";d;"  EDIT quits"
120 POKE 23692,255
130 LET s=IN 4923
140 IF s-2*INT(s/2)=1 THEN LET r=IN 5179: GO SUB 300
150 LET k$=INKEY$: IF k$=CHR$ 7 THEN GO TO 400
160 IF k$="" THEN GO TO 120
170 LET s=IN 4923: IF INT(s/2)-2*INT(s/4)=1 THEN GO TO 170
180 OUT 4923,CODE k$: GO TO 120
300 IF r=10 THEN PRINT: RETURN
310 IF r>=32 AND r<127 THEN PRINT CHR$ r;: RETURN
320 PRINT "[";r;"]";: RETURN
400 REG 11,o
410 PRINT : PRINT "Route restored": STOP
900 DATA 28000000,28571429,29464286,30000000,31000000,32000000,33000000,27000000
```

Line 30 is a safety check: port decode is controlled by a Next register bit that you shouldn't assume is set. The check reads bit 4 of NextReg 0x83. Keep in mind it is written from the documentation. Treat line 30 as unproven until you run it. The newer and legacy status notes disagree on some details of this core, so they are comparison reading only [[8]](#ref-8)[[9]](#ref-9).

Line 80 writes `0xA1` to NextReg 0x0B, which enables I/O mode, selects UART on the left port, and picks UART1 [[2]](#ref-2). Line 90 selects UART1 for the CPU-facing ports and writes all three chunks of the baud divider, and line 100 writes `0x18`, the plain 8N1 frame with flow control off [[4]](#ref-4).

**Loading and running.** Type `RUN`. The Next prints its detected timing mode, the divider it chose, and a prompt. **Quitting:** press EDIT (Caps Shift + 1). Quitting restores the NextReg 0x0B route saved in line 20. It does *not* restore the UART selector, divider or frame register, which stay set to this lab's values. **Recovery:** if you press BREAK or the program stops on an error, type `REG 11,o` immediately; `o` still holds the saved route. If it is lost, `REG 11,1` returns to the documented soft-reset value, which may differ from what you started with.

### The first exchange

Now the payoff. On the Pi, set up the port and run the reader again (Step 1's two commands), then send the message:

```sh
printf '%s' 'HELLO NEXT' > /dev/ttyUSB0
```

`HELLO NEXT` should appear on the Spectrum screen. Now press **Z** on the Next. A `Z` should appear in the Pi's reader. That is a two-way link.

**If only one direction works:** re-check the crossover and ground, then the routing and UART selection, the frame setting, hardware flow control, and finally the clock divider. **No device on the Pi:** check the cable, `dmesg`, and `ls /dev/serial/by-id/`.

## Step 3: Change one thing

Send the same message with a trailing newline:

```sh
printf '%s\n' 'HELLO NEXT' > /dev/ttyUSB0
```

The line ends. The UART does not "know" about lines: it received eleven bytes, the last being `0x0A`, and the terminal program decided what to draw. In the BASIC listing, byte 10 starts a new line, other printable bytes are drawn, and the rest appear as numbers in brackets. The wire stays the same; only the interpretation changes. This is the difference between what a UART receives and what a terminal renders.

### What the code is actually doing

- **8N1.** Writing `0x18` to the frame register sets eight data bits, no parity, one stop bit, with flow control off [[4]](#ref-4).
- **Routing versus selection.** NextReg 0x0B decides which UART is connected to the physical joystick pins. A separate selector bit in the 0x153B port decides which UART the CPU is talking to. For this lab, both must be UART1.
- **Receive-ready.** Bit 0 of the status port tells you a byte is waiting. This matters because reading an empty receive buffer returns zero, which is also a perfectly valid data byte. Always check bit 0 first.
- **Offering a byte.** The programs wait until status bit 1 is clear before writing. This is a conservative rule. It does not mean the byte has left the wire, and this article makes no promise about when transmission completes.

## Troubleshooting by symptom

| Symptom | Check | Expected result |
|---|---|---|
| No device on the Pi | `ls /dev/serial/by-id/`, a different cable or port, `dialout` membership | Adapter appears; no permission error |
| Loopback fails | Jumper between TX and RX; same node in both shells | `HELLO NEXT` echoes |
| One-way link | Crossover, ground, then routing and UART selector alignment | Both directions work |
| Garbled text | Divider and video timing (see below); 8N1 on both ends | Clean text after rerunning the terminal |
| Dropped burst data | Slow the sender; try the assembly terminal | Stable at a lower rate or with pauses |

Extended burst diagnostics belong in a later bench session. A 1,024-byte known-payload capture is the planned test and has not been run.

## Why does video timing affect serial?

The Next's UART doesn't have its own crystal. Its baud rate is made by dividing the system's master clock, and that clock depends on the video timing mode you are using (the low three bits of NextReg 0x11 select it), not on CPU speed. Modes 0 and 1 are described as HDMI-compatible VGA timings, and mode 7 as HDMI timing; do not infer the clock from the cable alone [[7]](#ref-7).

A worked example: in mode 0 the clock is 28,000,000 Hz. For 115,200 baud the divider is 28,000,000 ÷ 115,200 ≈ 243.06, which rounds to 243. The actual baud rate is 28,000,000 ÷ 243 ≈ 115,226, an error of about 0.023%. Change to mode 7 and the clock drops to 27,000,000 Hz; the right divider is now 234, not 243. If you change video timing after the terminal has started, the old divider is wrong, and text arrives garbled. **Quit and rerun the terminal:** it reads the active timing again and recomputes the divider.

> [!TIP]
> **Calculating Custom Baud Rates**
> Divider = round(master clock ÷ baud). Actual baud = master clock ÷ divider. The divider is 17 bits wide, written in three pieces: bits 6:0, bits 13:7, and bits 16:14. Always write all three, even when the top piece is zero, so stale values from earlier software cannot linger.

### Optional reference: divider table

These are nominal values from the register reference [[7]](#ref-7); the errors are calculated, not measured.

| Mode | Clock (Hz) | Divider at 115,200 | Error (%) | Divider at 31,250 | Error (%) |
|---:|---:|---:|---:|---:|---:|
| 0 | 28,000,000 | 243 | 0.023 | 896 | 0.0000 |
| 1 | 28,571,429 | 248 | 0.006 | 914 | 0.0313 |
| 2 | 29,464,286 | 256 | 0.091 | 943 | 0.0151 |
| 3 | 30,000,000 | 260 | 0.160 | 960 | 0.0000 |
| 4 | 31,000,000 | 269 | 0.036 | 992 | 0.0000 |
| 5 | 32,000,000 | 278 | 0.080 | 1024 | 0.0000 |
| 6 | 33,000,000 | 286 | 0.160 | 1056 | 0.0000 |
| 7 | 27,000,000 | 234 | 0.160 | 864 | 0.0000 |

## Optional: the same experiment in Z80 assembly

Assembly takes away the interpreter. There is no number-to-text conversion in the loop and no line-by-line parsing. Whether that helps with fast bursts is a measurement, and no speed comparison has been taken here.

Save this exactly as `uart_term.asm`:

```z80
; uart_term.asm - UART1 terminal for ZX Spectrum Next (sjasmplus)
        DEVICE ZXSPECTRUMNEXT
        ORG     $8000

LAST_K  EQU     23560
SCR_CT  EQU     23692

start:
        ld      a,$83                   ; internal port decode enable?
        call    getreg
        bit     4,a
        jr      nz,decode_ok
        ld      hl,msg_nodec
        call    prtstr
        ret
decode_ok:
        ld      a,$0B                   ; save the original route
        call    getreg
        ld      (oldroute),a

        ld      a,$11                   ; video timing, low 3 bits
        call    getreg
        and     7
        ld      e,a
        ld      d,0
        ld      hl,divtab
        add     hl,de
        add     hl,de
        ld      e,(hl)
        inc     hl
        ld      d,(hl)                  ; DE = divider at 115200 (< 16384)
        ld      a,e
        and     $7F
        ld      (divlo),a
        ld      a,e
        rlca
        and     1
        ld      b,a
        ld      a,d
        add     a,a
        or      b
        and     $7F
        or      $80
        ld      (divhi),a

        nextreg $0B,$A1                 ; I/O mode, UART on left port, UART1
        ld      bc,$153B
        ld      a,$50                   ; select UART1, upper divider bits = 0
        out     (c),a
        ld      bc,$143B
        ld      a,(divlo)
        out     (c),a
        ld      a,(divhi)
        out     (c),a
        ld      bc,$163B
        ld      a,$18                   ; 8N1, no flow control
        out     (c),a

loop:
        ld      a,255
        ld      (SCR_CT),a              ; suppress "scroll?" prompt
        ld      bc,$133B
        in      a,(c)
        bit     0,a                     ; receive-ready?
        jr      z,nokey_rx
        ld      b,$14                   ; port $143B: pop one RX byte
        in      a,(c)
        call    show
nokey_rx:
        ld      a,(LAST_K)
        or      a
        jr      z,loop
        ld      d,a
        xor     a
        ld      (LAST_K),a
        ld      a,d
        cp      7                       ; EDIT quits
        jr      z,quit
wait_tx:
        ld      bc,$133B
        in      a,(c)
        bit     1,a                     ; wait until TX will accept a byte
        jr      nz,wait_tx
        out     (c),d
        jr      loop

quit:
        ld      a,(oldroute)
        nextreg $0B,a                   ; restore saved route only
        ld      hl,msg_quit
        call    prtstr
        ret

getreg:                                 ; A = register number, returns value in A
        ld      bc,$243B
        out     (c),a
        inc     b                       ; $253B
        in      a,(c)
        ret

show:                                   ; A = received byte
        cp      10
        jr      nz,notnl
        ld      a,13
        rst     16
        ret
notnl:
        cp      32
        jr      c,dot
        cp      127
        jr      c,out1
dot:
        ld      a,'.'
out1:
        rst     16
        ret

prtstr:
        ld      a,(hl)
        or      a
        ret     z
        rst     16
        inc     hl
        jr      prtstr

oldroute: db    0
divlo:    db    0
divhi:    db    0
divtab:   dw    243,248,256,260,269,278,286,234
msg_nodec: db   "Port decode disabled",13,0
msg_quit:  db   13,"Route restored",13,0

        SAVEBIN "uart_term.bin",start
```

Build it on the Pi or any machine with sjasmplus:

```sh
sjasmplus --nologo --msg=war uart_term.asm
```

This should finish with no errors or warnings and produce `uart_term.bin`, a raw binary rather than a `.nex` file. Copy it to the Next's SD card, then in NextBASIC:

```basic
CLEAR 32767
LOAD "uart_term.bin" CODE 32768
RANDOMIZE USR 32768
```

Quit with EDIT, as in the BASIC version. Quitting restores only the saved NextReg 0x0B route; the UART selector, divider and frame stay as the lab left them. Pressing BREAK is not applicable to this loop, but if the machine becomes unresponsive, reset it.

The listing uses full 16-bit I/O addresses through `BC`, which is how the Next's UART ports must be addressed. The status register is polled, the receive byte is popped only when bit 0 is set, and non-printable bytes display as dots. Divider chunks are computed once at start. Because only the 115,200 table is built in, the divider's upper chunk is always zero for these modes. As a check on the assembler, `nextreg $0B,$A1` should appear in the listing as the bytes `ED 91 0B A1`.

## Where this goes next: MIDI

The same divider arithmetic gives 31,250 baud, the rate of MIDI, and the table above shows the worst nominal error is 0.0313%, well under 0.1%. That is a design margin, not evidence that MIDI will work. MIDI is a separate electrical interface (a current loop with optoisolation), not a TTL crossover run at a different speed, so it belongs in its own installment with its own verified interface. The plan for that session includes sending Note On `90 3C 7F` followed by Note Off `80 3C 00` and checking that the note is released.

## Verification status

- **Not run:** BASIC entry and run; assembly build and launch; either two-way test; continuity and voltage checks; the 1,024-byte throughput capture; RX of a `0x00` byte; the return of normal joystick behaviour after quitting.
- **Done:** arithmetic for every divider and error in the table, reproduced for this edition. These are nominal, not wire measurements.
- **Open:** exact meaning of TX status bits, FIFO sizes and TX-idle behaviour for core 3.03.03. This article therefore avoids a drain-before-quit promise and treats the TX-ready bit as "will accept a byte" only.

When you run the steps, record your board revision, core, NextZXOS version, video mode, CPU speed, adapter model and host setup alongside the result.

## Licence

Author-approved licence text has not been supplied for this edition. It must be added here before release.

## External references

1. <a id="ref-1"></a>[TBBlue register reference](https://gitlab.com/thesmog358/tbblue/-/blob/master/docs/extra-hw/io-port-system/registers.txt)
2. <a id="ref-2"></a>[Joystick I/O mode register](https://wiki.specnext.com/index.php/Joystick_I/O_Mode_Register)
3. <a id="ref-3"></a>[UART control](https://wiki.specnext.dev/UART_Control)
4. <a id="ref-4"></a>[UART frame](https://wiki.specnext.dev/UART_Frame)
5. <a id="ref-5"></a>[ZX Spectrum Next system and distribution (Issue 5, core 3.03.03)](https://www.specnext.com/latestdistro/)
6. <a id="ref-6"></a>[Spectrum Next circuit diagrams index](https://wiki.specnext.dev/Circuit_Diagrams)
7. <a id="ref-7"></a>[Spectrum Next Explorer: registers](https://explorer.specnext.dev/registers)
8. <a id="ref-8"></a>[Newer UART implementation account (comparison only)](https://kliveide.net/en/under-the-hood/emulator-internals/next-uart/)
9. <a id="ref-9"></a>[Legacy ports notes (comparison only)](https://github.com/MrKWatkins/ZXSpectrumNextTests/blob/develop/ports.txt)
