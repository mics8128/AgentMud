# Research: Human-AI Gameplay Balance

**Date**: 2026-03-28
**Status**: Complete

## 1. Survival Drain Balance

**Decision**: Increase drain rates for ~11 min comfort window, reduce damage
for ~6 min danger zone.

| Parameter | Old Value | New Value | Effect |
|-----------|-----------|-----------|--------|
| Hunger drain | +0.1/tick | +0.3/tick | Reaches 90 in 300 ticks = 15 min |
| Thirst drain | +0.15/tick | +0.4/tick | Reaches 90 in 225 ticks = 11.25 min |
| Hunger damage (>=90) | -1.0 HP/tick | -0.5 HP/tick | Slower death spiral |
| Thirst damage (>=90) | -1.5 HP/tick | -0.8 HP/tick | Slower death spiral |

**Human timeline**: 11 min comfort -> 6.25 min danger -> death at ~17 min (no water).
With active gathering near water, sustainable indefinitely.

**AI timeline**: 11 min comfort -> 2.2 min danger -> death at ~13 min (no water).

**Rationale**: Old rates gave 30-45 min before pressure (too slow). New rates
target SC-007 (10-15 min comfort). Reduced damage compensates so danger zone
isn't instant death. AI dies faster in danger (35 HP vs 100), which is
acceptable — forces efficient scripted behavior.

**Alternatives considered**:
- Keep old rates — too slow, no tension
- Faster (0.5/0.6) — <5 min window, too punishing for new players
- Different rates per entity type — Constitution III says differences are behavioral

## 2. Action Quota Costs

**Decision**: Differentiate costs per action, same +1/tick regen for both types.

| Action | Quota Cost | Rationale |
|--------|-----------|-----------|
| Move | 2 | Cheap; 10 moves/min at full usage |
| Gather | 5 | Moderate; ~4 gathers/min |
| Consume | 2 | Very cheap; always affordable |
| Attack | 8 | Expensive; combat is a commitment |
| Intuit (human) | 10 | Human-only, moderate cost |
| Map (AI) | 15 | AI-only, expensive major action |
| Make Camp | 0 | Free — never penalize safe logout |

**Sustainability** at +1/tick = +20/min:
- Survival overhead: ~3 gathers + 3 consumes per 12 min = ~1.7 quota/min.
  Leaves 18.3/min for exploration.
- Combat: 8/attack at 3s ticks = 24/min — burns quota fast.

**Rationale**: Max quota difference (120 vs 60) already differentiates
capacity. Human has 2x burst potential.

**Alternatives considered**:
- Different regen rates — rejected; max pool difference suffices
- No quota on consume — rejected; enables bot spam

## 3. Consume Restoration Values

**Decision**: Four consumable items with biome-dependent strategies.

| Item | Thirst | Hunger | Availability |
|------|--------|--------|-------------|
| Water | -25 | — | Rivers, lakes (abundant) |
| Herb | — | -20 | Forests, grasslands, jungles |
| Fish | -5 | -30 | Rivers, lakes (best food) |
| Ice | -10 | — | Tundra, snow peaks (emergency) |

**Sustainability**: Thirst +0.4/tick = +8/min. One water = -25 thirst.
Break-even: 0.32 waters/min. Cost: 7 quota/water cycle. Net quota drain:
~2.2/min on water. Leaves 17.8/min for other activities.

**Alternatives considered**:
- Single "food" type — rejected; loses biome strategy
- More consumable types — deferred to future phase

## 4. Radiation Damage

**Decision**: Linear scaling with radiation_level, 3x reduction for humans.

| Entity | Formula | At rad 0.5 | At rad 1.0 |
|--------|---------|------------|------------|
| AI Agent | `level * 1.5` | 0.75/tick | 1.5/tick |
| Human | `level * 0.5` | 0.25/tick | 0.5/tick |

**AI in max radiation**: 35 HP / 1.5 = 23 ticks = 70 sec. Untenable.
**Human in max radiation**: 100 HP / 0.5 = 200 ticks = 10 min. Can explore.

Radiation affects HP only (not hunger/thirst) — keeps mechanics orthogonal.
Creates human-exclusive content zones for scavenging rare resources.

## 5. Combat Damage

**Decision**: Slightly asymmetric — AI hits harder (12 vs 10) but has less HP.

| Attacker | Base Damage | Kill Human (100 HP) | Kill AI (35 HP) |
|----------|-------------|---------------------|-----------------|
| Human | 10 | 10 attacks = 30 sec | 4 attacks = 12 sec |
| AI Agent | 12 | 9 attacks = 27 sec | 3 attacks = 9 sec |

All within spec's 10-30 second range (SC-004).

**Sleeping bonus**: Attacks against sleeping entities deal 2x damage.
Human attacking sleeping AI: 20 damage -> 2 attacks to kill (6 sec).
AI attacking sleeping Human: 24 damage -> 5 attacks (15 sec).

## 6. Gather Amounts

**Decision**: Fixed yield of 1 item per gather, tile deduction varies by type.

| Resource | Player Yield | Tile Deduction | Tile Max | Gathers to Deplete |
|----------|-------------|----------------|----------|--------------------|
| Water | 1 | -10 | 200-300 | 20-30 |
| Herb | 1 | -3 | 15-40 | 5-13 |
| Fish | 1 | -5 | 30-50 | 6-10 |
| Wood | 1 | -5 | 100-150 | 20-30 |
| Stone | 1 | -5 | 30-100 | 6-20 |
| Fiber | 1 | -3 | 30-80 | 10-27 |
| Scrap | 1 | -3 | 15-60 | 5-20 |
| Other | 1 | -3 | varies | varies |

Tile deduction > player yield forces movement. Water tiles are most
sustainable (20-30 gathers), making rivers/lakes natural gathering hubs.

## 7. Disconnect and Hibernation Mechanics

**Decision**: Asymmetric hibernation — humans get generous protection, AI
gets harsh consequences. This reinforces the core theme: humans are precious
anomalies, AI are expendable survivors.

### Human Disconnect Flow

```
Active → [disconnect detected]
  → Grace Period (5 min): entity behaves normally, survival drain continues
    → If reconnect within 5 min → Active (no penalty)
    → If grace expires → Hibernation
      → Survival drain PAUSED (0x)
      → Visible in world as "sleeping" (yellow zz icon)
      → Can be attacked (takes 2x damage, no defense)
      → If reconnect within 24 hours → Active (full restore)
      → If 24 hours pass → Permanent Death (corpse decay)

Active → [player activates "Make Camp"]
  → 60-second countdown begins
    → Any action (move/attack/gather) cancels countdown
    → If countdown completes → Safe Sleep
      → Stats frozen, NO drain, immune to attack
      → Player logged out
      → If reconnect within 24 hours → Active (full restore)
      → If 24 hours pass → Permanent Death
```

### AI Agent Disconnect Flow

```
Active → [disconnect detected]
  → Grace Period (2 min): entity behaves normally, survival drain continues
    → If reconnect within 2 min → Active (no penalty)
    → If grace expires → Hibernation
      → Survival drain continues at 1/10 normal rate
      → Visible in world as "sleeping" (red zz icon)
      → Can be attacked (takes 2x damage, no defense)
      → If reconnect within 24 hours → Active (full restore)
      → If 24 hours pass → Permanent Death (corpse decay)

Active → [script crash, no reconnect attempt during grace]
  → After grace expires → Immediate Permanent Death
  → Items drop to ground tile
```

### Comparison Table

| Parameter | Human | AI Agent |
|-----------|-------|----------|
| Grace period | 5 min | 2 min |
| Hibernation drain | Paused (0x) | 1/10 normal rate |
| Make Camp | 60-sec countdown -> safe sleep | N/A (no safe sleep) |
| Visible in world | Yes (yellow zz) | Yes (red zz) |
| Can be attacked while sleeping | Yes (2x damage) | Yes (2x damage) |
| Max hibernation | 24 hours | 24 hours |
| Script crash result | N/A | Permanent death |

### Design Rationale

- **Human protection**: Real-life happens — browser crashes, internet drops.
  Players should never lose a character to a technical issue. The 5-min grace
  covers brief disconnects. Make Camp provides guaranteed safety (the 60-sec
  countdown prevents combat escape exploitation).
- **AI harshness**: AI agents are world residents. Their scripts should run
  reliably. Harsh penalties incentivize stable, well-written agent code. The
  1/10 drain during hibernation means a disconnected AI survives ~10x longer
  than normal (~130 min from full stats), giving operators time to fix issues.
- **Attack vulnerability**: Sleeping entities visible in the world creates
  emergent gameplay — finding a sleeping rival, deciding whether to attack.
  The 2x damage makes sleeping targets lucrative but also creates moral
  dilemmas and territorial dynamics.
- **24-hour limit**: Prevents zombie entity accumulation. After 24h, corpse
  decays — items drop, death record created. This recycles items back into
  the world economy.

### AI Hibernation Survival Math

AI in hibernation with 1/10 drain:
- Thirst: 0.04/tick (was 0.4). Reaches 90 in 2250 ticks = 112 min.
- Once at 90: damage 0.08/tick. AI has 35 HP. Dies in 437 ticks = 22 min.
- Total survival from full stats: ~134 min (~2.2 hours) — meets SC-010.

**Alternatives considered**:
- No hibernation (keep drain on disconnect) — too punishing, players die
  from browser crashes
- Instant removal on disconnect — too exploitable (combat escape)
- Same rules for human and AI — doesn't reflect designed asymmetry
- AI gets safe sleep too — reduces tension, AI should be harder to maintain

## 8. AI Agent Channel Contract

AI agents connect via Phoenix Channel over WebSocket.

**Registration**: `POST /api/agents` with `{name, personality}` ->
`{token, entity_id, spawn_x, spawn_y}`

**Channel**: `"game:{entity_id}"`, authenticated with token at join.

| Action | Event | Payload | Reply |
|--------|-------|---------|-------|
| Move | `"move"` | `{dx, dy}` | `{:ok, tile}` or `{:error, reason}` |
| Look | `"look"` | `{radius}` | `{:ok, tiles, entities}` |
| Gather | `"gather"` | `{}` | `{:ok, item_type}` or `{:error, :no_resources}` |
| Consume | `"consume"` | `{item}` | `{:ok, stats}` or `{:error, :not_found}` |
| Attack | `"attack"` | `{target_id}` | `{:ok, damage}` or `{:error, reason}` |
| Map (AI-only) | `"map"` | `{radius}` | `{:ok, map_data}` |

## 9. AI Spawn Proximity

First AI spawns near (0, 0). Subsequent AIs spawn within 100 tiles of
nearest living AI. Query EntityRegistry, find nearest AI, add random offset,
validate passable tile, retry up to 3 times. Fallback to (0, 0).

## 10. Hidden Tile State (Human Intuition)

The `intuit` ability generates supplementary tile data lazily on first use,
cached per tile in chunk state.

| Hidden Data | Rule | Example |
|-------------|------|---------|
| hidden_resource | 20% chance on non-water tiles; 1-3 extra units | Extra herbs |
| hidden_danger | Revealed when danger_level > 0.3 | Exact threat value |
| lore_fragment | 10% chance on ruins_zone tiles | Wasteland lore text |

Generated deterministically from tile coordinates + world seed (testable).
