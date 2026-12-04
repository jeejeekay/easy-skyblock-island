package com.jeejeekay.easyskyblockisland.island;

import net.minecraft.core.BlockPos;
import net.minecraft.core.Direction;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.tags.BlockTags;
import net.minecraft.world.level.block.Blocks;
import net.minecraft.world.level.block.state.BlockState;
import net.minecraft.world.phys.shapes.VoxelShape;

import javax.annotation.Nullable;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

/**
 * Finds the nearest place a player can stand: solid ground below, two free blocks for feet and
 * head, and nothing that hurts (lava, fire, magma, cactus, berry bushes, powder snow, ...).
 * Used when players are sent to an island, because they may have built over or dug out its spawn.
 */
public final class SafeSpot {

    private SafeSpot() {
    }

    /** The nearest safe spot within {@code radius} blocks of {@code origin}, or null if there is none. */
    @Nullable
    public static BlockPos find(ServerLevel level, BlockPos origin, int radius) {
        if (isSafe(level, origin)) {
            return origin;
        }
        List<BlockPos> candidates = new ArrayList<>();
        for (int dx = -radius; dx <= radius; dx++) {
            for (int dy = -radius; dy <= radius; dy++) {
                for (int dz = -radius; dz <= radius; dz++) {
                    candidates.add(origin.offset(dx, dy, dz));
                }
            }
        }
        // Closest first; moving up or down counts double, so the same level of the island wins.
        candidates.sort(Comparator.comparingInt(pos -> {
            int dx = pos.getX() - origin.getX();
            int dy = pos.getY() - origin.getY();
            int dz = pos.getZ() - origin.getZ();
            return dx * dx + dz * dz + 2 * dy * dy;
        }));
        for (BlockPos pos : candidates) {
            if (isSafe(level, pos)) {
                return pos;
            }
        }
        return null;
    }

    /** Whether a player's feet can go at {@code pos}. */
    public static boolean isSafe(ServerLevel level, BlockPos pos) {
        if (!level.getWorldBorder().isWithinBounds(pos) || pos.getY() <= level.getMinBuildHeight() || pos.getY() + 1 >= level.getMaxBuildHeight()) {
            return false;
        }
        BlockPos below = pos.below();
        BlockState floor = level.getBlockState(below);
        VoxelShape floorShape = floor.getCollisionShape(level, below);
        if (floorShape.isEmpty() || floorShape.max(Direction.Axis.Y) > 1.0 || !floor.getFluidState().isEmpty() || hurts(floor)) {
            return false; // nothing to stand on, a fence/wall (too tall), a fluid, or something harmful
        }
        BlockState feet = level.getBlockState(pos);
        if (feet.getCollisionShape(level, pos).max(Direction.Axis.Y) > 0.25 || !feet.getFluidState().isEmpty() || hurts(feet)) {
            return false; // carpets, snow layers and pressure plates are fine
        }
        BlockPos headPos = pos.above();
        BlockState head = level.getBlockState(headPos);
        return head.getCollisionShape(level, headPos).isEmpty() && head.getFluidState().isEmpty() && !hurts(head);
    }

    private static boolean hurts(BlockState state) {
        return state.is(BlockTags.FIRE) || state.is(BlockTags.CAMPFIRES) || state.is(Blocks.LAVA) || state.is(Blocks.MAGMA_BLOCK)
                || state.is(Blocks.CACTUS) || state.is(Blocks.SWEET_BERRY_BUSH) || state.is(Blocks.POWDER_SNOW)
                || state.is(Blocks.WITHER_ROSE) || state.is(Blocks.POINTED_DRIPSTONE) || state.is(Blocks.NETHER_PORTAL)
                || state.is(Blocks.END_PORTAL) || state.is(Blocks.END_GATEWAY);
    }
}
