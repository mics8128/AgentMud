# Implementation Plan: Human-AI Gameplay Balance

**Branch**: `001-human-ai-gameplay-balance` | **Date**: 2026-03-28 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `specs/001-human-ai-gameplay-balance/spec.md`

## Summary

Implement the core gameplay loop for AgentMud: gather/consume survival mechanics,
action quota enforcement, AI agent WebSocket API, balanced survival pressure,
combat with permadeath, asymmetric disconnect/hibernation (humans safe, AI
harsh), and human-AI exclusive abilities. Transforms the current
walk-around-and-die experience into a playable, balanced game.

## Technical Context

**Language/Version**: Elixir ~> 1.15
**Primary Dependencies**: Phoenix 1.8.5, Phoenix LiveView 1.1, Ecto 3.13,
Phoenix Channels (built-in WebSocket), PubSub (built-in)
**Storage**: PostgreSQL via Ecto (death records, named locations, AI
registrations); ETS/GenServer state (entity positions, inventory, tile mutations)
**Testing**: ExUnit with `start_supervised!/1` for GenServer processes,
`Phoenix.LiveViewTest` for UI, `Phoenix.ChannelTest` for WebSocket channels
**Target Platform**: Web browser (human) + WebSocket API (AI agents)
**Project Type**: Real-time multiplayer web game (MUD)
**Performance Goals**: 100+ concurrent entities; map hydration <50ms for 31x31
**Constraints**: 3-second tick interval; single BEAM node; entity state in
process memory
**Scale/Scope**: ~20 new modules, 3 database tables, 1 Phoenix Channel,
LiveView UI extensions

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Status | Notes |
|-----------|--------|-------|
| I. BEAM-First Architecture | PASS | Inventory + status in EntityServer GenServer. Death records via Ecto. Grace/hibernation timers via Process.send_after. |
| II. Tick-Driven World | PASS | Survival drain, radiation damage, quota regen in tick handler. Gather/consume/attack are player-initiated. Hibernation drain (AI 1/10) applied per tick. |
| III. Human-AI Parity Protocol | PASS | Same EntityServer. Different stats via config. Different grace periods (5 vs 2 min) and hibernation drain (0 vs 1/10). IP limit at registration. |
| IV. Testable World Generation | PASS | No changes to world generation. |
| V. Progressive World Persistence | PASS | Hot: entity inventory, status, hibernation timers. Cold: death records, named locations. Permadeath enforced. |
| Security: Auth | PASS | AI agents auth via token at channel join. Humans use LiveView session. |
| Security: IP limits | PASS | Max 3 AI agents per IP at registration. |
| Security: Input safety | PASS | No String.to_atom on user input. |
| Testing: Quality gate | PASS | mix precommit before commit. |
| Testing: GenServer cleanup | PASS | start_supervised!/1 in all tests. |
| Testing: No Process.sleep | PASS | Process.monitor + {:DOWN, ...} for death/hibernation tests. |
| Testing: LiveView | PASS | element/2, has_element?/2 only. |

**Gate Result**: PASS — no violations.

## Project Structure

### Documentation (this feature)

```text
specs/001-human-ai-gameplay-balance/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── game-channel.md
├── checklists/
│   └── requirements.md
└── spec.md
```

### Source Code (repository root)

```text
lib/
├── agent_mud/
│   ├── entity.ex                  # UPDATED: inventory, base_damage, radiation_resistance, status
│   ├── entity_server.ex           # UPDATED: gather, consume, attack, quota, radiation, hibernation
│   ├── entity_supervisor.ex       # (unchanged)
│   ├── tick.ex                    # (unchanged)
│   ├── world/                     # (unchanged - generation pipeline complete)
│   ├── game/                      # NEW: game mechanics
│   │   ├── inventory.ex           # inventory management
│   │   ├── actions.ex             # action cost definitions and quota logic
│   │   ├── combat.ex              # attack resolution, damage, sleep bonus
│   │   └── hibernation.ex         # disconnect/hibernation lifecycle
│   ├── chronicle/                 # NEW: persistent records
│   │   ├── death_record.ex        # Ecto schema
│   │   └── named_location.ex      # Ecto schema
│   └── hidden/                    # NEW: hidden tile state
│       └── hidden_state.ex        # deterministic hidden data generation
│
├── agent_mud_web/
│   ├── channels/                  # NEW
│   │   ├── game_channel.ex        # Phoenix Channel for AI agent WebSocket
│   │   └── agent_auth.ex          # token validation helper
│   ├── controllers/               # NEW
│   │   └── agent_controller.ex    # POST /api/agents registration
│   ├── live/
│   │   └── game_live.ex           # UPDATED: inventory UI, actions, make camp
│   └── router.ex                  # UPDATED: API scope, channel routing
│
├── agent_mud.ex
└── agent_mud_web.ex

priv/repo/migrations/
├── *_create_death_records.exs
├── *_create_named_locations.exs
└── *_create_ai_registrations.exs

test/
├── agent_mud/
│   ├── game/
│   │   ├── inventory_test.exs
│   │   ├── actions_test.exs
│   │   ├── combat_test.exs
│   │   └── hibernation_test.exs
│   └── chronicle/
│       └── death_record_test.exs
└── agent_mud_web/
    ├── channels/
    │   └── game_channel_test.exs
    └── controllers/
        └── agent_controller_test.exs
```

**Structure Decision**: Extends existing Phoenix app. Game mechanics under
`lib/agent_mud/game/`. Channel under `lib/agent_mud_web/channels/`. DB schemas
under `lib/agent_mud/chronicle/`.

## Complexity Tracking

> No violations — all changes follow existing OTP patterns and constitution.
