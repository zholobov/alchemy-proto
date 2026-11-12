#[compute]
#version 450

// liq_divergence: stage 7 of the substep (liquids design 2026-11-02, 6.1
// stage 7; section 5; bounds B1 and B5; rulings R26 and R28), the
// transcription of LiqDivergence.run
// (src/liquids/twin/stage_divergence.gd), bit-equal to it, the laws in
// force as they are (ruling R89): the divergence of every TYPE_FLUID cell
// is its outflow through its four faces, u[u_index(x + 1, y)] -
// u[u_index(x, y)] + v[v_index(x, y + 1)] - v[v_index(x, y)], plus the
// density correction on both sides of the target (correction): a cell with
// fill_all above FRAC_ONE has ((fill_all - FRAC_ONE) * DENSITY_STIFFNESS_Q)
// >> 20 taken from it, and a cell under FRAC_ONE that is not at a free
// surface (at_free_surface) has ((FRAC_ONE - fill_all) *
// DENSITY_STIFFNESS_Q) >> 20 added. Every other cell's divergence is 0.
// The product of the excess and the stiffness passes a word, so it is
// formed in two words and shifted (mul_shr); both products are of
// non-negative words and both shifts floors (B5).
//
// One invocation per cell (x, y). Order-free (exact S1, P3): an invocation
// writes its own cell's div alone and reads its four faces, its own fill
// and the fill_liquid and mask of the cell above, none of which this
// dispatch writes.
//
// A substep the solver sleeps through runs no stage (design 6.4): every
// invocation returns first when idle() holds (liquid_grid.glslinc), before
// it reads or writes a word of the state.

layout(local_size_x = 16, local_size_y = 16, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Type { int type[]; };
layout(set = 0, binding = 1, std430) restrict readonly buffer U { int u[]; };
layout(set = 0, binding = 2, std430) restrict readonly buffer V { int v[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer FillAll { int fill_all[]; };
layout(set = 0, binding = 4, std430) restrict readonly buffer FillLiquid { int fill_liquid[]; };
layout(set = 0, binding = 5, std430) restrict readonly buffer Obstacle { int obstacle[]; };
layout(set = 0, binding = 6, std430) restrict buffer Div { int div[]; };
layout(set = 0, binding = 7, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 8, std430) restrict readonly buffer Driver { int driver[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc 419d95e2795ff7615a136e2e45e03ba8
#define LIQUID_GRID_DRIVER
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc b0d9796443391583faefa03aa9351161

// LiqDivergence.at_free_surface: cell c lies in the top row, or the cell
// directly above it is not an obstacle and holds liquid and sediment under
// LIQ_MIN_Q. A cell under an obstacle is interior.
bool at_free_surface(int c) {
    int above = c - k.width;
    if (above < 0) {
        return true;
    }
    if (obstacle[above] == 1) {
        return false;
    }
    return fill_liquid[above] < k.liq_min_q;
}

// LiqDivergence.correction: the correction's term for FLUID cell c at the
// given stiffness, added to the outflow.
int correction(int c, int stiffness) {
    int excess = fill_all[c] - FRAC_ONE;
    if (excess > 0) {
        return -int(mul_shr(uint(excess), uint(stiffness), uint(FRAC_SHIFT)));
    }
    if (excess < 0 && !at_free_surface(c)) {
        return int(mul_shr(uint(-excess), uint(stiffness), uint(FRAC_SHIFT)));
    }
    return 0;
}

// LiqDivergence.run
void main() {
    if (idle()) {
        return;
    }
    int x = int(gl_GlobalInvocationID.x);
    int y = int(gl_GlobalInvocationID.y);
    int w = k.width;
    int h = k.height;
    if (x >= w || y >= h) {
        return;
    }
    int c = y * w + x;
    int d = 0;
    if (type[c] == TYPE_FLUID) {
        d = u[y * (w + 1) + x + 1] - u[y * (w + 1) + x]
            + v[(y + 1) * w + x] - v[y * w + x]
            + correction(c, k.density_stiffness_q);
    }
    div[c] = d;
}
