package com.jeejeekay.easyskyblockisland.mixin;

import com.jeejeekay.easyskyblockisland.world.LayeredVoidChunkGenerator;
import net.minecraft.world.level.WorldGenLevel;
import net.minecraft.world.level.levelgen.structure.StructurePiece;
import net.minecraft.world.level.levelgen.structure.structures.StrongholdPieces;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.ModifyVariable;

/**
 * Builds strongholds whole in islands dimensions.
 * <p>
 * Most stronghold walls, floors and ceilings are drawn with {@code generateBox(..., true, ...)},
 * which only places a block where one is already there (so a stronghold that runs into a cave gets
 * holes instead of walls across the cave). In a void every one of those blocks is skipped, leaving
 * only stairs, doors, bars and room details floating in pieces. In a dimension that uses our
 * generator, that flag is turned off for stronghold pieces, so the whole stronghold is built.
 * Normal worlds and other structures are untouched.
 */
@Mixin(StructurePiece.class)
public abstract class StructurePieceMixin {

    @ModifyVariable(
            method = {
                    "generateBox(Lnet/minecraft/world/level/WorldGenLevel;Lnet/minecraft/world/level/levelgen/structure/BoundingBox;IIIIIIZLnet/minecraft/util/RandomSource;Lnet/minecraft/world/level/levelgen/structure/StructurePiece$BlockSelector;)V",
                    "generateBox(Lnet/minecraft/world/level/WorldGenLevel;Lnet/minecraft/world/level/levelgen/structure/BoundingBox;IIIIIILnet/minecraft/world/level/block/state/BlockState;Lnet/minecraft/world/level/block/state/BlockState;Z)V"
            },
            at = @At("HEAD"),
            argsOnly = true)
    private boolean easySkyblockIsland$wholeStrongholds(boolean onlyWhereSolid, WorldGenLevel level) {
        if (onlyWhereSolid
                && this.getClass().getEnclosingClass() == StrongholdPieces.class
                && level.getLevel().getChunkSource().getGenerator() instanceof LayeredVoidChunkGenerator) {
            return false;
        }
        return onlyWhereSolid;
    }
}
