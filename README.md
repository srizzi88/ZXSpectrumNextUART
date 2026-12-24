# ZX Spectrum Next UART tutorial

This repository documents a serial experiment between a ZX Spectrum Next and a Raspberry Pi. The tutorial starts with a loopback test on a USB-to-TTL adapter, then shows how to use the Next’s left joystick port for a two-way text exchange. It includes wiring diagrams, complete NextBASIC and Z80 assembly terminal listings, and an explanation of how video timing affects the serial baud rate.

## Start here

- [Read the tutorial](article-GPT6.2SOL-perplexity.md) — the article is self-contained; no separate source downloads are needed.
- [Read the article design](ARTICLE_DESIGN.md) — the editorial and technical requirements, verification checklist, and collaboration log.

## Verification status

The tutorial is a review draft. The article distinguishes expected behavior from checks actually run. Read its electrical safety notes and verification status before connecting hardware.

## Repository layout

`README.md` is this project overview. Tutorial drafts use the naming pattern `article-<LLM identifier>.md`, with the identifier confirmed or supplied by the author. The design document defines how those drafts are generated and reviewed.
