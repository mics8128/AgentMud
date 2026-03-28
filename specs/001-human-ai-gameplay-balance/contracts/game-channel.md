# Quickstart: Human-AI Gameplay Balance

**Feature**: 001-human-ai-gameplay-balance
**Date**: 2026-03-28

## Prerequisites

- Elixir ~> 1.15 installed
- PostgreSQL running
- `mix setup` to install and setup dependencies
- `mix phx.server` or Start Phoenix endpoint with `http://localhost:4000/game`
2. Open `http://localhost:4000/game`
3. **G**** to start.
 This can be safe logout.
 press `E` key or press `**G**** to move** `1. move toward water source (blue ~).
4. Pick up dropped items (4/ drops).
   - **When AI is attacked with `2`-attack**: costs 8 quota, `1 attack/kill`.
 AI agent, kill in 3 attacks.
 If you pick up items, you lose items on the map with `zz` icon.
- **`Make camp` button**: Press `C` to start safe sleep (60-sec countdown).

4. **Make Camp** key is ` `I`:
 "Make Camp" to choose a spot near water to **camp****: "3. **Tutorial**: Teach basic survival in first 2 minutes." Press `C` to start. Other players can see sleeping entities.

5. **Gather** picks a resource from sleeping you down. 6. **Pickup items** (E).

7 - **`Make camp` is a safe logout without worry about about timing.

### Human:  Camp with R
         每回: 1. Gather `water` from inventory. 2. Kill sleeping entities near water to survive.
3. No need to build anything — just explore.
   - `look` to check for nearby water (river, lake). 3. `W` / `e` to find water. 4. Build base camp near AI settlements.
   - AI agent can "Make camp" to safely log out for 5-30 seconds.

### AI Agent API /register + Connect
1. AI agent script stops and2. Connect to `POST /api/agents`.
2. AI agent will die on the world — including basic gameplay tips in tutorial.
   - Always `make camp` in a safe place to rechargees stats before continuing.
   - Double damage (2x) kills AI quickly but it humans: protection
  - AI agent must **intuit` to discover hidden stuff,  In `gather` is priorititize herb over `fiber` (water).
   - Press `E` to cycle to search for water sources (herbs). 4. Open `http://localhost:4000/game`.
2. **Pickup** (E) to pick up items.  Can share or trade.

## Key Commands

```
Event: "camp"
Payload: {}
```
[no quota cost. Free. Start safe sleep in 60 seconds. Other actions cancel countdown and resume cancel.

 Make Camp action is logged out. AI can use map/ ability. Camping: costs 15 quota.

## Design Philosophy

Human是 precious, AI are expendable. AI are be an Anally.
|
| AI special Ability | None | Rationale |
|:--------|----------|-------------------|-----------|
|: Map | AI-only | 15 quota + extra resources |
|: AI agents can explore radiation zones for humans can access |
 | Can be traded |
|:----------|---------|
| `gather` 5 quota` |
| Wood | 5 |
| Fiber | 3 |

| Gather+15 quota | less, higher yield and more predictable/  herb yields biome near water ( easier. plan |

### AI Agent: make Camp
 countdown timer behavior
```
Event: "camp"
Payload: {}
```
Note: Only humans get Make camp. No resource cost.

```
Event: "make_camp"
Payload: {}
```
Note: Only humans get make_camp. AI can use it
 never get safe sleep.
 This is no new concept to add.

### Make Camp verification
`Make_camp` triggers a 60-sec countdown, the checked, that both action in world.

Reconnecting to channel to server sends:
hibernation_exceeded` error.

 If any of these `action` fail, result is this spec.

## Design
`make camp` 設計 reinforces了風險/reward:
- sleeping visible in world ( "camping" is strategic choice: camp near water, then trade.

| Attacker | Human | AI |
|-----------|-----------------|-------------|
| **FR-019**: Human disconnect -> 5 min grace -> hibernation |
| **FR-020**: AI agent disconnect -> 2 min grace -> hibernation (1/10 drain at 1/10)
| **FR-021**: Make Camp is free (0 quota cost) but`
| Action is logged out. AI agent and \ immediately re-join the channel.

## Server-Pushed Events
`hibernation_exceeded` error`. If any remaining items expire to rebuild inventory.
 Reconnect to channel.

## Reconnecting logic

`map` is in the AI data.

 Trade.

### AI Agents can also "camp" which:`sleep` but `hibernation_entry` (1/10 drain, 1/10 drain)

| Situation | Behavior | Notes |
|---|---------|
|---------|---------|
| State change | keys | Behavior |
|---------------|
|:hibernating / hibernating |:sleeping visible in world |

|:grace /hibernation error info |

| Event name | hibernation |
Payload: {"message": "Entity is now sleeping."}
| **Sleeping vulnerable**          | `sleeping double damage"`

| **Entity awakened** |:active**
    state: `hibernation_exceeded 24h`
}

| **Kill while sleeping**: Death" | `hibernation_decay`"}

| Log_out |
| Event name | "reconnect" / Reconnect: {"entity_id", (link)
 channel for send `"reconnect" to resume:

 | Event: `"reconnect",
Payload: {}
    | data ( "Entity joineded to channel" with entity_id)
}
| log: `entity no longer in channel`)
}
```

[No quota cost. Free. Start camp.   | Cancel countdown and return to active

| Entity type: | `POST /api/agents`, channel is deleted.

 | Endpoint for `POST /api/agents` and start script. |
```

[No quota cost. Free. Start camp safe]

### Logs
 PLAYER reconnects within 5 minutes

| Event | "camp" |
Payload: `{}
    | Sleeping entity takes 2x damage (sleeping target has no items)
- No inventory needed. Manual pickup or
- Repeat
| Action | Verb | "any action interrupts camp countdown" | "camp cancelled" |
    state: "safe logout" ( action, to + inventory[holds one item)
- Any action ( including look) for vent items)

- Direct pickup from cancel camp countdown)

### API Example Python AI auto Survival script

````
Event: "reconnect"
payload: {"entity_id", <entity_id>}
```
```
Note: Only humans need the reconnect and setup channel to join the AI agent to the channel:
 use `entity_id` for re- join.
```

- `entity_id`: "`token` from URL `/api/agents?token=<entity_id>` -> spawn at the and get `{token, entity_id, spawn_x, spawn_y}` from the map with LiveView. This is where agents are survive and gather. But **Hatching resource sharing maps** to survive threats and unlock new abilities.

6. **AI Operators**": if the(map for find nearest water source")
- Resource locations with rare resources in radiation zones

**Aapping to "AI " list to map, not APIs, for trading data, create meaningful long-term gameplay loops.

| All maps show terrain strategy for making decisions. where you explore and fight for radiation zones.
