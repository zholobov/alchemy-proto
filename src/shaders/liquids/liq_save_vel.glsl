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

layout(local_size_x = 16, local_size_y = 16, local_size_z = 1) in;

layout(push_constant, std430) uniform Constants {
    int width; int height; int sub_cap; int capacity;
    int run_seed_lo; int run_seed_hi;
    int substeps_per_tick; int vel_cap_q; int gravity_substep_q;
    int weight_shift; int inv_rho_shift; int fluid_fill_q;
    int density_stiffness_q; int p_settle_q; int visc_rate_den;
    int flip_num; int flip_den; int rest_speed_q; int liq_min_q;
    int spawn_amount_q; int spigot_spread_q; int t_ambient_q;
    int merge_slots; int merge_above; int split_below;
    int split_offset_q; int part; int reserved_1;
} k;

layout(set = 0, binding = 0, std430) restrict readonly buffer U { int u[]; };
layout(set = 0, binding = 1, std430) restrict readonly buffer V { int v[]; };
layout(set = 0, binding = 2, std430) restrict buffer UOld { int u_old[]; };
layout(set = 0, binding = 3, std430) restrict buffer VOld { int v_old[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc af5bfbe62ac0d9dba2067bbba9daacf5

// LiqSaveVel.run
void main() {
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
