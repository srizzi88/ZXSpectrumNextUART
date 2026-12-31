# Reusable article-generation workflow

## Inputs and precedence

Use this workflow with exactly one completed article brief. The workflow defines how to generate and review; the brief defines the subject, audience, tone, outline, deliverables, evidence, and article-specific checks. Apply this workflow's defaults only where the brief is silent. Do not borrow content, voice, filenames, or verification status from another brief. If mandatory requirements conflict, or a required input is missing, flag the issue rather than guessing.

## Generate from the brief

1. Read the brief and its referenced materials. Identify the requested output, publication constraints, and unresolved claims. Confirm required metadata before generating; if the brief calls for a model identifier, use a confirmed or author-supplied filename-safe label and distinguish it from verified runtime identity. Never guess a model version.
2. Follow the reader path and editorial profile in the brief. Place prerequisites, warnings, runnable material, and expected results where readers need them when applicable. Distinguish expected behavior, documented behavior, calculations, and actual observations.
3. Cite underlying evidence for published claims. Treat workflow and brief as internal instructions, not factual sources. Allow a brief-specified provenance link if requested; it is not evidence. Use the brief's citation format; otherwise use ordinary links to underlying sources. Omit or explicitly qualify unresolved claims; never present a draft as released if a release gate is open.
4. Generate only requested artifacts. Do not overwrite a repository landing page or produce companion files unless requested. Include the requested byline, licensing and attribution. Credit actual work; label estimated or unavailable telemetry honestly.

## Verify, revise, and release

- Review the prose against the intended audience and reader path. Check output completeness, references, metadata, licensing and rendering as applicable. Run the brief's article-specific checks when inputs and tooling permit; distinguish passed, failed, and not run, and state what each result establishes.
- Treat the brief and supporting evidence as the source of truth. If an issue is found in generated output, record the correction upstream and regenerate affected sections, preserving approved wording where it still fits. Review the diff and check dependent snippets, instructions and results for drift.
- Use this default dependency chain: scope and evidence → draft → validation and review → release. Validation can also inform upstream evidence. Invalidate only work that depends on a changed assumption. Mark affected outputs stale if they are not regenerated. When using version control, keep related design, output and verification changes together.
- Maintain a per-article log when requested: date, stage, human contribution, AI contribution, model label and its provenance, token telemetry status, and verification performed. Historical records do not establish current readiness.
