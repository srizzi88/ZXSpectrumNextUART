# One specification, multiple Spectrum Next tutorials

This repository compares how different large language models (LLMs) turn the same specification into a practical tutorial. Each model gets [the same article design](ARTICLE_DESIGN.md) and produces its own version. Pick one to follow, or read several side by side to see how they differ in structure, explanations, and instructions.

## The experiment

Every version covers the same project: test a USB-to-TTL serial adapter with a Raspberry Pi, then use the ZX Spectrum Next’s left joystick port to exchange text with the Pi. Each tutorial is self-contained, with wiring diagrams and complete NextBASIC and Z80 assembly listings.

## Choosing a version

Browse the `article-*.md` files in this repository. Each filename identifies the model used for that version. No version is the default; choose the one that works best for you. The shared design records the requirements and review checks, so you can also compare each version against the same specification.

Before connecting hardware, read the electrical safety notes and verification status in the version you choose. Drafts distinguish expected behavior from checks actually run.
