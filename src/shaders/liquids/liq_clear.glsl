#[compute]
#version 450

// liq_clear: stage 1 of the substep (liquids design 2026-11-02, 6.1), the
// transcription of LiqClear.run (src/liquids/twin/stage_clear.gd), bit-equal
// to it: zeroes the per-substep scratch that stages 2 and 3b accumulate
// into, the six face accumulators, the nine per-cell sum words and the
// per-substance amount scratch cell_sub_amount, and the changed flag this
// substep writes, changed[flag]. The escaped sums and the spigot sums are
// not scratch and are left alone, as the twin leaves them.
//
// One invocation per node (x, y) of the grid, x from 0 to width and y from
// 0 to height: it owns the u face u_index(x, y) where y < height, the v
// face v_index(x, y) where x < width, and the cell (x, y) with its sub_cap
// entries of cell_sub_amount where both hold. Order-free (exact S1, P3):
// no word is written by two invocations, and the one word that belongs to
// no node, changed[flag], is written by the invocation of node (0, 0)
// alone; every word written is 0 whatever the buffers held.

layout(local_size_x = 16, local_size_y = 16, local_size_z = 1) in;

layout(push_constant, std430) uniform Constants {
    int width; int height; int sub_cap; int capacity;
    int run_seed_lo; int run_seed_hi;
    int substeps_per_tick; int vel_cap_q; int gravity_substep_q;
    int weight_shift; int inv_rho_shift; int fluid_fill_q;
    int density_stiffness_q; int p_settle_q; int visc_rate_den;
    int flip_num; int flip_den; int rest_speed_q; int liq_min_q;
    int spawn_amount_q; int spigot_spread_q; int t_ambient_q;
    int merge_slots; int merge_above; int split_below;
    int split_offset_q; int part; int reserved_1;
} k;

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

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc af5bfbe62ac0d9dba2067bbba9daacf5

// LiqClear.run
void main() {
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
        for (int sub = 0; sub < k.sub_cap; sub++) {
            cell_sub_amount[c * k.sub_cap + sub] = 0;
        }
    }
    if (x == 0 && y == 0) {
        changed[sc.flag] = 0;
    }
}
