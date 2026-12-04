package com.jeejeekay.easyskyblockisland.island;

import com.jeejeekay.easyskyblockisland.EasySkyblockIsland;
import com.jeejeekay.easyskyblockisland.config.EsiConfig;
import com.jeejeekay.easyskyblockisland.event.ServerEvents;
import com.jeejeekay.easyskyblockisland.world.WorldSetup;
import net.minecraft.core.BlockPos;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.util.Mth;

/**
 * Puts new Nether portals on the dimension's island. Called from {@code PortalForcerMixin} when
 * vanilla has found no portal to link to and is about to build one. Vanilla looks for flat ground
 * within 16 blocks of the spot it's given, and in a void or ocean there's none, so it builds a
 * floating portal on an obsidian ledge. We hand it the island's spawn instead, so it finds the
 * island's ground. If the dimension's island hasn't been placed yet (first arrival), it's placed
 * here first, at the spot the portal would have gone.
 * <p>
 * Portals players build themselves still link the vanilla way, since this only runs when no
 * portal is found.
 */
public final class IslandPortals {

    private IslandPortals() {
    }

    public static BlockPos portalOrigin(ServerLevel level, BlockPos pos) {
        try {
            EsiConfig.Dimension settings = WorldSetup.settings(level.dimension());
            if (settings == null || !settings.enabled || !settings.island.portalsOnIsland || settings.island.template.isBlank()) {
                return pos;
            }
            String id = level.dimension().location().toString();
            IslandSavedData data = IslandSavedData.get(level.getServer());
            IslandPlacer.Placed island = data.island(id);
            if (island == null) {
                if (!EsiConfig.hasArrivalIsland(settings)) {
                    return pos;
                }
                // Keep the island low enough for a portal to fit under the dimension's logical height (128 in the Nether).
                int top = Math.min(level.getMaxBuildHeight(), level.getMinBuildHeight() + level.getLogicalHeight()) - 12;
                BlockPos at = new BlockPos(pos.getX(), Mth.clamp(pos.getY(), level.getMinBuildHeight() + 8, top), pos.getZ());
                island = ServerEvents.placeIsland(level, settings, at, false);
                if (island == null) {
                    return pos;
                }
                data.setIsland(id, island);
            }
            return island.spawn();
        } catch (RuntimeException e) {
            EasySkyblockIsland.LOGGER.error("Couldn't move a new portal onto the island in {}", level.dimension().location(), e);
            return pos;
        }
    }
}
