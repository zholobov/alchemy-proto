#[compute]
#version 450

// liq_save_vel: stage 5 of the substep (liquids design 2026-11-02, 6.1
// stage 5), the transcription of LiqSaveVel.run
// (src/liquids/twin/stage_save_vel.gd), bit-equal to it: copies the face
// velocities after the wall zero and before gravity, u into u_old and v
// into v_old, so that stage 13's FLIP delta is the change the grid stages
// 6 to 12 made.
//
// One invocation per node (x, y), x from 0 to width and y from 0 to
// height: it owns the u face u_index(x, y) where y < height and the v face
// v_index(x, y) where x < width. Order-free (exact S1, P3): an invocation
// writes its own two saved faces alone, and u and v are not written by
// this dispatch.
//
// A substep the solver sleeps through runs no stage (design 6.4): every
// invocation returns first when idle() holds (liquid_grid.glslinc), before
// it reads or writes a word of the state.

layout(local_size_x = 16, local_size_y = 16, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer U { int u[]; };
layout(set = 0, binding = 1, std430) restrict readonly buffer V { int v[]; };
layout(set = 0, binding = 2, std430) restrict buffer UOld { int u_old[]; };
layout(set = 0, binding = 3, std430) restrict buffer VOld { int v_old[]; };
layout(set = 0, binding = 4, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 5, std430) restrict readonly buffer Driver { int driver[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc 419d95e2795ff7615a136e2e45e03ba8
#define LIQUID_GRID_DRIVER
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc 820c02b069c4f7d2faa9506ace8103c3

// LiqSaveVel.run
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
    if (y < h) {
        int f = y * (w + 1) + x;
        u_old[f] = u[f];
    }
    if (x < w) {
        int f = y * w + x;
        v_old[f] = v[f];
    }
}
