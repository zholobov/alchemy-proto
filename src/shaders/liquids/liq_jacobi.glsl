#[compute]
#version 450

// liq_jacobi: stage 8 of the substep (liquids design 2026-11-02, 6.1 stage
// 8, 6.3 and 6.4; bounds B1, B4 and B5; rulings R14 and R17), the
// transcription of LiqJacobi (src/liquids/twin/stage_jacobi.gd), bit-equal
// to it: the pressure, by a fixed count of sweeps of the variable-density
// Jacobi relaxation between the two pressure buffers. Two parts, selected
// by the push block's `part`:
//   part 0  LiqJacobi._sweep: one sweep. Every cell of p_next is written
//           from p: a TYPE_FLUID cell with a contributing neighbour takes
//           p_new = (sum of w_n * p_n - div * 2^INV_RHO_SHIFT) / sum of
//           w_n over its four neighbours (terms), divided by orientation
//           (B5), unless p_new is within P_SETTLE_Q of the cell's current
//           pressure, in which case it keeps the current one (the stopping
//           rule of 6.3: a converged solve reproduces itself); every other
//           cell takes 0. A cell written a value other than its current
//           one sets the changed flag (6.4, R17), by an atomic OR;
//   part 1  LiqJacobi.run's copy after an odd count of sweeps: p takes
//           p_next, and the flag is left alone.
// The names are the buffers' for a sweep of even index (0, 2, ...): the
// solver runs the sweeps of odd index on a second uniform set in which p
// and p_next are exchanged (LiquidDispatchPlan.jacobi_rows), so that each
// sweep reads what the one before wrote, and the copy on the declared set,
// so that after any count the result is in the buffer p, as the twin's is,
// and p_next holds what the twin's holds.
//
// One invocation per cell (x, y). Order-free (exact S1, S4, P3): an
// invocation writes its own cell of the buffer written alone and reads the
// buffer read, the types, inv_rho and div, none of which this dispatch
// writes (the two pressure buffers are two buffers under either set); the
// flag's word takes an atomic OR of 1 from every invocation that changed a
// cell, which is 1 in any order and as often as it is taken.
//
// The roads (B1): a weight is a non-negative word; the mean of two is
// formed unsigned, so the sum needs no bound. w_n * p_n is one signed
// product (mul64, imulExtended), and the products with div *
// -2^INV_RHO_SHIFT (one more: the twin subtracts div * 2^INV_RHO_SHIFT)
// sum in two words through add64, the chain the twin forms in one 64-bit
// int. The quotient by the weight sum fits a signed word, and the weight
// sum is a positive signed word (the twin asserts both). For a table a
// solver took by setup the sum is one, because the table check refuses a
// carried substance under density_q 131 (LiquidTableRange.DENSITY_MIN_Q,
// rulings R148 and R152 of 2026-11-12; a state that is uploaded carries
// its own columns and is not asked): a FLUID cell's rho is then at least
// 129, a weight at most 532_709_121 and four of them at most 2_130_836_484
// (the tick parity's edge scenes run that sum, and a quotient by it, on a
// device); it does not lean on the lightest substance of the data, steam,
// whose weight is at most 109_600_441 (ruling R11's premise). Past the
// edge the twin stops on its assert, and this stage, which forms the sum
// in a word and divides by it unsigned, gives the right quotient while
// four weights that are each under 2^31 sum under 2^32, and a wrong word
// from there on. The difference of the new pressure and the current one
// can pass a word, so their gap is formed unsigned, from the larger down,
// and compared with P_SETTLE_Q: the twin's -P_SETTLE_Q <= p_new - cur <=
// P_SETTLE_Q on its 64 bits.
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
layout(set = 0, binding = 2, std430) restrict readonly buffer Type { int type[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer InvRho { int inv_rho[]; };
layout(set = 0, binding = 4, std430) restrict readonly buffer Div { int div[]; };
layout(set = 0, binding = 5, std430) restrict buffer P { int p[]; };
layout(set = 0, binding = 6, std430) restrict buffer PNext { int p_next[]; };
layout(set = 0, binding = 7, std430) restrict readonly buffer Driver { int driver[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc 419d95e2795ff7615a136e2e45e03ba8
#define LIQUID_GRID_TYPE
#define LIQUID_GRID_DRIVER
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc 1064bc475722aabbe2cef586e52a6d65

// LiqJacobi.terms for one neighbour (nx, ny) of a TYPE_FLUID cell whose
// inv_rho is inv_c: a TYPE_WALL neighbour, or one outside the grid, is
// skipped; a TYPE_FLUID one adds the weight (inv_c + its inv_rho) / 2 and
// that weight times its pressure; a TYPE_AIR one adds inv_c with p = 0.
void gather(int nx, int ny, int inv_c, inout int wsum, inout int wp_hi, inout uint wp_lo) {
    int t = side_type(nx, ny);
    if (t == TYPE_WALL) {
        return;
    }
    if (t != TYPE_FLUID) {
        wsum += inv_c;
        return;
    }
    int n = ny * k.width + nx;
    int w = int((uint(inv_c) + uint(inv_rho[n])) >> 1);
    wsum += w;
    int term_hi;
    uint term_lo;
    mul64(w, p[n], term_hi, term_lo);
    int sum_hi;
    uint sum_lo;
    add64(wp_hi, wp_lo, term_hi, term_lo, sum_hi, sum_lo);
    wp_hi = sum_hi;
    wp_lo = sum_lo;
}

// LiqJacobi._sweep for the cell (x, y), with LiqJacobi.terms over its
// neighbours left, right, above and below (the sums are exact, so the
// order is free).
void sweep(int x, int y) {
    int c = y * k.width + x;
    int cur = p[c];
    int kept_value = 0;
    if (type[c] == TYPE_FLUID) {
        int inv_c = inv_rho[c];
        int wsum = 0;
        int wp_hi = 0;
        uint wp_lo = 0u;
        gather(x - 1, y, inv_c, wsum, wp_hi, wp_lo);
        gather(x + 1, y, inv_c, wsum, wp_hi, wp_lo);
        gather(x, y - 1, inv_c, wsum, wp_hi, wp_lo);
        gather(x, y + 1, inv_c, wsum, wp_hi, wp_lo);
        if (wsum != 0) {
            int rhs_hi;
            uint rhs_lo;
            mul64(div[c], -(1 << k.inv_rho_shift), rhs_hi, rhs_lo);
            int num_hi;
            uint num_lo;
            add64(wp_hi, wp_lo, rhs_hi, rhs_lo, num_hi, num_lo);
            int p_new = div_oriented64(num_hi, num_lo, wsum);
            uint gap = (p_new >= cur) ? (uint(p_new) - uint(cur)) : (uint(cur) - uint(p_new));
            kept_value = (gap <= uint(k.p_settle_q)) ? cur : p_new;
        }
    }
    if (kept_value != cur) {
        atomicOr(changed[flag_word()], 1);
    }
    p_next[c] = kept_value;
}

void main() {
    if (idle()) {
        return;
    }
    int x = int(gl_GlobalInvocationID.x);
    int y = int(gl_GlobalInvocationID.y);
    if (x >= k.width || y >= k.height) {
        return;
    }
    if (k.part == 0) {
        sweep(x, y);
    } else {
        // LiqJacobi.run: the copy after an odd count
        int c = y * k.width + x;
        p[c] = p_next[c];
    }
}
