# Talking to the Outside World: Exploring Serial Communication on the ZX Spectrum Next

Send `HELLO NEXT` from the Raspberry Pi. On the Spectrum, look for those ten characters. Now tap `Z` on the Spectrum. That one letter should appear on the Pi. The surprise isn’t what the computers said. It’s where they said it: through the socket you’d normally plug a joystick into.

That’s our first experiment. Before the two machines meet, we’ll make the Pi’s adapter talk to itself. Then we’ll give it someone else to talk to.

*Collaboration, 24 December 2026.* The human author chose the hardware experiment, set the magazine direction, and requested complete terminal sources alongside the article. Perplexity wrote this story-first draft, checked its commands against the companion sources, and recalculated the divider table. LLM identifier: `GPT-6.2 Sol` (author-supplied; not independently verified). Token telemetry is unavailable. The exchanges below are expected results, not recorded bench observations. [Detailed collaboration log](ARTICLE_DESIGN.md#8-ai-collaboration-and-token-attribution-log)

## 1. Make the Pi hear itself

> What you’ll need: a standalone ZX Spectrum Next KS3 Issue 5 on core 3.03.03, no internal Pi Zero accelerator, a Raspberry Pi 5 running Raspberry Pi OS or another Debian-based Linux, a USB–UART adapter with verified 3.3 V signals, a mating DB-9 breakout, three wires, and a multimeter. See the [System/Next distribution notes](https://www.specnext.com/latestdistro/) for the target board/core pairing. Issue 5A and older hardware or cores aren’t covered here.

> [!WARNING]
> **The Golden Rule of 3.3 V**
>
> Use 3.3 V serial logic only. Do not connect 5 V logic, raw RS-232, adapter VCC, or the joystick port’s +5 V contact. Check the exact adapter’s documentation and verify the actual unit’s TX signal level: a 3.3 V power pin or jumper label isn’t proof. The actual Issue 5 pin orientation and signal levels still need bench sign-off. If you can’t verify them on your setup, stop after adapter-only loopback.

Leave the Spectrum disconnected. Plug the adapter into the Pi and note which device appears. Prefer a unique `/dev/serial/by-id/` entry if available; `/dev/ttyUSB0` below is only an example. With the adapter unplugged, jumper its TX to its RX, then plug it back in. In the first shell:

```sh
PORT=/dev/ttyUSB0
stty -F "$PORT" 115200 cs8 -cstopb -parenb raw -echo -crtscts -ixon -ixoff
cat "$PORT"
```

In a second shell, set `PORT` to the same verified device:

```sh
PORT=/dev/ttyUSB0
printf '%s' 'HELLO NEXT' > "$PORT"
```

Checkpoint: the first shell shows `HELLO NEXT`, without a newline. `cat` waits for more bytes until you stop it with Ctrl-C. If you see nothing, check that both shells use the same device and that the jumper joins TX and RX. If you get `Permission denied`, inspect the node with `ls -l "$PORT"`. If its group is `dialout`, ask your administrator to add your account to that group, then log out and back in. Run the lab as your normal user.

## 2. Give the Spectrum a line

Stop `cat`, unplug the adapter, turn off the Next, and remove the loopback jumper. Verify contact numbering on the actual mating breakout and check continuity from contact to terminal. A mating-face view and a solder-side view are mirror images. Confirm the ground and +5 V contacts on the exact board; if you can’t establish the orientation or voltage levels, don’t connect the adapter. The [Joystick I/O reference](https://wiki.specnext.com/index.php/Joystick_I/O_Mode_Register) gives the signal assignments, not a physical inspection of your setup.

| Left joystick DB-9 contact | Signal at the Next | Connect to |
|---|---|---|
| 7 | TX output | Adapter RX |
| 9 | RX input | Adapter TX |
| 8 | Signal ground | Adapter GND |
| 6 | Active-low CTS | Leave open |
| 5 | +5 V | Leave open |

Leave adapter VCC open too. There’s no joystick RTS output to wire up. After the checks, power up, reconnect the adapter, confirm its device name again, and restart `stty` and `cat` in the first shell.

Open the [complete NextBASIC terminal](src/uart_term.bas). It’s a plain-text listing: enter its numbered lines at the NextBASIC prompt as program lines, then type `RUN`. Don’t try to load the text as a tokenized BASIC save. Copy down the saved route number the program prints. If it reports that UART decode is disabled, stop: the program hasn’t switched the port and doesn’t change decode. The listing’s syntax and behavior still need a target load test; see the [NextBASIC command reference](https://wiki.specnext.dev/NextBASIC).

Send `HELLO NEXT` again from the second Pi shell. Checkpoint: this time the words should appear on the Spectrum. If they’re garbled, confirm 115,200 and 8N1 at both ends. If you changed video timing, exit and rerun the terminal so it picks the new divider. If there’s nothing at all, check the crossover and ground before investigating routing, decode, or framing.

## 3. Send a letter back

Tap `Z` on the Next. Checkpoint: look for `Z` in the Pi’s `cat` window. If only one direction works, inspect each TX-to-RX leg independently and check the ground. Then check left-port routing, UART1 selection, decode, framing, flow control, and the timing-derived divider. Test with different payloads in the two directions so it’s clear which machine sent what.

Now try a tiny variation from the second Pi shell:

```sh
printf 'HELLO NEXT\n' > "$PORT"
```

The BASIC terminal should show `HELLO NEXT[10]`. The extra byte arrived; the program chose to print its decimal value in brackets rather than start a new screen line. A received zero likewise appears as `[0]`. This is a useful distinction: the UART delivers bytes; the terminal decides what they look like.

Press `!` after the exchange to restore the previous joystick route. The selector, divider, and frame remain changed; decode is untouched. Check that the joystick works as before. If you use BASIC Break after setup, type `REG 11,oldroute` while the saved variable is intact, or substitute the decimal number you copied down. Don’t quit mid-transfer: neither terminal verifies that the last bit has left the wire, and pending bytes can be lost.

## What just happened?

> [!NOTE]
> **Serial 101**
>
> A UART turns a byte into timed bits and back again. In 8N1, each byte travels with one start bit, eight data bits, no parity bit, and one stop bit. Both devices agree on the timing and framing. Crossing TX to RX gives each transmitter a listener; the ground wire gives both signals a common reference.

The socket route and the CPU’s UART selection are separate. `NextReg 0x0B = 0xA1` puts UART1 on the left joystick connector. `NextReg 0x83` bit 4 must be set for the CPU to reach the internal UART ports. The terminal checks that bit rather than changing it. The [TBBlue register reference](https://gitlab.com/thesmog358/tbblue/-/blob/master/docs/extra-hw/io-port-system/registers.txt), [UART Control](https://wiki.specnext.dev/UART_Control), and [UART Frame](https://wiki.specnext.dev/UART_Frame) document the controls.

| Port | Job |
|---|---|
| `0x153B` | Select UART1 and set the high divider bits. `0x40` alone selects UART1 but leaves those bits unchanged. |
| `0x143B` | Write the remaining divider bits during setup; read one received byte during the exchange. |
| `0x163B` | Write `0x18` for 8N1 without hardware flow control. The terminal doesn’t deliberately reset or flush the FIFOs. |
| `0x133B` | Read bit 0 for receive-ready; wait for bit 1 to clear before writing a TX byte to this port. Bit 1 is not a wire-idle indication. |

Why check receive-ready first? An empty data-port read returns zero, and so does a successful read of a received zero. The status check is what tells you whether there was a byte to display. The [newer implementation account](https://kliveide.net/en/under-the-hood/emulator-internals/next-uart/) and [legacy port notes](https://github.com/MrKWatkins/ZXSpectrumNextTests/blob/develop/ports.txt) are comparison material; FIFO capacity and a trustworthy TX-drain condition remain open on the target core.

## Optional: Try the same exchange in assembly

The [complete Z80 terminal](src/uart_term.asm) replaces interpreted polling with direct instructions. It still has to read the keyboard and draw characters. Short messages are a functional check, not a speed comparison.

Build from the repository root with `sjasmplus`:

```sh
sjasmplus --nologo --msg=war src/uart_term.asm
```

The source is configured to emit `uart_term.bin`, a raw CODE binary, **not** a `.nex`. Copy it to the Next’s SD card, then use a normal NextBASIC screen with interrupts enabled for keyboard scanning. Enter:

```basic
CLEAR 32767
LOAD "uart_term.bin" CODE 32768
PRINT USR 32768
```

Expect the same `HELLO NEXT` and `Z` exchange. Unlike BASIC, this version displays escaped bytes in two-digit hex (`[0A]` for newline and `[00]` for zero). `!` restores the saved route and returns `0`; an immediate return of `1` means decode is disabled. If interrupted after entry has saved the route, `PRINT PEEK 32771` displays the saved byte; use it as the value in `REG 11,value`. As in BASIC, selector, frame and divider remain changed, and there is no verified drain. The build, load, launch, and return instructions are untested on the target.

Here’s the core of the receive loop. Putting the full address in `BC` matters: the two ports don’t differ in their low byte.

```asm
    ld bc,$133b
    in a,(c)
    bit 0,a
    jr z,no_byte
    ld bc,$143b
    in a,(c)      ; A contains the received byte, including $00
no_byte:
```

If short messages work but bursts lose bytes, stop the interactive `cat` before opening a separate host capture reader. For each direction, send a known 1,024-byte payload, capture at the receiving end and compare byte for byte. Repeat with capture-only and with screen rendering when you have a receiver that supports both. These interactive drafts don’t provide a capture-only mode. Record losses without assuming they tell you the FIFO size or prove one terminal is faster.

## Optional: Change the baud rate

> [!TIP]
> **Calculating Custom Baud Rates**
>
> Read `NextReg 0x11 & 7` for the active video timing mode. Divide its master clock by the requested baud and round to the nearest integer. In mode 7, 27,000,000 ÷ 115,200 gives a divider of 234, or about 115,384.6 nominal baud. The CPU turbo setting isn’t the input, and the display cable alone doesn’t identify the mode.

The [clock table](https://explorer.specnext.dev/registers) gives the inputs below. Errors are absolute and nominal, not measurements.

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

Write all three chunks of divider `d`: `0x50 | ((d >> 14) & 7)` to `0x153B`, then `d & 0x7F` and `0x80 | ((d >> 7) & 0x7F)` to `0x143B`. Don’t reconfigure during an active transfer. The 31,250 column is a preview of MIDI: getting its baud rate right doesn’t make this three-wire logic connection a MIDI electrical interface.

## Verification status

Draft for review. The divider values and displayed errors were recalculated, and the source links and assembly output name were checked against the draft files. BASIC loading, the assembly build and launch, electrical checks, two-way exchanges, teardown, TX completion, and throughput tests were not run. Public release also needs author-approved prose and code licenses.
