# AGENTS.md: spec-standards agent contract

Extends the estate contract to specifications and documentation
(SPEC-CORE); code gates stay owned by engineering-standards. Pointer
files reference this contract and never fork it (OMNI-CORE 11i).

## Where the truth lives

| Concern | File |
|---|---|
| Spec + doc invariants (normative) | `SPEC-CORE.md` |
| Prose register + citation rule | `DOC-STYLE.md` |
| Gate matrix + adoption | `README.md` |
| Registry schema | `SPEC-CORE.md` §7 |
| Seed decisions | `docs/adr/` |
| Gate scripts | `scripts/` |

## Non-negotiables

The em-dash rule is absolute (DOC-STYLE §1, including code blocks);
SPEC-CORE invariant or schema changes need an ADR + version bump +
CHANGELOG; scripts are canonical and CI mirrors them; this repo runs
its own gates at tier S (`make ci`) with no waivers; measured claims
carry the run date and command. Routing: `scripts/doc-triage.py --repo`.
