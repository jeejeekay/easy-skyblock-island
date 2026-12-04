# Changelog

## 1.0.0 (Forge 1.20.1)
First release.

- Superflat-style void (or ocean, or layered) worlds for any dimension (overworld, Nether, End, modded), each switched on or off, with layers, a liquid and a sea level.
- Biome whitelist/blacklist; feature and structure filters by id, `#tag` or `modid:*`.
- Islands you build and save in game: Island Wand, Island Spawn Marker, Island Boundary Marker, `/esi save`, `/esi list`, `/esi place`, `/esi status`. Saves blocks with their states, block contents (chests are the starting kit) and entities.
- Islands placed at spawn when the world is created, or where the first player arrives in a dimension.
- New Nether portals into an islands dimension are built on its island.
- Respawning without a bed or anchor puts you at the nearest safe spot on the start island.
- "Skyblock Islands" world type, selected by default, with a picker and spinning 3D island preview under Customize.
- Defaults: void overworld with strongholds; void Nether with fortresses and its own island; End unchanged. Only those two structures generate.
- Bundled islands: `default`, `classic`, `coastalcrescent`, `lottasaplings`, `nether`. Every overworld island's starting chest has a lava bucket and ice.
- New Island Wand and Boundary Marker textures.
- Strongholds are built whole in islands dimensions instead of loose floating pieces.
- Each world keeps its own copy of the settings and islands.
