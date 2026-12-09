# PROJECT Source-of-Truth Compaction Design

**Date:** 2026-09-05

## Objective

Turn `PROJECT.md` back into a compact, durable source of truth while retaining
the useful improvements created by the Product Behavior / UX Flow Audit. The
result must be precise enough for Sol High to prepare bounded implementation
plans and for Luna Max to execute those plans without reconstructing project
history.

## Document Roles

### `PROJECT.md`

Keep only information needed to decide what work is current and what product
behavior is authoritative:

- concise status vocabulary;
- durable product definition and supported scope;
- current architecture/product constraints;
- current milestone and execution workflow;
- one compact row per PBUX finding with severity, status, flow, and durable
  outcome;
- active implementation queue and dependencies;
- manual-verification queue;
- release blockers and links to detailed evidence/plans.

Remove empty template prompts, repeated blank lines, escaped Markdown, stale
line-number narratives, repeated implementation reports, and repeated review
summaries from the active document.

Target: approximately 300-600 lines, with readability and correctness taking
precedence over an arbitrary line limit.

### `docs/audits/PBUX_AUDIT_HISTORY.md`

Preserve the current pre-compaction `PROJECT.md` audit material as immutable
historical evidence. This archive retains original problems, code evidence,
reopen reasons, corrective reports, verification claims, and milestone review
records. Future routine implementation must not append to it; add a new dated
audit record only when historical evidence genuinely changes.

### `docs/superpowers/plans/*.md`

Store executable, just-in-time plans. Create one plan per coherent flow or
high-risk corrective finding, not one plan covering every remaining finding.
Each plan must choose the implementation design, name exact production/test
files and interfaces, specify state/error behavior, require regression tests,
and define the exact stop condition.

## Preserved Improvements

The compact document must preserve improvements over the original template:

- explicit PBUX IDs, flows, severity and status;
- authoritative expected user outcome for every finding;
- distinctions among `OPEN`, `FIXED`, `REOPEN`, `VERIFIED_FIXED`, and
  `NEEDS_MANUAL_VERIFICATION`;
- direct dependencies and high-risk classifications where they affect
  planning order;
- durable review conclusions, especially reopen reasons;
- P0 closure markers and directly relevant regression constraints;
- the manual-verification queue;
- links from each active item to complete historical evidence.

## Status Authority and Reconciliation

The current audit ledger contains status drift. For example, PBUX-015,
PBUX-017 and PBUX-018 remain `OPEN` in the Flow 005 record, while a later
implementation report described only PBUX-012, PBUX-013 and PBUX-019 as
remaining. Compaction must not silently choose one claim.

Rules:

1. Preserve the ledger's latest explicit classification unless current source
   and durable review evidence prove a later state.
2. Mark contradictory items `STATUS_RECONCILIATION_REQUIRED` in the active
   queue rather than treating them as complete.
3. Never convert `FIXED` to `VERIFIED_FIXED` from an implementation report
   alone.
4. Never send `NEEDS_MANUAL_VERIFICATION` to implementation unless the recorded
   manual evidence establishes a concrete defect.
5. Treat source code and fresh targeted verification as implementation truth;
   historical line numbers are navigation hints only.

## Planning and Execution Workflow

1. Sol High selects the next coherent flow from the active queue.
2. Sol reads only its compact PBUX rows, linked audit evidence, current source,
   and directly applicable design/production constraints.
3. Sol resolves cross-finding interactions and writes an executable plan.
4. Luna Max implements 100% of that plan, test-first where a stable regression
   contract exists, and runs only targeted verification.
5. Luna updates the compact status ledger with changed files and fresh evidence;
   detailed implementation narration belongs in the plan/result, not repeated
   prose in `PROJECT.md`.
6. Normal-risk tasks may stop after Luna's required verification. High-risk or
   repeatedly reopened work remains `FIXED` until an explicitly requested
   focused review classifies it `VERIFIED_FIXED`.

## Planning Order

Start with PBUX-FLOW-005 because it contains a reopened data-integrity defect
and several findings that modify the same download lifecycle. Before writing
its implementation tasks, reconcile every Flow 005 status against current
source and the latest evidence. Plan the remaining confirmed work together
where shared state-machine decisions require it, while keeping each finding an
independently testable task.

Later flows are planned just in time in numerical order unless a security,
data-loss, dependency, or release blocker requires reprioritization.

## Verification of the Documentation Change

- Confirm all 80 PBUX IDs exist exactly once in the compact ledger.
- Confirm every latest status and reopen/manual-verification classification is
  preserved or explicitly marked for reconciliation.
- Confirm the historical archive contains the full pre-compaction audit.
- Confirm all active findings link to durable evidence.
- Check Markdown headings/tables and run `git diff --check`.
- Do not run Flutter tests for documentation-only compaction.

## Non-Goals

- No production-code modification.
- No implementation of any PBUX finding during compaction or planning.
- No broad re-audit of completed findings.
- No deletion of historical evidence.
- No single long-lived plan for all remaining P1/P2 work.
