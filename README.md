# Easy Skyblock Island

<img src="src/main/resources/logo.png" alt="Easy Skyblock Island" width="200">

A small Forge 1.20.1 mod that turns any dimension into a superflat-style void or ocean world and drops an island you built into it. It has one island per dimension, with no teams, invites, visiting or protection.

- **Generator:** each dimension gets a list of solid layers (or none) plus an optional liquid up to a sea level. With no layers and no liquid, it's a plain void.
- **Every dimension:** the overworld, Nether, End and any modded dimension can each be switched on or off. Modded dimensions are added to the config automatically, switched off.
- **Biomes:** keep the normal biomes, or give a whitelist or blacklist.
- **Islands you build:**
  1. Build the island.
  2. Place an **Island Spawn Marker** where players should stand, with the arrow facing where they should look.
  3. Mark two corners with the **Island Wand** (use **Island Boundary Markers** to mark corners in mid-air).
  4. Run `/esi save <name>`.

  Everything in the selection is saved: every block with its exact state, block contents (chests, signs, banners, ...) and entities (item frames, armour stands, paintings, animals). A chest on the island is the starting kit.
- **Placement:** an island goes either at spawn when the world is created, or at the spot where the first player arrives in that dimension (Nether portal, End platform, a rocket landing, and so on).
- **Portals:** a new Nether portal into an islands dimension is built on that dimension's island, not floating on an obsidian ledge in the void or the sea. Portals you build yourself still link the vanilla way.
- **Respawning:** without a bed or anchor you respawn on the start island, at the nearest safe spot to its spawn (solid ground, room to stand, no lava or fire), even if you've built over or dug out the spawn.
- **World type:** "Skyblock Islands" is added to the Create World screen and selected by default (this can be turned off). Its **Customize** button lets you pick which saved island each dimension gets, with a spinning 3D preview of each island (drag to turn it; chests and other block entities included).

## Building

The first time, run **`install.bat`** (Windows) or `./install.sh` (macOS/Linux). It installs JDK 17 and Git if they're missing. Forge 1.20.1 builds with Gradle 8.8, which can't run on Java 23 or newer.

Then run **`compile.bat`** (double-click it) or `./compile.sh`. The jar ends up in `dist/` as `easy_skyblock_island-forge-1.20.1-<version>.jar`, and the Gradle output in `dist/logs/`.

| Option | What it does |
|---|---|
| *(none)* | Builds this folder. Once the repo has `mc/*` branches for other Minecraft versions, builds every one of them instead, each in its own folder under `.build/`. |
| `1.21.1` | Builds only the `mc/1.21.1` branch. |
| `--here` | Builds this folder, including changes you haven't committed. |
| `--mods "<folder>"` | Also installs the jar into that `mods` folder, replacing the old one. Close Minecraft first. |

Every push to GitHub is also built by GitHub Actions (the **Actions** tab); the jar is under each run's **Artifacts**.

## Using it

1. Create a world with the **Skyblock Islands** world type. Use **Customize** to change the islands if you like.
2. On a dedicated server, set `level-type=easy_skyblock_island\:islands` in `server.properties` before the world is generated.

Only worlds created with this world type are affected. Each world copies the settings into `<world>/easy_skyblock_island.json` the moment it's created, and the islands it uses into `<world>/easy_skyblock_island_islands/`. Editing the global config afterwards doesn't reshape existing worlds; to change a world, edit its own copy and restart it. Generator changes only affect chunks that haven't been generated yet.

### Commands

| Command | Permission | What it does |
|---|---|---|
| `/esi save <name>` | op | Saves the Island Wand selection as `config/easy_skyblock_island/islands/<name>.nbt`: blocks with their states, block contents and entities (not players). Air isn't saved, so a placed island never carves a hole in water or terrain. |
| `/esi list` | anyone | Lists saved islands. |
| `/esi place <name> [pos]` | op | Places an island with its spawn marker at the position, for testing. |
| `/esi status` | anyone | Shows the generator and island for the current dimension. |

### Island Wand

- Use it on a block to set corner 1.
- Sneak and use it on a block to set corner 2.
- Sneak and use it in the air to clear both corners.

While you hold the wand, the selection is drawn as an outline.

### Island Boundary Marker

- A block for marking corners out in the void. Use it while not looking at a block and it's placed two blocks in front of you, in mid-air.
- Click it with the Island Wand like any other block. It is never saved into an island.

Air of any kind (including cave air) and structure voids aren't saved either, so a placed island only replaces blocks where it actually has blocks; water or terrain around and inside it stays.

### Island Spawn Marker

- Players appear standing on the marker, facing its arrow.
- The marker is removed when the island is placed.
- If an island has no marker, players appear on top of its centre.

When an island is placed, it never overwrites solid blocks that are already there, such as a Nether portal frame or the End platform. Air, water and other replaceable blocks are overwritten.

## Bundled islands

| Island | What it is |
|---|---|
| `default` | The overworld start island: grass and dirt with an oak tree and a starting chest. |
| `classic` | Grass and dirt with an oak tree and a starting chest (7×8). |
| `coastalcrescent` | A larger island of grass and sand with an oak tree and a starting chest (21×21). |
| `lottasaplings` | A small grass island with dark oak, jungle, birch, spruce and bamboo saplings and a starting chest. |
| `nether` | The Nether island: crimson and warped nylium halves, fungi, soul sand with nether wart, netherrack underside. |

Pick any of them per dimension under **Customize**, or set `island.template` in the config. Your own saved islands appear alongside them.

## Configuration

The config file is `config/easy_skyblock_island/config.json`. The defaults are:

- **Overworld:** a void with the `default` island at spawn. Strongholds generate (and nothing else), floating in the void, so Eyes of Ender lead to an End portal.
  For an ocean world instead, set the generator to `"layers": "minecraft:bedrock,31*minecraft:deepslate,32*minecraft:stone,3*minecraft:sand"`, `"liquid": "minecraft:water"`, `"sea_level": 63`.
- **Nether:** a void with the `nether` island at the first portal. That island is crimson nylium on one half and warped nylium on the other, with both fungi, soul sand with nether wart, and a netherrack underside. Nether fortresses generate, floating in the void, for blaze rods and wither skeleton skulls.
- **End:** vanilla, but set up so switching it on gives a void End that still has its pillars and return gateway.

```jsonc
{
  "make_default_world_type": true,
  "safe_spawn_radius": 8,         // how far around an island's spawn to look for a safe place to respawn
  "dimensions": {
    "minecraft:overworld": {
      "enabled": true,              // false = this mod leaves the dimension alone
      "replace_generator": true,    // false = keep normal terrain (the biome list still applies)
      "generator": {
        "layers": "",               // bottom first, e.g. "minecraft:bedrock,31*minecraft:deepslate"; "" = no floor (void)
        "layers_bottom_y": null,    // null = bottom of the dimension
        "liquid": "",               // e.g. "minecraft:water"; "" = no sea
        "liquid_bottom_y": null,    // null = bottom of the dimension
        "sea_level": null           // liquid fills up to sea_level - 1; null = the dimension's normal sea level
      },
      "biomes": {
        "use_list": false,          // false = normal biomes
        "list_is_whitelist": true,  // true = only these, false = all except these
        "list": ["minecraft:plains", "#minecraft:is_forest", "biomesoplenty:*"],
        "checkerboard_size": 3      // patch size when listed biomes aren't native to the dimension
      },
      "features": {                 // trees, ores, flowers, lakes, ...
        "generate": false,
        "list_is_whitelist": false,
        "list": []
      },
      "structures": {               // villages, fortresses, ...
        "generate": true,
        "list_is_whitelist": true,
        "list": ["minecraft:stronghold"] // structure ids, structure set ids, "#tags" or "modid:*"
      },
      "island": {
        "template": "default",      // file name in config/easy_skyblock_island/islands, "" = none
        "placement": "spawn",       // "spawn" or "first_arrival"
        "y": null,                  // y of the spawn marker; null = on the surface (spawn) / the arrival point (first_arrival)
        "x": 0,                     // spawn placement only
        "z": 0,
        "portals_on_island": true   // new Nether portals into this dimension are built on its island
      }
    }
  }
}
```

### Notes

- **Biomes:** a whitelist of biomes that are native to the dimension keeps the vanilla climate layout, so the listed biomes spread into the gaps. Biomes from elsewhere fall back to a checkerboard. Mixing biomes from different dimensions can upset feature ordering, so prefer native biomes when features are on.
- **A sea with no floor works**, because liquid placed during generation doesn't flow. If you break a block at the bottom edge of the sea, though, water will start falling into the void below. Add a floor layer (`"minecraft:barrier"` or `"minecraft:bedrock"`) if that matters.
- **Placement:**
  - With `spawn`, the island is placed at x/z when the world is created. New players start on the overworld's spawn island if it has one, otherwise on the first dimension that does.
  - Players who die without a bed or anchor go back to that island, at the nearest safe spot within `safe_spawn_radius` blocks of its spawn. Beds, anchors and `/spawnpoint` work as normal.
  - With `first_arrival`, the island is placed under the first player to enter the dimension. Set `y` for dimensions where you arrive mid-air, such as Ad Astra planets.
- **Structures in a void or ocean:** strongholds and fortresses generate where vanilla would put them, so in a void they float, and in an ocean world a stronghold may be partly underwater. Strongholds are built whole in islands dimensions (vanilla only builds their walls where there's already solid ground, which leaves a void stronghold in loose pieces).
- **The End:** if you switch the End on with `features` off, leave `minecraft:end_spike` and `minecraft:end_gateway_return` in the whitelist so the dragon fight still works.

## License

MIT
