# Talking to the Outside World: Exploring Serial Communication on the ZX Spectrum Next

Fire is a useful thing for a joystick to say. It’s less useful if you want to tell a Raspberry Pi how your afternoon is going. The left joystick socket on the Spectrum Next has another job, though: the Next can route a serial port through it. Unplug the joystick, give the socket a different assignment, and the same connector can carry the letters of a message.

That’s an appealing trick because there’s so little between the two machines. The Pi gets a USB adapter; the Next gets three wires. The rest of the experiment is finding out what those wires are carrying, one small exchange at a time.

*Collaboration, 24 December 2026.* The author chose the experiment and shaped the article’s voice, diagrams, and self-contained format. Perplexity wrote this revision and integrated the two listings. LLM identifier: `GPT-6.2 Sol` (author-supplied, not independently verified). Token telemetry is unavailable. [Detailed collaboration log](ARTICLE_DESIGN.md#8-ai-collaboration-and-token-attribution-log)

## What you’ll need

- A standalone Spectrum Next KS3 Issue 5, core 3.03.03, without an internal Pi Zero accelerator. Issue 5A and older hardware or cores aren’t covered here. [1](#ref-1)
- A Raspberry Pi 5 running Raspberry Pi OS or another Debian-based Linux.
- An FTDI USB-to-TTL serial adapter with selectable 3.3 V logic, a mating DB-9 breakout, three signal wires, and a multimeter.

> [!WARNING]
> **The Golden Rule of 3.3 V**
>
> Select 3.3 V logic and verify the actual adapter’s TX level before connecting it to the Next. Check the exact adapter’s documentation: a 3.3 V power output, or a jumper that only changes that output, doesn’t establish the TX logic level. Never connect 5 V logic, raw RS-232, adapter VCC, or the joystick port’s +5 V contact. If you can’t verify the board’s contact numbering and the adapter’s signal level, stop after adapter-only loopback.

## A message that goes nowhere

For the first experiment, the Pi and the FTDI adapter are all we need. Leave the Spectrum off and disconnected. A little jumper gives the adapter’s outgoing signal a way back into its own receiver. If a message can’t make that trip, there’s no reason to introduce another computer into the mystery.

```text
Raspberry Pi --USB-- [FTDI adapter]
                       TX ----> RX
                       loopback jumper

Spectrum Next: off and disconnected
```

Plug in the adapter and identify its new device. Prefer its unique `/dev/serial/by-id/` entry if available; `/dev/ttyUSB0` is an example. Unplug the adapter before fitting the TX-to-RX jumper, then plug it back in. In the first Pi shell, set the verified device path and start listening:

```sh
PORT=/dev/ttyUSB0
stty -F "$PORT" 115200 cs8 -cstopb -parenb raw -echo -crtscts -ixon -ixoff
cat "$PORT"
```

In a second shell, set `PORT` to the same device:

```sh
PORT=/dev/ttyUSB0
printf '%s' 'HELLO NEXT' > "$PORT"
```

The first window should show `HELLO NEXT`, without a newline. If no device appears, compare the device list before and after plugging in. If the device opens but the words don’t return, check the jumper and both paths. For `Permission denied`, inspect the node with `ls -l "$PORT"`; if it belongs to `dialout`, ask your administrator to add you to that group and log out and back in. Use your normal account for the experiment.

## Give the Pi someone to talk to

The loopback jumper made one wire do the whole job. With two machines, a reply needs its own path. Each transmitter talks to the other machine’s receiver, and both machines need the same ground reference. The arrows are easier to follow than the names.

Stop `cat` with Ctrl-C, unplug the adapter, keep the Next off, and remove the jumper. Verify contact numbering and continuity on the actual mating breakout. The mating face and solder side are mirror views. Confirm ground and +5 V on the exact board; if the mapping or signal level is uncertain, don’t connect it. This diagram shows signal connections, not the physical arrangement of the pins. [2](#ref-2)

```text
Raspberry Pi --USB-- [FTDI adapter]           [Next left DB-9]
                        TX ------------------> RX   pin 9
                        RX <------------------ TX   pin 7
                        GND ------------------ GND  pin 8

Not connected: adapter VCC; Next +5 V (pin 5); Next CTS (pin 6).
```

There’s no joystick RTS output to connect. Once the checks pass, power up, confirm the adapter’s path, and repeat the `stty` and `cat` commands in the first shell.

### Type in the NextBASIC terminal

Enter these numbered lines at the NextBASIC prompt as a program and type `RUN`. Copy down the saved route number. If the program says UART decode is disabled, stop: it hasn’t switched the connector. The Pi is already set to 115,200 baud. The Next program reads the active video timing to work out how to match it; we’ll come back to why. [3](#ref-3)

```basic
10 REM UART1 TERMINAL DRAFT - KS3 ISSUE 5
20 LET oldroute=REG 11
30 PRINT "Saved NextReg 11: ";oldroute
40 LET s=REG 131
50 IF INT (s/16)-2*INT (s/32)=0 THEN PRINT "UART decode disabled": STOP
60 LET s=REG 17
70 LET m=s-8*INT (s/8)
80 LET t$="243248256260269278286234"
90 LET d=VAL (t$(3*m+1 TO 3*m+3))
100 OUT 5435,80
110 OUT 5179,d-128*INT (d/128)
120 OUT 5179,128+INT (d/128)
130 OUT 5691,24
140 REG 11,161
150 PRINT "UART1 115200 8N1; ! quits"
160 LET pending=0: LET held$=""
170 LET k$=INKEY$
180 IF k$="!" THEN GO TO 300
190 IF k$<>"" AND k$<>held$ AND pending=0 THEN LET tx=CODE k$: LET pending=1
200 LET held$=k$
210 LET s=IN 4923
220 IF pending=1 AND INT (s/2)-2*INT (s/4)=0 THEN OUT 4923,tx: LET pending=0
230 IF s-2*INT (s/2)=0 THEN GO TO 170
240 LET rx=IN 5179
250 IF rx>=32 AND rx<=126 THEN PRINT CHR$ rx;: GO TO 170
260 PRINT "[";rx;"]";
270 GO TO 170
300 REG 11,oldroute
310 PRINT : PRINT "Route restored."
320 REM BREAK RECOVERY: REG 11,oldroute OR USE THE SAVED NUMBER.
330 REM SELECTOR, DIVIDER AND FRAME ARE LEFT CHANGED. NO TX DRAIN.
```

Send `HELLO NEXT` again from the second Pi shell. This time, look for it on the Spectrum instead of the Pi. Then tap `Z` on the Next. If the letter appears in the Pi’s listening window, you’ve tried both paths. If only one direction works, inspect each TX-to-RX leg independently and check the common ground. If the words look garbled, check the rate and framing. If you changed video timing, quit and rerun the terminal.

Now send the same message with one extra byte:

```sh
printf 'HELLO NEXT\n' > "$PORT"
```

The listing should show `HELLO NEXT[10]`. The extra byte is a line feed, but the terminal prints its value instead of starting a new line. That’s not a quirk of the wire; it’s a choice in the listing. A zero byte is data too, and should appear as `[0]`.

After the reply comes through, press `!` to restore the saved joystick route and check that the joystick behaves as before. The UART selector, divider, and frame stay changed; decode is untouched. If you interrupt BASIC with Break after setup, use `REG 11,oldroute` while that variable is intact, or substitute the decimal number you copied down. Don’t quit mid-transfer: the listing doesn’t check that the last bit has left the wire.

## What the wire knows about a letter

> [!NOTE]
> **Serial 101**
>
> A UART turns bytes into timed bits and back again. With 8N1, each byte takes one start bit, eight data bits, no parity bit, and one stop bit. Both machines need to agree on the timing and framing. Neither needs to agree on what to draw when it receives a line feed.

The joystick socket is where the signals come out, not where the serial work happens. The route (`NextReg 0x0B = 0xA1`) sends UART1 to the left socket. Selection at `0x153B` tells the CPU-facing UART ports which unit to talk to. The program checks that `NextReg 0x83` bit 4 enables access to those ports, without changing decode. [2](#ref-2) [4](#ref-4)

| Port | What the terminal does there |
|---|---|
| `0x153B` | Select UART1 and set the high divider bits. `0x40` alone selects UART1 without changing those bits. |
| `0x143B` | Write the remaining divider bits at setup; pop one received byte on a read. |
| `0x163B` | Write `0x18` for 8N1 without hardware flow control. Neither listing deliberately resets or flushes the queues. |
| `0x133B` | Read bit 0 for receive-ready. Wait for bit 1 to clear before writing a TX byte here; this does not prove wire idle. |

An empty read and a received zero can both return zero. That’s why the program asks whether a byte is waiting before it reads. Queue sizes and a reliable end-of-transmission test still need verification on the target core. [4](#ref-4) [5](#ref-5)

## Why does video timing affect serial?

The Pi didn’t change its mind about 115,200. But if you change the Next’s video timing, the master clock feeding its UART divider can change. Keeping the old divider would then change the rate on the wire. That gives the earlier advice a reason: rerunning the terminal reads the new timing mode and selects the corresponding divider. [4](#ref-4) [6](#ref-6)

> [!TIP]
> **Calculating Custom Baud Rates**
>
> Read `NextReg 0x11 & 7` for the active mode. Divide its master clock by the requested baud and round to the nearest integer. In mode 7, 27,000,000 ÷ 115,200 rounds to 234, giving about 115,384.6 nominal baud. CPU turbo isn’t the input to this calculation.

<details>
<summary>All eight timing modes and a look ahead to MIDI</summary>

The errors are absolute and nominal, not measurements. [6](#ref-6)

| Mode | Clock (Hz) | Divider at 115,200 | Error | Divider at 31,250 | Error |
|---:|---:|---:|---:|---:|---:|
| 0 | 28,000,000 | 243 | 0.023% | 896 | 0.0000% |
| 1 | 28,571,429 | 248 | 0.006% | 914 | 0.0313% |
| 2 | 29,464,286 | 256 | 0.091% | 943 | 0.0151% |
| 3 | 30,000,000 | 260 | 0.160% | 960 | 0.0000% |
| 4 | 31,000,000 | 269 | 0.036% | 992 | 0.0000% |
| 5 | 32,000,000 | 278 | 0.080% | 1024 | 0.0000% |
| 6 | 33,000,000 | 286 | 0.160% | 1056 | 0.0000% |
| 7 | 27,000,000 | 234 | 0.160% | 864 | 0.0000% |

Write all three pieces of divider `d`: `0x50 | ((d >> 14) & 7)` to `0x153B`, then `d & 0x7F` and `0x80 | ((d >> 7) & 0x7F)` to `0x143B`. Writing the high chunk explicitly clears any old high bits when the new divider doesn’t use them. Don’t reconfigure during a transfer. In mode 7, the 31,250-baud divider is 864 exactly. That rate is a preview of MIDI, not a wiring recipe: matching the baud rate doesn’t give this crossover a MIDI electrical interface.

</details>

## The same conversation in assembly

BASIC already got the message through. Assembly lets us ask a different question: what changes when the interpreter isn’t involved in every poll? The UART still waits for bytes, and printing them still costs time. This version loads the full 16-bit I/O addresses into `BC` because the status and receive ports both end in `3B`.

Save the complete listing below as `uart_term.asm` and run the assembler from that directory:

```sh
sjasmplus --nologo --msg=war uart_term.asm
```

The listing is configured to produce `uart_term.bin`, a raw CODE binary, not a `.nex`. Copy it to the Next’s SD card. In NextBASIC, with interrupts enabled for keyboard scanning, enter:

```basic
CLEAR 32767
LOAD "uart_term.bin" CODE 32768
PRINT USR 32768
```

```asm
; UART1 terminal draft for KS3 Issue 5, core 3.03.03
; Build from the repository root:
; sjasmplus --nologo --msg=war uart_term.asm
; Output: uart_term.bin, a NextBASIC-hosted CODE binary (not a NEX).
; In NextBASIC: CLEAR 32767: LOAD "uart_term.bin" CODE 32768
; Launch on the normal BASIC screen: PRINT USR 32768
; Leave interrupts enabled for BASIC's keyboard scan (LAST_K).
; Return value: 0 on normal quit, 1 if UART decode is disabled.
; If interrupted after setup, PRINT PEEK 32771 gives the saved route
; (valid only after entry has run); restore it with REG 11,value.
; Selector, divider and frame remain changed. No FIFO reset or TX drain.

    DEVICE ZXSPECTRUMNEXT
    ORG $8000

    jp start
saved_route: db 0
pending:     db 0
queued:      db 0
last_k       EQU 23560
status_port  EQU $133B
rx_port      EQU $143B

start:
    ld a,$0B
    call read_nextreg
    ld (saved_route),a
    ld a,$83
    call read_nextreg
    bit 4,a
    jr nz,setup
    ld bc,1
    ret

setup:
    ld a,$11
    call read_nextreg
    and 7
    add a,a
    ld e,a
    ld d,0
    ld hl,dividers
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld bc,$153B
    ld a,$50          ; UART1, explicitly clear divider bits 16:14
    out (c),a
    ld bc,rx_port
    ld a,e
    and $7F
    out (c),a
    ld a,e
    rlca
    and 1
    sla d
    or d
    or $80
    out (c),a
    ld bc,$163B
    ld a,$18
    out (c),a
    nextreg $0B,$A1
    xor a
    ld (pending),a
    ld (last_k),a

poll:
    ld a,(last_k)
    cp '!'
    jp z,quit
    ld a,(pending)
    or a
    jr nz,service_tx
    ld a,(last_k)
    or a
    jr z,service_rx
    ld (queued),a
    xor a
    ld (last_k),a
    ld a,(queued)
    cp '!'
    jp z,quit
    ld a,1
    ld (pending),a

service_tx:
    ld bc,status_port
    in a,(c)
    bit 1,a           ; acceptance gate, not a wire-idle test
    jr nz,service_rx
    ld a,(queued)
    out (c),a
    xor a
    ld (pending),a

service_rx:
    ld bc,status_port
    in a,(c)
    bit 0,a
    jr z,poll
    ld bc,rx_port
    in a,(c)
    cp 32
    jr c,escaped
    cp 127
    jr nc,escaped
    rst $10
    jp poll

escaped:
    push af
    ld a,'['
    rst $10
    pop af
    push af
    rrca
    rrca
    rrca
    rrca
    call hex_digit
    pop af
    call hex_digit
    ld a,']'
    rst $10
    jp poll

hex_digit:
    and $0F
    add a,'0'
    cp '9'+1
    jr c,emit_digit
    add a,7
emit_digit:
    rst $10
    ret

quit:
    ld a,(saved_route)
    nextreg $0B,a
    ld bc,0
    ret

read_nextreg:
    ld bc,$243B
    out (c),a
    inc b
    in a,(c)
    ret

dividers:
    dw 243,248,256,260,269,278,286,234
end_code:
    SAVEBIN "uart_term.bin",$8000,end_code-$8000
```

Try the same exchange. Here the newline should appear as `[0A]` and zero as `[00]`: two digits of hexadecimal rather than decimal. `!` restores the saved route and returns `0`; an immediate `1` means decode is disabled. If interrupted after the route has been saved, use `PRINT PEEK 32771` to recover the saved byte and enter it with `REG 11,value`. As in BASIC, the selector, frame and divider remain changed, and there is no verified drain.

A short exchange tells you whether the link works; a burst asks whether the receiver can keep up. If bursts drop bytes, close the interactive reader before opening a separate host capture reader. Compare a known 1,024-byte payload with what arrived, byte for byte. Repeat with and without screen rendering if you have capture instrumentation that supports both. These terminals don’t have a capture-only mode, and a missing byte alone doesn’t establish FIFO depth or a speed ranking.

## Verification status

Review draft. The divider values are carried forward from the arithmetic check. BASIC entry and execution, assembly build and launch, wiring and voltage checks, bidirectional exchanges, teardown, TX completion, and throughput tests were not run for this revision. The results above are expected behavior, not bench observations. Public release still needs author-approved prose and code licensing.

## External references

1. <a id="ref-1"></a>[System/Next distribution notes](https://www.specnext.com/latestdistro/) — board and core context.
2. <a id="ref-2"></a>[Joystick I/O Mode Register](https://wiki.specnext.com/index.php/Joystick_I/O_Mode_Register) — route and contact assignments.
3. <a id="ref-3"></a>[NextBASIC command reference](https://wiki.specnext.dev/NextBASIC) — BASIC commands and functions.
4. <a id="ref-4"></a>[TBBlue register reference](https://gitlab.com/thesmog358/tbblue/-/blob/master/docs/extra-hw/io-port-system/registers.txt), [UART Control](https://wiki.specnext.dev/UART_Control), and [UART Frame](https://wiki.specnext.dev/UART_Frame) — port selection, decode, divider, and framing.
5. <a id="ref-5"></a>[Klive UART implementation notes](https://kliveide.net/en/under-the-hood/emulator-internals/next-uart/) and [legacy port notes](https://github.com/MrKWatkins/ZXSpectrumNextTests/blob/develop/ports.txt) — comparison material, not proof of target-core FIFO behavior.
6. <a id="ref-6"></a>[Spectrum Next Explorer register reference](https://explorer.specnext.dev/registers) — video timing modes and clock inputs.
