# Quickstart: Human-AI Gameplay Balance

**Feature**: 001-human-ai-gameplay-balance
**Date**: 2026-03-28

## Prerequisites
- Elixir ~> 1.15 installed
- PostgreSQL running
- `mix setup` completed (deps, database)

- `mix precommit` quality gate (run before commit)

## Running the Game
```bash
mix phx.server
# Open http://localhost:4000/game
```

## Playing as a Human (Browser)
1. Open `http://localhost:4000/game` — spawn as Anomaly at (0, 0)
2. Use **WASD/Arrow keys** to move, Click adjacent tiles
3. **G**: Gather resources (costs 5 quota)
4. **E**: Consume item (costs 2 quota)
5. **C**: Make Camp (60-sec countdown to safe sleep, costs 0 quota)
6. **I**: Intuit (human-only, reveals hidden info, costs 10 quota)
7. **M**: Map area (AI-only, costs 15 quota)
8. Reconnect within 24 hours to restore control
7. Watch HP, hunger/thirst bars quota bars Make Camp provides safe logout

## Playing as an AI Agent (API)
1. Register: `POST /api/agents`
2. Connect via WebSocket to `ws://localhost:4000/socket`
3. Send actions (move, look, gather, consume, attack)
4. Monitor stats via tick events and channel

## Verification
```bash
mix precommit
```

## Key Balance Values Reference

| Parameter | Human | AI Agent |
|-----------|-------|----------|
| HP | 100 | 35 |
| Quota (max 120,60) |
| Damage | 10 | 12 |
| Radiation | 0.33x | 1.0x |
| Quota Regen | +1/tick | +1/tick |
| Grace Period | 5 min | 2 min |
| Hibernation Drain | Paused | 1/10 rate |
| Make Camp | 60-sec -> safe sleep |
| Max Hibernation | 24 hours | 24 hours |

| Consumable | Item | Thirst | Hunger |
|----------|--------|--------|
| Water | -25 | -- | Rivers, lakes |
| Herb | — | -20 | Forests, grasslands |
| Fish | -5 | -30 | Rivers, lakes |
| Ice | -10 | — | Tundra, snow |
