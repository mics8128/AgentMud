<!--
  Sync Impact Report
  ==================
  Version change: 1.0.0 → 1.1.0
  Modified principles: N/A (none renamed)
  Added sections:
    - VI. Pragmatic Testing
  Removed sections: N/A
  Templates requiring updates:
    - .specify/templates/tasks-template.md — ✅ updated (tests now included by default)
    - .specify/templates/plan-template.md — ✅ compatible (no changes needed)
    - .specify/templates/spec-template.md — ✅ compatible (no changes needed)
    - .specify/templates/checklist-template.md — ✅ compatible
    - .specify/templates/agent-file-template.md — ✅ compatible
    - AGENTS.md — ✅ complementary (Phoenix/Elixir guidance, no conflicts)
  Follow-up TODOs:
    - specs/001-human-ai-gameplay-balance/tasks.md needs test tasks added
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

### VI. Pragmatic Testing

Every feature phase in `tasks.md` MUST include at least one test task that
validates the phase's core behavior. Tests MUST be practical and focused:
- Test key behaviors and happy paths, not exhaustive edge-case coverage.
- No minimum coverage percentage requirement.
- Use `start_supervised!/1` for GenServer tests (guarantees cleanup).
- Use `Process.monitor/1` + `{:DOWN, ...}` for async/lifecycle tests, never
  `Process.sleep/1`.
- LiveView tests use `element/2` and `has_element?/2`, never raw HTML
  assertions.
- Channel tests use `Phoenix.ChannelTest` for WebSocket event validation.
- Pure module tests (Inventory, Actions, world generators) are the
  highest-value tests and SHOULD be written first.
- EntityServer integration tests (gather, consume, tick) validate the
  critical gameplay loop.
- Skip tests for UI polish, styling, or non-critical visual changes.

Rationale: The game's core loop (tick → drain → gather → consume → survive)
MUST work correctly for the game to be playable. Focused testing catches
regressions early without slowing development velocity.

## Security & Anti-Cheat Constraints

- Human verification (CAPTCHA) MUST be integrated into the game world as
  "Identity Terminal" lore elements — not external services. Verification
  triggers every 20-30 actions on human-exclusive ability use, then resets.
- Key NPCs can also trigger verification if suspicious (10 min
  ability lockout) → system anomaly (30 min all-action restriction) →
  unconscious forced re-login).
- Authentication uses JWT tokens — humans authenticate via account/password,
  AI agents via API key. Token validation occurs at channel join.
- All AI-proproposed blueprints MUST pass through Law Engine review before
  entering the game world. The Law Engine enforces economic balance
  (output value ≤ input value × 1.2 multiplier).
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
- Test files follow the project structure:
  `test/agent_mud/[module]_test.exs`,
  `test/agent_mud_web/[module]_test.exs`.

## Governance

- **Ratified**: 2026-03-28
- **Last Amended**: 2026-03-29
- **Version**: 1.1.0
- **Amendment procedure**: Propose change → verify against all existing specs
  files → update constitution → propagate to dependent templates → commit.
- **Versioning**: MAJOR for principle removal/redefinition, MINOR for new
  principle or expanded guidance, PATCH for clarification/typos.
- **Compliance review**: Every `/speckit.plan` run MUST include a Constitution
  Check table verifying all principles. Any violation MUST be justified in
  the Complexity Tracking section.
