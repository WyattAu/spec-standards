# 0006: roadmap documents are projections of the plan ledger

- **Status**: Proposed
- **Date**: 2026-12-21
- **Deciders**: Wyatt Au (agent-drafted; ratification pending)
- **Relates to**: SPEC-CORE §2 (SC-12), §3 (truth table), §5 (lifecycle)

## Context

`docs/ROADMAP.md` appears in SPEC-CORE §3 only as an example truth-table row
("Operations/sprints"). Repos therefore shape roadmaps freely, and a roadmap
often becomes the only home of a plan, a second ledger that drifts from the
real one. The estate already runs a plan-ledger discipline; the roadmap has no
contract at all.

## Decision

Add SC-12 and §12: a roadmap is a projection, never the source of truth. Each
item points at a plan-ledger entry, an issue, or a spec REQ; statuses are the
§5 lifecycle stamps; an item whose source link is dead is deleted, not
annotated. Dated claims are scored only at gates.

## Consequences

- A roadmap can be deleted and rebuilt from its sources.
- Roadmap drift fails review instead of being silently tolerated.
- No new tool is required; a gate can be added later without changing the
  invariant.

## Alternatives

- Declare roadmaps informative and leave them alone. Rejected: the observed
  failure is a roadmap that is the only record of a plan.
- Define a new ROADMAP-CORE canon. Rejected: one concern, and it belongs to
  the documentation contract that already owns document types.
