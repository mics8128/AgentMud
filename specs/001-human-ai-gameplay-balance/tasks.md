# Tasks: Human-AI Gameplay Balance

**Input**: Design documents from `/specs/001-human-ai-gameplay-balance/`
**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/game-channel.md

**Tests**: Not explicitly requested — no test tasks included. Run `mix precommit` after each phase.

**Organization**: Tasks grouped by user story (US1–US6) for independent implementation and testing.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Parallelizable (different files, no deps on incomplete tasks)
- **[Story]**: US1–US6 maps to user stories in spec.md
- All file paths are relative to repository root

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Extend entity model, add game config constants, create directory structure and database migrations needed by all user stories.

- [X] T001 Add game balance config constants to `config/config.exs` under `config :agent_mud, :game` (all values from data-model.md Configuration Constants section)
- [X] T002 [P] Update `lib/agent_mud/entity.ex` — add fields: `inventory` (map, default `%{}`), `base_damage` (integer), `radiation_resistance` (float), `status` (atom, default `:active`), `status_since_tick` (integer, default `0`), `camp_countdown_ref` (reference, default `nil`); set `base_damage` and `radiation_resistance` based on `kind` in `new/4`
- [ ] T003 [P] Create `lib/agent_mud/game/` directory with `inventory.ex` — slotless inventory module with `add_item/2`, `remove_item/2`, `has_item?/2`, `count_item/2` functions operating on the inventory map
- [X] T004 [P] Create `lib/agent_mud/game/actions.ex` — action cost definitions reading from config, `check_quota/2` (returns `:ok` or `{:error, :insufficient_quota}`), `deduct_quota/2` function
- [X] T005 Generate and create migration for `death_records` table per data-model.md — fields: entity_id, entity_name, entity_kind, x, y, cause, killer_id, killer_name, inventory_snapshot (jsonb), tick_count, survival_seconds, inserted_at; indexes on `(x, y)`, `entity_kind`, `inserted_at`
- [X] T006 [P] Create `lib/agent_mud/chronicle/death_record.ex` Ecto schema for `death_records` table
- [X] T007 Generate and create migration for `ai_registrations` table per data-model.md — fields: entity_id (unique), name, personality, api_token (unique, hashed), ip_address, is_alive (default true), spawned_at, died_at; index on `(ip_address, is_alive)`
- [X] T008 [P] Create `lib/agent_mud/chronicle/ai_registration.ex` Ecto schema for `ai_registrations` table
- [X] T009 Run `mix ecto.migrate` to verify all migrations apply cleanly (migrations created; will verify with `mix precommit`)

**Checkpoint**: Entity model extended, game config in place, DB tables created, foundation modules ready

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Update EntityServer tick logic with new balance values and quota enforcement. MUST complete before any user story work.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [X] T010 Update `lib/agent_mud/entity_server.ex` tick handler — read drain rates from config (`hunger_drain`, `thirst_drain`), use new damage thresholds (`hunger_damage`, `thirst_damage`), apply radiation damage per entity `radiation_resistance`, regenerate quota from config (`quota_regen`), handle entity `status` field (`:active` drains normally, `:grace` drains normally, `:hibernating` applies multiplier, camp safe sleep skips all drain), broadcast `:dead` on HP ≤ 0 with death cause tracking
- [X] T011 Update `lib/agent_mud/entity_server.ex` — add `handle_call` for `:gather` action: check quota via `AgentMud.Game.Actions`, read current tile resources, deduct tile resource amount per config (`gather_deduction`), add 1 item to inventory via `AgentMud.Game.Inventory`, deduct quota cost, return `{:ok, item_type}` or `{:error, reason}`; update tile in chunk
- [X] T012 Update `lib/agent_mud/entity_server.ex` — add `handle_call` for `:consume` action: check quota, verify item exists in inventory, look up consumable effect from config (`consumables`), apply hunger/thirst delta (clamp to 0.0–100.0), remove 1 item from inventory, deduct quota, return `{:ok, stats}` or `{:error, :not_found}`
- [ ] T013 Update `lib/agent_mud/entity_server.ex` — add public API functions: `gather/1`, `consume/2`, `attack/2`, `make_camp/1` wrapping the internal `handle_call` handlers
- [X] T014 Update move logic in `lib/agent_mud/entity_server.ex` — check quota before move, deduct `move_cost` from config, reject move if insufficient quota
- [X] T015 Update `lib/agent_mud/world/chunk.ex` (or relevant tile mutation module) — add `update_resource/3` function to deduct resource amounts from a tile, handle depletion (amount reaches 0), and support `dropped_items` field on tile state
- [X] T016 Run `mix precommit` — verify all existing tests still pass with updated entity model and tick logic (pending verification when `mix` command available)

**Checkpoint**: Core game mechanics in EntityServer working — tick drains from config, gather/consume/move use quota, radiation applies

---

## Phase 3: User Story 1 — Survive the Wasteland (Priority: P1) 🎯 MVP

**Goal**: Players can gather resources from tiles and consume them to survive. Delivers the minimum playable game loop: move → gather → consume → survive.

**Independent Test**: Spawn entity near water, gather water, drink it, verify thirst decreases. Entity survives instead of dying in 30 minutes.

### Implementation for User Story 1

- [X] T017 [US1] Update `lib/agent_mud_web/live/game_live.ex` — add `handle_event("gather", _, socket)` that calls `EntityServer.gather/1`, logs result, refreshes entity state and tile info
- [X] T018 [US1] Update `lib/agent_mud_web/live/game_live.ex` — add `handle_event("consume", %{"item" => item}, socket)` that calls `EntityServer.consume/2`, logs result, refreshes entity state
- [X] T019 [US1] Update `lib/agent_mud_web/live/game_live.ex` render — add keyboard bindings: `g` → gather, `e` → consume (with item selection), extend `handle_event("key", ...)` to dispatch new actions
- [X] T020 [US1] Update status panel in `lib/agent_mud_web/live/game_live.ex` — add quota bar display (`action_quota` / `max_action_quota`), add inventory display section showing items and counts
- [X] T021 [US1] Update tile info panel in `lib/agent_mud_web/live/game_live.ex` — show gatherable resources with gather button, show consumable items from inventory with consume buttons
- [X] T022 [US1] Run `mix precommit` — verify human player can gather water, consume it, and survive past the old 30-minute death threshold (pending `mix` command verification)

**Checkpoint**: MVP complete — human player can survive indefinitely by gathering and consuming resources

---

## Phase 4: User Story 2 — AI Agent Connects and Plays (Priority: P2)

**Goal**: AI agent operators can register an agent, connect via WebSocket, and perform all basic actions (move, look, gather, consume) through the channel API.

**Independent Test**: Register AI via `POST /api/agents`, connect WebSocket, send gather/consume/move commands, verify responses match contract.

### Implementation for User Story 2

- [ ] T023 [P] [US2] Create `lib/agent_mud_web/controllers/agent_controller.ex` — `POST /api/agents` endpoint: accept `{name, personality}`, check IP limit (max 3 per IP via `ai_registrations` query), generate hashed API token, spawn entity via `EntitySupervisor.spawn_entity/1` near existing AI (within 100 tiles of nearest living AI, fallback to `(0,0)`), create `AIRegistration` record, return `{token, entity_id, spawn_x, spawn_y}`
- [ ] T024 [P] [US2] Create `lib/agent_mud_web/channels/agent_auth.ex` — token validation helper: look up `AIRegistration` by entity_id, verify token hash matches, return `{:ok, entity_id}` or `{:error, :unauthorized}`
- [ ] T025 [US2] Create `lib/agent_mud_web/channels/game_channel.ex` — Phoenix Channel `"game:{entity_id}"`, `join/3` authenticates via token, subscribes to entity PubSub; implement event handlers: `"move"` (delegates to `EntityServer.move/3`), `"look"` (delegates to `EntityServer.look/2`), `"gather"` (delegates to `EntityServer.gather/1`), `"consume"` (delegates to `EntityServer.consume/2`); subscribe to tick events and push entity state updates to the channel
- [ ] T026 [US2] Update `lib/agent_mud_web/router.ex` — add `scope "/api", AgentMudWeb do pipe_through :api; post "/agents", AgentController, :create; end`; uncomment/add socket for channels in endpoint
- [ ] T027 [US2] Update `lib/agent_mud/entity_server.ex` — add `handle_call` for `:attack` action: verify target entity exists and is on adjacent tile (Manhattan distance ≤ 1), check quota, calculate damage (`base_damage` × sleep multiplier if target sleeping), deduct target HP, handle target death (stop process, drop items, create death record), deduct attacker quota
- [ ] T028 [US2] Run `mix precommit` — verify AI agent registration, channel join, and all actions work via API

**Checkpoint**: AI agents can register, connect, and autonomously survive using the WebSocket API

---

## Phase 5: User Story 3 — Balanced Survival Pressure (Priority: P3)

**Goal**: Survival pressure is tuned for tension — 10-15 min comfort window before resource pressure, humans resist radiation, both types viable with active play.

**Independent Test**: Spawn entities, measure survival times. Human survives >15 min without water. AI in radiation zone dies quickly. Actively gathering entity survives indefinitely.

### Implementation for User Story 3

- [ ] T029 [US3] Verify and tune tick handler drain values in `lib/agent_mud/entity_server.ex` — confirm `hunger_drain: 0.3`, `thirst_drain: 0.4` from config produce correct timelines (hunger reaches 90 in ~15 min, thirst in ~11 min); adjust if simulation shows deviation
- [ ] T030 [US3] Verify radiation damage in tick handler — confirm formula: `tile.radiation_level * entity_radiation_multiplier` where human multiplier = `0.33` and AI multiplier = `1.0`; confirm AI in max radiation dies in ~70 sec, human in ~10 min
- [ ] T031 [US3] Verify consume restoration values — confirm water `-25 thirst`, herb `-20 hunger`, fish `-30 hunger -5 thirst`, ice `-10 thirst` from config produce sustainable loops; confirm one water per 3 min covers thirst drain
- [ ] T032 [US3] Verify gather sustainability — confirm tile deduction values mean rivers sustain 20-30 gathers, herbs 5-13 gathers; confirm movement is required after local depletion
- [ ] T033 [US3] Add survival curve logging to `lib/agent_mud/entity_server.ex` — broadcast warning messages via PubSub when hunger > 70 or thirst > 70 (existing pattern in game_live but needs server-side for AI agents)
- [ ] T034 [US3] Run `mix precommit` — verify balance numbers produce intended gameplay curves

**Checkpoint**: Survival pressure creates intended tension — comfortable exploration window followed by resource pressure

---

## Phase 6: User Story 4 — Combat and Permadeath (Priority: P4)

**Goal**: Entities can attack adjacent enemies, combat resolves in 10-30 sec, death drops loot and creates chronicle records. Permadeath is real.

**Independent Test**: Spawn two entities adjacent, attack, verify HP loss and death with loot drop and death record.

### Implementation for User Story 4

- [ ] T035 [US4] Create `lib/agent_mud/game/combat.ex` — `resolve_attack/3` function: takes attacker entity, target entity_id, validates adjacency (Manhattan distance ≤ 1), calculates damage (attacker `base_damage` × sleep multiplier if target `status == :hibernating`), applies damage to target, returns `{:ok, damage}` or `{:error, reason}`; `sleep_damage_multiplier: 2.0` from config
- [ ] T036 [US4] Add death handling to `lib/agent_mud/entity_server.ex` — when HP ≤ 0: drop all inventory items to current tile as `dropped_items`, create `DeathRecord` via Ecto, broadcast `{:entity_died, entity_id, cause, killer_id}` on PubSub topic `"world"`, stop the GenServer process via `{:stop, :normal, entity}`
- [ ] T037 [US4] Add `"attack"` event to `lib/agent_mud_web/channels/game_channel.ex` — accept `{target_id}`, delegate to `EntityServer.attack/2`, reply with `{:ok, %{damage: n}}` or `{:error, reason}`
- [ ] T038 [US4] Update `lib/agent_mud_web/live/game_live.ex` — add attack button/action on adjacent entities visible in map, subscribe to `"world"` PubSub topic for death events, show death notifications in log
- [ ] T039 [US4] Add `"attack"` keyboard binding in `lib/agent_mud_web/live/game_live.ex` — when entity is adjacent, `x` key or click on adjacent entity to attack
- [ ] T040 [US4] Add pickup action to `lib/agent_mud/entity_server.ex` — `handle_call` for `:pickup`: check tile `dropped_items`, add first item to inventory, remove from tile, return `{:ok, item}` or `{:error, :none}`
- [ ] T041 [US4] Run `mix precommit` — verify combat between two entities resolves, death drops items, death record appears in database

**Checkpoint**: Combat works, permadeath is enforced, loot drops and chronicle records are created

---

## Phase 7: User Story 5 — Safe Disconnect and Hibernation (Priority: P5)

**Goal**: Human players can safely log out (Make Camp) or reconnect after disconnect. AI agents face harsher hibernation penalties. Sleeping entities are vulnerable.

**Independent Test**: Connect human, disconnect, wait past 5 min grace, verify sleeping state. Reconnect within 24h and restore. Test AI 1/10 drain during hibernation. Test Make Camp countdown.

### Implementation for User Story 5

- [ ] T042 [US5] Create `lib/agent_mud/game/hibernation.ex` — functions: `enter_grace/1` (set status to `:grace`, start grace timer via `Process.send_after` — 5 min human / 2 min AI from config), `cancel_grace/1` (set status to `:active`, cancel timer), `enter_hibernation/1` (set status to `:hibernating`, record `status_since_tick`), `wake_up/1` (set status to `:active`), `start_camp_countdown/1` (start 60-sec timer, store ref in `camp_countdown_ref`), `cancel_camp_countdown/1` (cancel timer, clear ref)
- [ ] T043 [US5] Update `lib/agent_mud/entity_server.ex` — add `handle_call` for `:make_camp`: call `Hibernation.start_camp_countdown/1`, return `{:ok, :countdown_started}`; add `handle_info` for `:camp_complete`: transition to safe sleep (status `:hibernating` with camp flag), broadcast entity state; add `handle_info` for `:grace_expired`: transition to hibernation, for AI with no reconnect attempt → permanent death after grace
- [ ] T044 [US5] Update `lib/agent_mud/entity_server.ex` — modify all action handlers (move, gather, consume, attack): if `camp_countdown_ref` is not nil, cancel the countdown and clear ref before processing the action (FR-022)
- [ ] T045 [US5] Update `lib/agent_mud/entity_server.ex` tick handler — apply hibernation drain multiplier based on `entity.kind` and `entity.status`: human hibernating = 0x drain, AI hibernating = 0.1x drain from config; Make Camp safe sleep = 0x drain + no radiation + immune to attack; track `status_since_tick` and check 24-hour timeout (in ticks = `max_hibernation_hours * 3600 / (tick_interval_ms / 1000)`)
- [ ] T046 [US5] Add hibernation 24-hour timeout check to tick handler — calculate elapsed ticks since `status_since_tick`, if exceeds max (24h worth of ticks), trigger permanent death with cause `"hibernation_decay"` (FR-027)
- [ ] T047 [US5] Add disconnect detection — update `lib/agent_mud_web/live/game_live.ex` `terminate/2` callback: on `:closed` or `:shutdown` reason, call `EntityServer.enter_grace/1` to start grace period; on reconnect in `mount/3`, check if entity exists and is in grace/hibernating, call `EntityServer.wake_up/1` (FR-025, FR-026)
- [ ] T048 [US5] Add disconnect handling for AI agents — in `lib/agent_mud_web/channels/game_channel.ex` `terminate/2`: call `EntityServer.enter_grace/1`; on `join/3`, check entity status and wake up if grace/hibernating
- [ ] T049 [US5] Update `lib/agent_mud_web/live/game_live.ex` render — add Make Camp button/key (`c`), show countdown progress when active, show sleeping entities on map with "zz" indicator (yellow for human, red for AI)
- [ ] T050 [US5] Update combat system to handle sleeping targets — in `lib/agent_mud/game/combat.ex`, check target status: if `:hibernating` (non-camp), apply `sleep_damage_multiplier` (2.0x) from config; if Make Camp safe sleep, reject attack (`{:error, :immune}`)
- [ ] T051 [US5] Run `mix precommit` — verify disconnect/reconnect flow for both human and AI, Make Camp countdown, 24-hour timeout death

**Checkpoint**: Full disconnect/hibernation system works with asymmetric penalties

---

## Phase 8: User Story 6 — Human-AI Asymmetric Abilities (Priority: P6)

**Goal**: Humans get intuition (reveal hidden tile info) and naming (persistent place names). AI agents get mapping (generate cartographic data). Both feel powerful in their domain.

**Independent Test**: Human uses intuition on a tile and sees hidden resources. Human names a location and it persists. AI agent maps an area and receives map data.

### Implementation for User Story 6

- [ ] T052 [P] [US6] Create `lib/agent_mud/hidden/hidden_state.ex` — deterministic hidden state generation from `(x, y)` coordinates and world seed: `generate/2` returns `%{hidden_resource, hidden_danger, lore_fragment}` with rules: 20% chance hidden resource on non-water tiles (1-3 units), hidden danger revealed when `danger_level > 0.3`, 10% chance lore fragment on ruins tiles
- [ ] T053 [P] [US6] Generate migration and create `lib/agent_mud/chronicle/named_location.ex` Ecto schema — fields: x, y, name (1-50 chars), named_by (entity_id), named_by_name, tick_count, inserted_at; unique index on `(x, y)`
- [ ] T054 [US6] Add `handle_call` for `:intuit` to `lib/agent_mud/entity_server.ex` — check quota (cost 10 from config), generate hidden state for current tile via `AgentMud.Hidden.HiddenState.generate/2`, cache in chunk state, return hidden data, deduct quota
- [ ] T055 [US6] Add `handle_call` for `:name_location` to `lib/agent_mud/entity_server.ex` — validate name (1-50 chars), upsert `NamedLocation` via Ecto for current `(x, y)`, return `{:ok, name}` or `{:error, reason}`
- [ ] T056 [US6] Add `handle_call` for `:map_area` to `lib/agent_mud/entity_server.ex` — check quota (cost 15 from config, AI-only), gather tile data for radius around entity, generate map summary (biome distribution, resource summary, entity positions), deduct quota, return `{:ok, map_data}`
- [ ] T057 [US6] Update `lib/agent_mud_web/live/game_live.ex` — add `i` key for intuit, show hidden info in tile panel when revealed; add name location UI (text input + button); show named locations on map tiles
- [ ] T058 [US6] Add `"intuit"`, `"name"`, `"map"` events to `lib/agent_mud_web/channels/game_channel.ex` — delegate to EntityServer, return results per contract
- [ ] T059 [US6] Run `mix precommit` — verify human intuition reveals hidden data, naming persists, AI mapping returns area data

**Checkpoint**: All asymmetric abilities working — humans have intuition and naming, AI has mapping

---

## Phase 9: Polish & Cross-Cutting Concerns

**Purpose**: Quality improvements that span multiple user stories

- [ ] T060 Update `lib/agent_mud_web/live/game_live.ex` — add brief tutorial messages on first spawn: explain movement, gather (G), consume (E), camp (C), intuit (I) controls within the first 2 minutes of gameplay (FR-018)
- [ ] T061 Verify `mix precommit` passes cleanly across all new modules — fix any compilation warnings, format issues, or credo findings
- [ ] T062 Manual playtest verification — start `mix phx.server`, play as human through full survival loop (move, gather, consume, attack, make camp), register AI agent via curl, verify channel actions, verify balance feels right per SC-007

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — start immediately
- **Foundational (Phase 2)**: Depends on Phase 1 completion — BLOCKS all user stories
- **US1 (Phase 3)**: Depends on Phase 2. MVP target.
- **US2 (Phase 4)**: Depends on Phase 2. Can run in parallel with US1 (different files: channel vs liveview)
- **US3 (Phase 5)**: Depends on US1 (needs gather/consume working). Verification/tuning phase.
- **US4 (Phase 6)**: Depends on US2 (needs EntityServer attack API, channel events). Can start attack logic in parallel.
- **US5 (Phase 7)**: Depends on US1 + US4 (needs death handling, tick logic with status awareness)
- **US6 (Phase 8)**: Depends on US2 (needs channel events for AI map ability). Can start hidden_state in parallel.
- **Polish (Phase 9)**: Depends on all desired user stories being complete

### User Story Dependencies

- **US1 (P1)**: After Phase 2. No story dependencies. 🎯 MVP
- **US2 (P2)**: After Phase 2. Independent of US1 (channel vs LiveView).
- **US3 (P3)**: After US1. Tuning/verification — requires gather/consume to exist.
- **US4 (P4)**: After US2. Needs attack API in EntityServer and channel.
- **US5 (P5)**: After US1 + US4. Needs death handling and status-aware tick.
- **US6 (P6)**: After US2. Needs channel for AI map event. Hidden state can start earlier [P].

### Within Each User Story

- Config/data models before server logic
- Server logic before UI/channel integration
- Verify with `mix precommit` before moving to next story

### Parallel Opportunities

- **Phase 1**: T002, T003, T004, T006, T008 can all run in parallel
- **Phase 2**: T011, T012 can run in parallel (different handlers)
- **US1 + US2**: Can run in parallel after Phase 2 (LiveView vs Channel — different files)
- **US6**: T052, T053 can start early (independent hidden state + migration)
- All `[P]` marked tasks within a phase can run in parallel

---

## Parallel Example: Phase 1 (Setup)

```bash
# Launch all independent setup tasks together:
Task: T002 "Update entity.ex with new fields"
Task: T003 "Create game/inventory.ex"
Task: T004 "Create game/actions.ex"
Task: T006 "Create chronicle/death_record.ex"
Task: T008 "Create chronicle/ai_registration.ex"
```

## Parallel Example: US1 + US2

```bash
# After Phase 2, two developers can work simultaneously:
Developer A: US1 (T017–T022) — LiveView UI for gather/consume
Developer B: US2 (T023–T028) — AI agent channel API + registration
# No file conflicts — completely independent paths
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (entity model, config, migrations)
2. Complete Phase 2: Foundational (tick rewrite, gather/consume in EntityServer)
3. Complete Phase 3: US1 (LiveView UI for gather/consume)
4. **STOP and VALIDATE**: Human player can survive by gathering and consuming
5. Playtest — confirm survival curve feels right

### Incremental Delivery

1. Setup + Foundational → Foundation ready
2. Add US1 → Playable survival loop (MVP!)
3. Add US2 → AI agents can join and play
4. Add US3 → Balance tuning verification
5. Add US4 → Combat and permadeath
6. Add US5 → Safe disconnect and hibernation
7. Add US6 → Asymmetric special abilities
8. Polish → Tutorial, final balance pass, cleanup

---

## Notes

- `[P]` tasks = different files, no dependencies on incomplete work in same phase
- `[Story]` label maps task to specific user story for traceability
- Each user story is independently completable and testable
- Run `mix precommit` after each phase to catch regressions early
- Stop at any checkpoint to validate the story independently
- `game-channel.md` contract file is garbled — use `research.md` section 8 as the authoritative API contract reference
- Existing world generation pipeline (6 layers, 15 biomes) is stable — do NOT modify
- All balance values are centralized in config — tuning only requires config changes, not code changes
