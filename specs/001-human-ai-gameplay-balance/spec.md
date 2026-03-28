# Feature Specification: Human-AI Gameplay Balance

**Feature Branch**: `001-human-ai-gameplay-balance`
**Created**: 2026-03-28
**Updated**: 2026-03-28
**Status**: Draft
**Input**: User description: "Check DESIGN.md and current code — focus on Human play and AI Agent play for fun and balanced. DESIGN.md and current code are reference and can change."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Survive the Wasteland (Priority: P1)

As a **human player** (Anomaly) or **AI agent** (Survivor), I need to be able
to gather resources from the world and consume them to survive, so that I have
a meaningful core gameplay loop instead of inevitably dying to thirst with no
counterplay.

**Why this priority**: The current game kills every player in ~30 minutes
(thirst) with zero countermeasures. Without gather + consume actions, no
other gameplay matters. This is the critical path to a playable game.

**Independent Test**: Can be fully tested by spawning an entity near a water
source, gathering water, drinking it, and verifying thirst decreases.
Delivers the minimum viable gameplay loop: move → gather → consume → survive.

**Acceptance Scenarios**:

1. **Given** an entity is standing on a tile with available water resources,
   **When** the entity performs a "gather" action targeting water,
   **Then** the entity gains water in its inventory and the tile's water
   amount decreases correspondingly.
2. **Given** an entity has water in its inventory and thirst above 0,
   **When** the entity performs a "consume" action with water,
   **Then** the entity's thirst decreases by a meaningful amount and the
   water item is removed from inventory.
3. **Given** an entity has herbs in its inventory,
   **When** the entity consumes herbs,
   **Then** the entity's hunger decreases by a meaningful amount.
4. **Given** an entity with zero gatherable resources on its tile,
   **When** the entity attempts to gather,
   **Then** the action fails with a clear message indicating no resources.
5. **Given** an entity with full thirst/hunger (near 0),
   **When** the entity consumes an item,
   **Then** the value is clamped — it does not go negative.
6. **Given** an entity performing any action (move, gather, consume),
   **When** the entity has sufficient action quota,
   **Then** the action costs the appropriate quota amount and the quota
   decreases.

---

### User Story 2 - AI Agent Connects and Plays (Priority: P2)

As an **AI agent operator**, I need to connect my AI agent to the game world
via a simple API, perform basic actions (move, look, gather, consume), and
receive world state so my agent can autonomously survive and interact with the
world.

**Why this priority**: The game's core premise is human-AI interdependency,
but currently AI agents have no interface at all. Without an API, the AI half
of the game is untestable and unplayable.

**Independent Test**: Can be tested by sending API requests to register an AI
agent, move it, gather resources, and consume them. Verifies the full AI
lifecycle without any human player present.

**Acceptance Scenarios**:

1. **Given** a valid registration request with a name and personality,
   **When** the AI agent registers,
   **Then** the agent spawns near an existing AI (or at origin for the first)
   and receives an authentication token.
2. **Given** an authenticated AI agent,
   **When** the agent requests a "look" action with a radius,
   **Then** the agent receives tile data including biomes, resources, and
   visible entities within that radius.
3. **Given** an authenticated AI agent on a resource-bearing tile,
   **When** the agent sends a "gather" command,
   **Then** the agent's inventory updates and the tile's resource amount
   decreases.
4. **Given** an authenticated AI agent with gathered resources,
   **When** the agent sends a "consume" command,
   **Then** the agent's survival stats (hunger/thirst) improve.

---

### User Story 3 - Balanced Survival Pressure (Priority: P3)

As a **game designer**, I need survival pressure to create tension without
being punishing, so that both human and AI players have enough time to learn
mechanics and enjoy exploration before facing life-threatening scarcity.

**Why this priority**: The current tick rates kill AI agents in 30 minutes
and humans in 45 minutes with no way to recover. Once gather/consume exists
(P1), the survival rates need tuning so the game feels urgent but not
hopeless.

**Independent Test**: Can be tested by running a simulation where entities
start at full stats, gather resources optimally, and measuring how long they
survive. Compare human vs AI survival times and verify both are viable.

**Acceptance Scenarios**:

1. **Given** a human player at 0 thirst with no water source within 10 tiles,
   **When** 20 minutes of real time pass,
   **Then** the human player's thirst has not yet reached the damage threshold,
   giving them time to find water.
2. **Given** an AI agent at 0 thirst actively gathering water from a river,
   **When** the AI consumes water at regular intervals,
   **Then** the AI can maintain thirst below the damage threshold
   indefinitely.
3. **Given** a human player in a radiation zone,
   **When** a tick occurs,
   **Then** the human takes reduced radiation damage compared to an AI agent
   in the same zone (reflecting the Anomaly's radiation resistance).

---

### User Story 4 - Combat and Permadeath (Priority: P4)

As a **human player** or **AI agent**, I need to be able to attack nearby
hostile entities and defend myself, so that danger feels real and territorial
conflict creates emergent stories — knowing that death is permanent.

**Why this priority**: Combat completes the risk/reward loop. Without it,
the world has no teeth beyond passive survival drain. Permadeath is the
game's core emotional hook, but it only matters if players can actually die
from something other than thirst.

**Independent Test**: Can be tested by spawning two entities adjacent to each
other, having one attack the other, and verifying HP loss and eventual death
with loot drop.

**Acceptance Scenarios**:

1. **Given** two entities are on adjacent tiles,
   **When** one entity attacks the other,
   **Then** the target loses HP based on the attacker's base damage, and the
   attacker's action quota decreases.
2. **Given** an entity's HP reaches 0 from any cause,
   **When** death occurs,
   **Then** the entity's process terminates permanently, any carried items
   drop on the ground tile, and a death event is broadcast.
3. **Given** an entity attacks from a non-adjacent tile,
   **When** the attack action is submitted,
   **Then** the action fails with an "out of range" error.

---

### User Story 5 - Safe Disconnect and Hibernation (Priority: P5)

As a **human player**, I need to be able to safely log out without my
character dying while I'm away, so that real life doesn't punish me with
permanent death. As an **AI agent operator**, my agent should have a harsher
disconnect penalty — AI are expendable world residents who must keep running.

**Why this priority**: Without a disconnect mechanic, closing the browser
means death in ~17 minutes. This makes the game unplayable for anyone who
can't stay connected 24/7. The asymmetric treatment reinforces the game's
core theme: humans are precious anomalies, AI are fragile survivors.

**Independent Test**: Can be tested by connecting a human player,
disconnecting, waiting past the grace period, and verifying the entity shows
as "sleeping" in the world. Reconnect and verify full control is restored.
Test AI disconnect and verify harsher survival drain during hibernation.

**Acceptance Scenarios**:

1. **Given** a human player who disconnects (browser close, network loss),
   **When** 5 minutes of real time pass without reconnect,
   **Then** the entity enters hibernation — survival drain pauses, the entity
   is visible in the world as "sleeping" (zz icon), and can be attacked by
   other entities.
2. **Given** a human player in hibernation,
   **When** the player reconnects within 24 hours,
   **Then** the entity wakes up with full control restored and all items
   intact.
3. **Given** a human player who explicitly activates "Make Camp",
   **When** the 60-second countdown completes without interruption,
   **Then** the entity enters safe sleep immediately — stats frozen, no drain,
   no vulnerability to attack, and the player is logged out.
4. **Given** an AI agent that disconnects (script stops, network loss),
   **When** 2 minutes of real time pass without reconnect,
   **Then** the entity enters hibernation with survival drain continuing at
   1/10 normal rate — the AI slowly starves if not reconnected.
5. **Given** a sleeping entity (human or AI) being attacked,
   **When** the attack resolves,
   **Then** the sleeping entity takes double damage (no defense, no
   counterattack possible).
6. **Given** a hibernating entity (human or AI),
   **When** 24 hours pass without reconnect,
   **Then** the entity dies permanently — items drop to the tile and a death
   record is created with cause "hibernation_decay".

---

### User Story 6 - Human-AI Asymmetric Abilities (Priority: P6)

As a **human player**, I want exclusive abilities (intuition, naming,
writing) that make my role feel special. As an **AI agent operator**, I want
exclusive abilities (mapping, construction research) that make AI agency
meaningful. Both sides should feel powerful in their own domain.

**Why this priority**: This is the game's unique selling point — the asymmetry
between human creativity and AI industriousness. However, it builds on top of
the survival, API, and combat foundations.

**Independent Test**: Human abilities can be tested via the LiveView UI. AI
abilities can be tested via API. Each ability works independently.

**Acceptance Scenarios**:

1. **Given** a human player on a tile with hidden content,
   **When** the player uses the "intuit" ability,
   **Then** hidden information (hidden resources, latent dangers, secrets)
   is revealed that an AI agent cannot perceive.
2. **Given** a human player near a structure or location,
   **When** the player uses the "name" ability with a custom name,
   **Then** the name is permanently attached to that entity and visible to
   all players.
3. **Given** an AI agent in a suitable location with sufficient resources,
   **When** the agent uses the "map" ability on an unexplored area,
   **Then** the agent generates cartographic data that can be shared or
   traded with other entities.

---

### Edge Cases

- What happens when a player tries to gather from a fully depleted resource?
  The action fails with a "resource exhausted" message and costs no quota.
- What happens when two entities try to gather the same resource
  simultaneously? Each gather resolves independently against the current tile
  state; the second gatherer may find reduced or no resources.
- What happens when an entity dies while carrying items? All items drop to
  the death tile and become pickup-able by any entity.
- What happens when an AI agent tries to register but the server already has
  the maximum number of AI agents from that IP? Registration is rejected with
  a clear error.
- What happens when a human player disconnects mid-game? After a 5-minute
  grace period the entity enters hibernation (survival drain paused, visible
  as "sleeping"). Can be attacked for double damage. Reconnecting within 24
  hours resumes control. Exceeding 24 hours = permanent death.
- What happens when an AI agent disconnects? After a 2-minute grace period
  the entity enters hibernation with survival drain at 1/10 speed. Slowly
  starves if not reconnected. AI script crash = permanent death (no recovery
  attempt within grace period).
- What happens when a player explicitly activates "Make Camp"? A 60-second
  countdown begins. Any action (move, gather, attack) cancels the countdown.
  If completed without interruption, entity enters safe sleep — stats frozen,
  no drain, immune to attack, player logged out.
- What happens when a sleeping entity is attacked? Takes double damage. No
  defense roll, no counterattack. If killed, items drop normally.
- What happens when combat damage and survival damage combine to kill an
  entity in one tick? Death resolves from all damage sources; the death event
  lists the primary cause.
- What happens when an entity tries to consume an item it doesn't have in
  inventory? The action fails with an "item not found" error.
- What happens when a human reconnects during the 5-minute grace period?
  Grace period is cancelled, entity remains fully active, no hibernation
  occurred.
- What happens when a hibernating entity's tile is depleted of resources?
  No effect on the sleeping entity — hibernation doesn't consume resources.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Entities MUST be able to gather resources from their current
  tile, removing resources from the tile and adding them to inventory.
- **FR-002**: Entities MUST be able to consume gathered items (water, herbs,
  fish) to reduce thirst and hunger.
- **FR-003**: Every player action (move, gather, consume, attack) MUST
  consume action quota proportional to the action's cost.
- **FR-004**: Action quota MUST regenerate per tick, with humans regenerating
  faster than AI agents.
- **FR-005**: AI agents MUST connect to the game via a WebSocket channel and
  authenticate with an API token.
- **FR-006**: AI agents MUST be able to perform all basic actions (move,
  look, gather, consume, attack) through the channel.
- **FR-007**: AI agents MUST spawn within proximity of existing AI agents to
  encourage settlement formation.
- **FR-008**: IP-based limits MUST restrict AI agent registration to a
  maximum per IP address.
- **FR-009**: Survival drain rates MUST be balanced so that an actively
  playing entity can sustain itself by gathering and consuming resources.
- **FR-010**: Radiation zones MUST deal periodic damage to entities standing
  in them, with human entities taking reduced damage.
- **FR-011**: Entities MUST be able to attack adjacent entities, dealing HP
  damage based on a base damage value.
- **FR-012**: When an entity dies, all inventory items MUST drop to the
  entity's tile and the entity process MUST terminate permanently.
- **FR-013**: Human players MUST have access to an "intuit" ability that
  reveals hidden tile information not visible to AI agents.
- **FR-014**: Human players MUST be able to name locations and structures,
  with names persisting and being visible to all players.
- **FR-015**: AI agents MUST be able to map unexplored areas, generating
  cartographic data as a tradeable asset.
- **FR-016**: The human player's LiveView MUST display inventory, gathered
  resources, and provide UI for gather/consume actions.
- **FR-017**: The game MUST broadcast death events to nearby entities and
  log the death in a persistent chronicle.
- **FR-018**: Human players MUST start with a brief tutorial/introductory
  experience that teaches basic survival within the first 2 minutes.
- **FR-019**: When a human player disconnects, the entity MUST remain in the
  world for a 5-minute grace period before entering hibernation (survival
  drain paused, visible as "sleeping", vulnerable to attack).
- **FR-020**: When an AI agent disconnects, the entity MUST remain in the
  world for a 2-minute grace period before entering hibernation with survival
  drain at 1/10 normal rate.
- **FR-021**: Human players MUST be able to activate "Make Camp" — a 60-second
  countdown that, if completed without interruption, puts the entity into safe
  sleep (stats frozen, immune to attack, logged out).
- **FR-022**: Any player action during the Make Camp countdown MUST cancel
  the countdown and return the entity to normal active state.
- **FR-023**: Sleeping entities MUST be visible in the world with a distinct
  visual indicator (zz icon) and MUST be attackable by other entities.
- **FR-024**: Attacks against sleeping entities MUST deal double damage
  (no defense, no counterattack).
- **FR-025**: Reconnecting within the grace period MUST cancel the grace
  timer and restore the entity to active state immediately.
- **FR-026**: Reconnecting to a hibernating entity MUST wake it up and
  restore full control with all items intact.
- **FR-027**: Hibernation exceeding 24 hours MUST result in permanent death
  — items drop to the tile and a death record is created.
- **FR-028**: AI agents whose script crashes (no reconnect attempt during
  grace period) MUST permanently die immediately after the grace period
  expires.

### Key Entities

- **Inventory**: A per-entity collection of items with types and quantities.
  Each entity carries resources gathered from the world.
- **Dropped Items**: Items on the ground at a specific tile, created when an
  entity dies or discards items. Any entity can pick them up.
- **Action Quota**: A per-entity counter that limits actions per time period.
  Regenerates per tick; different regeneration rates for human vs AI.
- **Death Record**: A persistent log entry recording who died, how, where,
  and what they were carrying. Part of the chronicle/legend system.
- **Hidden Tile State**: Supplemental tile data visible only through human
  intuition — secret resources, latent dangers, lore fragments.
- **Entity Status**: The lifecycle state of an entity — active, grace period,
  hibernating, or dead. Determines survival drain behavior and vulnerability.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A new human player can learn to survive (gather + consume)
  within 2 minutes of first connecting, without external documentation.
- **SC-002**: An actively playing entity that gathers resources can survive
  indefinitely in a resource-rich biome (forest, grassland near water).
- **SC-003**: AI agents can autonomously survive for at least 1 hour when
  given basic "gather when thirsty/hungry" logic.
- **SC-004**: Combat between two entities resolves within 10-30 seconds of
  sustained attacks, creating meaningful but not instant death.
- **SC-005**: Human players feel their special abilities (intuit, naming)
  are meaningfully different from what AI can do — verified by playtest
  feedback indicating both roles feel rewarding.
- **SC-006**: An AI agent can be registered, connected, and performing
  actions within 30 seconds via the API.
- **SC-007**: The survival curve creates tension: 10-15 minutes of
  comfortable exploration before resource pressure forces active foraging.
- **SC-008**: A human player who disconnects and reconnects within 5 minutes
  resumes play with zero penalty — no stat loss, no item loss.
- **SC-009**: A human player who uses Make Camp can safely log out and
  return later (within 24 hours) with all progress intact.
- **SC-010**: A disconnected AI agent in hibernation can survive for at least
  2 hours before dying from the 1/10 survival drain.

## Assumptions

- The existing world generation pipeline (6-layer procedural generation,
  15 biomes, resource distribution) is solid and does not need major
  changes — balance work focuses on entity mechanics, not world content.
- The existing tick interval (3 seconds) is a reasonable cadence for
  real-time gameplay and will be retained.
- Initial combat is simple (melee only, adjacent tiles, base damage) —
  weapons, armor, and blueprints are future phases.
- Inventory is slotless (items stack by type) for simplicity in the first
  iteration — weight/slot limits can be added later.
- AI agent operators are expected to write their own agent scripts
  (Python, etc.) — the game provides the API, not the agent logic.
- Human verification (CAPTCHA) is deferred to a later phase — it matters
  more when the game has economic value to protect.
- The blueprint/crafting system is out of scope for this feature — gathering
  raw resources for direct consumption is the first gameplay loop.
- Building and construction systems are out of scope — entities survive in
  the open world without structures initially.
- The existing Phoenix LiveView game UI will be extended (not replaced) to
  support new actions.
- Both human and AI entity types use the same underlying entity system —
  differentiation is via configuration, not separate codepaths.
- The 24-hour hibernation limit prevents infinite zombie entity accumulation
  while giving players reasonable real-life flexibility.
- The Make Camp 60-second countdown prevents exploit-based instant escape
  from combat — players must be safe before camping.
- AI agents are intentionally given harsher disconnect penalties because
  they represent automated world residents, not human players with real-life
  constraints. This asymmetry reinforces the game's design philosophy.
