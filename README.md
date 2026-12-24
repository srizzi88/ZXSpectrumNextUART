# Talking to the Outside World: Exploring Serial Communication on the ZX Spectrum Next

The joystick socket usually listens for a fire button. Put it in serial mode and it can carry a conversation instead. In this lab, a Raspberry Pi sends `HELLO NEXT`, the Spectrum puts it on screen, and a keypress on the Next makes the return trip. No network stack, no internal Pi accelerator: just three wires and two machines that agree on how to send a byte.

*Collaboration colophon — 24 December 2026.* The human author set the experiment, hardware scope, and editorial direction. Perplexity drafted this article, synthesized the register references, wrote the NextBASIC demonstration, and recomputed the divider table. Assistant: Perplexity. LLM identifier: `GPT-6.2 Sol` (supplied by the author; not independently verified). Input and output token telemetry is unavailable. No new hardware results are claimed. [Detailed collaboration log](ARTICLE_DESIGN.md#8-ai-collaboration-and-token-attribution-log)

## First contact

This preview targets a standalone ZX Spectrum Next KS3 Issue 5 on core 3.03.03, using UART1 on the left joystick connector. On the other end is a Raspberry Pi 5 running Raspberry Pi OS or another Debian-based Linux. The [System/Next distribution notes](https://www.specnext.com/latestdistro/) identify that board and core pairing. Issue 5A and older hardware or cores are not covered by this test plan.

You’ll need a DB-9 breakout that mates with the Next, three signal wires, a multimeter for continuity and voltage checks, and a USB–UART adapter with documented 3.3 V logic. This is a draft procedure: the target-board pinout and physical setup still need bench sign-off. If you can’t verify the board orientation and signal levels, stop after adapter-only loopback.

> [!WARNING]
> **The Golden Rule of 3.3 V.** Use 3.3 V serial logic, never 5 V logic or raw RS-232. A 3.3 V supply pin or jumper label doesn’t tell you what voltage the adapter drives on TX. Check the exact adapter’s specifications and its actual TX level before connecting it to the Next. Do not connect adapter VCC or the joystick socket’s +5 V pin.

### Prove the adapter first

Leave the Next disconnected. Plug the adapter into the Pi and identify the new device under `/dev/serial/by-id/` if available; otherwise compare `/dev/ttyUSB*` before and after plugging it in. If opening it gives `Permission denied`, check the node’s group with `ls -l`. On a Debian setup where the node belongs to `dialout`, have an administrator add your account to that group and log out and back in. The serial commands themselves should run as your normal user.

Jumper the adapter’s own TX to its RX. In the first shell, set `PORT` to the verified device (the value below is an example):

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

The first shell should show exactly `HELLO NEXT`, with no appended newline. `cat` blocks while it waits for bytes; stop it with Ctrl-C. Remove the loopback jumper before making the crossover.

### Make the crossover

With the Next off and the adapter unplugged, identify the numbered contacts on the mating breakout and check continuity from each contact to its terminal. The mating face and solder side are mirror views: don’t count pins from an unlabeled drawing. Confirm pin 8 is ground and pin 5 is the +5 V contact for the exact board; if the mapping can’t be confirmed, don’t attach the adapter. The [Joystick I/O register reference](https://wiki.specnext.com/index.php/Joystick_I/O_Mode_Register) describes the signal assignment; it isn’t a physical inspection of your board.

| Left joystick contact | Next signal | Adapter connection |
|---|---|---|
| 7 | TX output | RX |
| 9 | RX input | TX |
| 8 | Signal ground | GND |
| 6 | Active-low CTS input | None |
| 5 | +5 V | None |

Leave adapter VCC disconnected and don’t attempt an RTS connection: the joystick UART route exposes CTS, not a matching RTS output. Once the checks pass, power up and reapply the host settings above. Keep the first shell’s reader open for the return test.

### Send a byte from each end

Use NextBASIC on the Next. First run this listing to configure the link. Copy down the original route printed on screen; the program leaves the serial route active for the direct commands that follow. The [NextBASIC command reference](https://wiki.specnext.dev/NextBASIC) covers `REG`, `IN`, and `OUT`. This listing has not been loaded or executed on the target.

```basic
10 LET oldroute=REG 11
20 PRINT "Original route: ";oldroute
30 IF INT ((REG 131)/16)-2*INT ((REG 131)/32)=0 THEN PRINT "UART decode disabled": STOP
40 LET m=(REG 17)-8*INT ((REG 17)/8)
45 LET t$="243248256260269278286234"
50 LET d=VAL (t$(3*m+1 TO 3*m+3))
60 OUT 5435,80
70 OUT 5179,d-128*INT (d/128)
80 OUT 5179,128+INT (d/128)
90 OUT 5691,24
100 REG 11,161
```

Send `HELLO NEXT` from the Pi again. To see the text on the Next as it arrives, add these lines before the exchange and `RUN` the combined listing instead of using the setup alone:

```basic
110 LET k$=INKEY$
120 IF k$="" THEN GO TO 150
130 IF k$="!" THEN GO TO 190
140 LET s=IN 4923: IF INT (s/2)-2*INT (s/4)=0 THEN OUT 4923,CODE k$
150 LET s=IN 4923
160 IF s-2*INT (s/2)=0 THEN GO TO 110
170 LET b=IN 5179: IF b>=32 AND b<=126 THEN PRINT CHR$ b;: GO TO 110
180 PRINT "[";b;"]";: GO TO 110
190 REG 11,oldroute
```

> Checkpoint: The Next displays `HELLO NEXT`. Tap `Z` on the Next; the Pi’s reader should show `Z`. Wait until you see it before pressing `!` to quit. These are expected results, not a recorded hardware pass.

This is a low-rate demonstration, not a buffered terminal. Hold a key and it may repeat; a keystroke seen while TX cannot accept a byte is skipped. Nonprintable receive bytes appear as decimal values in brackets, so a received zero shows as `[0]`. For the checkpoint, send short printable messages and tap one key at a time.

## What the three wires are doing

> [!NOTE]
> **Serial 101.** A UART converts bytes to timed bits and back. At 115,200 baud with 8N1 framing, each byte takes one start bit, eight data bits, no parity bit, and one stop bit. Both ends must agree on rate and framing. One end’s TX is the other end’s RX; the ground wire gives both signals a common reference.

Routing and selection are separate. `NextReg 0x0B = 0xA1` enables I/O mode and routes UART1 to the left joystick port; `0xB1` is the documented right-port variant, not this lab’s setting. Enable only one route at a time. `NextReg 0x83` bit 4 must also be set for the CPU to reach the internal UART ports. The listing reports disabled decode rather than changing the register. See the [TBBlue register reference](https://gitlab.com/thesmog358/tbblue/-/blob/master/docs/extra-hw/io-port-system/registers.txt).

| Port | What the program does |
|---|---|
| `0x153B` (5435) | Selects UART1 and writes divider bits 16:14. `0x40` alone selects UART1 but leaves those bits unchanged. |
| `0x143B` (5179) | Writes the two lower divider chunks during setup; reads pop one received byte. An empty read also returns zero, so check receive-ready first. |
| `0x163B` (5691) | Writes `0x18` for 8N1 without hardware flow control. Bit 7 is a persistent reset control, not a momentary pulse. The demo doesn’t use it or deliberately flush queued bytes. |
| `0x133B` (4923) | Reads status; writes offer a transmit byte. Use bit 0 for receive-ready and wait for bit 1 to clear before offering a byte. Bit 1 is not a wire-idle test. |

See the [UART Control](https://wiki.specnext.dev/UART_Control), [UART Frame](https://wiki.specnext.dev/UART_Frame), and [SpecNext I/O port references](https://www.specnext.com/tbblue-io-port-system/). The [newer UART implementation account](https://kliveide.net/en/under-the-hood/emulator-internals/next-uart/) and [legacy port notes](https://github.com/MrKWatkins/ZXSpectrumNextTests/blob/develop/ports.txt) are comparison material; FIFO capacities and a reliable drain condition need target-core verification.

### Quit and recover

`!` restores the saved route, not the UART selector, divider, or frame. Decode is untouched. Check that the joystick behaves as it did before the session. If you interrupt BASIC with Break after setup, type `REG 11,oldroute` while that variable still holds the saved value, or use `REG 11,<recorded decimal value>` with the number from the initial printout. For setup-only use, restore the route the same way. Don’t quit while a transfer is in progress: this draft has no verified transmit-drain check and does not guarantee delivery of queued bytes.

## Troubleshooting by symptom

| Symptom | Check and expected result |
|---|---|
| No device node | Unplug and replug the adapter. Look for its stable symlink or a newly appearing tty node; resolve access errors before testing the UART. |
| No adapter loopback | Verify the two shells use the same node, reopen the reader, and check the adapter-only TX–RX jumper. You should get the same ten characters you sent. |
| Only one direction works | Check both crossover legs and the common ground. Then check left-port routing, UART1 selection, decode, 8N1, no flow control, and the active timing mode’s divider. Repeat with a different payload in each direction. |
| Garbled text | Recheck 115,200 and 8N1 at both ends, and rerun setup after changing video timing. The expected payload is literal ASCII, not nearly recognizable text. |
| Short messages work but bursts lose bytes | Stop `cat` before opening a separate capture reader. Compare a known 1,024-byte payload with the capture byte for byte; record counts and mismatches, then repeat with and without screen rendering. Don’t assume a missing byte proves a particular FIFO size. |

## Next stop: Z80 assembly

Assembly replaces BASIC’s interpreted polling and per-character dispatch with direct instructions. It doesn’t remove keyboard or screen-output costs, and it doesn’t guarantee uninterrupted reception at wire speed. The key detail is to put the **full** port address in `BC`:

```asm
    ld bc,$133b
    in a,(c)
    bit 0,a
    jr z,no_byte
    ld bc,$143b
    in a,(c)       ; A contains the received byte, including $00
no_byte:
```

The planned companion is `src/uart_term.asm`, with `!` as normal quit and the same route-save policy as BASIC. The planned repository-root build command is `sjasmplus --nologo --msg=war src/uart_term.asm`. The intended artifact is `uart_term.nex`, to launch by selecting it in the NextZXOS Browser after copying it to the SD card. These are planned build and launch instructions, not tested ones: neither the full assembly companion nor the standalone `src/uart_term.bas` is included in this article-only draft. No speed comparison is claimed.

## Pick the divider, not the CPU speed

> [!TIP]
> **Calculating Custom Baud Rates.** Read `NextReg 0x11 & 7` for the active timing mode. Divide its master clock by the requested baud and round to the nearest integer; then divide the master clock by that integer to get the nominal wire rate. CPU turbo is not the input, and the display cable alone doesn’t identify the timing mode. In mode 7, 27,000,000 ÷ 115,200 rounds to 234, for about 115,384.6 baud (0.160% high). At 31,250 baud the same clock gives 864 exactly.

Clock reference: [Spectrum Next Explorer](https://explorer.specnext.dev/registers). Errors below are absolute and nominal, not measurements.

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

Write all three pieces of divider `d`, even when its top bits are zero: `0x50 | ((d >> 14) & 7)` to `0x153B`, then `d & 0x7F` and `0x80 | ((d >> 7) & 0x7F)` to `0x143B`. The BASIC listing uses the simplified form for its eight known dividers, all of which are below 16,384. Reconfigure only after traffic has stopped; the status check in this draft cannot confirm final wire idle.

The 31,250 column is a preview of MIDI, not a wiring recipe. Matching the rate doesn’t turn the three-wire logic connection into a MIDI electrical interface. That belongs to a separate build with independent electrical and interoperability checks.

## Before publication

Divider arithmetic was checked for all eight modes at both rates. Target NextBASIC loading, assembly build and launch, physical pin and voltage checks, bidirectional bench runs, RX capacity and TX completion, and repeated throughput comparisons were not run. The author still needs to approve the prose and code licenses before public release.
