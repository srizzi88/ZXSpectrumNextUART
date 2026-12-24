# Talking to the Outside World: Exploring Serial Communication on the ZX Spectrum Next

The joystick socket usually has one thing to say: somebody pressed fire. Give the left socket on a Spectrum Next a different job and it can carry a whole sentence. The joystick hasn’t learned to talk. The Next has a serial port it can route to that same familiar connector.

That makes for a good workbench experiment. Put a Raspberry Pi beside the Next and see if they can trade a message. The first one doesn’t need to be clever. What’s satisfying is getting a socket you know by feel to do something you’ve never asked of it.

*Collaboration, 24 December 2026.* The human author chose the experiment and directed the magazine-style revision. Perplexity wrote this article, aligned the instructions with the companion sources, and checked the divider table against the design. LLM identifier: `GPT-6.2 Sol` (author-supplied; not independently verified). Token telemetry is unavailable. [Detailed collaboration log](ARTICLE_DESIGN.md#8-ai-collaboration-and-token-attribution-log)

## A conversation with one participant

Before we ask the Spectrum to say anything, let’s find out whether the Pi can hear at all. The Spectrum can stay switched off. Join the USB adapter’s transmit and receive pins and the message takes the shortest trip it’ll make all afternoon: out of the adapter and straight back in. If the words don’t come back here, there’s no point blaming a computer we haven’t plugged in yet.

| On the bench | What you need |
|---|---|
| Spectrum | Standalone ZX Spectrum Next KS3 Issue 5, core 3.03.03, no internal Pi Zero accelerator. See the [System/Next distribution notes](https://www.specnext.com/latestdistro/). Issue 5A and older boards or cores are outside this guide. |
| Pi | Raspberry Pi 5 running Raspberry Pi OS or another Debian-based Linux. |
| Between them | Verified 3.3 V USB–UART adapter, mating DB-9 breakout, three wires, and a multimeter. |

> [!WARNING]
> **The Golden Rule of 3.3 V**
>
> Use 3.3 V serial logic only. Do not connect 5 V logic, raw RS-232, adapter VCC, or the joystick port’s +5 V contact. Check the exact adapter’s documentation and verify the actual unit’s TX signal level: a 3.3 V power pin or jumper label isn’t proof. The actual Issue 5 pin orientation and signal levels still need bench sign-off. If you can’t verify them on your setup, stop after adapter-only loopback.

### Try the adapter on its own

With the Next disconnected, plug the adapter into the Pi and identify the new device. Prefer its unique `/dev/serial/by-id/` entry if available; `/dev/ttyUSB0` is just the example below. Unplug the adapter, jumper its TX to its RX, and plug it back in. Set the verified path in both shells. In the first:

```sh
PORT=/dev/ttyUSB0
stty -F "$PORT" 115200 cs8 -cstopb -parenb raw -echo -crtscts -ixon -ixoff
cat "$PORT"
```

In the second:

```sh
PORT=/dev/ttyUSB0
printf '%s' 'HELLO NEXT' > "$PORT"
```

Look for `HELLO NEXT` in the first shell, with no newline. `cat` keeps listening until you press Ctrl-C. If no device appears, unplug and replug the adapter and check which node changes. If the device exists but there’s no echo, check the jumper and make sure both shells use the same path. For `Permission denied`, inspect the node with `ls -l "$PORT"`. If it belongs to `dialout`, ask your administrator to add you to that group, then log out and back in. Run the lab as your normal user.

## Give the Pi someone else to talk to

The jumper was the whole journey in the first experiment. Now we’re going to replace it with two paths: one carrying the Pi’s words to the Spectrum, the other bringing a reply back. TX goes to RX because the pin names describe what each machine does, not where the wire goes. The third wire gives both machines a common ground.

Stop `cat`, unplug the adapter, switch off the Next, and remove the loopback jumper. Confirm the contact numbers and continuity on the actual mating breakout. The mating face and solder side are mirror views. Verify which contacts are ground and +5 V on your board before attaching anything. If you can’t establish the orientation or signal levels, stop here. The [Joystick I/O reference](https://wiki.specnext.com/index.php/Joystick_I/O_Mode_Register) documents the assignment; it isn’t a physical check of your board.

| Left joystick DB-9 contact | Signal at the Next | Connect to |
|---|---|---|
| 7 | TX output | Adapter RX |
| 9 | RX input | Adapter TX |
| 8 | Signal ground | Adapter GND |
| 6 | Active-low CTS | Leave open |
| 5 | +5 V | Leave open |

Leave adapter VCC disconnected too. There’s no joystick RTS output to connect. Once the checks pass, power up, confirm the Pi’s device path again, and restart `stty` and `cat` in the first shell.

### The first exchange

Open the [complete NextBASIC terminal](src/uart_term.bas). It’s a plain-text listing: enter the numbered lines at the NextBASIC prompt as program lines and type `RUN`. Don’t try to load the text as a tokenized BASIC save. Copy down the saved route number printed at startup. If the program reports that UART decode is disabled, stop: it hasn’t changed the route or enabled decode. See the [NextBASIC command reference](https://wiki.specnext.dev/NextBASIC) for the commands used here.

Send `HELLO NEXT` from the second Pi shell again. The same words that came straight back to the Pi in loopback should now show up on the Spectrum instead. Tap `Z` on the Next and look at the Pi’s listening window. One letter is enough: it shows the other wire is doing its job.

If only one direction works, use different messages in each direction and check each crossover leg and the ground. Then check left-port routing, UART1 selection, decode, 8N1, and that flow control is off. If the text arrives garbled, check the baud rate at both ends; if you’ve changed video timing, quit and rerun the terminal to select the matching divider.

### One more byte

So far the Pi has sent the words and stopped. Give it a newline this time:

```sh
printf 'HELLO NEXT\n' > "$PORT"
```

Look for `HELLO NEXT[10]`. The Next hasn’t mistranslated the newline: the terminal is showing you the byte it received rather than acting on it. That little `[10]` is the difference between serial data and what an application decides to put on screen. Send a zero byte and this listing should show `[0]`, not silently treat it as nothing.

Press `!` after your last reply to restore the previous joystick route, then check that the joystick behaves as before. The UART selector, divider, and frame stay changed; decode is untouched. If you interrupt the listing with BASIC Break after setup, use `REG 11,oldroute` while the variable still holds the saved value, or use `REG 11,` followed by the decimal number you copied. Don’t quit in the middle of a transfer: neither draft checks that the last bit has left the wire.

## What the terminal knew that the plug didn’t

> [!NOTE]
> **Serial 101**
>
> In 8N1, a byte travels with a start bit, eight data bits, no parity bit, and one stop bit. A UART sends and receives those timed bits. The joystick connector just gives the signals somewhere to go.

That separation explains why plugging in the wires wasn’t enough. `NextReg 0x0B = 0xA1` routes UART1 to the left socket, while `0x153B` selects UART1 on the CPU side. `NextReg 0x83` bit 4 must also be set for the CPU to reach the UART ports. See the [TBBlue register reference](https://gitlab.com/thesmog358/tbblue/-/blob/master/docs/extra-hw/io-port-system/registers.txt), [UART Control](https://wiki.specnext.dev/UART_Control), and [UART Frame](https://wiki.specnext.dev/UART_Frame).

| Port | Why the terminal uses it |
|---|---|
| `0x153B` | Select UART1 and set the high divider bits. `0x40` alone selects UART1 without changing those bits. |
| `0x143B` | Write the remaining divider bits at setup; pop one byte when reading. |
| `0x163B` | Set `0x18` for 8N1 with hardware flow control off. The programs don’t deliberately flush the queues. |
| `0x133B` | Read bit 0 for receive-ready. Wait for bit 1 to clear before writing a TX byte here; that doesn’t prove the wire is idle. |

The zero-byte experiment is why receive-ready matters. An empty data-port read also returns zero, so you only know you received a zero if you first checked that a byte was waiting. Exactly how much the target core can queue, and how to tell when it has finished transmitting, still need release-specific evidence. The [newer implementation account](https://kliveide.net/en/under-the-hood/emulator-internals/next-uart/) and [legacy port notes](https://github.com/MrKWatkins/ZXSpectrumNextTests/blob/develop/ports.txt) are comparison material, not proof for this core.

## Same conversation, fewer instructions in the way

By now BASIC has done the interesting part: it’s let a joystick port carry a conversation. Assembly is a way to ask what changes when the language interpreter no longer has to work through every poll. The wire and the messages stay the same; the screen and keyboard still take work. There’s no speed claim until both versions have been measured.

Use the [complete assembly terminal](src/uart_term.asm) and build it from the repository root:

```sh
sjasmplus --nologo --msg=war src/uart_term.asm
```

The source is configured to emit `uart_term.bin`, a raw CODE binary, not a `.nex`. Copy it to the Next’s SD card. In normal NextBASIC, with interrupts enabled for keyboard scanning, use:

```basic
CLEAR 32767
LOAD "uart_term.bin" CODE 32768
PRINT USR 32768
```

Try the same exchange. This version prints nonprintable bytes in hex brackets, so newline should appear as `[0A]` and zero as `[00]`. `!` restores the saved route and returns `0`; an immediate return of `1` means decode is disabled. If interrupted after entry saved the route, `PRINT PEEK 32771` displays the saved byte; use it as the value in `REG 11,value`. The selector, frame, and divider stay changed and there is no verified drain.

The receive loop hides a detail worth seeing: both ports end in `3B`, so the code loads the full 16-bit address into `BC`.

```asm
    ld bc,$133b
    in a,(c)
    bit 0,a
    jr z,no_byte
    ld bc,$143b
    in a,(c)       ; A contains the received byte, including $00
no_byte:
```

Short messages tell you whether the conversation works. Bursts ask a different question: can the receiver keep up? If a burst drops bytes, close the interactive reader before opening a separate host capture reader. Send a known 1,024-byte payload, compare it byte for byte with what arrived, and repeat with and without screen rendering once you have suitable capture instrumentation. These drafts have no capture-only mode. A missing byte by itself doesn’t tell you the FIFO size or which terminal is faster.

## A different tempo

> [!TIP]
> **Calculating Custom Baud Rates**
>
> Read `NextReg 0x11 & 7` for the active video timing mode. Divide its master clock by the requested baud and round to the nearest integer. In mode 7, 27,000,000 ÷ 115,200 gives 234, or about 115,384.6 nominal baud. Use the timing mode, not the CPU turbo setting or the connector on the display cable.

Here are the nominal errors for the [documented clocks](https://explorer.specnext.dev/registers). They’re calculations, not wire measurements.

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

Set all three pieces of divider `d`: write `0x50 | ((d >> 14) & 7)` to `0x153B`, then `d & 0x7F` and `0x80 | ((d >> 7) & 0x7F)` to `0x143B`. Don’t change the divider while traffic is in flight. The 31,250 column points toward a different project: MIDI. Matching its rate won’t make this crossover a MIDI electrical interface.

## What’s still on the bench list

This is a review draft. The divider arithmetic was checked, and the source links, quit behavior described by the code, and configured `.bin` output were checked against the drafts. The assembly build, target BASIC load, assembly launch, wiring and voltage checks, bidirectional exchanges, teardown, TX completion, and throughput tests were not run. Public release still needs author-approved prose and code licenses.
