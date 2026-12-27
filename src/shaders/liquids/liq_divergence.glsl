#[compute]
#version 450

// liq_divergence: stage 7 of the substep (liquids design 2026-11-02, 6.1
// stage 7; section 5; bound B1; settling design 2026-11-23, 6.1), the
// transcription of LiqDivergence.run (src/liquids/twin/stage_divergence.gd),
// bit-equal to it: the divergence of every TYPE_FLUID cell is its outflow
// through its four faces, u[u_index(x + 1, y)] - u[u_index(x, y)] +
// v[v_index(x, y + 1)] - v[v_index(x, y)] (u positive rightward, v positive
// downward), and every other cell's is 0. The density correction is gone
// on both sides (settling design 6.1; the twin's at the settling plan's
// Task 14, this stage's at its Task 16): a cell's fill no longer enters
// the pressure, and the push block's word 12, which carried the
// correction's stiffness, is reserved and 0. A face at this stage is under
// VEL_CAP_Q + GRAVITY_SUBSTEP_Q in magnitude, so the four-term sum is
// under 2^22 and is formed in one word as the twin asserts (B1).
//
// One invocation per cell (x, y). Order-free (exact S1, P3): an invocation
// writes its own cell's div alone and reads its own type and its four
// faces, none of which this dispatch writes. The stage binds those three
// arrays, div, the scalars and the driver's words and nothing else (the
// fills and the mask went with the correction). It calls no routine of
// liquid_math.glslinc itself, but the grid's include, which every stage
// takes, defines stencil over mul_shr, so the shared routines stay above
// it as in every stage.
//
// A substep the solver sleeps through runs no stage (design 6.4): every
// invocation returns first when idle() holds (liquid_grid.glslinc), before
// it reads or writes a word of the state.

layout(local_size_x = 16, local_size_y = 16, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Type { int type[]; };
layout(set = 0, binding = 1, std430) restrict readonly buffer U { int u[]; };
layout(set = 0, binding = 2, std430) restrict readonly buffer V { int v[]; };
layout(set = 0, binding = 3, std430) restrict buffer Div { int div[]; };
layout(set = 0, binding = 4, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 5, std430) restrict readonly buffer Driver { int driver[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#define LIQUID_GRID_DRIVER
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc e3e230612a0b823dd402c30c37ef8f86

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
            + v[(y + 1) * w + x] - v[y * w + x];
    }
    div[c] = d;
}
