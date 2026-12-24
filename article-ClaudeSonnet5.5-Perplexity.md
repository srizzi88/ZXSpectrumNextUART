# Talking to the Outside World: Exploring Serial Communication on the ZX Spectrum Next

*By the project author, with drafting by an AI assistant. See the colophon below.*

> **Colophon.** Project direction, editorial decisions and any hardware verification are the human author's. At the time of this build, no hardware verification had been recorded. Drafting, technical synthesis and the audit of the divider arithmetic were done by an AI assistant, identified here as `ClaudeSonnet5.5-Perplexity`. That identifier was supplied by the author. It was not independently verified by the model runtime, and token telemetry is unavailable. [Detailed collaboration log](ARTICLE_DESIGN.md#8-ai-collaboration-and-token-attribution-log)

---

Look at the left joystick socket on your ZX Spectrum Next. For forty years that kind of nine-pin port has listened for one thing: a fire button, a stick pushed left. It is a handful of copper contacts and a few switches.

Now picture it carrying a sentence. Not a joystick direction, but letters, one after another, sent to a Raspberry Pi on your desk and answered back. The Next can do this. Behind that humble connector there is a real UART, a serial port. With three wires and a small adapter you can use it to talk to a modern computer.

This article walks through that experiment. We begin by proving our adapter works with no Spectrum in sight. Then we introduce the two machines to each other, change one small thing to see what a serial line really carries, and finally look at the arithmetic that makes the whole thing keep time.

## What you need

**Supported setup (this is all that is covered here)**

| Item | Detail |
|---|---|
| Computer | ZX Spectrum Next **KS3 Issue 5**, core **3.03.03** [[4]](#ref-4) |
| Accelerator | No internal Pi Zero accelerator |
| Port used | UART1 through the **left** joystick connector |
| Host | Raspberry Pi 5 running Raspberry Pi OS (or another Debian-based Linux) |
| Adapter | FTDI USB-to-TTL serial adapter with **selectable 3.3 V logic** |
| Wiring | A DB-9 breakout or cable for the joystick port, plus jumper wires |

Issue 5A and older boards or cores are separate cases. This article does not claim they work.

Use an adapter whose signal levels you can select and check. A jumper label, or a 3.3 V pin on the power header, is not proof that the signal pins swing to 3.3 V.

> [!WARNING]
> **The Golden Rule of 3.3 V**
> Treat every Next input as 3.3 V only. Do not connect 5 V logic. Do not connect raw RS-232 levels. Select 3.3 V on the adapter, and check that the TX pin really idles at 3.3 V on your unit before you attach it to the Next. A selector that changes only the power output is not enough. Leave the adapter's VCC pin disconnected for the whole project.

> [!NOTE]
> **Serial 101**
> A serial link sends bytes one bit at a time over a single wire in each direction. Both ends must agree on the speed (the baud rate) and on the frame: how many data bits, whether there is a parity bit, and how many stop bits. Our lab uses **115,200 baud, 8 data bits, no parity, 1 stop bit** ("8N1"). Each side's TX goes to the other side's RX, and the grounds are joined.

## Step 1: make the adapter talk to itself

Why start without the Spectrum? Because if the first test fails with both machines connected, you cannot tell which part is at fault. If the adapter can hear itself, then any later silence points at the wiring or the Next.

For this step, **only the Raspberry Pi and the FTDI adapter are in use. The Next stays off and disconnected.** Set the adapter to 3.3 V, then plug it into the Pi and join its TX pin to its RX pin with a single jumper:

```text
Raspberry Pi --USB-- [FTDI adapter]
                      TX o---+
                             | jumper
                      RX o---+

   ZX Spectrum Next: OFF, not connected
   Adapter VCC: not connected
```

Find the adapter's device node. `/dev/ttyUSB0` is used below as an example. If you have a `/dev/serial/by-id/` entry, prefer that, because it does not change when you replug.

```sh
ls -l /dev/serial/by-id/
ls -l /dev/ttyUSB*
```

If the node exists but you get "Permission denied", your user probably isn't in the `dialout` group. Add yourself, then log out and back in. Do not run the lab as root.

```sh
sudo usermod -aG dialout "$USER"
```

Now set up the port and listen. Use the same node in both shells.

```sh
stty -F /dev/ttyUSB0 115200 cs8 -cstopb -parenb raw -echo -crtscts -ixon -ixoff
cat /dev/ttyUSB0
```

`cat` will appear to hang. That is normal: it blocks while waiting for bytes. Press Ctrl-C to stop it. In the second shell, send a message:

```sh
printf '%s' 'HELLO LOOP' > /dev/ttyUSB0
```

**Success check:** `HELLO LOOP` appears in the first shell, with no newline after it. If nothing appears, check that the jumper joins TX and RX, that the adapter really is on 3.3 V, and that you are using the node you think you are. Stop the reader with Ctrl-C and **remove the loopback jumper** before going on.

## Step 2: give the adapter a second machine

Now the adapter has someone else to talk to. The wiring below uses the left joystick DB-9. Pin numbers are as seen from the Next's perspective: pin 7 is the Next's transmit output and pin 9 is its receive input.

| Next DB-9 pin | Signal (relative to the Next) | Connect to |
|---|---|---|
| 7 | TX output | Adapter RX |
| 9 | RX input | Adapter TX |
| 8 | Signal ground | Adapter GND |
| 6 | Active-low CTS input | **Not connected** |
| 5 | +5 V power | **Not connected** |

```text
Raspberry Pi --USB-- [FTDI adapter] ------------- Next left DB-9
                      TX  ---------------------->  pin 9  (Next RX)
                      RX  <----------------------  pin 7  (Next TX)
                      GND ----------------------   pin 8  (GND)
                      VCC   not connected          pin 5  (+5 V) not connected
                                                   pin 6  (CTS)  not connected
```

Before you power anything, do these checks. Pin numbering on a DB-9 is easy to mirror by mistake, so state which face you are looking at: the **mating face** of the plug is the mirror of the **solder side**. With the Next off, use a multimeter in continuity mode to confirm that your breakout's pin 8 reaches the adapter's GND, that pin 5 is not attached to anything, and that pins 7 and 9 go to the pins in the table. Re-check the adapter's 3.3 V signal level.

### The BASIC terminal

The listing below is a small terminal. It does the following:

- It reads the active video timing to match the Pi at 115,200 baud (the reason is explained in "Why does video timing affect serial?").
- It routes UART1 to the left joystick port and sets the frame to 8N1.
- It shows received bytes on screen and sends the keys you press.
- It saves the original joystick route before changing it and restores it on a normal quit.

Type it in on the Next in NextBASIC. It needs no download.

```basic
10 REM uart_term - NextBASIC UART1 terminal
20 DIM c(8)
30 FOR i=1 TO 8: READ c(i): NEXT i
40 DATA 28000000,28571429,29464286,30000000,31000000,32000000,33000000,27000000
50 LET v=REG 131
60 IF INT(v/16)-2*INT(v/32)=0 THEN PRINT "Port decode is off (NextReg 131 bit 4)": STOP
70 LET r=REG 11
80 LET m=REG 17: LET m=m-8*INT(m/8)
90 LET d=INT(c(m+1)/115200+0.5)
100 PRINT "Video mode ";m;"  divider ";d
110 REG 11,161
120 OUT 5435,80+INT(d/16384)
130 OUT 5179,d-128*INT(d/128)
140 OUT 5179,128+INT(d/128)-128*INT(d/16384)
150 OUT 5691,24
160 PRINT "Terminal ready. EDIT key quits."
170 LET s=IN 4923
180 IF s-2*INT(s/2)=1 THEN GOSUB 300
190 LET k$=INKEY$
200 IF k$="" THEN GOTO 170
210 IF k$=CHR$ 7 THEN GOTO 400
220 GOSUB 350
230 GOTO 170
300 LET b=IN 5179
305 POKE 23692,255
310 IF b<32 OR b>126 THEN PRINT "<";CHR$(48+INT(b/100));CHR$(48+INT(b/10)-10*INT(b/100));CHR$(48+b-10*INT(b/10));">";: RETURN
320 PRINT CHR$ b;
330 RETURN
350 LET s=IN 4923
360 IF INT(s/2)-2*INT(s/4)=1 THEN GOTO 350
370 OUT 4923,CODE k$
380 RETURN
400 REG 11,r
410 PRINT "Route restored."
```

**Loading and running.** Type the program in, check it against the listing, and run it with `RUN`. It prints the video mode and divider, then "Terminal ready."

**Quitting and recovery.** Press the EDIT key (Caps Shift + 1) to quit. A normal quit writes the saved route back to NextReg 0x0B, which restores the joystick routing. It does **not** restore everything: the UART selector, the frame register and the divider stay as the program left them. If you stop with BASIC's Break, the route is not restored. Joystick input stays suppressed. To recover, type this in direct mode, using the value the program saved in `r`:

```basic
REG 11,r
```

If `r` is lost, `REG 11,1` writes the documented soft-reset value [[1]](#ref-1).

### The first exchange

With the terminal running on the Next, start the reader on the Pi:

```sh
stty -F /dev/ttyUSB0 115200 cs8 -cstopb -parenb raw -echo -crtscts -ixon -ixoff
cat /dev/ttyUSB0
```

Now send a sentence to the Spectrum from a second shell:

```sh
printf '%s' 'HELLO NEXT' > /dev/ttyUSB0
```

**Direction one:** `HELLO NEXT` should appear on the Next's screen. **Direction two:** type `Z` on the Next's keyboard. A `Z` should appear in the Pi shell running `cat`. Close the `cat` reader with Ctrl-C when you are done.

If only one direction works, check the crossover and the ground first. After that, check the route and UART selection, whether port decode is enabled, the frame, flow control, and finally the clock and divider.

## Step 3: change one thing

You sent exactly ten characters. What happens if you send an eleventh invisible one?

```sh
printf '%s\n' 'HELLO NEXT' > /dev/ttyUSB0
```

On the Next you should now see `HELLO NEXT<010>`. The terminal prints control bytes as a three-digit number in angle brackets, so the line-feed byte (decimal 10) is visible. The UART delivers only bytes. It has no idea what a "line" is. Whether a byte becomes a new line, a beep or nothing is decided by whatever program is rendering the bytes. Repeat the experiment with `printf '\r'` for a carriage return (`<013>`) and see for yourself.

### What the registers are doing

You can skip this and return later. Here is what the terminal does behind the scenes, in plain terms.

- **Routing versus selection.** NextReg 0x0B decides which UART is wired to the joystick pins. Value `0xA1` means I/O mode on, UART mode on the left port, UART1 (the "Pi" UART). Port 0x153B separately chooses which UART the CPU talks to. The two must name the same UART. [[1]](#ref-1)[[2]](#ref-2)
- **Decode enable.** NextReg 0x83 bit 4 must be set for the UART ports 0x133B to 0x163B to respond. The terminal checks it and stops with a message if it is clear.
- **Frame.** Port 0x163B holds the frame. `0x18` is 8N1, and the terminal writes it explicitly instead of trusting what was left behind. [[3]](#ref-3)
- **Receiving.** Port 0x133B bit 0 says a byte is waiting. Port 0x143B delivers it. An empty read of 0x143B returns zero, which looks just like a received 0x00 byte, so the status bit must be checked first.
- **Sending.** The terminal waits until bit 1 of 0x133B is clear before offering a byte to port 0x133B. This is a conservative rule for when to offer a byte. It does not mean "the byte has left the wire". Exactly how this status bit and the buffers behave on core 3.03.03 has not been established for this article, so no buffer sizes or drain guarantees are made. [[5]](#ref-5)[[6]](#ref-6)

## Why does video timing affect serial?

The Next's UART divides a master clock to make its baud rate, and that master clock depends on the video timing in use. The terminal reads the video mode from NextReg 0x11 (the low three bits), looks up that mode's clock and computes the divider for 115,200 baud. It uses the clock tied to video timing, not the CPU speed. [[3]](#ref-3)

A worked example shows why this matters. In video mode 0 the clock is 28,000,000 Hz. The nearest divider for 115,200 baud is 28,000,000 / 115,200 ≈ 243.06, so 243. The actual rate is 28,000,000 / 243 ≈ 115,226 baud, which is 0.023% fast and fine for a serial link.

Now suppose the video timing changes to mode 7, whose clock is 27,000,000 Hz, but the divider is still 243 from before. The new rate is 27,000,000 / 243 ≈ 111,111 baud. That is about 3.5% slow, and the Pi will show garbled characters. Mode 7 needs divider 234 (27,000,000 / 234 ≈ 115,385 baud, 0.16% fast).

So if the text turns to garbage after you change the display timing, the cause is a stale divider. Quit the terminal and run it again. It reads the mode afresh and recomputes the divider. Do not assume the power-on baud still applies after other software has run.

## Troubleshooting by symptom

| Symptom | Check | Expected result |
|---|---|---|
| No device node | Replug the adapter; run `ls /dev/serial/by-id/` and `dmesg \| tail` | A `ttyUSB` entry appears |
| "Permission denied" | `groups` | Output includes `dialout` (log in again after adding it) |
| No loopback | Jumper between adapter TX and RX; same node in both shells; 3.3 V selected | Loopback text appears |
| One-way link | Crossover on pins 7 and 9; GND on pin 8; route, decode, frame, flow control, divider in that order | Both `HELLO NEXT` and `Z` arrive |
| Garbled text | Re-run the terminal; confirm the video mode printed at start | Clean text at 115,200 |
| Dropped data in a burst | Compare sent and received byte counts | Counts match, or the loss is recorded |

Burst loss is expected to be a topic for later measurement. Whether BASIC loses bytes, and whether assembly does better, has not been measured, so no speed or reliability comparison is made here.

## Optional: the same experiment in Z80 assembly

BASIC polls the UART slowly, rebuilds every number with arithmetic and prints through the interpreter. Assembly removes that interpreter overhead and lets the program use 16-bit I/O addresses directly: every port access puts the full address in `BC` and uses `IN A,(C)` or `OUT (C),A`. The program does the same job as the BASIC terminal. No timing comparison is claimed.

Save the following listing locally as `uart_term.asm`.

```z80
; uart_term.asm - UART1 terminal for ZX Spectrum Next (sjasmplus)
            DEVICE ZXSPECTRUMNEXT
            ORG $8000

UART_TX     EQU $133B           ; status (read) / transmit (write)
UART_RX     EQU $143B           ; receive (read) / divider (write)
UART_SEL    EQU $153B           ; UART select + divider upper bits
UART_FRM    EQU $163B           ; frame register
NEXTREG_SEL EQU $243B
NEXTREG_DAT EQU $253B
LAST_K      EQU 23560

start:      ld sp,$BFE0
            ld iy,$5C3A
            ld a,2
            call $1601          ; open channel 2 (screen)

            ld bc,NEXTREG_SEL   ; is port decode enabled?
            ld a,$83
            out (c),a
            inc b
            in a,(c)
            bit 4,a
            jr nz,decode_ok
            ld hl,msg_nodecode
            call print_msg
halt_loop:  halt
            jr halt_loop

decode_ok:  ld bc,NEXTREG_SEL   ; save original joystick route
            ld a,$0B
            out (c),a
            inc b
            in a,(c)
            ld (saved_route),a

            dec b               ; read video timing mode
            ld a,$11
            out (c),a
            inc b
            in a,(c)
            and 7
            add a,a             ; word index
            ld e,a
            ld d,0
            ld hl,div_table
            add hl,de
            ld e,(hl)
            inc hl
            ld d,(hl)           ; DE = divider for 115200

            nextreg $0B,$A1     ; I/O mode, UART left, UART1

            ld a,d              ; bits 16:14 -> 0x153B bits 2:0
            rlca
            rlca
            and 3
            or $50              ; select UART1, allow upper bits update
            ld bc,UART_SEL
            out (c),a
            ld a,e              ; divider bits 6:0
            and $7F
            ld bc,UART_RX
            out (c),a
            ld a,e              ; divider bits 13:7, bit 7 set
            add a,a
            ld a,d
            adc a,a
            and $7F
            or $80
            out (c),a
            ld a,$18            ; 8N1, no flow control
            ld bc,UART_FRM
            out (c),a

            ld hl,msg_ready
            call print_msg
            xor a
            ld (LAST_K),a
            ei

main_loop:  ld bc,UART_TX       ; receive-ready?
            in a,(c)
            bit 0,a
            jr z,check_key
            ld bc,UART_RX
            in a,(c)
            call print_byte
check_key:  ld a,(LAST_K)
            or a
            jr z,main_loop
            cp 7                ; EDIT key quits
            jr z,quit
            ld e,a
            xor a
            ld (LAST_K),a
wait_tx:    ld bc,UART_TX
            in a,(c)
            bit 1,a             ; wait until bit 1 is clear
            jr nz,wait_tx
            ld a,e
            out (c),a
            jr main_loop

quit:       ld bc,NEXTREG_SEL   ; restore the original route only
            ld a,$0B
            out (c),a
            inc b
            ld a,(saved_route)
            out (c),a
            ld hl,msg_quit
            call print_msg
            jr halt_loop

print_byte: cp 32
            jr c,pb_ctl
            cp 127
            jr nc,pb_ctl
            jr out_ch
pb_ctl:     ld e,a
            ld a,'<'
            call out_ch
            ld a,e
            ld d,'0'
pb_h:       cp 100
            jr c,pb_hd
            sub 100
            inc d
            jr pb_h
pb_hd:      ld e,a
            ld a,d
            call out_ch
            ld a,e
            ld d,'0'
pb_t:       cp 10
            jr c,pb_td
            sub 10
            inc d
            jr pb_t
pb_td:      ld e,a
            ld a,d
            call out_ch
            ld a,e
            add a,'0'
            call out_ch
            ld a,'>'
out_ch:     push bc
            push de
            push hl
            rst $10
            pop hl
            pop de
            pop bc
            ret

print_msg:  ld a,(hl)
            or a
            ret z
            call out_ch
            inc hl
            jr print_msg

saved_route: db 0
div_table:  dw 243,248,256,260,269,278,286,234
msg_ready:  db "Terminal ready. EDIT key quits.",13,0
msg_quit:   db 13,"Route restored.",13,0
msg_nodecode: db "Port decode is off (NextReg 131 bit 4)",13,0

            SAVENEX OPEN "uart_term.nex", start, $BFE0
            SAVENEX CORE 3,1,5
            SAVENEX AUTO
            SAVENEX CLOSE
```

**Build.** From the folder containing the file:

```sh
sjasmplus --nologo --msg=war uart_term.asm
```

A clean build prints nothing and produces `uart_term.nex`. The line `nextreg $0B,$A1` should assemble to the bytes `ED 91 0B A1`.

**Load and launch.** Copy `uart_term.nex` to the Next's SD card, then open it from the NextZXOS file browser. It is a `.nex` file and launches directly. Run the same two-way exchange as before: send `HELLO NEXT` from the Pi, then press `Z` on the Next.

**Quit.** The EDIT key restores the joystick route (NextReg 0x0B) and stops in a wait loop. The UART selector, frame and divider remain as the program set them, and the machine stays in that loop until you reset it or load another program. The program never flushes queued data at startup or exit, and it makes no promise that data still being sent has left the wire.

## Divider math

The rule is simple: the divider is the master clock divided by the baud rate, rounded to the nearest integer. The real baud rate is then the clock divided by that integer.

The divider is stored in three chunks that must all be written. For UART1, write `0x50 | ((divider >> 14) & 7)` to port 0x153B. Then write `divider & 0x7F` to port 0x143B, and `0x80 | ((divider >> 7) & 0x7F)` to the same port. The upper chunk goes in even when it is zero. Without that, upper bits left by earlier software would silently make the divider enormous. [[2]](#ref-2)

> [!TIP]
> **Calculating Custom Baud Rates**
> Pick the master clock for the active video mode (NextReg 0x11, low three bits), divide it by the baud you want and round. Check the rounded result: clock / divider is the baud you will actually get. Then write all three divider chunks, including a zero upper chunk.

Worked examples in video mode 0 (28,000,000 Hz):

- **115,200 baud:** 28,000,000 / 115,200 ≈ 243.06, so the divider is 243 and the actual rate is about 115,226 baud (error 0.023%).
- **31,250 baud:** 28,000,000 / 31,250 = 896 exactly, so the error is zero.

### Reference table

Nominal values calculated from the clocks; these are not measured on the wire. The clock values come from the Spectrum Next Explorer register listing. [[3]](#ref-3)

| Mode | Clock (Hz) | Divider at 115200 | Error (%) | Divider at 31250 | Error (%) |
|---:|---:|---:|---:|---:|---:|
| 0 | 28000000 | 243 | 0.023 | 896 | 0.0000 |
| 1 | 28571429 | 248 | 0.006 | 914 | 0.0313 |
| 2 | 29464286 | 256 | 0.091 | 943 | 0.0151 |
| 3 | 30000000 | 260 | 0.160 | 960 | 0.0000 |
| 4 | 31000000 | 269 | 0.036 | 992 | 0.0000 |
| 5 | 32000000 | 278 | 0.080 | 1024 | 0.0000 |
| 6 | 33000000 | 286 | 0.160 | 1056 | 0.0000 |
| 7 | 27000000 | 234 | 0.160 | 864 | 0.0000 |

The largest nominal errors are 0.16% at 115,200 and 0.0313% at 31,250. Modes 0 and 1 are noted as HDMI-compatible VGA timings and mode 7 as HDMI timing. Do not infer the clock from the cable type alone.

### Aside: what about MIDI?

MIDI runs at 31,250 baud, which fits the second divider column nicely: every nominal error is below 0.1%. But MIDI is a separate electrical interface. It is a current loop with optocoupler isolation, not a TTL crossover with a different baud rate, so the three-wire lab above cannot be reused as-is. That is a topic for a future installment.

## Verification status

| Check | Status |
|---|---|
| Divider table arithmetic | Recomputed from the listed clocks; not measured on the wire |
| BASIC listing entered and run on a Next | **Not run** |
| Assembly built with `sjasmplus` | **Not run** |
| `.nex` launch on a Next | **Not run** |
| Two-way test, BASIC terminal | **Not run** |
| Two-way test, assembly terminal | **Not run** |
| Wiring, continuity and 3.3 V signal levels | **Not hardware-verified** |
| TX status and buffer behavior on core 3.03.03 | Open; no claim made |
| 1,024-byte throughput comparison | **Not run** |

Treat the wiring instructions and both programs as unverified drafts until the author has recorded these checks.

## Licensing

Licensing terms for this article and its listings are pending author approval and must be added before release.

## External references

<a id="ref-1"></a>1. TBBlue register reference: <https://gitlab.com/thesmog358/tbblue/-/blob/master/docs/extra-hw/io-port-system/registers.txt>, and Joystick I/O Mode Register: <https://wiki.specnext.com/index.php/Joystick_I/O_Mode_Register>

<a id="ref-2"></a>2. UART Control: <https://wiki.specnext.dev/UART_Control>

<a id="ref-3"></a>3. UART Frame: <https://wiki.specnext.dev/UART_Frame>, and Spectrum Next Explorer registers: <https://explorer.specnext.dev/registers>

<a id="ref-4"></a>4. Spectrum Next latest distribution (Issue 5, core 3.03.03): <https://www.specnext.com/latestdistro/>

<a id="ref-5"></a>5. Newer UART implementation account (comparison only, not release-specific proof): <https://kliveide.net/en/under-the-hood/emulator-internals/next-uart/>

<a id="ref-6"></a>6. Legacy ports notes (comparison only): <https://github.com/MrKWatkins/ZXSpectrumNextTests/blob/develop/ports.txt>
