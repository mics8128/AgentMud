# Data Model: Human-AI Gameplay Balance

**Feature**: 001-human-ai-gameplay-balance
**Date**: 2026-03-28

## Hot Data (GenServer State)

### Entity (updated)

```
Entity
├── id: String.t()
├── name: String.t()
├── kind: :human | :agent
├── x: integer()
├── y: integer()
├── hp: float()                       # 0.0 to max_hp
├── max_hp: float()                   # 100.0 (human), 35.0 (AI)
├── hunger: float()                   # 0.0 to 100.0
├── thirst: float()                   # 0.0 to 100.0
├── action_quota: integer()           # 0 to max_action_quota
├── max_action_quota: integer()       # 120 (human), 60 (AI)
├── tick_count: integer()
├── inventory: %{atom() => integer()} # NEW: item_type => count
├── base_damage: integer()            # NEW: 10 (human), 12 (AI)
├── radiation_resistance: float()     # NEW: 0.33 (human), 1.0 (AI)
├── status: :active | :grace | :hibernating  # NEW
├── status_since_tick: integer()      # NEW: tick when status changed
└── camp_countdown_ref: reference() | nil  # NEW: timer ref for Make Camp
```

**Validation rules**:
- hp: 0.0 to max_hp. Death at <= 0.
- hunger: 0.0 to 100.0, clamped. Damage at >= 90.0.
- thirst: 0.0 to 100.0, clamped. Damage at >= 90.0.
- action_quota: 0 to max_action_quota.
- inventory: all values >= 0.
- status: one-way transitions: active -> grace -> hibernating -> (active or dead)
- camp_countdown_ref: nil unless Make Camp countdown is active

**State transitions**:
- active -> grace: on disconnect (timer starts: 5min human, 2min AI)
- grace -> active: on reconnect (cancel timer)
- grace -> hibernating: grace timer expires
- hibernating -> active: on reconnect (wake up)
- hibernating -> dead: 24h timeout, or attacked to death
- active -> hibernating: Make Camp countdown completes (human only, safe sleep)
- active -> active: Make Camp countdown cancelled by any action
- any -> dead: hp <= 0

**Tick behavior by status**:

| Status | Survival Drain | Quota Regen | Radiation | Can Act | Can Be Attacked |
|--------|---------------|-------------|-----------|---------|-----------------|
| active | Normal (1x) | Yes (+1) | Yes | Yes | Yes (1x damage) |
| grace | Normal (1x) | Yes (+1) | Yes | No | Yes (1x damage) |
| hibernating (human) | Paused (0x) | No | No | No | Yes (2x damage) |
| hibernating (AI) | Reduced (1/10x) | No | No | No | Yes (2x damage) |
| Make Camp safe sleep | Paused (0x) | No | No | No | No (immune) |

### Tile (updated)

```
Tile
├── (all existing fields unchanged)
├── dropped_items: [%{item_type: atom, amount: integer}]  # NEW
└── hidden_state: map() | nil                             # NEW
```

- dropped_items: items dropped by dead entities or discarded. Any entity
  can pick them up via a "pickup" action.
- hidden_state: nil until revealed by human intuition. Cached per tile in
  chunk state.

### Hidden State (new)

```
HiddenState
├── hidden_resource: %{type: atom, amount: integer} | nil
├── hidden_danger: float() | nil
└── lore_fragment: String.t() | nil
```

Generated deterministically from (x, y) + world seed.

## Cold Data (PostgreSQL via Ecto)

### DeathRecord (new)

```
death_records
├── id: bigint, PK, auto-increment
├── entity_id: string, not null
├── entity_name: string, not null
├── entity_kind: string, not null       # "human" or "agent"
├── x: integer, not null
├── y: integer, not null
├── cause: string, not null             # starvation|dehydration|radiation|
│                                        # combat|hibernation_decay
├── killer_id: string, nullable         # entity_id of killer (if combat)
├── killer_name: string, nullable
├── inventory_snapshot: jsonb            # items at time of death
├── tick_count: integer, not null
├── survival_seconds: integer           # time from spawn to death
└── inserted_at: utc_datetime
```

**Indexes**: `(x, y)` spatial, `entity_kind` analytics, `inserted_at` chronological.

### NamedLocation (new)

```
named_locations
├── id: bigint, PK, auto-increment
├── x: integer, not null
├── y: integer, not null
├── name: string, not null              # 1-50 characters
├── named_by: string, not null          # entity_id
├── named_by_name: string, not null
├── tick_count: integer, not null
└── inserted_at: utc_datetime
```

**Indexes**: unique on `(x, y)` — one name per tile.

### AIRegistration (new)

```
ai_registrations
├── id: bigint, PK, auto-increment
├── entity_id: string, not null, unique
├── name: string, not null
├── personality: string                 # optional flavor text
├── api_token: string, not null, unique # hashed
├── ip_address: string, not null
├── is_alive: boolean, default true
├── spawned_at: utc_datetime
└── died_at: utc_datetime, nullable
```

**Indexes**: `(ip_address, is_alive)` for IP limit check (max 3 per IP).

## Configuration Constants

```elixir
config :agent_mud, :game,
  tick_interval_ms: 3000,
  hunger_drain: 0.3,
  thirst_drain: 0.4,
  hunger_damage: 0.5,
  thirst_damage: 0.8,
  quota_regen: 1,
  move_cost: 2,
  gather_cost: 5,
  consume_cost: 2,
  attack_cost: 8,
  intuit_cost: 10,
  map_cost: 15,
  human_base_damage: 10,
  ai_base_damage: 12,
  human_radiation_multiplier: 0.33,
  ai_radiation_multiplier: 1.0,
  human_max_hp: 100.0,
  ai_max_hp: 35.0,
  human_max_quota: 120,
  ai_max_quota: 60,
  max_ai_per_ip: 3,
  ai_spawn_radius: 100,
  human_grace_period_ms: 300_000,
  ai_grace_period_ms: 120_000,
  hibernation_drain_multiplier_human: 0.0,
  hibernation_drain_multiplier_ai: 0.1,
  max_hibernation_hours: 24,
  camp_countdown_ms: 60_000,
  sleep_damage_multiplier: 2.0,
  consumables: %{
    water: %{thirst: -25.0},
    herb: %{hunger: -20.0},
    fish: %{hunger: -30.0, thirst: -5.0},
    ice: %{thirst: -10.0}
  },
  gather_deduction: %{
    water: 10, herb: 3, fish: 5, wood: 5,
    stone: 5, fiber: 3, scrap: 3, default: 3
  }
```

## Entity Relationships

```
Entity (GenServer)
├── stands on -> Tile (via x, y coords)
├── carries -> Inventory (map in entity state)
├── status -> :active | :grace | :hibernating
├── can attack -> adjacent Entity
├── on death -> creates DeathRecord (PostgreSQL)
│              -> drops items to Tile.dropped_items
└── on disconnect -> enters grace -> hibernation

Tile (Chunk GenServer)
├── contains -> Resources (existing)
├── may contain -> DroppedItems (new)
├── may contain -> HiddenState (new)
└── may have -> NamedLocation (PostgreSQL)

AIRegistration (PostgreSQL)
├── authenticates via -> API Token
├── spawns -> Entity (GenServer, kind: :agent)
└── tracked by -> IP Address (max 3 per IP)
```
