# One specification, multiple Spectrum Next tutorials

This repository compares how different large language models (LLMs) turn the same specification into a practical tutorial. Each model gets [the same article design](ARTICLE_DESIGN.md) and produces its own version. Pick one to follow, or read several side by side to see how they differ in structure, explanations, and instructions.

## The experiment

Every version covers the same project: test a USB-to-TTL serial adapter with a Raspberry Pi, then use the ZX Spectrum Next’s left joystick port to exchange text with the Pi. Each tutorial is self-contained, with wiring diagrams and complete NextBASIC and Z80 assembly listings.

## Choosing a version

Browse the `article-*.md` files in this repository. Each filename identifies the model used for that version. No version is the default; choose the one that works best for you. The shared design records the requirements and review checks, so you can also compare each version against the same specification.

Before connecting hardware, read the electrical safety notes and verification status in the version you choose. Drafts distinguish expected behavior from checks actually run.

## First iteration: version 0.1

In the first iteration, we gave the same article design to six models, all accessed through Perplexity.ai:

- Claude Sonnet 5.5
- GPT 6.2 Sol
- Gemini 4 Neon
- Gemini Helium
- Grok 4.7
- Nemotron 3.5 Super VL

All six produced decent tutorials. Gemini Helium produced Markdown that showed rendering errors on GitHub, while Nemotron 3.5 Super VL did not include all three sidebars requested in the design.

We're tagging this first iteration as version `0.1`. Next, we plan to separate the reusable article-generation instructions from the article-specific content and requirements. That will let us use the same workflow to generate an article on a completely different subject without carrying over the Spectrum Next material.

## Collaboration log

- December 30, 2026 — GTP-6.2 Sol in Perplexity: Updated this README to document the six-model comparison, the author's feedback, the version `0.1` milestone, and the planned separation of article content from generation instructions. No article or design files were changed in this update.
