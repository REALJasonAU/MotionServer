# Motion Server on Pterodactyl

The egg is `pterodactyl/egg-motion-server.json` (PTDL_v2). It's in the public repository
<https://github.com/REALJasonAU/MotionServer> and attached to every release.

## Install the egg

1. In the panel: **Admin → Nests**, pick a nest (or create one called *Minecraft*), then **Import Egg**. Choose
   `egg-motion-server.json`.
2. **Admin → Servers → Create New**: choose the nest and the *Motion Server* egg. Give it an allocation (the port
   players connect to) and memory. 512 MB is plenty for a small server; see the benchmarks in the README for more
   players.
3. Pick the variables (below) and create the server. The install script runs in `ghcr.io/pterodactyl/installers:debian`:
   - It downloads the linux-x64 zip of the chosen release from GitHub, plus the release's `SHA256SUMS.txt`.
   - It refuses to install if the zip's SHA-256 doesn't match.
   - It unpacks the zip and writes `eula.txt` with `eula=false`.
4. Start it. On the first start the server downloads Mojang's 1.21.11 client jar (about 30 MB) into `cache/`.
   It only reads the jar's data, never runs it.

## The EULA

Hosting a Minecraft server needs the server owner to agree to Mojang's EULA (<https://aka.ms/MinecraftEULA>).
The egg never agrees for you. Until you do, the server prints vanilla's "You need to agree to the EULA" message
and stops. To agree, do one of these:

- Set the **Accept Mojang's EULA** variable to `true`.
- Accept in the panel's EULA pop-up (the egg turns on Pterodactyl's `eula` feature, which writes `eula=true` when
  you click accept).
- Edit `eula.txt` yourself.

## Variables

| Variable | Default | |
|---|---|---|
| `VERSION` | `latest` | release to install (`latest` or a tag like `v0.1.0`); reinstall to change |
| `EULA` | `false` | `true` only if you agree to Mojang's EULA |
| `MOTION_SERVER_MOTD` | `&bA Motion Server` | server-list text (`&` colours, `\n` for line 2) |
| `MOTION_SERVER_MAX_PLAYERS` | 100 | |
| `MOTION_SERVER_ONLINE_MODE` | true | Mojang account checks; `false` only behind a proxy |
| `MOTION_WORLD_VIEW_DISTANCE` | 10 | |
| `MOTION_WORLD_SIMULATION_DISTANCE` | 8 | |
| `MOTION_WORLD_GAMEMODE` | survival | |
| `MOTION_MODS_ESSENTIALS`, `_PERMISSIONS`, `_ANTICHEAT`, `_PREGEN`, `_BACKUPS`, `_AUTOTUNE`, `_STATUS`, `_LAGTEST` | true | built-in mods |

Any `motion-server.toml` key can be set the same way: `MOTION_<SECTION>_<KEY>`, with the key's dashes written as
underscores. For example, `MOTION_WORLD_SPAWN_PROTECTION=16` sets `[world] spawn-protection`. Environment values
win over the file. Everything else stays editable in `motion-server.toml` in the file manager.

## How the egg runs it

- **Image:** `ghcr.io/pterodactyl/yolks:debian`. The Linux build is a single self-contained file, so no Java and no
  .NET install is needed.
- **Startup:** `./motion-server --host 0.0.0.0 --port {{SERVER_PORT}}`. The panel also rewrites `port`/`host` in
  `motion-server.toml`.
- **Ready:** the panel marks the server running when it prints ` listening on `.
- **Stop:** `stop` (it saves the world and exits).
- **Console:** type commands without the slash (`op Name`, `whitelist add Name`, `status`, `save-all`).

## Checked

- `ServerPterodactylTests` checks the egg's structure:
  - it's PTDL_v2;
  - the port, ready string and stop command match the server;
  - every variable maps to a real config key;
  - the EULA defaults to false;
  - the install script checks SHA-256 and never writes `eula=true`.
- The install script was dry-run with Git Bash on Windows:
  - against a local stand-in for the GitHub API: it installed the server and wrote `eula=false`, and it refused a
    tampered zip (SHA-256 mismatch);
  - against the published v0.1.0 release, both `VERSION=latest` and `VERSION=v0.1.0`: installed, `eula=false`.

**Not tested:** a real Pterodactyl panel and Wings, and a Linux container (neither is available on the machine this
was built on).
