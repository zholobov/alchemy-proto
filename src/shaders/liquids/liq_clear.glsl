#[compute]
#version 450

// liq_clear: stage 1 of the substep (liquids design 2026-11-02, 6.1), the
// transcription of LiqClear.run (src/liquids/twin/stage_clear.gd), bit-equal
// to it: zeroes the per-substep scratch that stages 2 and 3b accumulate
// into, the six face accumulators, the nine per-cell sum words, the
// per-substance amount scratch cell_sub_amount and, at the same entries,
// its sum over liquid and sediment alone, cell_sub_condensed (S19 of the
// settling design's amendment 1, 2026-12-14), and stage 3b's slab bank,
// cell_slab_amount (S25 of the same amendment), the liquid at rest of a
// cell, rest_liquid (its S21), and the changed flag this substep writes,
// changed[flag]. The escaped sums and the spigot sums are not scratch and
// are left alone, as the twin leaves them; p_air is no sum and stage 3c
// writes it whole (liq_normalise part 1).
//
// One invocation per node (x, y) of the grid, x from 0 to width and y from
// 0 to height: it owns the u face u_index(x, y) where y < height, the v
// face v_index(x, y) where x < width, and the cell (x, y) with its word of
// rest_liquid and its sub_cap entries of cell_sub_amount,
// cell_sub_condensed and cell_slab_amount where both hold. Order-free
// (exact S1, P3): no word is written by two invocations, and the one word
// that belongs to no node, changed[flag], is written by the invocation of
// node (0, 0) alone; every word written is 0 whatever the buffers held.
//
// A substep the solver sleeps through runs no stage (design 6.4): every
// invocation returns first when idle() holds (liquid_grid.glslinc), before
// it reads or writes a word of the state.

layout(local_size_x = 16, local_size_y = 16, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 1, std430) restrict buffer Changed { int changed[]; };
layout(set = 0, binding = 2, std430) restrict buffer AccULo { int acc_u_lo[]; };
layout(set = 0, binding = 3, std430) restrict buffer AccUHi { int acc_u_hi[]; };
layout(set = 0, binding = 4, std430) restrict buffer AccUW { int acc_u_w[]; };
layout(set = 0, binding = 5, std430) restrict buffer AccVLo { int acc_v_lo[]; };
layout(set = 0, binding = 6, std430) restrict buffer AccVHi { int acc_v_hi[]; };
layout(set = 0, binding = 7, std430) restrict buffer AccVW { int acc_v_w[]; };
layout(set = 0, binding = 8, std430) restrict buffer CellAmountLiquid { int cell_amount_liquid[]; };
layout(set = 0, binding = 9, std430) restrict buffer CellAmountAll { int cell_amount_all[]; };
layout(set = 0, binding = 10, std430) restrict buffer CellMassLo { int cell_mass_lo[]; };
layout(set = 0, binding = 11, std430) restrict buffer CellMassHi { int cell_mass_hi[]; };
layout(set = 0, binding = 12, std430) restrict buffer CellEnergyLo { int cell_energy_lo[]; };
layout(set = 0, binding = 13, std430) restrict buffer CellEnergyHi { int cell_energy_hi[]; };
layout(set = 0, binding = 14, std430) restrict buffer CellViscLo { int cell_visc_lo[]; };
layout(set = 0, binding = 15, std430) restrict buffer CellViscHi { int cell_visc_hi[]; };
layout(set = 0, binding = 16, std430) restrict buffer CellViscW { int cell_visc_w[]; };
layout(set = 0, binding = 17, std430) restrict buffer CellSubAmount { int cell_sub_amount[]; };
layout(set = 0, binding = 18, std430) restrict buffer CellSubCondensed { int cell_sub_condensed[]; };
layout(set = 0, binding = 19, std430) restrict buffer RestLiquid { int rest_liquid[]; };
layout(set = 0, binding = 20, std430) restrict buffer CellSlabAmount { int cell_slab_amount[]; };
layout(set = 0, binding = 21, std430) restrict readonly buffer Driver { int driver[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#define LIQUID_GRID_DRIVER
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc d3634fd7758421b3683b16246e70270a

// LiqClear.run
void main() {
    if (idle()) {
        return;
    }
    int x = int(gl_GlobalInvocationID.x);
    int y = int(gl_GlobalInvocationID.y);
    int w = k.width;
    int h = k.height;
    if (x > w || y > h) {
        return;
    }
    if (y < h) {
        int f = y * (w + 1) + x;
        acc_u_lo[f] = 0;
        acc_u_hi[f] = 0;
        acc_u_w[f] = 0;
    }
    if (x < w) {
        int f = y * w + x;
        acc_v_lo[f] = 0;
        acc_v_hi[f] = 0;
        acc_v_w[f] = 0;
    }
    if (x < w && y < h) {
        int c = y * w + x;
        cell_amount_liquid[c] = 0;
        cell_amount_all[c] = 0;
        cell_mass_lo[c] = 0;
        cell_mass_hi[c] = 0;
        cell_energy_lo[c] = 0;
        cell_energy_hi[c] = 0;
        cell_visc_lo[c] = 0;
        cell_visc_hi[c] = 0;
        cell_visc_w[c] = 0;
        rest_liquid[c] = 0;
        for (int sub = 0; sub < k.sub_cap; sub++) {
            cell_sub_amount[c * k.sub_cap + sub] = 0;
            cell_sub_condensed[c * k.sub_cap + sub] = 0;
            cell_slab_amount[c * k.sub_cap + sub] = 0;
        }
    }
    if (x == 0 && y == 0) {
        changed[flag_word()] = 0;
    }
}
