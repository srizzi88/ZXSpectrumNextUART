# Article brief: [working title]

Use with `ARTICLE_WORKFLOW.md`. Fill in the bracketed fields for each story. The magazine house style below is inherited, not a menu to rewrite for each subject. Apply hands-on conventions where relevant; do not invent a bench experiment for a feature that does not need one.

## 1. Magazine house style

### Voice and opening

- Write the whole piece as a retro-maker magazine feature, not a checklist with a magazine lead. Keep that voice through the build, troubleshooting, and deeper explanation.
- Open with a familiar object, behavior, or experience and an unexpected experiment: what can this thing do that readers might not expect? Make the reader curious before asking them to type or build anything. Don't lead with a test script, exact commands, payloads, or expected output. Let the experiment deliver the surprise instead of telling readers how surprised to be.
- Before each procedure, explain what it will reveal and why it's worth doing now. Let results raise the next question. Use checkpoints to confirm expected behavior, not as the narrative voice. Never write an untested result as a bench observation.
- Keep the byline and short collaboration colophon visible without interrupting the opening.

### Reader journey

1. Start with the hook and a concrete promise. Give scope, prerequisites, and a compact whole-project equipment box before the first experiment. Specify versions and compatibility where they matter. Say what is and isn't in use at each stage if readers might reasonably assume otherwise.
2. Start with the smallest meaningful experiment. If a standalone check can isolate a component or assumption before the full build, explain why it saves troubleshooting and give it a visible success check.
3. Get to the first real result without making readers wade through internals, calculations, advanced code, or reference tables. Put exact setup, load/run, quit, recovery, and restoration instructions at the point of use, as applicable.
4. Change one thing and compare. Use a small, controlled variation to show the difference between what the underlying system does and what the reader sees. Introduce the concepts that explain the result after the reader has something concrete to explain.
5. Put troubleshooting next to the symptom or experiment, not only in a catchall appendix. Give a concrete check and expected result for each likely failure; leave extended diagnostics for optional reading.
6. If there is a second implementation, present it as another way to run the same experiment. Explain what work it removes or changes; do not claim a performance advantage without measurements under stated conditions.
7. Finish with optional depth tied to something the reader noticed. Use a worked example to explain a practical symptom or a decision. Move full tables and specialist asides out of the first-result path. Distinguish a future installment from functionality already demonstrated.

### Bench presentation and recurring sidebars

- Put exact commands in code blocks. Put labeled diagrams, wiring or setup tables, orientation cues, and relevant checks beside the procedure they serve. Place safety warnings before the action they govern, not after the diagram or procedure.
- Put complete runnable listings inline where readers use them. Do not require a separate download for a listing featured in the article. Provide a save-as filename, exact build command, actual artifact, and matching load/run/quit steps when applicable. Distinguish the artifact actually produced from a different format or launch method.
- For a hands-on feature, use three short sidebars as recurring magazine elements. Give each a topic-specific title and place it beside the relevant passage. Render them as GitHub alert blocks, not as a three-column layout:
  - `NOTE`: a compact primer on a concept the reader is about to meet.
  - `WARNING`: the crucial precaution or constraint, before the point of risk. Do not invent a hazard just to fill a slot; record any deliberate departure in the brief.
  - `TIP`: an optional worked calculation, technique, or deeper insight that rewards a curious reader without blocking the main path.

### Sources and collaboration

- Put clickable external sources in a numbered **External references** section at the end. Use numbered internal anchor links beside claims they support, not direct external links in the running text.
- Do not cite the brief or workflow as evidence, including in tables, alerts, captions, and references. No attachment IDs, tool citation markers, internal section pointers, or source labels for either input. The one exception is a plain repository-relative link from the collaboration colophon to the per-article collaboration log, for provenance only.
- Prefer primary, version-specific sources and recorded observations. Distinguish documented, calculated, expected, and observed results. Omit or explicitly qualify unresolved claims; removing an internal citation does not verify a claim.
- In the colophon credit human direction, editorial decisions, and verification actually performed, and AI drafting, technical synthesis, or audits actually performed. In the linked log record date, stage/deliverable, assistant/model identifier and provenance, human/AI split, and input/output tokens as estimates or explicitly unavailable. Historical entries are not current validation.

## 2. Fill in for this article

- Title, subject, angle, audience, and reader takeaway: [ ]
- Opening object or experience and the unexpected experiment: [ ]
- In scope, out of scope, supported setup, equipment, and prerequisites: [ ]
- First meaningful result, smallest preliminary check, and expected signs of success: [ ]
- One-variable follow-up, what it reveals, and likely symptoms and fixes: [ ]
- Sidebar titles, content, and placement (`NOTE` / `WARNING` / `TIP`), or justified departures: [ ]
- Required diagrams, exact commands, complete listings, and matching build/run/quit instructions: [ ]
- Optional deeper sections, worked example, and alternate implementation if any: [ ]
- Byline, licensing, collaboration log path, and deliverable exceptions: [ ]

| Claim or requirement | External evidence or supplied material | Verified, qualified, or open |
|---|---|---|
| [Item] | [Source or observation] | [Status and next action] |

## 3. Output and release checks

- Default to one magazine-style Markdown article. Do not overwrite the repository README or generate separate code, binaries, archives, or test reports unless the brief explicitly asks for them. If naming variants by model, use `article-<LLM identifier>.md` with a confirmed filename-safe identifier; if runtime identity is not exposed, ask for a user-supplied label rather than guessing.
- Editorial pass: read without code, tables, or callouts. Does it still tell a coherent story, and is the magazine voice sustained beyond the opening? Then read it as a build guide: can readers find exact commands, setup, listings, warnings, and success checks without hunting?
- Reader-path pass: can someone get to the first result before the deep dive? Are the three sidebars correctly rendered and placed, or are deviations intentional?
- Technical pass where applicable: trace safety-sensitive instructions to evidence or open items; check calculations against source data; test complete listings using the published instructions; verify actual build output, launch, expected behavior, and cleanup. Record environment and configuration. Separate simulation or emulator results from bench observations; report measured comparisons only under stated, repeatable conditions. Mark checks not run.
- Publication pass: review raw Markdown and rendered preview. Check warnings, diagrams, licensing, references and anchors, the colophon, and evidence status. Do not claim hardware verification or runnability without the corresponding check.

| Article-specific release gate | How to verify | Status / evidence |
|---|---|---|
| [Check] | [Test or review procedure] | [Passed, failed, or not run] |

## 4. Collaboration log

[Date — stage/deliverable — human contribution — AI contribution — model label and provenance — token telemetry — verification performed.]
