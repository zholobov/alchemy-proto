#[compute]
#version 450

// liq_gravity: stage 6 of the substep (liquids design 2026-11-02, 6.1
// stage 6; design 4's rate as an integer rational, exact R4), the
// transcription of LiqGravity.run (src/liquids/twin/stage_gravity.gd),
// bit-equal to it: every v face with a TYPE_FLUID cell on either side and
// no TYPE_WALL side takes GRAVITY_SUBSTEP_Q, the per-substep quantum (v is
// positive downward, so it is added). The faces are exactly the v faces
// stage 4 kept, read by stage 4's own predicate: kept, side_type and
// v_kept are LiqWallZero's, the text liq_wall_zero reads too
// (liquid_grid.glslinc).
//
// One invocation per node (x, y), x from 0 to width and y from 0 to
// height: it owns the v face v_index(x, y) where x < width. Order-free
// (exact S1, P3): an invocation reads and writes its own face alone, and
// the types it reads are stage 3c's, which this dispatch does not write.
//
// A substep the solver sleeps through runs no stage (design 6.4): every
// invocation returns first when idle() holds (liquid_grid.glslinc), before
// it reads or writes a word of the state.

layout(local_size_x = 16, local_size_y = 16, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Type { int type[]; };
layout(set = 0, binding = 1, std430) restrict buffer V { int v[]; };
layout(set = 0, binding = 2, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 3, std430) restrict readonly buffer Driver { int driver[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc 419d95e2795ff7615a136e2e45e03ba8
#define LIQUID_GRID_TYPE
#define LIQUID_GRID_DRIVER
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc e989b0c58d48c300577467534eb00985

// LiqGravity.run
void main() {
    if (idle()) {
        return;
    }
    int x = int(gl_GlobalInvocationID.x);
    int y = int(gl_GlobalInvocationID.y);
    int w = k.width;
    int h = k.height;
    if (x >= w || y > h) {
        return;
    }
    if (v_kept(x, y)) {
        int f = y * w + x;
        v[f] = v[f] + k.gravity_substep_q;
    }
}
