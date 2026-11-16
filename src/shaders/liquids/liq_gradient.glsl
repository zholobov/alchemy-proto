#[compute]
#version 450

// liq_gradient: stage 9 of the substep (liquids design 2026-11-02, 6.1
// stage 9, 6.3; bounds B1, B4 and B5; ruling R14), the transcription of
// LiqGradient.run (src/liquids/twin/stage_gradient.gd), bit-equal to it:
// the pressure gradient on the faces. Every face stage 4 keeps (u_kept,
// v_kept: a TYPE_FLUID side and no wall side) loses ((p_here - p_there) *
// inv_rho_face) / 2^INV_RHO_SHIFT by orientation (B5), "here" the cell the
// face is left of or above, the (x, y) of u_index(x, y) and of v_index(x,
// y), and "there" the cell on its other side, (x - 1, y) or (x, y - 1). A
// TYPE_AIR side stands at p = 0 whatever its words hold, and the face's
// weight is the solve's: the mean of the two inv_rho between two TYPE_FLUID
// cells, the TYPE_FLUID side's own beside a TYPE_AIR cell. A face with a
// wall side is left alone.
//
// One invocation per node (x, y), x from 0 to width and y from 0 to
// height: it owns the u face u_index(x, y) where y < height and the v face
// v_index(x, y) where x < width. Order-free (exact S1, P3): an invocation
// reads and writes its own two faces alone; the pressures, the types and
// inv_rho it reads are not written by this dispatch.
//
// The roads (B1): the weight is a non-negative word; the mean of two is
// formed unsigned, so the sum needs no bound. The difference of two
// pressures can pass a word, which the twin holds in its 64 bits, so the
// product (p_here - p_there) * weight is formed as p_here * weight plus
// p_there * -weight, two signed products (mul64, imulExtended) summed in
// two words (add64): the same value for any two pressures. Its quotient by
// 2^INV_RHO_SHIFT, and the face it is taken from, are signed words where
// the twin runs: the twin asserts both, and nothing holds a pool to them
// (LiqGradient's header and LiquidTableRange's; ruling R152 of
// 2026-11-12). The quotient is a word only while the two pressures differ
// by less than 2^47 over the weight: 264_192 at the largest weight the
// table check leaves (532_709_121, a FLUID cell at rho 129, the check's
// edge of density_q 131), 1_284_096 at steam's (109_600_441). That is a
// condition on the lightest weight carried and the pool's pressure
// together, the densest liquid's over the pool's depth, which no term of
// one substance states; it is the settling redesign's. Past it the twin
// stops on its assert and this stage does not: the division leaves the
// quotient's low word while its magnitude is under 2^32 and a word that
// is not the quotient's from there on, and the store takes the low word
// of the difference.
//
// A substep the solver sleeps through runs no stage (design 6.4): every
// invocation returns first when idle() holds (liquid_grid.glslinc), before
// it reads or writes a word of the state.

layout(local_size_x = 16, local_size_y = 16, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Type { int type[]; };
layout(set = 0, binding = 1, std430) restrict readonly buffer P { int p[]; };
layout(set = 0, binding = 2, std430) restrict readonly buffer InvRho { int inv_rho[]; };
layout(set = 0, binding = 3, std430) restrict buffer U { int u[]; };
layout(set = 0, binding = 4, std430) restrict buffer V { int v[]; };
layout(set = 0, binding = 5, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 6, std430) restrict readonly buffer Driver { int driver[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc 419d95e2795ff7615a136e2e45e03ba8
#define LIQUID_GRID_TYPE
#define LIQUID_GRID_DRIVER
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc 1064bc475722aabbe2cef586e52a6d65

// LiqGradient._loss: what a kept face between the "there" cell (tx, ty)
// and the "here" cell (hx, hy) loses. A kept face has a TYPE_FLUID side
// and no wall side, so both cells are inside the grid.
int loss(int tx, int ty, int hx, int hy) {
    int there = ty * k.width + tx;
    int here = hy * k.width + hx;
    bool there_fluid = type[there] == TYPE_FLUID;
    bool here_fluid = type[here] == TYPE_FLUID;
    int p_there = there_fluid ? p[there] : 0;
    int p_here = here_fluid ? p[here] : 0;
    int weight = inv_rho[here];
    if (there_fluid && here_fluid) {
        weight = int((uint(inv_rho[there]) + uint(inv_rho[here])) >> 1);
    } else if (there_fluid) {
        weight = inv_rho[there];
    }
    int here_hi;
    uint here_lo;
    mul64(p_here, weight, here_hi, here_lo);
    int there_hi;
    uint there_lo;
    mul64(p_there, -weight, there_hi, there_lo);
    int hi;
    uint lo;
    add64(here_hi, here_lo, there_hi, there_lo, hi, lo);
    return div_oriented64(hi, lo, 1 << k.inv_rho_shift);
}

// LiqGradient.run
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
    if (y < h && u_kept(x, y)) {
        int f = y * (w + 1) + x;
        u[f] = u[f] - loss(x - 1, y, x, y);
    }
    if (x < w && v_kept(x, y)) {
        int f = y * w + x;
        v[f] = v[f] - loss(x, y - 1, x, y);
    }
}
