#[compute]
#version 450

// liq_normalise: the two grid stages that turn the particles' sums into
// fields (liquids design 2026-11-02, 6.1 stages 3 and 3c; section 4; bounds
// B1, B4 and B5; rulings R11, R23 and R24), each the transcription of its
// twin class and bit-equal to it, selected by the push block's `part`:
//   part 0  LiqNormalise.run (src/liquids/twin/stage_normalise.gd), stage
//           3: a face's velocity is its two-word sum of vel * weight over
//           its weight sum, divided by orientation (B5), 0 where the
//           weight is 0; a cell's fill_liquid and fill_all are its two
//           amount sums, and dominant the substance id with the largest of
//           its sub_cap entries of cell_sub_amount, the lower id on a tie,
//           0 where every entry is 0;
//   part 1  LiqDensity.run (src/liquids/twin/stage_density.gd), stage 3c:
//           mass is the two-word mass sum of stage 3b shifted down by
//           FRAC_SHIFT once, rho = mass * FRAC_ONE / fill_all (0 for an
//           empty cell), inv_rho = (FRAC_ONE << INV_RHO_SHIFT) / rho (0
//           where rho is 0), and the type TYPE_WALL where the obstacle
//           mask is 1, else TYPE_FLUID where fill_all >= FLUID_FILL_Q,
//           else TYPE_AIR.
// The density fields were stage 3's until ruling R24 moved the mass sum
// behind the dominant substance, which is why the two share this file;
// stage 3b (liq_p2g, part 1) runs between them.
//
// One invocation per node (x, y), x from 0 to width and y from 0 to
// height: in part 0 it owns the u face u_index(x, y) where y < height, the
// v face v_index(x, y) where x < width and the cell (x, y) where both hold;
// in part 1 the cell. Order-free (exact S1, P3): an invocation writes only
// the words of its own faces and cell, and what it reads, the sums of the
// dispatches before it, no invocation of this dispatch writes (fill_all is
// written in part 0 and read in part 1, two dispatches).
//
// A substep the solver sleeps through runs no stage (design 6.4): every
// invocation returns first when idle() holds (liquid_grid.glslinc), before
// it reads or writes a word of the state.

layout(local_size_x = 16, local_size_y = 16, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer AccULo { int acc_u_lo[]; };
layout(set = 0, binding = 1, std430) restrict readonly buffer AccUHi { int acc_u_hi[]; };
layout(set = 0, binding = 2, std430) restrict readonly buffer AccUW { int acc_u_w[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer AccVLo { int acc_v_lo[]; };
layout(set = 0, binding = 4, std430) restrict readonly buffer AccVHi { int acc_v_hi[]; };
layout(set = 0, binding = 5, std430) restrict readonly buffer AccVW { int acc_v_w[]; };
layout(set = 0, binding = 6, std430) restrict buffer U { int u[]; };
layout(set = 0, binding = 7, std430) restrict buffer V { int v[]; };
layout(set = 0, binding = 8, std430) restrict readonly buffer CellAmountLiquid { int cell_amount_liquid[]; };
layout(set = 0, binding = 9, std430) restrict readonly buffer CellAmountAll { int cell_amount_all[]; };
layout(set = 0, binding = 10, std430) restrict readonly buffer CellSubAmount { int cell_sub_amount[]; };
layout(set = 0, binding = 11, std430) restrict buffer FillLiquid { int fill_liquid[]; };
layout(set = 0, binding = 12, std430) restrict buffer FillAll { int fill_all[]; };
layout(set = 0, binding = 13, std430) restrict buffer Dominant { int dominant[]; };
layout(set = 0, binding = 14, std430) restrict readonly buffer CellMassLo { int cell_mass_lo[]; };
layout(set = 0, binding = 15, std430) restrict readonly buffer CellMassHi { int cell_mass_hi[]; };
layout(set = 0, binding = 16, std430) restrict readonly buffer Obstacle { int obstacle[]; };
layout(set = 0, binding = 17, std430) restrict buffer Mass { int mass[]; };
layout(set = 0, binding = 18, std430) restrict buffer Rho { int rho[]; };
layout(set = 0, binding = 19, std430) restrict buffer InvRho { int inv_rho[]; };
layout(set = 0, binding = 20, std430) restrict buffer Type { int type[]; };
layout(set = 0, binding = 21, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 22, std430) restrict readonly buffer Driver { int driver[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc 419d95e2795ff7615a136e2e45e03ba8
#define LIQUID_GRID_DRIVER
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc ed4ae319780edc34f06ac084eb8356cb

// LiqNormalise._faces for one face: the oriented quotient of the two words
// by the weight sum, 0 where the sum is 0.
int face_velocity(int hi, int lo, int weight) {
    int value = 0;
    if (weight != 0) {
        value = div_oriented64(hi, uint(lo), weight);
    }
    return value;
}

// LiqNormalise.run for the node (x, y)
void normalise(int x, int y) {
    int w = k.width;
    int h = k.height;
    if (y < h) {
        int f = y * (w + 1) + x;
        u[f] = face_velocity(acc_u_hi[f], acc_u_lo[f], acc_u_w[f]);
    }
    if (x < w) {
        int f = y * w + x;
        v[f] = face_velocity(acc_v_hi[f], acc_v_lo[f], acc_v_w[f]);
    }
    if (x < w && y < h) {
        int c = y * w + x;
        fill_liquid[c] = cell_amount_liquid[c];
        fill_all[c] = cell_amount_all[c];
        int best = 0;
        int best_amount = 0;
        for (int sub = 0; sub < k.sub_cap; sub++) {
            int a = cell_sub_amount[c * k.sub_cap + sub];
            if (a > best_amount) {
                best = sub;
                best_amount = a;
            }
        }
        dominant[c] = best;
    }
}

// LiqDensity.run for the cell (x, y)
void density(int x, int y) {
    if (x >= k.width || y >= k.height) {
        return;
    }
    int c = y * k.width + x;
    int all_fill = fill_all[c];
    // The mass word (LiqDensity; ruling R147 of 2026-11-12): the two-word
    // sum of stage 3b shifted once, of which the low word is kept. It
    // leans on the cell's whole fill, every key together, times the
    // largest density loaded in the cell. What holds it a word: the table
    // check's term on a portion at the bound (LiquidTableRange: 32 *
    // density_q inside a signed word), for a cell whose whole fill is at
    // or under that bound; above the bound the bridge's build says so at
    // the tick's boundary and nothing holds the word, and between two
    // boundaries nothing measures a cell. Where the twin's store stops on
    // its assert this stage stores the low word.
    uint m = shr64(uint(cell_mass_hi[c]), uint(cell_mass_lo[c]), uint(FRAC_SHIFT));
    mass[c] = int(m);
    uint r = 0u;
    if (all_fill > 0) {
        r = mul_div_u(m, uint(FRAC_ONE), uint(all_fill));
    }
    rho[c] = int(r);
    // inv_rho, 2^36 / rho, is a signed word for rho above 32. For a table a
    // solver took by setup, the table check refuses a carried substance
    // under density_q 131 (LiquidTableRange.DENSITY_MIN_Q, rulings R148 and
    // R152 of 2026-11-12; until them the premise was the lightest substance
    // of the data, steam, ruling R11; a state that is uploaded carries its
    // own columns and is not asked), which keeps a cell's rho at 65 or
    // more, an inv_rho of at most 1_057_222_719, and a FLUID cell's at 129
    // or more, at most 532_709_121: what stage 8's weight sum asks. The
    // tick parity runs both on a device (its edge scenes). Under the edge
    // the twin's store stops on its assert; this stage stores the
    // quotient's unsigned word for rho from 17 to 32, and under 17 a word
    // the division's rounds leave that is not the quotient's.
    uint inv = 0u;
    if (r > 0u) {
        uint one_hi;
        uint one_lo;
        umulExtended(uint(FRAC_ONE), 1u << uint(k.inv_rho_shift), one_hi, one_lo);
        inv = udiv64_32(one_hi, one_lo, r);
    }
    inv_rho[c] = int(inv);
    int t = TYPE_AIR;
    if (obstacle[c] == 1) {
        t = TYPE_WALL;
    } else if (all_fill >= k.fluid_fill_q) {
        t = TYPE_FLUID;
    }
    type[c] = t;
}

void main() {
    if (idle()) {
        return;
    }
    int x = int(gl_GlobalInvocationID.x);
    int y = int(gl_GlobalInvocationID.y);
    if (x > k.width || y > k.height) {
        return;
    }
    if (k.part == 0) {
        normalise(x, y);
    } else {
        density(x, y);
    }
}
