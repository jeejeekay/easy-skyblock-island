package com.jeejeekay.easyskyblockisland.mixin;

import com.jeejeekay.easyskyblockisland.island.IslandPortals;
import net.minecraft.core.BlockPos;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.world.level.portal.PortalForcer;
import org.spongepowered.asm.mixin.Final;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Shadow;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.ModifyVariable;

/**
 * When vanilla has to build a new Nether portal, it searches for ground around the position it's
 * given. In an islands dimension that position is moved to the island (see {@link IslandPortals}).
 */
@Mixin(PortalForcer.class)
public abstract class PortalForcerMixin {

    @Shadow
    @Final
    private ServerLevel level;

    @ModifyVariable(method = "createPortal", at = @At("HEAD"), argsOnly = true)
    private BlockPos easySkyblockIsland$buildOnIsland(BlockPos pos) {
        return IslandPortals.portalOrigin(this.level, pos);
    }
}
