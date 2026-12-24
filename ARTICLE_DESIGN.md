# ARTICLE_DESIGN.md — ZX Spectrum Next UART tutorial

## 0. Build contract: edit the design, regenerate the outputs

This file is the tutorial’s Makefile in spirit: it declares the inputs, design rules, dependencies, and acceptance checks. It is not itself an executable build or a promise of byte-for-byte identical prose. `article-<LLM identifier>.md` is a generated publication artifact, not a second source of truth.

1. Start here for every correction or design change, even if it is first noticed in `article-<LLM identifier>.md`. Record the correction in the relevant requirement, reference row, or acceptance check. Add or update evidence when the change makes a factual claim.
2. Follow the dependency graph in §7. Revise any affected upstream design or evidence, then regenerate the affected outputs from this file and the current evidence. Do not patch the final article independently. Check both embedded listings and their instructions for drift.
3. Review the generated diff, run the affected checks in §6, and record the results and any stale downstream work. Preserve human-approved wording where it still satisfies the design; regeneration need not rewrite unchanged sections for style.
4. Commit the design change, regenerated outputs, and verification record together when they are ready. If only the design is ready, explicitly mark downstream outputs stale. Never silently treat a stale artifact as current.

A reviewer should be able to trace every safety-sensitive instruction from the generated guide to a requirement and evidence record here. Prefer release-specific RTL, schematics, and recorded observations over older notes or prior model agreement. Do not silently promote a hypothesis to a fact; report conflicts and mark checks not run. Log contributions in §8. Model identifiers and token counts must be labeled honestly when exact telemetry is unavailable.

## 1. Scope and repository outputs

- Working title: *Talking to the Outside World: Exploring Serial Communication on the ZX Spectrum Next*.
- Supported path: standalone ZX Spectrum Next KS3 Issue 5, core 3.03.03, no internal Pi Zero accelerator, UART1 through the left joystick connector, verified 3.3 V USB–UART adapter, Raspberry Pi 5 running Raspberry Pi OS or another Debian-based Linux. Issue 5A and older boards/cores are separate compatibility rows, not implied support.
- `article-<LLM identifier>.md`: magazine-style article. Start with first contact; save the full register and timing treatment for later.
- Before generating an article, check what model identifier the runtime actually exposes. Propose that identifier to the user and ask them to confirm it. If the identifier is not available, say so and ask the user to supply one; if the user corrects the proposed identifier, use their replacement. Do not guess a model version or treat the assistant brand as a verified model identifier.
- Use the exact confirmed or user-supplied filename-safe identifier in `article-<LLM identifier>.md`, without literal angle brackets or quotation marks. If it contains path separators or other unsafe filename characters, ask for a filename-safe form rather than silently changing it. Attribute the identifier honestly in the colophon and collaboration log.
- `README.md` is the GitHub repository landing page: describe the project, link to available article variants and the design, and summarize verification status. It is not the article and is not overwritten by an article build.
- The model-specific Markdown article is the only generated deliverable of an article build. Include both complete terminal listings and the verification status in it. Check the divider arithmetic against the machine-readable design table without shipping a test script. Do not generate separate sources, binaries, archives, or test reports for delivery. Readers may save the inline assembly listing locally to build it. Include author-approved licensing information in the article before release.

## 2. Editorial and attribution rules

### Citation policy for generated `article-<LLM identifier>.md` (required)

Treat `ARTICLE_DESIGN.md` as internal build instructions, not as a source to cite in the article. Do not output inline citations, footnotes, source labels, section pointers, or tool-generated citation markers that refer to this file (including aliases, attachment IDs, and links to its sections). Apply this rule throughout the published Markdown, including tables, callouts, captions, and reference lists.

The sole exception is one plain repository-relative link in the collaboration colophon, such as `[Detailed collaboration log](ARTICLE_DESIGN.md#8-ai-collaboration-and-token-attribution-log)`. This is a provenance link, not evidence for a technical claim. When a claim needs a citation, use a numbered marker pointing to the applicable entry in the bottom-of-page External references section. Keep unresolved claims omitted or explicitly qualified according to the existing evidence rules; removing an internal citation does not verify a claim.

Keep a prominent, short collaboration colophon in the article. Credit the human author for project direction, editorial decisions, and hardware verification actually performed; credit AI assistants for drafting, technical synthesis, and audits actually performed. Link here for the detailed log. For each contribution record date, stage/deliverable, assistant/model identifier as exposed, estimated input and output tokens (or explicitly unavailable telemetry), and the human/AI split. Preserve older entries as historical records, not current validation.

## 3. Reader experience

Write the whole tutorial as a retro-maker magazine feature, not a checklist with a magazine lead. Open with a familiar object and an unexpected experiment: a joystick port that normally hears a fire button can carry a sentence. Make the reader curious before asking them to type anything. Save `HELLO NEXT` and `Z` for the working exchange; don't open with a test script or tell the reader how surprised to be.

Carry that voice through the build. Before each procedure, explain what it will reveal and why it's worth doing now. Let results raise the next question. Use checkpoints to confirm expected behavior, not as the narrative voice, and never describe an untested result as a bench observation. Keep the collaboration colophon visible without interrupting the opening.

Make practical details easy to scan: keep exact commands in code blocks, wiring in a labeled DB-9 table or diagram beside the connection step, and success checks and likely fixes next to the relevant experiment. Use a compact equipment box for the exact board and core. Put the 3.3 V warning before any wiring. Readers must be able to reach the first exchange without reading register tables, calculating a divider, or studying assembly. Retain the three GitHub alert sidebars: *Serial 101* (`NOTE`), *The Golden Rule of 3.3 V* (`WARNING`), and *Calculating Custom Baud Rates* (`TIP`).

### Bench presentation and sourcing requirements

- Specify an FTDI USB-to-TTL serial adapter with selectable 3.3 V logic. Select 3.3 V and verify TX on the actual unit before attaching the Next; a selector that changes only the power output is not enough. Leave adapter VCC disconnected.
- Put the whole-project equipment list before the first experiment. At loopback explicitly say only the Pi and FTDI adapter are in use; the Next stays off and disconnected.
- Print the complete numbered BASIC listing at the BASIC run step and the complete Z80 listing in the optional assembly section. Neither requires a source download.
- Put all clickable external sources in a numbered **External references** section at the bottom. Use numbered internal anchor links beside the claims they support. This replaces any instruction to link directly to external sources in the running text; the ban on citing this design and its sole collaboration-link exception remain unchanged.
- After the 3.3 V warning, show two ASCII diagrams beside their respective procedures. Both start with `Raspberry Pi --USB-- [FTDI adapter]`. The first shows the adapter TX-to-RX jumper and the disconnected Next. In the second, continue rightward to the Next left DB-9: adapter TX to Next RX (pin 9), adapter RX from Next TX (pin 7), and GND to GND (pin 8). Mark adapter VCC, Next +5 V (pin 5), and CTS (pin 6) not connected. Retain the orientation, voltage, and continuity checks beside the diagram.
- When the BASIC terminal first runs, mention that it reads the active video timing to match the Pi at 115,200. Return to this in a later section titled “Why does video timing affect serial?” Connect a worked divider example to garbled text after changing timing and explain why rerunning the terminal helps. Keep the full table and the MIDI aside as optional reference material.

## 4. Technical reference and evidence status

### A. Routing and electrical requirements

`NextReg 0x0B`: bit 7 enables I/O mode; bit 6 and bits 3:1 are reserved (write zero); bits 5:4 select bit-bang (`00`), clock (`01`), UART left (`10`), or UART right (`11`). In UART mode bit 0 selects UART0/ESP (`0`) or UART1/Pi (`1`). Documented soft-reset value: `0x01`. Route only one UART to one joystick port at a time. Use `0xA1` in the lab; `0xB1` is the documented right-port variant. `0xA0` and `0xB0` select UART0 and are reference values only. Do not tell readers to assert `NextReg 0x02` bit 7 as routine lab setup. Do not make claims about ESP contention, native pin behavior, or reset requirements without evidence for the target configuration.

| Joystick pin | Signal relative to Next | Three-wire lab |
|---|---|---|
| 7 | TX output | To adapter RX |
| 9 | RX input | From adapter TX |
| 8 | Signal ground | To adapter GND |
| 6 | Active-low CTS input; relevant with hardware flow control | Unconnected |
| 5 | +5 V power | Unconnected |

No joystick RTS/RTR output. Leave adapter VCC disconnected too. Treat Next inputs as 3.3 V only: no 5 V logic, no raw RS-232. Select an exact adapter with documented 3.3 V signal levels and check the actual unit before wiring. A jumper label or a 3.3 V power pin alone is not proof of signal levels. Verify the physical pin numbering and breakout continuity before connecting power. Show both socket and mating breakout views if needed, explicitly labeled mating face or solder side. The release gate includes checking pin 5, pin 8, and orientation on the actual board. Do not assert the KS3 mux part number without revision-specific evidence.

The routing reference describes keyboard-emulated joystick modes as suppressed during I/O mode while Kempston readings remain available. Treat the roughly 64-scan-line recovery delay as a documented detail to confirm against the target; do not make a precise timing promise in the quick start.

### B. Port selection, frame, and program lifecycle

- `NextReg 0x83` bit 4 must be set for internal decode of `0x133B`–`0x163B`. Reset behavior is configurable; test the actual bit. If disabled, report a clear error or deliberately enable it with a read–modify–write and restore it on exit.
- `0x153B` bit 6 selects the CPU-facing UART and must match the one routed by `0x0B`. Bit 4 gates updates to divider bits 16:14, stored in bits 2:0. `0x40` selects UART1 without changing its upper divider bits; it is not complete initialization.
- `0x143B` reads pop RX bytes; an empty read returns zero. Check `0x133B` bit 0 before reading so received `0x00` is not mistaken for no data. Writes set divider bits 6:0 when bit 7 is clear and bits 13:7 when bit 7 is set.
- Set all three divider chunks, even when the upper chunk is zero. For UART1, write `0x50 | ((divider >> 14) & 7)` to `0x153B`, then `divider & 0x7F` and `0x80 | ((divider >> 7) & 0x7F)` to `0x143B`. Use the master clock associated with the active video timing. Do not rely on the power-on baud after previous software has run.
- `0x163B` is the selected UART’s frame register. Hard-reset value `0x18` is 8N1. Bit 7 clears the FIFO/state and **holds** TX/RX in reset until cleared; bit 6 requests break once TX is idle; bit 5 enables hardware flow control. Bits 4:3 select 5–8 data bits (`00`–`11`); bit 2 enables parity, bit 1 selects even (`0`) or odd (`1`), bit 0 selects one (`0`) or two (`1`) stop bits. Explicitly write `0x18` for the lab. If intentionally discarding queued data, write `0x98` then `0x18` and explain the loss; do not silently flush on startup or exit.
- Both programs save the original route before setup, establish the lab frame/divider and UART, and restore the original route on normal quit. Record which other settings are restored or left changed, including the UART selector and frame/divider. Do not claim that restoring `0x0B` restores everything. Document BASIC Break or abnormal exit and supply a recovery procedure that uses the saved route when available. Resolve an orderly TX-drain check on the target before promising lossless shutdown.

### C. TX/status semantics: release blocker

`0x133B` reads UART status and accepts TX writes. Use the common conservative rule: wait until bit 1 is clear before offering a byte; use bit 0 for receive-ready. Do not describe bit 1 as wire idle. Legacy notes and newer implementation notes disagree about buffering and status. The newer account describes a 64-byte TX FIFO, 512-byte RX FIFO plus one waiting byte, bit 1 TX-full, bit 2 overflow (read-to-clear), and bit 4 fully idle. These are **target-core candidates**, not established KS3 3.03.03 facts. Obtain release-specific RTL evidence or bench observations of TX acceptance, TX completion, and RX capacity/status. Until then omit unverified bit meanings and FIFO numbers from reader-facing instructions and do not implement a purported drain using bit 1. If bit 4 is verified, use it for orderly quit and before reconfiguring an active link. A timeout/recovery path must not be presented as a guarantee of delivery.

### D. Master clock and nominal divider errors

Use `NextReg 0x11 & 7`, not CPU speed. Calculate nearest integer divider from master clock divided by requested baud; actual nominal baud is master clock divided by divider. Modes 0 and 1 are noted as HDMI-compatible VGA timings; mode 7 is HDMI timing. Do not infer the effective clock from cable type alone. Percentage errors below are absolute and nominal, not measurements.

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

### E. Linux lab sequence

Confirm the USB adapter’s device node (`/dev/ttyUSB0` here is an example; prefer an unambiguous `/dev/serial/by-id/` entry if available). Explain device permissions and the Debian `dialout` group as a troubleshooting branch; do not require running the lab as root. Test adapter-only loopback before connecting the Next. Disconnect the loopback jumper before making the crossover. In two shells use the same verified node:

```sh
stty -F /dev/ttyUSB0 115200 cs8 -cstopb -parenb raw -echo -crtscts -ixon -ixoff
cat /dev/ttyUSB0
```

```sh
printf '%s' 'HELLO NEXT' > /dev/ttyUSB0
```

Expect the exact payload without an appended newline. Explain that `cat` blocks while waiting for bytes and can be stopped with Ctrl-C. Close the interactive reader before running a separate capture test. Verify both directions; if only one works, check the crossover and ground, then route/selector alignment, decode enable, frame, flow control, and clock/divider.

### F. Evidence ledger

| Claim family | Status | Evidence / next action |
|---|---|---|
| Routing, decode, frame/control layout | Documentation corroborated; no target bench result | [TBBlue register reference](https://gitlab.com/thesmog358/tbblue/-/blob/master/docs/extra-hw/io-port-system/registers.txt), [Joystick I/O](https://wiki.specnext.com/index.php/Joystick_I/O_Mode_Register), [UART Frame](https://wiki.specnext.dev/UART_Frame), [UART Control](https://wiki.specnext.dev/UART_Control). Pin revisions or commit references when preparing the release. |
| Status and FIFO behavior | Target-core semantics open | [Newer implementation account](https://kliveide.net/en/under-the-hood/emulator-internals/next-uart/) and [legacy ports notes](https://github.com/MrKWatkins/ZXSpectrumNextTests/blob/develop/ports.txt) are comparison evidence, not release-specific proof. Record RTL version or bench trace. |
| Clock and divider table | Documentation and arithmetic checked; wire timing not measured | [Spectrum Next Explorer](https://explorer.specnext.dev/registers). Audit reproduced all 16 divisors and displayed errors from the listed inputs. Maximum nominal errors: 0.1603% and 0.0313%, respectively. |
| KS3 board/electrical details | Board target documented; adapter and physical checks open | [System/Next distribution](https://www.specnext.com/latestdistro/) identifies Issue 5 and core 3.03.03. The [schematic index](https://wiki.specnext.dev/Circuit_Diagrams) lists KS1/KS2 schematics; do not substitute these for a KS3 schematic. Record exact adapter, board revision, connector orientation, and voltage measurements. |

## 5. Generated article blueprint

1. Title, magazine lead, and visible byline/AI colophon. Start with the familiar joystick socket and the experiment, not commands or expected output. Include the single collaboration-log link allowed by §2; do not cite this design as a source.
2. Make the adapter talk to itself first: explain why proving loopback before connecting the Spectrum saves a troubleshooting step. Give the scope, equipment, 3.3 V warning, and adapter-only loopback with a visible success check.
3. Give the adapter a second machine to talk to. Place the labeled DB-9 crossover and the full numbered BASIC listing where readers need them. Give exact loading and running instructions. Send `HELLO NEXT` and get `Z` back as a two-way checkpoint. Put recovery, the quit key, and what it restores next to the run instructions.
4. Change one thing: send the same message with a trailing newline and compare the display. Use the extra byte to explain what the UART receives versus what the terminal renders. Then explain 8N1, routing versus UART selection, receive-ready/TX acceptance, and the empty-read distinction. Keep register maps and deeper FIFO caveats out of the first-exchange path.
5. Put troubleshooting near its symptoms: no device, no loopback, one-way link, garbled text, or dropped burst data. Give a check and an expected result for each. Keep extended burst diagnostics in the optional material.
6. Offer assembly as another way to run the same experiment. Print the complete assembly source and tell readers to save it locally as `uart_term.asm` before building. Include the exact assembler invocation, actual artifact, matching load and launch instructions, quit control and what it restores, full 16-bit I/O addresses via `BC`, and annotated polling. A `.bin` build must not be described as a `.nex` launch. Explain what work assembly removes; publish speed comparisons only when measured.
7. Finish with divider math: master clock, upper chunk clearing, and examples at 115,200 and 31,250. Preview MIDI as a separate electrical interface, not a TTL crossover with a different baud rate.

## 6. Re-runnable acceptance checks

- **Reference:** Tie each safety- or behavior-sensitive assertion to release-specific evidence or a documented open item. Verify all divider values and rounded errors from §4D; check the largest nominal MIDI error is below 0.1% as a design margin, not as proof of MIDI interoperability.
- **Software:** Enter and run the inline BASIC listing using the published instructions on target NextZXOS; verify listing syntax and actual behavior, not just line numbers. Assemble with `sjasmplus --nologo --msg=war uart_term.asm`; require zero errors/warnings and verify the configured program output through the listing/disassembly (e.g. `ED 91 0B A1` for `NEXTREG $0B,$A1`). Verify launch and quit, RX of `0x00`, stale divider upper bits, prior flow control enabled, and normal teardown. Document any emulator-only evidence separately.
- **Bench:** Record board revision, core, NextZXOS, video mode, CPU speed, exact adapter, and host setup. Verify breakout continuity and signal levels, adapter loopback, bidirectional numbered or otherwise distinguishable payloads for both terminals, and return of normal joystick behavior. Resolve TX accepted versus truly idle and characterize RX capacity/status independently of screen rendering.
- **Throughput:** Send a 1,024-byte known payload and capture it for byte-for-byte comparison; record counts, mismatches and observable overflow for BASIC and assembly. Repeat with capture-only and with screen rendering. Do not require BASIC to fail or assembly to succeed; publish only the measured outcome under stated settings. Repeat runs before making comparative claims.
- **Editorial read-through:** Read the prose without the code blocks, tables, or callouts. Does it still tell a coherent story about the experiment and why each step matters? Then review it as a build guide: can the reader find the exact commands, wiring, source files, and success checks without hunting? Revise if the magazine voice stops after the lead or the prose reads like a test script.
- **Reader path and complete listings:** Can readers reach the first exchange without reading register tables or assembly? Verify both inline programs are complete and the copy, build, and run instructions match. Record BASIC entry/run, assembly build, and both two-way tests separately; mark unrun checks.
- **Publication:** Build/review all affected outputs from the design, check warnings and diagrams, cross-check commands with tested artifacts, and verify licenses, links, colophon, and evidence status. Review the raw `article-<LLM identifier>.md` and rendered preview for citations or internal design references: only the colophon link allowed by §2 may point to this file. Check that technical links go to the underlying references or verification records. Do not label the wiring instructions hardware-verified before the bench check, or the terminal fully runnable before loading it via the published instructions.
- **MIDI, separate installment:** Verify nominal 31,250/8N1 setup across timing modes and measure the actual wire rate. Bench-test a verified MIDI electrical interface separately; test Note On `90 3C 7F` followed by Note Off `80 3C 00`, and check the receiver releases the note. Treat interrupt-driven assembly as future design work rather than an assumed capability of this tutorial.

## 7. Dependency graph and current readiness

Stages are revisitable work products, not one-time phases. Each stage can be reviewed and revised whenever new evidence warrants it. A change invalidates only downstream work that relies on the changed assumption; for example, changing the lab UART invalidates snippets, terminals and bench results, while tightening the lead does not invalidate measured FIFO behavior.

| Stage | Depends on | Current readiness |
|---|---|---|
| Technical reference and lab contract | Target selection, documentation, measurements when needed | Routing/framing documented; divider math checked; core-status and physical gates open. |
| Article generation | Reference and lab contract | Regenerate `article-<LLM identifier>.md` with both complete listings and verification status. Omit or qualify unresolved claims. |
| Software and hardware validation | Draft artifacts, target equipment; unresolved reference questions may be tested earlier | No compilation, target runtime, or bench test was performed in this revision. Feed findings back into §4 and regenerate downstream artifacts. |
| Publication | Reviewed artifacts, passing applicable checks, resolved safety and core gates | Pending. |
| MIDI continuation | Verified UART baseline and its own interface design | Optional, not a UART release dependency. |

## 8. AI collaboration and token attribution log

### Design revision: model-specific article filenames

- **Date:** December 24, 2026.
- **Human direction:** Use a confirmed or author-supplied model identifier in each article filename and reserve `README.md` for the repository overview. The author will rename the previous article to `article-GPT6.2SOL-perplexity.md`; this is an author-supplied filename, not a verified model identity.
- **AI contribution:** Updated the naming and publication rules and drafted the repository overview. No article was regenerated or delivered in this pass. Token telemetry unavailable.

### Design revision: one self-contained article

- **Date:** December 24, 2026.
- **Assistant/model:** Perplexity; GPT-6.2 Sol (author-supplied, not independently verified). Token telemetry unavailable.
- **Human direction:** Eliminate separate generated deliverables and put all code in the article.
- **AI contribution:** Revised the output contract, listing placement, build instructions, and review checks. Historical entries below describe prior passes, not current requirements. Article regeneration is pending.

### Design revision: illustrated bench walkthrough

- **Date:** December 24, 2026.
- **Assistant/model:** Perplexity; GPT-6.2 Sol (author-supplied identifier, not independently verified). Token telemetry unavailable.
- **Human direction:** Approved the six editorial changes and specified that the second diagram must show the Raspberry Pi and USB link on the left.
- **AI contribution:** Recorded the FTDI requirement, equipment sequence, inline BASIC listing, numbered end references, matching ASCII diagrams, and video-timing narrative. Article regeneration and testing remain pending.

### Design revision: magazine voice throughout the UART article

- **Date:** December 24, 2026.
- **Assistant/model:** Perplexity; GPT-6.2 Sol (author-supplied identifier, not independently verified).
- **Input/output token telemetry:** Unavailable.
- **Human direction:** Rejected a command-led introduction and requested the more readable magazine style throughout the article, not only in the opening.
- **AI contribution:** Separated the lead from the test checkpoint, revised the article sequence so each experiment motivates the next, and added a paired editorial and practical read-through. Technical requirements remain unchanged. The article draft has not been regenerated or reviewed against this revision; companion sources are unchanged.

### Design revision: story-first article and companion delivery

- **Date:** December 24, 2026.
- **Assistant/model:** Perplexity; GPT-6.2 Sol (author-supplied identifier, not independently verified).
- **Input/output token telemetry:** Unavailable.
- **Human direction:** Asked for a more engaging, less technical first read and an explicit requirement to deliver the BASIC and assembly sources with the article.
- **AI contribution:** Revised the reader path, placed source links at the relevant checkpoints, and added publication checks for source completeness and consistency. Only the design was revised; article and terminal drafts have not been regenerated or validated against it.

### Design revision: generated article citation policy

- **Date:** December 24, 2026.
- **Assistant/model:** Perplexity; GPT-6.2 Sol.
- **Input/output token telemetry:** Unavailable.
- **Human direction:** Requested that generated article Markdown not cite `ARTICLE_DESIGN.md` and that the revision be credited here.
- **AI contribution:** Added an explicit no-citation rule, preserved a single colophon link for attribution, and aligned the article blueprint and publication checklist with the rule. Only this design artifact was modified; `README.md` has not been regenerated or checked against the new policy.

### Design revision: technical audit integration and regeneration workflow

- **Date:** December 24, 2026.
- **Assistant/model:** Perplexity; GPT-6.2 Sol.
- **Estimated tokens (this revision only):** approximately 10,000 input/context and 5,000 output, including deliverable generation; rough estimates, not telemetry. Earlier audit usage is not included.
- **Human direction:** Approved the technical audit changes, specified the Makefile analogy and design-first regeneration rather than downstream patching, and proposed revisitable dependency stages.
- **AI contribution:** Integrated findings into the reference, editorial sequence and acceptance checks; made unresolved status and electrical evidence publication gates; defined regeneration and invalidation rules; preserved prior credit below. Only this design artifact was regenerated; no companion code or physical results are claimed.

### Historical attribution records

The entries below describe prior work using the original phase terminology. Their verification claims are historical; the current evidence ledger and readiness table govern release decisions.

#### Phase 1: Technical Discovery, Editorial Structuring, Verification Suite & Design Specification
* **Date:** December 24, 2026
* **AI Model & Version:** **Gemini 3 Flash** (Google Gemini web/app conversational model; exact internal build hash not exposed to model runtime).
* **Estimated Token Usage (Phase 1 Cumulative):**
  * **Input / Context Tokens (across 25 conversational turns):** ~25,000 tokens *(estimated)*
  * **Output Tokens Generated:** ~22,500 tokens *(estimated)*
  * **Total Estimated Tokens (Phase 1):** **~47,500 tokens** *(best-faith estimate; exact billing/telemetry counters are not accessible to the model)*
* **Collaboration Breakdown:**
  * **Human Author:** Defined the core hardware experiment (ZX Spectrum Next KS3 Joystick UART $\leftrightarrow$ 3.3V FTDI $\leftrightarrow$ Raspberry Pi 5), established the long-term MIDI project context, set the hobbyist magazine vision, decided on sidebar structure, selected KS3 hardware focus, mandated first-class Z80 assembly inclusion, established the open AI-attribution policy, named the design document `ARTICLE_DESIGN.md`, structured the multi-phase roadmap and LLM handoff preamble, resolved web UI formatting rules, and mandated per-phase unit tests and on-demand verification audits.
  * **AI Assistant (Gemini 3 Flash):** Verified Spectrum Next UART register/port specifications (`NextReg 0x0B`, `NextReg 0x11`, ports `0x133B`–`0x163B`) and 3.3V hardware limits (`74HC157D`), ran Python verification checks on all video clock prescalers and MIDI baud tolerances, drafted initial NextBASIC and Linux CLI test workflows, co-designed the magazine-style article outline, designed the Phase 1–4 unit test suite, and compiled this design specification and checkpoint document.

#### Phase 1 (Revision): Technical Audit, Errata Pass & Updated Specification
* **Date:** December 24, 2026
* **AI Model & Version:** **Google Gemini Helium** *(exact model version and internal build hash are not exposed to the model runtime).*
* **Estimated Token Usage (Audit & Revision Pass):**
  * **Input / Context Tokens (including uploaded `ARTICLE_DESIGN.md` and canonical web/register lookup results):** ~18,000 tokens *(estimated)*
  * **Output Tokens Generated (audit report + updated `ARTICLE_DESIGN.md`):** ~7,500 tokens *(estimated)*
  * **Total Estimated Tokens (Phase 1 Revision):** **~25,500 tokens** *(best-faith estimate; exact billing/telemetry counters are not accessible to the model)*
* **Collaboration Breakdown:**
  * **Human Author:** Requested a full design analysis, fact verification of Section 4, flaw identification, improvement suggestions, and an updated downloadable `ARTICLE_DESIGN.md` incorporating the audit fixes.
  * **AI Assistant (Google Gemini):** Cross-checked Section 4 against official/community ZX Spectrum Next references (`explorer.specnext.dev/registers`, `ZXSpectrumNextTests/ports.txt`, SpecNext Wiki) and re-ran Python prescaler/error assertions; corrected the self-contradicting `NextReg 0x0B` bit layout (`bit 7` enable, `bit 6` reserved `0`, `bits 5:4` mode, `bit 0` UART select, soft-reset `0x01`, ~64 scan-line resume delay); switched the recommended standalone lab default from UART0 to **UART1** (`0xA1` / `0x153B = 0x40`) to prevent ESP Wi-Fi contention (or hold ESP in reset via `NextReg 0x02` bit `7`); documented the full **17-bit prescaler** (`0x153B` bits `2:0`), non-blocking `0` empty reads on `0x143B`, `NextReg 0x83` bit `4`, and Mode `%001` HDMI compatibility; added `CTS_n` 3-wire guidance and `NextReg 0x0B` exit teardown; flagged `74HC157D` part-number, RX FIFO depth, and full `0x163B` bit-table verification for follow-up; updated Test 1A/1B/2A/2B, expanded Test 3C to a **1,024-byte** burst, and added Test 3D.
