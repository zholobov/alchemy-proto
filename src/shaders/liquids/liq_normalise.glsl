#[compute]
#version 450

// liq_normalise: the two grid stages that turn the particles' sums into
// fields (liquids design 2026-11-02, 6.1 stages 3 and 3c; section 4; bounds
// B1, B4 and B5; rulings R11, R23 and R24; the settling design's amendment
// 1 of 2026-12-14, S19, S22 and S25 with its calls C19 and C23, bounds N10,
// N11 and N15), each the transcription of its twin class and bit-equal to
// it, selected by the push block's `part`:
//   part 0  LiqNormalise.run (src/liquids/twin/stage_normalise.gd), stage
//           3: a face's velocity is its two-word sum of vel * weight over
//           its weight sum, divided by orientation (B5), 0 where the
//           weight is 0; a cell's fill_liquid and fill_all are its two
//           amount sums, and dominant the substance id with the largest of
//           its sub_cap entries of the sums ranked, the lower id on a tie,
//           0 where every entry is 0: cell_sub_condensed, liquid and
//           sediment alone, where the cell holds any (cell_amount_liquid
//           above 0), and cell_sub_amount, every kind, where it holds gas
//           alone (S19, which amends R23's ranking over every kind);
//   part 1  LiqDensity.run (src/liquids/twin/stage_density.gd), stage 3c,
//           in this order per cell: where fill_liquid is above 0, the
//           thrust of the cell's liquid (S25, steps 2 to 4) is added to the
//           two mass words stage 3b left, and the words are stored
//           (slabs_density below: the cell's slabs gathered from the bank
//           cell_slab_amount in slab_order, their total formed from them,
//           the density of the liquid taken as stratified, rho_liquid,
//           times fill_liquid); then mass is the two words shifted down by
//           FRAC_SHIFT once, rho = mass * FRAC_ONE / fill_all (0 for an
//           empty cell), inv_rho = (FRAC_ONE << INV_RHO_SHIFT) / rho (0
//           where rho is 0), and the type TYPE_WALL where the obstacle
//           mask is 1, else TYPE_FLUID where fill_all >= FLUID_FILL_Q,
//           else TYPE_AIR (type_of); then p_air, the pressure a pressing
//           AIR cell stands at to stages 8 and 9 (S22,
//           LiqDensity.air_pressure): 0 unless the cell is AIR, holds
//           liquid at rest (rest_liquid, stage 2's sum), has an inv_rho
//           above 0 and is borne (the cell below is off the grid, an
//           obstacle or FLUID), else the weight of its liquid at rest
//           over its inv_rho.
// The density fields were stage 3's until ruling R24 moved the mass sum
// behind the dominant substance, which is why the two share this file;
// stage 3b (liq_p2g, part 1) runs between them.
//
// One invocation per node (x, y), x from 0 to width and y from 0 to
// height: in part 0 it owns the u face u_index(x, y) where y < height, the
// v face v_index(x, y) where x < width and the cell (x, y) where both hold;
// in part 1 the cell. Order-free (exact S1, P3): an invocation writes only
// the words of its own faces and cell, and what it reads, the sums of the
// dispatches before it, no invocation of this dispatch writes, but for its
// own cell's two mass words in part 1, which it reads before it stores
// them (fill_all is written in part 0 and read in part 1, two
// dispatches). The one read of
// another cell's words, part 1's judgement of the cell below for p_air,
// reads that cell's obstacle mask and fill_all, which part 1 does not
// write, and forms its type through type_of, the function that forms the
// cell's own type: the twin's second walk reads type[below] once every
// type is written, and an invocation may not read another cell's type in
// the dispatch that writes it. The re-read rule (ruling R165): part 1
// reads the cell's two mass words once, before it stores them, and forms
// mass, rho, inv_rho, the type and p_air from the values it holds, never
// from a word it has stored.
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
layout(set = 0, binding = 14, std430) restrict buffer CellMassLo { int cell_mass_lo[]; };
layout(set = 0, binding = 15, std430) restrict buffer CellMassHi { int cell_mass_hi[]; };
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
layout(set = 0, binding = 23, std430) restrict readonly buffer CellSubCondensed { int cell_sub_condensed[]; };
layout(set = 0, binding = 24, std430) restrict readonly buffer CellSlabAmount { int cell_slab_amount[]; };
layout(set = 0, binding = 25, std430) restrict readonly buffer SlabOrder { int slab_order[]; };
layout(set = 0, binding = 26, std430) restrict readonly buffer SubstanceDensity { int substance_density[]; };
layout(set = 0, binding = 27, std430) restrict readonly buffer RestLiquid { int rest_liquid[]; };
layout(set = 0, binding = 28, std430) restrict buffer PAir { int p_air[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#define LIQUID_GRID_DRIVER
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc e3e230612a0b823dd402c30c37ef8f86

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
        int liquid = cell_amount_liquid[c];
        fill_liquid[c] = liquid;
        fill_all[c] = cell_amount_all[c];
        int best = 0;
        int best_amount = 0;
        for (int sub = 0; sub < k.sub_cap; sub++) {
            int at = c * k.sub_cap + sub;
            int a = (liquid > 0) ? cell_sub_condensed[at] : cell_sub_amount[at];
            if (a > best_amount) {
                best = sub;
                best_amount = a;
            }
        }
        dominant[c] = best;
    }
}

// LiqDensity's type of cell c, from its obstacle mask and its fill_all:
// TYPE_WALL where the mask is 1, else TYPE_FLUID where fill_all >=
// FLUID_FILL_Q, else TYPE_AIR. Part 1 forms every type it uses through
// here, its own cell's and the cell below's (whose word of `type` another
// invocation of the dispatch writes).
int type_of(int c) {
    if (obstacle[c] == 1) {
        return TYPE_WALL;
    }
    if (fill_all[c] >= k.fluid_fill_q) {
        return TYPE_FLUID;
    }
    return TYPE_AIR;
}

// LiqDensity.slabs_density and LiqDensity.rho_liquid for cell c, which
// holds liquid (fill_liquid[c] above 0, the caller's test): the cell's
// slabs in slab_order (densest lowest, the lower id first on a tie), an id
// whose entry of the bank is 0 or less left out, and the density of the
// liquid taken as stratified (S25, steps 2 and 3; C19). total is the sum
// of the slabs' amounts, formed from them as the twin forms it (the twin
// asserts that it is fill_liquid[c], N15). Then per slab, bottom up, with
// below the amount under it and top = below + its own: hb = (below <<
// FRAC_SHIFT) / total and ht = (top << FRAC_SHIFT) / total, two words over
// a word (udiv64_32: the high word, below >> (32 - FRAC_SHIFT), is under
// total, so the quotient, at most FRAC_ONE, fits); w = ((ht * ht) >>
// FRAC_SHIFT) - ((hb * hb) >> FRAC_SHIFT), the difference of the floored
// squares (mul_shr: ht * ht is at most 2^40); sum += density_q * w in two
// words (mul64, add64: under 2^46, N15); and rho_liquid = sum >>
// FRAC_SHIFT (shr64). Every operand is non-negative and every division
// and shift a floor, the twin's. A total that is not above 0, which the
// twin's assert stops on (a bank that stage 1 did not clear or that this
// substep's stage 3b did not lay), is tested before any division: there
// the device reads a density of 0 and the cell's liquid adds no thrust.
// No parity state holds such a cell.
uint slabs_density(int c) {
    int total = 0;
    for (int r = 0; r < k.sub_cap; r++) {
        int amount = cell_slab_amount[c * k.sub_cap + slab_order[r]];
        if (amount > 0) {
            total += amount;
        }
    }
    if (total <= 0) {
        return 0u;
    }
    uint shift = uint(FRAC_SHIFT);
    int sum_hi = 0;
    uint sum_lo = 0u;
    int below = 0;
    for (int r = 0; r < k.sub_cap; r++) {
        int id = slab_order[r];
        int amount = cell_slab_amount[c * k.sub_cap + id];
        if (amount <= 0) {
            continue;
        }
        int top = below + amount;
        uint hb = udiv64_32(uint(below) >> (32u - shift), uint(below) << shift, uint(total));
        uint ht = udiv64_32(uint(top) >> (32u - shift), uint(top) << shift, uint(total));
        uint w = mul_shr(ht, ht, shift) - mul_shr(hb, hb, shift);
        int term_hi;
        uint term_lo;
        mul64(substance_density[id], int(w), term_hi, term_lo);
        int next_hi;
        uint next_lo;
        add64(sum_hi, sum_lo, term_hi, term_lo, next_hi, next_lo);
        sum_hi = next_hi;
        sum_lo = next_lo;
        below = top;
    }
    return shr64(uint(sum_hi), sum_lo, shift);
}

// LiqDensity.rest_weight: the weight of an AIR cell's liquid at rest,
// ((rest * GRAVITY_SUBSTEP_Q) << INV_RHO_SHIFT) / FLUID_FILL_Q, the twin's
// road in two words (mul64, the shift across the words, udiv64_32) with
// the three constants from the push block. A rest under FLUID_FILL_Q (N10:
// it is at most the cell's liquid, and an AIR cell's fill is under
// FLUID_FILL_Q) makes the product a positive word and the shifted value
// under 2^47, whose high word is under FLUID_FILL_Q, so the quotient fits.
uint rest_weight(int rest) {
    int prod_hi;
    uint prod_lo;
    mul64(rest, k.gravity_substep_q, prod_hi, prod_lo);
    uint shift = uint(k.inv_rho_shift);
    uint hi = (uint(prod_hi) << shift) | (prod_lo >> (32u - shift));
    uint lo = prod_lo << shift;
    return udiv64_32(hi, lo, uint(k.fluid_fill_q));
}

// LiqDensity.air_pressure for cell c of type t and inverse density inv,
// the values part 1 formed for the cell: 0 unless the cell is AIR, holds
// liquid at rest, has an inv_rho above 0 and is borne (the cell below is
// off the grid, an obstacle, or FLUID by type_of); else rest_weight(rest)
// / inv, non-negative operands and a floor (N11: at most 209_663).
int air_pressure(int c, int t, int inv) {
    if (t != TYPE_AIR) {
        return 0;
    }
    int rest = rest_liquid[c];
    if (rest <= 0 || inv <= 0) {
        return 0;
    }
    int below = c + k.width;
    if (below < k.width * k.height && obstacle[below] != 1 && type_of(below) != TYPE_FLUID) {
        return 0;
    }
    return int(rest_weight(rest) / uint(inv));
}

// LiqDensity.run for the cell (x, y)
void density(int x, int y) {
    if (x >= k.width || y >= k.height) {
        return;
    }
    int c = y * k.width + x;
    int all_fill = fill_all[c];
    int liquid = fill_liquid[c];
    // The two mass words are read once, here, before the store below (the
    // re-read rule, R165): every value after it is formed from these.
    int mass_hi = cell_mass_hi[c];
    uint mass_lo = uint(cell_mass_lo[c]);
    if (liquid > 0) {
        int thrust_hi;
        uint thrust_lo;
        mul64(liquid, int(slabs_density(c)), thrust_hi, thrust_lo);
        int with_hi;
        uint with_lo;
        add64(mass_hi, mass_lo, thrust_hi, thrust_lo, with_hi, with_lo);
        mass_hi = with_hi;
        mass_lo = with_lo;
        cell_mass_hi[c] = mass_hi;
        cell_mass_lo[c] = int(mass_lo);
    }
    // The mass word (LiqDensity; ruling R147 of 2026-11-12): the two-word
    // sum, the thrust of the cell's liquid with it, shifted once, of which
    // the low word is kept. It leans on the cell's whole fill, every key
    // together, times the largest density loaded in the cell (rho_liquid
    // lies between the lightest and the densest slab's density_q, N15).
    // What holds it a word: the table check's term on a portion at the
    // bound (LiquidTableRange: 32 * density_q inside a signed word), for a
    // cell whose whole fill is at or under that bound; above the bound the
    // bridge's build says so at the tick's boundary and nothing holds the
    // word, and between two boundaries nothing measures a cell. Where the
    // twin's store stops on its assert this stage stores the low word.
    uint m = shr64(uint(mass_hi), mass_lo, uint(FRAC_SHIFT));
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
    int t = type_of(c);
    type[c] = t;
    p_air[c] = air_pressure(c, t, int(inv));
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
