# Motion Server

A lightweight dedicated server for **Minecraft Java Edition 1.21.11**, written from scratch in C#. Unmodified Java
clients join it. It's a single small executable with the usual server mods built in, it reads and writes vanilla
worlds, and it runs **no Mojang code**: no decompiled or ported game logic, and no Java. On the first start it
downloads Mojang's own 1.21.11 client jar and only *reads its data files* (registries, tags, recipes, world
generation settings), the way a launcher does.

> **Pre-release.** It already runs building, exploring and survival basics for many players with very little
> memory. It isn't a full vanilla server yet: see [What doesn't work yet](#what-doesnt-work-yet).

## Quick start

**Windows:** download `motion-server-<version>-win-x64.zip` from
[Releases](https://github.com/REALJasonAU/MotionServer/releases), unzip it into an empty folder and run `start.bat`.

**Linux:**

```sh
mkdir motion && cd motion
V=v0.1.0   # the release you want
curl -fsSLO https://github.com/REALJasonAU/MotionServer/releases/download/$V/motion-server-$V-linux-x64.zip
curl -fsSLO https://github.com/REALJasonAU/MotionServer/releases/download/$V/SHA256SUMS.txt
sha256sum -c --ignore-missing SHA256SUMS.txt
unzip motion-server-*-linux-x64.zip && ./start.sh
```

**Docker:** the `Dockerfile` here installs a release into a slim Debian image.

```sh
docker build -t motion-server --build-arg VERSION=v0.1.0 .
docker run -it -p 25565:25565 -v motion-data:/data motion-server
```

**Pterodactyl:** import `pterodactyl/egg-motion-server.json`. See [docs/PTERODACTYL.md](docs/PTERODACTYL.md).

The Windows build is NativeAOT (one ~14 MB file). The Linux build is a self-contained single file. Neither needs
Java or a .NET install.

### First start: Mojang's EULA

Hosting a Minecraft server means **you** agree to Mojang's EULA (<https://aka.ms/MinecraftEULA>). Motion Server
never agrees for you. The first start asks in the console; type `yes` if you agree. Otherwise, put `eula=true` in
`eula.txt` yourself, or set `EULA=true` for Docker or Pterodactyl. A server that only listens on `127.0.0.1` (for
trying it on your own computer) starts without it, like singleplayer.

The first start also writes `motion-server.toml` with every setting commented, makes `world/`, and downloads the
1.21.11 client jar (about 30 MB, checked against Mojang's SHA-256) into `cache/`.

### Letting friends join

Players outside your network connect to your public IP on **TCP 25565**:

1. Give the server computer a fixed LAN address.
2. In your router, forward TCP 25565 to it.
3. Allow it through the firewall.

Keep `online-mode = true` on public servers. For private ones, use `whitelist = true` with `whitelist add Name`.
More: [docs/SERVER.md](docs/SERVER.md#port-forwarding).

## What you get

- **Config:** one `motion-server.toml`. An existing `server.properties` is read too, and `MOTION_<SECTION>_<KEY>`
  environment variables override both.
- **Vanilla files:** `ops.json`, `whitelist.json`, `banned-players.json`, `banned-ips.json`, `usercache.json`.
  Worlds are Anvil (`region/`, `entities/`, `playerdata/`, `level.dat`), so they move to and from vanilla.
- **Operations:**
  - Autosave every 5 minutes, off the game thread.
  - Clean `stop`, Ctrl+C and SIGTERM.
  - Crash-safe writes.
  - Rotated logs.
- **Console and vanilla commands:** `op`, `deop`, `kick`, `ban`, `ban-ip`, `pardon`, `whitelist`, `gamemode`, `tp`,
  `give`, `time`, `weather`, `difficulty`, `forceload`, `save-all`, `stop` and more, with tab completion in the
  client.
- **Built-in mods** (each one switchable under `[mods]`):
  - `essentials`: `/spawn`, `/sethome`, `/home`, `/tpa`, `/tpaccept`, `/back`, `/warp`, `/msg`, `/r`, `/fly`.
  - `permissions`: groups with wildcards and chat prefixes (`permissions.json`, `/group`).
  - `anticheat`: speed, fly and reach checks with vanilla's limits. It puts players back and never kicks unless
    you turn that on.
  - `pregen`: `/pregen <radius>`.
  - `backups`: hourly zips of the world.
  - `autotune`: lowers view and simulation distance while ticks are slow.
  - `status`: `/status`, `/tps` (TPS, tick-time percentiles, memory, chunks).
  - `lagtest`: `/lagtest` builds redstone lag machines for stress tests.
- **Gameplay:**
  - Vanilla-matching terrain from the seed, or `level-type = "flat"`.
  - Building and mining with drops.
  - Crafting (2×2 grid and crafting tables).
  - Chests, barrels, furnaces, blast furnaces and smokers.
  - Flowing water and lava, buckets, falling sand and gravel, growing crops.
  - Redstone: wire, torches, repeaters, observers, lamps, levers, buttons, pistons.
  - Mobs: cows, pigs, sheep, chickens, zombies, spiders, creepers.
  - Health, hunger, fall damage, armour, PvP, death and respawn.

## Benchmarks

Measured on an Intel Core i5-13600K (32 GB, Windows 11), NativeAOT build. The server is pinned to 8 logical CPUs and
the bots to the other cores. Settings: seed 42, view and simulation distance 8, compression 256. The bots are
headless protocol clients that log in, walk every tick and keep up with chunks like a vanilla client.

| | Motion Server |
|---|---|
| Startup, existing world (process start → listening) | **27 ms** |
| Idle memory, world loaded | **41 MB** RSS |
| 500 players walking | 20 TPS; median tick 8.6 ms, p99 15.5 ms; 199 MB RSS; 0.24 CPU cores |
| 1,000 players in **one chunk**, all walking, swinging, digging, placing, swapping armour, attacking, chatting | 20 TPS; median tick 4.7 ms, p99 22.7 ms; 345 MB peak RSS |
| 2,000 redstone lag machines (observer clocks, wire, pistons, lamps), 50 players watching | 20 TPS; median tick 1.3 ms; 74 MB |
| 10,000 players spread over 3,000 × 3,000 blocks, all acting | all 10,000 joined and stayed connected (no drops) while making 1.09 million swings, 327,000 digs and placements and 434,000 attacks in 160 s; 20 TPS up to about 6,000 online (median tick 25 ms), **7.6–10 TPS at 10,000** (median 40 ms, with long spikes); 2.9 GB RSS |

**Comparison with Pumpkin**, the Rust server, using its own published numbers
(<https://docs.pumpkinmc.org/about/benchmarks>, 2026-11-07; Ryzen 9 9950X, Linux, Minecraft 26.3):

| | Motion Server | Pumpkin (published) |
|---|---|---|
| Startup | 27 ms | 9.6–12.9 ms |
| Idle memory | 41 MB | 60.0 MiB |
| Memory with players | 199 MB at 500 | 1,156 MiB at 250 |

These aren't like-for-like: the hardware, operating systems, Minecraft versions and bots all differ, and Pumpkin
has more gameplay than Motion Server does today. Pumpkin wasn't downloaded or run for this. Full method and numbers:
[docs/SERVER.md](docs/SERVER.md#benchmarks).

## What doesn't work yet

- **Mobs:** only seven kinds, with simple straight-line path finding. No breeding, taming or shearing, and no
  skeletons (no projectiles yet).
- **Light:** not tracked server-side, so torches don't stop monster spawns.
- **Block entities:** only chests, barrels and furnaces. No hoppers, droppers, signs, brewing or enchanting. Dropped
  items aren't saved over a restart.
- **Redstone:** no comparators, hoppers, pressure plates, slime or honey contraptions, or quasi-connectivity.
- **Dimensions:** the overworld only, so no nether or end.
- **Chat:** messages go out unsigned (like servers with "no chat reports").
- **Versions:** only 1.21.11 clients.
- **Linux:** no NativeAOT build yet (the Linux zip is a self-contained JIT build).
- **Testing:** compatibility was tested with protocol bots and the Motion client, which validates every packet byte
  for byte. It wasn't tested with Mojang's own launcher; please report anything a vanilla client trips over.

## Issues

Use [Issues](https://github.com/REALJasonAU/MotionServer/issues) with the bug or feature template. Include the
version and the relevant part of `logs/latest.log`.
