# Talking to the Outside World: Exploring Serial Communication on the ZX Spectrum Next

*A joystick socket is a small, familiar thing. Most days it only has to notice that you pressed fire. The same nine pins can also carry a sentence, if you give them a careful partner and refuse to guess about voltage.*

**By the human author, with Grok4.7-Perplexity.** The human author set the experiment, the board, and the editorial rules. This draft was written by Grok4.7-Perplexity, a user-supplied identifier the runtime did not independently verify. Token telemetry for this pass is unavailable. [Detailed collaboration log](ARTICLE_DESIGN.md#8-ai-collaboration-and-token-attribution-log)

This is a workshop feature for one machine: a standalone ZX Spectrum Next KS3 Issue 5, core 3.03.03, with no internal Pi Zero accelerator. The serial path is UART1, brought out of the left joystick connector. Issue 5A and older boards or cores are a different story. They are not covered by doing the same steps and hoping.

Nothing in this draft has been typed into NextZXOS, assembled, or tried on a bench. Where a result would need that, the text says so. Treat the listings as complete programs to save and review, not as a report of a run. No license has been approved by the human author. This file is not cleared for release or republication.

## What you need before the first wire

The whole project uses one short list. The first experiment uses only part of it.

- ZX Spectrum Next KS3 Issue 5, core 3.03.03, NextZXOS, no internal Pi Zero
- FTDI USB-to-TTL serial adapter with selectable 3.3 V logic, not merely a 3.3 V power pin
- Raspberry Pi 5 running Raspberry Pi OS or another Debian-based Linux
- A USB cable for the adapter, a TX-to-RX jumper for the loopback, and three signal wires plus a ground for the later crossover
- A DB-9 view of the Next’s left joystick socket, and a meter or continuity tester

> [!WARNING]
> **The Golden Rule of 3.3 V.** The Next’s joystick inputs are a 3.3 V world. Do not feed them 5 V logic, and do not feed them raw RS-232. Select 3.3 V on the adapter and check TX on the actual unit before it touches the Next. A jumper that only changes the power output is not enough. A 3.3 V label on VCC is not proof of the signal swing. Leave adapter VCC disconnected. Leave Next +5 V disconnected. This article’s wiring has not been hardware-verified.

Select the adapter, set it to 3.3 V logic, and measure TX while it is idle and while it sends a byte. Idle TTL UART TX sits high. If you see about 5 V, stop. The Next stays off and unplugged until the adapter has proved it can talk to itself.

## Make the adapter talk to itself

A silent link between two computers has too many suspects. The adapter, the device node, the baud settings, and the cable can all fail before the Spectrum is involved. Proving loopback first removes that whole class of doubt. Only the Pi and the FTDI adapter are in this step. The Next stays off and disconnected.

```text
Raspberry Pi --USB-- [FTDI adapter]
                         TX  ---- jumper ----  RX
                         GND  adapter ground only; Next absent
                         VCC  not connected
                         Next: off, unplugged, no wires to the DB-9
```

Confirm which node appeared when you plugged the adapter in. `/dev/ttyUSB0` below is an example. Prefer an unambiguous `/dev/serial/by-id/` entry if the system offers one, and use that same path in every command.

You should not need to run the lab as root. On Debian, the usual permission story is membership of the `dialout` group. If a later open fails with permission denied, that is a troubleshooting branch, not a reason to prefix the experiment with `sudo`:

```sh
sudo usermod -aG dialout "$USER"
```

Log out and back in before relying on that group change.

In one shell, set the port and listen. `cat` blocks while it waits for bytes. Stop it with Ctrl-C. Close this reader before you start any separate capture.

```sh
stty -F /dev/ttyUSB0 115200 cs8 -cstopb -parenb raw -echo -crtscts -ixon -ixoff
cat /dev/ttyUSB0
```

In a second shell, using the same node, send a payload with no newline added:

```sh
printf '%s' 'HELLO NEXT' > /dev/ttyUSB0
```

**Success check:** the listening shell prints exactly `HELLO NEXT`, ten characters, and does not add a line of its own. If it does not, stay here. Wrong node, wrong voltage jumper, missing TX-RX jumper, or a port still opened by another program are all more likely than a Spectrum fault you have not connected yet.

Remove the TX-RX jumper before the next diagram. Leaving it on will fight the crossover.

## Give the adapter a second machine

The left joystick connector already has a transmit pin, a receive pin, and a ground. The adapter’s TX must drive the Next’s RX, and the adapter’s RX must listen to the Next’s TX. That is a crossover, not a straight copy of the names.

```text
Raspberry Pi --USB-- [FTDI adapter] ---- Next left DB-9
                         TX  ---------------------- pin 9  RX input
                         RX  ---------------------- pin 7  TX output
                         GND ---------------------- pin 8  signal ground
                         VCC  not connected
                         pin 5  +5 V     not connected
                         pin 6  CTS      not connected
```

| Joystick pin | Signal, as the Next sees it | This lab |
|---|---|---|
| 7 | TX output | To adapter RX |
| 9 | RX input | From adapter TX |
| 8 | Signal ground | To adapter GND |
| 6 | Active-low CTS input, only if hardware flow control is on | Unconnected |
| 5 | +5 V | Unconnected |

There is no joystick RTS output to offer the adapter. Do not improvise one from +5 V.

Before power, check three physical facts on the board in front of you. Pin 5 is the power pin and must remain open. Pin 8 is ground and must be the wire that lands on adapter ground. The drawing above is the socket you are plugging into, not a promise about an unlabeled breakout’s solder side. If you are using a mating plug or a homemade breakout, label mating face and solder side separately and buzz each wire. This release still needs that check on the actual KS3 board. It has not been done for this draft. Do not trust a mux part number from an older board photo. The public schematic index still points at earlier issues, not a substitute KS3 drawing [10](#ref-10).

> [!NOTE]
> **Serial 101.** A UART sends one byte at a time as a timed series of voltage changes. Both ends must agree the line is idle-high, how many data bits are in a frame, whether a parity bit exists, and how many stop bits close the frame. This lab asks for 8 data bits, no parity, and one stop bit, usually written 8N1, at 115,200 bits per second. The program below sets that frame. The long register explanation can wait until a real exchange has given you a reason to care.

The program also reads the active video timing and picks a divider so the nominal rate matches the Pi at 115,200. You do not need the table to get there. Why a picture mode can scramble a sentence is a later question, after you have seen a clean one.

Type this as a NextBASIC program. It is the whole terminal. You do not need a separate download. It has not been entered on NextZXOS, so a syntax surprise is still possible. The quit chord is Caps Shift and Symbol Shift together. That chord is not transmitted. If BREAK stops the program after line 20 has run, `GO TO 900` uses the saved route. Restoring that route does not restore every UART setting. The UART selector, divider, and frame stay as the lab left them.

```basic
10 REM Left-joystick UART1 terminal. Not yet run on NextZXOS.
20 LET oldb=REG 11
30 LET oldd=REG 131
40 REG 131,oldd OR 16
50 LET m=REG 17 AND 7
60 RESTORE 1000
70 FOR i=0 TO m: READ d: NEXT i
80 OUT 5435,80+INT (d/16384)
90 LET lo=d-128*INT (d/128)
100 OUT 5179,lo
110 LET mid=INT (d/128)-128*INT (INT (d/128)/128)
120 OUT 5179,128+mid
130 OUT 5691,24
140 REG 11,161
150 LET t$="HELLO NEXT"
160 LET p=1
170 PRINT "Listening. Caps+Symbol quits."
180 IF (IN 65278 AND 1)=0 AND (IN 32766 AND 2)=0 THEN GO TO 900
190 LET k$=INKEY$
200 IF k$<>"" THEN GO SUB 400
210 IF (IN 4923 AND 1)=0 THEN GO TO 180
220 LET b=IN 5179
230 GO SUB 500
240 IF b=CODE t$(p) THEN LET p=p+1: GO TO 270
250 IF b=CODE t$(1) THEN LET p=2: GO TO 270
260 LET p=1
270 IF p=11 THEN GO SUB 600: LET p=1
280 GO TO 180
400 REM Do not offer a byte while status bit 1 is set.
410 IF (IN 4923 AND 2)<>0 THEN RETURN
420 OUT 4923,CODE k$
430 RETURN
500 IF b>=32 AND b<127 THEN PRINT CHR$ b;: RETURN
510 PRINT "[";b;"]";
520 RETURN
600 IF (IN 4923 AND 2)<>0 THEN GO TO 600
610 OUT 4923,CODE "Z"
620 RETURN
900 REG 11,oldb
910 REG 131,oldd
920 PRINT "Route and decode bit restored."
930 PRINT "Selector, divider and frame left as set."
940 STOP
1000 DATA 243,248,256,260,269,278,286,234
```


Save it in the usual NextZXOS way, then `RUN`.

On the Pi, with the listener still using the verified node and the same `stty` line as before, send the sentence again:

```sh
printf '%s' 'HELLO NEXT' > /dev/ttyUSB0
```

**Checkpoint, if the program behaves as written:** the Next prints `HELLO NEXT` and transmits a single `Z`. The Pi’s `cat` prints `Z` and nothing else. Typing on the Next, other than the quit chord, should appear on the Pi. That second direction is the same link, used the other way.

This checkpoint has not been observed. If you run it, write down the board revision, core, NextZXOS version, video mode, CPU speed, exact adapter, and the device node. Those notes are the difference between a demo and a result.

**Quit and recovery.** Caps Shift + Symbol Shift should reach line 900, put back the saved joystick route and the saved internal-decode register, and stop. BREAK before line 20 leaves you without `oldb`. The documented soft-reset value of the joystick I/O register is `0x01` [1](#ref-1). This draft has not confirmed that a reset on this core returns the port to a joystick, and it does not claim to reset the UART divider. If BREAK happens after line 20 and the variables are still there, `GO TO 900` is the recovery that uses the saved route. An orderly “wait until the wire is idle” quit is not in this program. Acceptance of a byte is not the same thing as that byte having left the pin, and that distinction is still open for core 3.03.03.

## What one extra byte teaches

Send the same sentence again, this time with a newline, while the Next program is running:

```sh
printf '%s\n' 'HELLO NEXT' > /dev/ttyUSB0
```

`printf` now writes the ten characters and one more byte, line feed, value 10. The UART does not know that your terminal calls that byte “newline.” It delivers a number. The Next program prints printable bytes as characters and everything else in brackets, so the extra delivery should show up as `[10]` rather than disappearing into the scroll.

That is the difference worth keeping. The wire carries frames. The screen decides which frames look like letters. A missing character, a blank line, and a bracketed 10 are three different facts. Only the last one tells you the byte arrived.

### 8N1, without the whole map

The lab writes 24 decimal, `0x18`, to the frame port. The documented layout for that value is 8 data bits, parity off, one stop bit, hardware flow control off, and the UART not held in reset [2](#ref-2). Writing it on purpose matters because a previous program may have left flow control on. CTS is unconnected. If flow control stayed enabled, a transmitter could wait for a permission pin that is not wired. Bit 7 of that register is documented as sticky: set, it holds TX and RX in reset until you clear it [2](#ref-2). This article does not silently clear FIFOs on the way in or the way out. A reset-and-hold write would discard queued bytes. That is a choice, not a default.

### Two different choices that are easy to mix up

One setting routes a chosen UART to a joystick connector [1](#ref-1). For this lab that route value is `0xA1`: I/O mode on, UART on the left port, UART1 rather than UART0. `0xB1` is the documented right-port variant and is not the experiment. `0xA0` and `0xB0` select UART0. They are reference values, not steps. Only one UART should be routed to one joystick port at a time.

A second setting chooses which UART the CPU’s ports talk to. Bit 6 of the control port selects that UART, and the Pi UART is the one this lab wants [3](#ref-3). Those are not the same switch. Putting UART1 on the joystick while the CPU still addresses UART0 would look like a dead cable. The programs write the UART1 selector as part of loading the full divider, not as a vague extra poke. Writing `0x40` alone would select UART1 without refreshing the upper divider bits. That is not complete setup, so the programs do not stop there.

The internal UART ports also have to be decoded. Bit 4 of NextReg `0x83` is the documented enable for that port group [6](#ref-6). The programs set it with a read-modify-write and put the old value back on an orderly quit. Reset behaviour of that bit is configurable, so the programs test the saved value rather than assuming a factory default. This article does not tell you to set an ESP reset bit, and it does not claim how UART0 contends with the module. It also does not change Pi GPIO UART enable. If the link is silent after the checks below, those remain open questions, not hidden steps.

### When a zero is a real zero

A read of the data port when nothing is waiting is documented to return zero [4](#ref-4). A real received zero is also zero. The programs therefore look at status bit 0 before reading. Bit 0 set means a byte is waiting. They do not treat a data-port zero by itself as “no mail.”

For transmit, the programs use a conservative rule: do not offer a byte while status bit 1 is set. This draft does not describe bit 1 as “the wire is idle,” and it does not give FIFO depths. A newer implementation account and older port notes disagree, and neither has been confirmed here against KS3 core 3.03.03 [11](#ref-11)[12](#ref-12). Until there is release-specific RTL or a bench trace, those numbers stay out of the instructions. A timeout, if you later add one, would be a way to regain the keyboard. It would not be proof the byte was delivered.

## When the sentence does not arrive

Keep each fix next to its symptom. The expected result is the observation that lets you move on.

- **No `/dev/ttyUSB*` or by-id entry.** Unplug and replug the adapter. The kernel log should show a USB serial device. Expected result: one stable node you can name.
- **Permission denied.** You are not in `dialout`, or the session predates the group change. Expected result: `stty` and `cat` open the node without `sudo`.
- **Loopback prints nothing.** The Next is irrelevant. Check the TX-RX jumper, the 3.3 V logic selection, and that no other process still has the port open. Expected result: exact `HELLO NEXT`.
- **Loopback works, the Next link is one-way or dead.** Remove any leftover jumper. Confirm TX-to-pin-9, RX-from-pin-7, and pin-8 ground. Then suspect route versus CPU-side UART select, the internal decode bit, the frame write, flow control, and the divider. Expected result: Next shows `HELLO NEXT`, Pi shows `Z`.
- **Both directions work but the text is garbled after you change video timing.** The divider was computed for the old master clock. Rerun the terminal so it reads the timing register again. The next section is the reason.
- **A short sentence works and a burst loses bytes.** Do not invent a FIFO story. Capture a known payload, count mismatches, and keep screen rendering out of the capture if you want to separate link loss from display time. This draft has no 1,024-byte measurement to report.

Keyboard-emulated joystick modes are documented as suppressed while joystick I/O mode is on, with Kempston readings still available [1](#ref-1). A recovery on the order of 64 scan lines is a documented detail to confirm on this core, not a timing promise for the quick start. After quit, a joystick in the left port should behave normally again. That return has not been checked here.

## The same experiment in assembly

BASIC is a good way to see the bytes. Assembly is a way to poll the same ports without the interpreter between them. It does not, by itself, prove a faster link. No speed comparison has been measured, so this article will not invent one.

What the assembly removes is the per-byte cost of BASIC: the status test, the data read, and the decision to print or reply are a few instructions instead of a line scan. The electrical experiment is unchanged. The same chord quits. The same two registers are restored. Selector, divider, and frame are again left as the lab set them.

Save the following, locally, as `uart_term.asm`. The build command is:

```sh
sjasmplus --nologo --msg=war uart_term.asm
```

That command has not been run for this draft. The intended encoding of `NEXTREG $0B,$A1` is the four bytes `ED 91 0B A1`. A review of a real listing or disassembly is still required before anyone treats those bytes as produced rather than specified. Zero assembler warnings are a requirement of a later check, not a result of this one. The output is a raw binary, not a `.nex`, and it must not be launched as one.

```asm
; uart_term.asm
; UART1 on the left joystick. Nominal 115200 8N1 from video timing.
; Not assembled or run for this draft.
        DEVICE ZXSPECTRUMNEXT
        ORG $8000

start:
        ld bc,$243B
        ld a,$0B
        out (c),a
        inc b
        in a,(c)
        ld (saved_route),a
        ld bc,$243B
        ld a,$83
        out (c),a
        inc b
        in a,(c)
        ld (saved_decode),a
        or $10
        out (c),a
        call read_mode
        call set_divider
        ld bc,$163B
        ld a,$18
        out (c),a
        ; Lab route. Intended bytes: ED 91 0B A1
        NEXTREG $0B,$A1
        ld hl,expect
        ld (match),hl
        ld a,10
        ld (left),a

loop:
        call quit_chord
        jr z,restore
        call poll_local_key
        call poll_rx
        jr loop

; Caps Shift is port $FEFE bit 0. Symbol Shift is port $7FFE bit 1.
; Both are active low. Returns Z only when the chord is held.
quit_chord:
        ld bc,$FEFE
        in a,(c)
        and 1
        ret nz
        ld bc,$7FFE
        in a,(c)
        and 2
        ret

; Local keys depend on the usual interrupt keyboard scan updating LASTK.
; The Pi-to-Next path does not. Bit 5 of FLAGS means a new key is waiting.
poll_local_key:
        ld a,($5C3B)
        bit 5,a
        ret z
        res 5,a
        ld ($5C3B),a
        ld a,($5C08)
        cp 32
        ret c
        ld d,a
        jp send_d

; Bit 0 set: a byte is waiting. Do not read the data port otherwise.
; An empty read is documented to return 0, which is also a legal byte.
poll_rx:
        ld bc,$133B
        in a,(c)
        and 1
        ret z
        ld bc,$143B
        in a,(c)
        ld d,a
        cp 32
        jr c,show_bracket
        cp 127
        jr nc,show_bracket
        rst $10
        jr match_byte
show_bracket:
        push af
        ld a,'['
        rst $10
        pop af
        call show_dec
        ld a,']'
        rst $10
match_byte:
        ld hl,(match)
        ld a,(hl)
        cp d
        jr z,advance
        ld hl,expect
        ld a,(hl)
        cp d
        jr nz,reset_match
        inc hl
        ld (match),hl
        ld a,9
        ld (left),a
        ret
advance:
        inc hl
        ld (match),hl
        ld hl,left
        dec (hl)
        ret nz
        ld d,'Z'
        call send_d
        jr reset_match
reset_match:
        ld hl,expect
        ld (match),hl
        ld a,10
        ld (left),a
        ret

; Bit 1 set: do not offer a byte. This is not a wire-idle test.
send_d:
        ld bc,$133B
        in a,(c)
        and 2
        jr nz,send_d
        ld a,d
        out (c),a
        ret

read_mode:
        ld bc,$243B
        ld a,$11
        out (c),a
        inc b
        in a,(c)
        and 7
        ld (mode),a
        ret

; Write all three divider chunks, including a zero upper chunk.
set_divider:
        ld hl,divtab
        ld a,(mode)
        add a,a
        ld e,a
        ld d,0
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        ld bc,$153B
        ld a,d
        srl a
        srl a
        srl a
        srl a
        srl a
        srl a
        and 7
        or $50
        out (c),a
        ld bc,$143B
        ld a,e
        and $7F
        out (c),a
        ld a,e
        rlca
        and 1
        ld l,a
        ld a,d
        and $3F
        rlca
        or l
        or $80
        out (c),a
        ret

show_dec:
        ld b,100
        call digit
        ld b,10
        call digit
        ld b,1
        call digit
        ret
digit:
        ld c,'0'-1
dg:
        inc c
        sub b
        jr nc,dg
        add a,b
        push af
        ld a,c
        rst $10
        pop af
        ret

restore:
        ld bc,$243B
        ld a,$83
        out (c),a
        inc b
        ld a,(saved_decode)
        out (c),a
        dec b
        ld a,$0B
        out (c),a
        inc b
        ld a,(saved_route)
        out (c),a
        ret

saved_route:    defb 0
saved_decode:   defb 0
mode:           defb 0
left:           defb 10
match:          defw expect
expect:         defm "HELLO NEXT"
divtab:         defw 243,248,256,260,269,278,286,234

end:
        SAVEBIN "uart_term.bin", start, end-start
```

On NextZXOS, after a clean build:

```basic
LOAD "uart_term.bin" CODE 32768
RANDOMIZE USR 32768
```

Quit is the same chord. It returns to BASIC with the saved route and decode bit restored, and with selector, divider, and frame left changed. There is no measured drain of a TX FIFO. Do not describe this `.bin` launch as a `.nex` launch.

## Why does video timing affect serial?

The divider is not a baud rate. It is a count of master-clock ticks. The master clock comes from the active video timing, NextReg `0x11` bits 2:0, not from the CPU speed you picked in the menu [5](#ref-5). Modes 0 and 1 are documented as HDMI-compatible VGA timings. Mode 7 is the HDMI timing. A cable does not tell you which clock is running. Read the register.

Nominal baud is master clock divided by the integer divider. The programs pick the nearest integer. The percentage errors below are absolute and nominal. They are arithmetic, not scope measurements. The sixteen divisors were checked against the clocks in this table. The largest nominal error at 115,200 is 0.160%. The largest at 31,250 is 0.031%, under a 0.1% design margin. That margin is not proof that a MIDI device will interoperate.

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

> [!TIP]
> **Calculating Custom Baud Rates.** Divider = nearest integer of master clock ÷ requested baud. Actual nominal baud = master clock ÷ divider. Error = absolute difference from the requested baud, as a percentage. Always write all three chunks. For UART1 that is `0x50` combined with bits 16:14, written to `0x153B`, then bits 6:0 and `0x80` combined with bits 13:7, written to `0x143B`. A zero upper chunk still has to be written. Otherwise a previous program’s high bits survive.

Here is the worked case that makes garbled text less mysterious. In mode 0 the clock is 28,000,000 Hz. Nearest divider for 115,200 is 243, because 28,000,000 ÷ 115,200 is 243.056. The nominal rate is 28,000,000 ÷ 243, about 115,226, and the error is 0.023%. Leave that divider in place and change to mode 7, 27,000,000 Hz, without rerunning the terminal. The UART is now counting 243 ticks of a slower clock: 27,000,000 ÷ 243 is 111,111, about 3.55% away from the Pi’s 115,200. That is enough to turn a sentence into noise. Rerunning the terminal reads mode 7 and loads 234 instead. 27,000,000 ÷ 234 is 115,385, and the nominal error falls back to 0.160%.

The same arithmetic at 31,250 baud is the usual MIDI rate, and several modes land on an exact integer. MIDI is not this lab with a different number. It needs its own electrical interface. A TTL crossover is not a MIDI port, and this article does not pretend to have measured a wire rate or released a note. Interrupt-driven MIDI would be a later design, not a feature hiding in these listings.

## What this draft has and has not shown

Routing, framing, and the decode bit are taken from published register descriptions [1](#ref-1)[2](#ref-2)[3](#ref-3)[6](#ref-6)[7](#ref-7). The divider table matches those published clocks and the nearest-integer arithmetic [5](#ref-5)[8](#ref-8). Core 3.03.03 is the current distribution target called out for this project [9](#ref-9). None of that is a bench result.

Not done, and not to be implied by the prose: entering the BASIC listing on NextZXOS, assembling `uart_term.asm`, either two-way test, adapter voltage measurement, DB-9 continuity, TX-accepted versus truly idle, RX capacity, a 1,024-byte capture, or return of joystick behaviour. Status-bit stories beyond the two conservative tests, and any FIFO depth, stay unpublished until release-specific evidence exists.

## External references

1. <a id="ref-1"></a> [Joystick I/O Mode Register](https://wiki.specnext.com/index.php/Joystick_I/O_Mode_Register)
2. <a id="ref-2"></a> [UART Frame](https://wiki.specnext.dev/UART_Frame)
3. <a id="ref-3"></a> [UART Control](https://wiki.specnext.dev/UART_Control)
4. <a id="ref-4"></a> [UART TX](https://wiki.specnext.dev/UART_TX)
5. <a id="ref-5"></a> [Video Timing Register](https://wiki.specnext.dev/Video_Timing_Register)
6. <a id="ref-6"></a> [Internal Port Decoding b8-15 Register](https://wiki.specnext.dev/NextReg:$83)
7. <a id="ref-7"></a> [TBBlue register reference](https://gitlab.com/thesmog358/tbblue/-/blob/master/docs/extra-hw/io-port-system/registers.txt)
8. <a id="ref-8"></a> [Spectrum Next Explorer](https://explorer.specnext.dev/registers)
9. <a id="ref-9"></a> [System/Next distribution](https://www.specnext.com/latestdistro/)
10. <a id="ref-10"></a> [Circuit diagrams](https://wiki.specnext.dev/Circuit_Diagrams)
11. <a id="ref-11"></a> [Newer UART implementation account](https://kliveide.net/en/under-the-hood/emulator-internals/next-uart/)
12. <a id="ref-12"></a> [Legacy ports notes](https://github.com/MrKWatkins/ZXSpectrumNextTests/blob/develop/ports.txt)
