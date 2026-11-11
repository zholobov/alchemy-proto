#[compute]
#version 450

// liq_gravity: stage 6 of the substep (liquids design 2026-11-02, 6.1
// stage 6; design 4's rate as an integer rational, exact R4), the
// transcription of LiqGravity.run (src/liquids/twin/stage_gravity.gd),
// bit-equal to it: every v face with a TYPE_FLUID cell on either side and
// no TYPE_WALL side takes GRAVITY_SUBSTEP_Q, the per-substep quantum (v is
// positive downward, so it is added). The faces are exactly the v faces
// stage 4 kept, read by stage 4's own predicate: kept, side_type and
// v_kept are LiqWallZero's, the same text as in liq_wall_zero.
//
// One invocation per node (x, y), x from 0 to width and y from 0 to
// height: it owns the v face v_index(x, y) where x < width. Order-free
// (exact S1, P3): an invocation reads and writes its own face alone, and
// the types it reads are stage 3c's, which this dispatch does not write.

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

layout(set = 0, binding = 0, std430) restrict readonly buffer Type { int type[]; };
layout(set = 0, binding = 1, std430) restrict buffer V { int v[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc af5bfbe62ac0d9dba2067bbba9daacf5

const int TYPE_FLUID = 1;
const int TYPE_WALL = 2;

// LiqWallZero.kept: whether a face between cells of types a and b keeps
// its velocity, at least one side TYPE_FLUID and neither side TYPE_WALL.
bool kept(int a, int b) {
    return (a == TYPE_FLUID || b == TYPE_FLUID) && a != TYPE_WALL && b != TYPE_WALL;
}

// LiqWallZero.side_type: the type of cell (x, y) as a face's side,
// TYPE_WALL for a cell outside the grid.
int side_type(int x, int y) {
    if (x < 0 || y < 0 || x >= k.width || y >= k.height) {
        return TYPE_WALL;
    }
    return type[y * k.width + x];
}

// LiqWallZero.v_kept: the v face v_index(x, y), between (x, y - 1) and
// (x, y).
bool v_kept(int x, int y) {
    return kept(side_type(x, y - 1), side_type(x, y));
}

// LiqGravity.run
void main() {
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
