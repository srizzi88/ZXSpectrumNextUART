# One specification, multiple Spectrum Next tutorials

This repository compares how different large language models (LLMs) turn the same specification into a practical tutorial. Each model gets the same inputs, a reusable [article workflow](ARTICLE_WORKFLOW.md) and the [UART article brief](ARTICLE_BRIEF_UART.md), and produces its own version. Pick one to follow, or read several side by side to see how they differ in structure, explanations, and instructions.

## The experiment

Every version covers the same project: test a USB-to-TTL serial adapter with a Raspberry Pi, then use the ZX Spectrum Next's left joystick port to exchange text with the Pi. Each tutorial is self-contained, with wiring diagrams and complete NextBASIC and Z80 assembly listings.

## How the inputs are organized

- [`ARTICLE_WORKFLOW.md`](ARTICLE_WORKFLOW.md) is the reusable process: how to read a brief, cite evidence, generate only the requested files, review, and release. It contains no Spectrum Next content.
- [`ARTICLE_BRIEF_UART.md`](ARTICLE_BRIEF_UART.md) holds everything specific to the UART article: scope, tone, outline, technical reference, evidence ledger, acceptance checks, and the detailed collaboration log.
- A new subject needs only a new brief. Existing published articles are not changed by this split.

## Choosing a version

Browse the `article-*.md` files in this repository. Each filename identifies the model used for that version. No version is the default; choose the one that works best for you. The brief records the requirements and review checks, so you can also compare each version against the same specification.

Before connecting hardware, read the electrical safety notes and verification status in the version you choose. Drafts distinguish expected behavior from checks actually run.

## Versions and status

### Version 0.1

We gave the same article design to six models, all accessed through Perplexity.ai:

- Claude Sonnet 5.5
- GPT 6.2 Sol
- Gemini 4 Neon
- Gemini Helium
- Grok 4.7
- Nemotron 3.5 Super VL

All six produced decent tutorials. Gemini Helium produced Markdown that showed rendering errors on GitHub, while Nemotron 3.5 Super VL did not include all three sidebars requested in the design.

### Second iteration (in progress)

The reusable instructions are now separated from the article-specific content, as planned after version 0.1. The first article generated from the split inputs is [`article-Sonnet5.5-Perplexity.md`](article-Sonnet5.5-Perplexity.md). The model identifier was supplied by the author and used as given.

That article is a draft. Its status section says that nothing has been run: the BASIC terminal has not been entered, the Z80 listing has not been assembled, and the wiring has not been checked on a physical board. The TX-completion and FIFO behavior of core 3.03.03 is still an open question, and its licence text is a placeholder until the author supplies it.

## Collaboration log

- December 30, 2026, GPT-6.2 Sol in Perplexity: Updated this README to document the six-model comparison, the author's feedback, the version `0.1` milestone, and the planned separation of article content from generation instructions. No article or design files were changed in this update.
- December 30, 2026, Sonnet5.5-Perplexity (author-supplied identifier, used as given): Generated `article-Sonnet5.5-Perplexity.md` from the workflow and UART brief, then updated this README to describe the split inputs and the new article. Token telemetry unavailable. No compilation, Next runtime test, or bench test was performed.
