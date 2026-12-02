# Motion Server: vanilla 1.21.11 parity checklist

What a 1.21.11 Java server does, and where Motion Server stands. **Done** means it behaves like vanilla for what a
player sees, with the test that proves it (all tests in `tests/MC.Tests/Server/`). **Partial** says what is missing.
**Missing** is not there yet. Behaviour comes from public documentation (the Minecraft Wiki, protocol docs) and
observation, never from Mojang's code. Compatibility is checked by protocol bots and by the Motion client, which
validates every packet; the user checks with a real Java client.

Last full review: 2026-11-30.

## Network and server operation

| System | Status | Proof / what's missing |
|---|---|---|
| Server list ping (status, MOTD, players, favicon) | Done | `MotionServerTests.StatusPing_ReportsVersionPlayersAndMotd` |
| Login, offline mode | Done | `MotionServerTests.Players_JoinSeeEachOtherChatAndBuild` |
| Online mode (encryption, session server, skins) | Done | `MotionServerTests.OnlineMode_EncryptsAndAsksTheSessionServer`, `ServerUnitTests.ServerHash_MatchesMinecraftsSignedHex` |
| Compression, configuration phase, known packs | Done | every end-to-end test; Motion client `--verify` (0 mismatches over 451 packets) |
| Keep-alive and timeouts | Done | `MotionServerTests.KeepAlive_TimesOutSilentClients` |
| Whitelist, ops, bans, IP bans (vanilla JSON files) | Done | `MotionServerTests.BansWhitelistAndOps_ApplyAtLogin`, `ServerUnitTests.AccessLists_UseVanillasFilesAndShapes` |
| server.properties / config | Done | `ServerUnitTests.Config_*`, `ConfigEnvironmentTests` |
| Chat | Partial | unsigned system chat for everyone (like "no chat reports" servers); no signed player chat |
| Command tree with completions | Done | `ServerUnitTests.Commands_TreeHasArgumentsAndCompletionAsksTheServer` |
| RCON | Done | `[rcon]` (or `enable-rcon` in server.properties); off without a password: `ServerRemoteTests.Rcon_LogsInRunsCommandsAndRefusesWrongPasswords` |
| Query (GameSpy4 UDP) | Done | `[query]` / `enable-query`; handshake, basic and full stat: `ServerRemoteTests.Query_HandshakeThenBasicAndFullStat` |
| Resource packs (server-pushed) | Done | `[resource-pack]` / `resource-pack*`; required packs kick players who decline: `ServerRemoteTests.ResourcePack_IsPushedOnJoin` |
| Multiple versions of the Java client | Partial | 1.21.11 natively; 1.20 to 1.21.10 through the repository's translator (`[versions] other = true`, the default): `ServerVersionsTests.OlderClient_JoinsChatsAndIsSeen` (every protocol from 1.20 to 1.21.10: 763, 764, 765, 766, 767, 768, 769, 770, 771, 772, 773; join, chunks, chat both ways). The translator also knows 1.16.5-1.19.4 and 26.x (untested on the server). 1.8.9 (protocol 47) through the server's own legacy module (MS-21), milestone 1: server list, login, join, chunks as 1.8 block ids with the server's light, block changes, movement, chat and commands both ways, health, time, weather, game mode, digging and placing: `ServerLegacyTests.Client1_8_PingsJoinsGetsChunksMovesAndChats`. 1.8 sees y 0-255 (flat worlds shifted up 64). Milestone 2: the tab list, other players and mobs spawned with their 1.8 types, their moves, head turns, swings, hurts, deaths and removal (same test). Milestone 3: items as 1.8 item ids both ways (`LegacyItemsTests`), the player window, slot updates, the cursor, chests, furnaces and crafting tables, clicks (confirmed) and the creative inventory, other players' held items and armour (same test). Item NBT to 1.8: damage, custom names (display.Name) and enchantments (ench, StoredEnchantments on books, 1.8's enchantment numbers) (same test). Dropped items (object 2 with their stack), other objects 1.8 has, pickup animations, entity velocity and lightning (a global entity) (same test). Effects: block breaking (particles and sound, 2001 with the 1.8 block), bone meal sparkles and smoke; other sounds are the client's own, as for 1.21.11 clients (the server sends none) (same test). From 1.8: creative items keep their name and enchantments; entity metadata to 1.8: crouching, sprinting, burning, babies, charged creepers (same test). Not yet for 1.8: tested with the real 1.8.9 game client (only the test's own 1.8 client so far) |

## World

| System | Status | Proof / what's missing |
|---|---|---|
| Overworld terrain, vanilla-matching for a seed | Done | docs/WORLDGEN.md comparisons; the generator is shared with the client |
| Flat worlds | Done | stress tests run on them |
| Anvil saves (region, entities, playerdata, level.dat) | Done | `MotionServerTests.World_SavesToAnvilAndLoadsBack`, `ServerUnitTests.Region_*`, `ChunkNbt_*`, `LevelDat_*` |
| Structures (villages, strongholds and others) | Partial | blocks generate with the terrain; their chests (and dungeon chests) roll vanilla's loot tables from the jar when first opened or broken: `ServerWorldRulesTests.ChestLoot_RollsVanillaTablesAndWaitsUntilOpened`. Loot functions other than set_count are skipped (no enchanted loot yet); structure mobs don't spawn |
| Nether, End, portals, the dragon fight | Missing | overworld only |
| Time and day cycle | Done | `/time`; time sent each second |
| Weather | Done | natural cycle with vanilla's durations, `/weather <clear\|rain\|thunder> [duration]`, saved in level.dat: `ServerWorldRulesTests.BorderWeatherAndKeepInventory_EndToEnd`. Lightning in thunderstorms (1 in 100,000 per loaded chunk per tick): 5 damage, mobs burn, creepers become charged (double blast, saved), pigs turn into zombified piglins, the nearest lightning rod within 128 blocks takes the strike and pulses for 8 ticks: `ServerLightningTests`. Not yet: fire from strikes (no fire blocks yet), skeleton traps, witches from villagers |
| World border | Done | `/worldborder set\|add\|center\|get\|damage\|warning`, moving borders, damage outside, no building outside, saved in level.dat: `ServerWorldRulesTests.BorderWeatherAndKeepInventory_EndToEnd` |
| Game rules | Partial | `/gamerule` knows all 59 1.21.11 rules (and the old camel-case names), saved in `world/motion-gamerules.json`: `ServerWorldRulesTests.GameRules_Use1_21_11NamesAcceptOldOnesAndPersist`. Acted on: advance_time, advance_weather, keep_inventory, show_death_messages, fall_damage, natural_health_regeneration, pvp, block_drops, mob_drops, spawn_mobs, spawn_monsters, random_tick_speed, immediate_respawn, reduced_debug_info. The others are stored but their systems are missing |
| Pre-generation | Done | `/pregen <radius> [x z] [square\|circle]`, pause, resume, cancel, status with rate and time left, resumes after a restart, a memory budget (`pregen.memory-mb`); chunks identical to normal generation: `ServerPregenTests` (docs/PREGEN.md: 2,500 chunks/s at radius 5,000 on a 32-thread EPYC, about 10x Paper with Chunky) |

## Gameplay

| System | Status | Proof / what's missing |
|---|---|---|
| Building and mining with drops | Done | `MotionServerTests.Players_JoinSeeEachOtherChatAndBuild`, `Survival_DropsPickupChestsAndFurnaces` |
| Item entities (drop, merge, pick up, despawn) | Done | `MotionServerTests.Survival_DropsPickupChestsAndFurnaces` |
| Crafting (2×2, crafting table, recipes from the jar's data) | Done | `MotionServerTests.Crafting_InTheInventoryGridAndOnATable` |
| Chests, barrels | Done | `MotionServerTests.Survival_DropsPickupChestsAndFurnaces`; the chest lid opens for everyone while someone has it open, with the open and close sounds (barrels too): `ServerBlockSoundsTests` |
| Furnaces, blast furnaces, smokers | Done | same |
| Health, hunger, fall damage, eating, death, respawn | Done | `ServerSurvivalTests.FallDamageAndEating` |
| Armour | Done | `ArmorTests.FullDiamond_ReducesAZombieHitByVanillasFormula` |
| Melee combat, PvP, knockback | Partial | hits, knockback, armour; 1.9+ attack cooldown (weapon attack speeds, damage × 0.2 + 0.8 × charge², reset by switching items) and critical hits (×1.5 while falling, not sprinting, with crit particles): `ServerSurvivalTests.Melee_CooldownScalesDamageCritsAndItemSwitchResets`. Not yet: sweeps, sprint knockback, shields, bows, crossbows, tridents |
| Fluids (water, lava, sources, flow, meeting) | Done | `ServerFluidTests.*` |
| Falling blocks, crops growing | Done | `ServerPhysicsTests.Sand_FallsToTheGroundAndStacksFallInTurn` (crops: no test yet) |
| Farming: bone meal on crops | Done | wheat, carrots, potatoes 2-5 stages, beetroots one, particles: `ServerPhysicsTests.BoneMeal_GrowsCropsTwoToFiveStagesUpToFull` |
| Farming: saplings | Partial | bone meal (45 % a use) and random ticks (1 in 7) grow oak, birch, spruce, jungle, acacia and cherry saplings into the generator's own tree features, and 2×2 squares into huge trees from their north-west corner (mega spruce or mega pine, mega jungle, dark oak, pale oak; dark and pale oak only as 2×2): `ServerPhysicsTests.BoneMeal_GrowsASaplingThroughItsStageIntoATree`, `ServerPhysicsTests.Saplings_InA2x2GrowHugeTreesFromTheCorner`. Not yet: mangroves, light levels, flat worlds |
| Farming: animal breeding | Done | cows and sheep (wheat), pigs (carrots, potatoes, beetroot), chickens (seeds): love mode, a baby that grows up in 20 minutes, 5-minute cooldown, 1-7 XP: `ServerSurvivalTests.Cows_FedWheatBreedABaby` |
| Farming: bone meal on grass | Done | on a grass block: short grass and flowers (dandelions, poppies) spread over the grass around it by random walks, 128 tries; on short grass or a fern: the tall form: `ServerPhysicsTests.BoneMeal_OnGrassGrowsPlantsAroundAndShortGrassGrowsTall`. Flowers are the plains pair in every biome for now |
| Redstone basics (wire, torches, repeaters, observers, lamps, levers, buttons, pistons) | Done | `ServerRedstoneTests.*` |
| Redstone: pressure plates | Done | stone plates react to players and mobs, wooden ones to dropped items too, weighted ones count what's on them (light 1 per entity, heavy 1 per 10); down 20 ticks after the last contact (weighted 10); they power wire and mechanisms beside them and the block under them: `ServerPlatesTests.Plates_PlayerLightsALampAndItemsWeighAPlate` |
| Redstone: comparators | Done | compare and subtract modes (right-click switches), rear input from a signal or how full a container behind it is (chests, barrels, furnaces), side inputs from wire, repeaters, comparators and redstone blocks, a redstone tick of delay: `ServerComparatorTests.Comparator_ComparesSubtractsAndReadsContainers` |
| Hoppers | Done | a 5-slot inventory (its own window), every 8 ticks one item pushed into the container it faces and one pulled from the container above or a dropped item on it; furnaces fed from above (input) and the side (fuel), emptied from below; redstone power locks it: `ServerHopperTests.Hopper_MovesItemsBetweenChestsPicksUpDropsAndLocksWhenPowered` |
| Redstone (droppers, dispensers, slime) | Missing | |
| Doors, trapdoors, fence gates | Done | opened and closed by hand (not iron), both door halves; everyone else nearby hears it (the opener's client plays its own, as in vanilla), with the wood's own sound: `ServerBlockSoundsTests.DoorsSoundForOthers_ChestLidsOpenAndCloseWithSound` |
| Beds, sleeping through the night | Done | respawn point, night/thunder only, monsters nearby refuse, players_sleeping_percentage skips the night and clears rain: `ServerWorldRulesTests.Bed_SetsRespawnAndSleepingSkipsTheNight`. The bed respawn is saved in playerdata (vanilla's respawn compound) |
| Signs | Done | standing, wall and hanging signs placed the vanilla way (16-step rotation, wall forms), the editor opens on placing and on right-clicking the side you face, only the player who opened it can write (within reach, not waxed); dyes colour a side's text, glow ink makes it glow, an ink sac undoes that, honeycomb waxes the sign (one item used in survival); wall forms drop the sign item; text saved in vanilla's NBT (old JSON lines read too), shown to everyone and in loaded chunks: `ServerSignTests` |
| Mobs: cows, pigs, sheep, chickens, zombies, spiders, creepers | Partial | `MotionServerTests.Mobs_ChaseHurtDieDropAndAreSaved`; straight-line paths, no other mob kinds |
| Mob AI, pathfinding, the other ~70 mob kinds | Missing | (the client's singleplayer engine has them; it hosts one player) |
| Villagers and trading | Missing | |
| Enchanting, anvils, grindstones, smithing | Missing | |
| Brewing and potion effects | Missing | |
| Experience | Partial | levels by vanilla's curve, mobs and ores give it, lost on death unless keep_inventory, saved in playerdata, `/xp`: `ServerWorldRulesTests.Bed_SetsRespawnAndSleepingSkipsTheNight` (the /xp part). Smelting stores each recipe's experience in the furnace (saved with it) and pays it out when a player takes the output, the fraction as a chance of one more point: `ServerSurvivalTests.Furnace_StoresSmeltingExperienceAndPaysItOutWhenTheOutputIsTaken`. Points go straight to the player (no orb entities) |
| Advancements | Missing | |
| Statistics | Missing | |
| Scoreboards and teams | Missing | |
| Light (server-side, for spawning) | Missing | clients light chunks from the frame; monsters ignore light |

## Built-in mods (not vanilla, switchable)

essentials, permissions, anticheat, pregen, backups, autotune, status, lagtest, announcer: docs/SERVER.md.

## How gaps are closed

In the order players notice them: server operation (game rules, world border, RCON, query, resource packs), then
structure loot, then combat and farming details, then mob kinds, then the systems that need the client's
singleplayer engine (villagers, enchanting, brewing, advancements, the Nether and End). Each closed gap gets an
end-to-end test before it is marked done here.
