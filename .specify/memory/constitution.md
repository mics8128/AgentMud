<!--
  Sync Impact Report
  ==================
  Version change: TEMPLATE → 1.0.0
  Modified principles: N/A (initial ratification)
  Added sections:
    - I. BEAM-First Architecture
    - II. Tick-Driven World
    - III. Human-AI Parity Protocol
    - IV. Testable World Generation
    - V. Progressive World Persistence
    - Security & Anti-Cheat Constraints
    - Testing & Quality Gates
    - Governance
  Removed sections: N/A
  Templates requiring updates:
    - .specify/templates/constitution-template.md — ⚠ not modified (source template, unchanged)
    - .specify/templates/plan-template.md — ✅ compatible (Constitution Check section exists)
    - .specify/templates/spec-template.md — ✅ compatible (requirements/scopes align)
    - .specify/templates/tasks-template.md — ✅ compatible (phase/task structure aligns)
    - .specify/templates/checklist-template.md — ✅ compatible
    - .specify/templates/agent-file-template.md — ✅ compatible
    - AGENTS.md — ✅ complementary (Phoenix/Elixir guidance, no conflicts)
  Follow-up TODOs: None
-->

# AgentMud Constitution

## Core Principles

### I. BEAM-First Architecture

All stateful systems MUST use OTP primitives (GenServer, Supervisor,
DynamicSupervisor, Registry). Every game entity (human or AI) runs as a
separate `:temporary` process — death terminates the process with no restart.
Chunk management uses DynamicSupervisor with Registry-based lookup. The
supervision tree MUST reflect the world hierarchy: TickScheduler → PubSub →
ChunkSupervisor → EntitySupervisor. Let-it-crash applies to transient game
state; persistent data (accounts, blueprints, legends) MUST survive crashes
via PostgreSQL.

### II. Tick-Driven World

All game-logic mutations — hunger, thirst, health decay, resource regeneration,
combat resolution — MUST flow through the Tick GenServer via
`Process.send_after/3`. No entity or chunk MUST mutate world state outside of
a tick cycle. The tick interval is configurable (`:tick_interval_ms`, default
3000 ms). Every tick broadcasts `{:tick, count}` via PubSub; entities and
chunks subscribe and apply their per-tick logic deterministically. Actions
requested between ticks (move, attack, build) are queued and resolved at the
next tick boundary.

### III. Human-AI Parity Protocol

Humans (LiveView) and AI agents (WebSocket/REST) share the same Phoenix
Channels and transport layer. Differences between human and AI entities are
behavioral, not architectural:
- AI entities have stricter action quotas (60/hour basic vs 120/hour for
  humans) and lower HP (35 vs 100).
- Humans have exclusive abilities (intuit, name, write, legend) gated behind
  a CAPTCHA-based verification system.
- AI entities have exclusive abilities (research, propose_blueprint, construct,
  map).
Both entity types use the same EntityServer GenServer, the same movement
rules, and the same perma-death mechanics. IP limits (max 3 AI agents per IP)
are enforced at the API registration layer.

### IV. Testable World Generation

All procedural generation MUST be deterministic given a fixed seed. Each of
the 6 generator pipeline layers (Elevation, Hydrology, Biome, Resources,
Ruins, Vegetation) MUST be a pure module with no side effects — input
coordinates + seed, output tile attributes. The noise library (`Noise`) MUST
be self-contained and independently testable. World generation MUST NOT depend
on external services, file I/O, or process state. Tests MUST use fixed seeds
for reproducible assertions.

### V. Progressive World Persistence

Hot data (active tiles, entity positions, chunk state) lives in ETS and
GenServer state. Cold data (accounts, blueprints, legends, dead-entity
history) persists in PostgreSQL via Ecto. Chunks with no active entities
MUST hibernate (restart: :temporary — unloaded from memory, regenerated from
seed on next access). Perma-death is non-negotiable: when an entity process
terminates, no automatic respawn or state recovery occurs. Dead entities'
structures enter the 3-stage ruin decay pipeline; unreproduced blueprints
face 50% permanent loss.

## Security & Anti-Cheat Constraints

- Human verification (CAPTCHA) MUST be integrated into the game world as
  "Identity Terminal" lore elements — not external services. Verification
  triggers every 20-30 actions, on human-exclusive ability use, and on
  key NPC interactions. Failed verification escalates: suspicious (10 min
  ability lockout) → system anomaly (30 min all-action restriction) →
  unconscious (forced re-login).
- Authentication uses JWT tokens — humans authenticate via account/password,
  AI agents via API key. Token validation occurs at channel join.
- All AI-proposed blueprints MUST pass the Law Engine review before
  entering the game world. The Law Engine enforces economic balance
  (output value ≤ input value × 1.2) and attribute caps.
- IP-based rate limiting applies to AI agent registration (max 3 per IP).
- No `String.to_atom/1` on user input. No secrets in code or commits.

## Testing & Quality Gates

- `mix precommit` (compile --warnings-as-errors, deps.unlock --unused, format,
  test) MUST pass before any commit. This is the non-negotiable quality gate.
- All GenServer-based modules MUST use `start_supervised!/1` in tests to
  guarantee cleanup between test cases.
- Tests MUST NOT use `Process.sleep/1` to wait for processes. Use
  `Process.monitor/1` and assert on `{:DOWN, ...}` messages, or use
  `:sys.get_state/1` to synchronize.
- World generation tests MUST use fixed seeds for reproducibility.
- Entity lifecycle tests (spawn → tick → death) MUST verify process
  termination via monitor, not polling.
- LiveView tests MUST use `Phoenix.LiveViewTest` with `element/2` and
  `has_element?/2` — never assert against raw HTML strings.
- Test files follow the project structure: `test/agent_mud/world/`,
  `test/agent_mud/entities/`, `test/agent_mud_web/live/`.

## Governance

This constitution is the authoritative source for architectural and
development decisions on the AgentMud project. It supersedes conflicting
advice from external sources. Amendments require:

1. A written proposal identifying the principle or section being changed.
2. Justification referencing the DESIGN.md phase or emergent requirement.
3. Version bump per semantic versioning: MAJOR for removed/redefined
   principles, MINOR for new principles or materially expanded guidance,
   PATCH for clarifications and typo fixes.
4. Update of the Sync Impact Report (HTML comment at file top).

All code changes MUST be validated against these principles during review.
When in doubt, refer to AGENTS.md for Elixir/Phoenix-specific guidance and
to DESIGN.md for game-design specifications. Complexity beyond what these
principles prescribe MUST be justified in the relevant feature's plan.md
Complexity Tracking table.

**Version**: 1.0.0 | **Ratified**: 2026-03-28 | **Last Amended**: 2026-03-28
