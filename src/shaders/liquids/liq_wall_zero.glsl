#[compute]
#version 450

// liq_wall_zero: stage 4 of the substep, run again as stage 12 (liquids
// design 2026-11-02, 6.1 stages 4 and 12; 6.2), the transcription of
// LiqWallZero.run (src/liquids/twin/stage_wall_zero.gd), bit-equal to it:
// zeroes every face that has no TYPE_FLUID cell on either side or a
// TYPE_WALL cell on either side. A face's sides are the cells it
// separates, the u face u_index(x, y) the cells (x - 1, y) and (x, y) and
// the v face v_index(x, y) the cells (x, y - 1) and (x, y); a side outside
// the grid counts as a wall, so every border face is zeroed. The full pass
// in both runs (ruling R27's wall-only pass was tried and fell back); the
// predicate kept, side_type, u_kept, v_kept is LiqWallZero's, written once
// in liquid_grid.glslinc, since the stages that act on "a face with a fluid
// side" act on exactly the faces this stage keeps.
//
// One invocation per node (x, y), x from 0 to width and y from 0 to
// height: it owns the u face u_index(x, y) where y < height and the v face
// v_index(x, y) where x < width. Order-free (exact S1, P3): an invocation
// writes its own two faces alone, a kept face is not written and a cleared
// one takes 0; the types it reads are stage 3c's, which no invocation of
// this dispatch writes.
//
// A substep the solver sleeps through runs no stage (design 6.4): every
// invocation returns first when idle() holds (liquid_grid.glslinc), before
// it reads or writes a word of the state.

layout(local_size_x = 16, local_size_y = 16, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Type { int type[]; };
layout(set = 0, binding = 1, std430) restrict buffer U { int u[]; };
layout(set = 0, binding = 2, std430) restrict buffer V { int v[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 4, std430) restrict readonly buffer Driver { int driver[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#define LIQUID_GRID_TYPE
#define LIQUID_GRID_DRIVER
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc 902d1b850fc300ecc7566ed10faf4fe2

// LiqWallZero.run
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
    if (y < h && !u_kept(x, y)) {
        u[y * (w + 1) + x] = 0;
    }
    if (x < w && !v_kept(x, y)) {
        v[y * w + x] = 0;
    }
}
