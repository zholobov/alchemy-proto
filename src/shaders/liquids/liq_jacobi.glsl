#[compute]
#version 450

// liq_jacobi: stage 8 of the substep (liquids design 2026-11-02, 6.1 stage
// 8, 6.3 and 6.4; bounds B1, B4 and B5; rulings R14 and R17; the settling
// design's amendment 1 of 2026-12-14, 5.3 and 5.4: S22, S24, N13 and N14;
// remedy A of the settling plan's Task 14), the transcription of LiqJacobi
// (src/liquids/twin/stage_jacobi.gd), bit-equal to it, the changed flag
// included: the pressure, by a fixed count of sweeps of the
// variable-density Jacobi relaxation between the two pressure buffers.
// Three parts, selected by the push block's `part`:
//   part 0  LiqJacobi._sweep with nothing compared, the first sweep of a
//           solve. Every cell of p_next is written from p: a TYPE_FLUID
//           cell with a contributing neighbour takes p_new = (sum of w_n *
//           p_n - div * 2^INV_RHO_SHIFT) / sum of w_n over its four
//           neighbours (gather, LiqJacobi.terms), divided by orientation
//           (B5), unless p_new is within P_SETTLE_Q of the cell's current
//           pressure, in which case it keeps the current one (the stopping
//           rule of 6.3: a converged solve reproduces itself); every other
//           cell takes 0. Nothing is compared and the flag is left alone:
//           the buffer written holds what an earlier substep left, which
//           the twin's first sweep does not read;
//   part 2  the same sweep with its store compared, every later sweep (k
//           >= 1, the twin's against_over): the invocation reads its own
//           cell of the buffer it writes, the cell's pressure two sweeps
//           before, and sets the changed flag (6.4, R17) by an atomic OR
//           where the value it stores differs from it, the read and the
//           atomic before the store;
//   part 1  LiqJacobi.run's copy after an odd count of sweeps: the flag
//           is set where p_next differs from p, then p takes p_next. The
//           last sweep of an odd count has an even index and ran on the
//           declared set, so it read p and wrote p_next: the comparison is
//           the twin's against_cur, the value that sweep stored against
//           the one it read, in every cell, FLUID or not.
// So the flag is judged over the whole solve, as the twin's is: it stays
// clear only where the solve ends on the field it began with (LiqJacobi's
// header has the argument), so that a pool whose solve alternates between
// two fields sleeps. The names are the buffers' for a sweep of even index
// (0, 2, ...): the solver runs the sweeps of odd index on a second uniform
// set in which p and p_next are exchanged (LiquidDispatchPlan.jacobi_rows:
// sweep 0 part 0 on the declared set, a sweep k >= 1 part 2 on the set of
// k's parity, the copy part 1 on the declared set), so that each sweep
// reads what the one before wrote, and the copy on the declared set, so
// that after any count the result is in the buffer p, as the twin's is,
// and p_next holds what the twin's holds.
//
// The gather (LiqJacobi.terms; S22 and S24): a TYPE_WALL neighbour, or one
// outside the grid, is skipped before any index is formed from it; a
// TYPE_AIR neighbour contributes the cell's own inv_rho as its weight and
// its p_air (S22: the pressure a borne AIR cell that holds liquid at rest
// presses with, which stage 3c wrote; 0 for every other AIR cell), never
// its p word; a TYPE_FLUID neighbour contributes its pressure of the
// buffer read, weighed by the inv_rho of the lower of the two cells where
// it is in the cell's column (its own when it is the cell below, the
// cell's when it is the cell above) and by the mean of the two where it is
// in the cell's row (S24).
//
// One invocation per cell (x, y). Order-free (exact S1, S4, P3): an
// invocation writes its own cell of the buffer written alone, reads the
// buffer read, the types, inv_rho, p_air and div, none of which this
// dispatch writes (the two pressure buffers are two buffers under either
// set), and in part 2 reads its own cell of the buffer it writes too, and
// no other cell of it, before its own store: no invocation reads a word
// another one writes. The copy reads and writes its own cell of each
// buffer alone. The flag's word takes an atomic OR of 1 from every
// invocation whose comparison differs, which is 1 in any order and as
// often as it is taken; it is no word any invocation reads.
//
// The roads (B1; N13 and N14): a weight is a non-negative word; the mean
// of two is formed unsigned, so the sum needs no bound. w_n * p_n is one
// signed product (mul64, imulExtended), and the products with div *
// -2^INV_RHO_SHIFT (one more: the twin subtracts div * 2^INV_RHO_SHIFT)
// sum in two words through add64, the chain the twin forms in one 64-bit
// int. A pressing side's product is a weight under 2^29 by a p_air under
// 2^18 (N13, the twin's LiqJacobi.pressing_fits: p_air is at most 209_663,
// N11), under 2^47, inside the chain as every other term. A vertical
// face's weight is one FLUID cell's inv_rho where the mean of two was, at
// most 532_709_121 as the mean was, so four weights sum to at most
// 2_130_836_484 as before (N14, LiqJacobi.weight_sum_fits). The quotient
// by the weight sum fits a signed word, and the weight sum is a positive
// signed word (the twin asserts both). For a table a solver took by setup
// the sum is one, because the table check refuses a carried substance
// under density_q 131 (LiquidTableRange.DENSITY_MIN_Q, rulings R148 and
// R152 of 2026-11-12; a state that is uploaded carries its own columns
// and is not asked): a FLUID cell's rho is then at least 129, a weight at
// most 532_709_121 and four of them at most 2_130_836_484 (the tick
// parity's edge scenes run that sum, and a quotient by it, on a device);
// it does not lean on the lightest substance of the data, steam, whose
// weight is at most 109_600_441 (ruling R11's premise). Past the edge the
// twin stops on its assert, and this stage, which forms the sum in a word
// and divides by it unsigned, gives the right quotient while four weights
// that are each under 2^31 sum under 2^32, and a wrong word from there
// on. The difference of the new pressure and the current one can pass a
// word, so their gap is formed unsigned, from the larger down, and
// compared with P_SETTLE_Q: the twin's -P_SETTLE_Q <= p_new - cur <=
// P_SETTLE_Q on its 64 bits. The flag's comparisons are of two words for
// equality, the twin's out != dst[c] and out != cur.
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
layout(set = 0, binding = 8, std430) restrict readonly buffer PAir { int p_air[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#define LIQUID_GRID_TYPE
#define LIQUID_GRID_DRIVER
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc 902d1b850fc300ecc7566ed10faf4fe2

// LiqJacobi.terms for one neighbour (nx, ny) of the TYPE_FLUID cell in row
// y whose inv_rho is inv_c: a TYPE_WALL neighbour, or one outside the
// grid, is skipped; a TYPE_AIR one adds the weight inv_c and that weight
// times its p_air (S22); a TYPE_FLUID one adds its pressure weighed by its
// own inv_rho when it is the cell below (ny > y), by the mean (inv_c + its
// inv_rho) / 2 when it is in the row and by inv_c when it is the cell
// above (S24).
void gather(int y, int nx, int ny, int inv_c, inout int wsum, inout int wp_hi, inout uint wp_lo) {
    int t = side_type(nx, ny);
    if (t == TYPE_WALL) {
        return;
    }
    int n = ny * k.width + nx;
    int w = inv_c;
    int p_n = p_air[n];
    if (t == TYPE_FLUID) {
        if (ny > y) {
            w = inv_rho[n];
        } else if (ny == y) {
            w = int((uint(inv_c) + uint(inv_rho[n])) >> 1);
        }
        p_n = p[n];
    }
    wsum += w;
    int term_hi;
    uint term_lo;
    mul64(w, p_n, term_hi, term_lo);
    int sum_hi;
    uint sum_lo;
    add64(wp_hi, wp_lo, term_hi, term_lo, sum_hi, sum_lo);
    wp_hi = sum_hi;
    wp_lo = sum_lo;
}

// LiqJacobi._sweep for the cell (x, y), with LiqJacobi.terms over its
// neighbours left, right, above and below (the sums are exact, so the
// order is free). compared: the store is compared with the word it
// overwrites, the cell's own word of the buffer written, read before the
// store (the twin's against_over; part 2).
void sweep(int x, int y, bool compared) {
    int c = y * k.width + x;
    int cur = p[c];
    int kept_value = 0;
    if (type[c] == TYPE_FLUID) {
        int inv_c = inv_rho[c];
        int wsum = 0;
        int wp_hi = 0;
        uint wp_lo = 0u;
        gather(y, x - 1, y, inv_c, wsum, wp_hi, wp_lo);
        gather(y, x + 1, y, inv_c, wsum, wp_hi, wp_lo);
        gather(y, x, y - 1, inv_c, wsum, wp_hi, wp_lo);
        gather(y, x, y + 1, inv_c, wsum, wp_hi, wp_lo);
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
    if (compared) {
        int over = p_next[c];
        if (kept_value != over) {
            atomicOr(changed[flag_word()], 1);
        }
    }
    p_next[c] = kept_value;
}

// LiqJacobi.run's copy after an odd count, with the last sweep's
// comparison of the value it stored against the one it read (the twin's
// against_cur): both words are read, compared and the flag taken before
// the store.
void copy_back(int x, int y) {
    int c = y * k.width + x;
    int last = p_next[c];
    int before = p[c];
    if (last != before) {
        atomicOr(changed[flag_word()], 1);
    }
    p[c] = last;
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
    if (k.part == 1) {
        copy_back(x, y);
    } else {
        sweep(x, y, k.part == 2);
    }
}
