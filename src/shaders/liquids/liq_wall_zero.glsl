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
// predicate kept, side_type, u_kept, v_kept is LiqWallZero's, and
// liq_gravity carries the same text, since the stages that act on "a face
// with a fluid side" act on exactly the faces this stage keeps.
//
// One invocation per node (x, y), x from 0 to width and y from 0 to
// height: it owns the u face u_index(x, y) where y < height and the v face
// v_index(x, y) where x < width. Order-free (exact S1, P3): an invocation
// writes its own two faces alone, a kept face is not written and a cleared
// one takes 0; the types it reads are stage 3c's, which no invocation of
// this dispatch writes.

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
layout(set = 0, binding = 1, std430) restrict buffer U { int u[]; };
layout(set = 0, binding = 2, std430) restrict buffer V { int v[]; };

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

// LiqWallZero.u_kept: the u face u_index(x, y), between (x - 1, y) and
// (x, y).
bool u_kept(int x, int y) {
    return kept(side_type(x - 1, y), side_type(x, y));
}

// LiqWallZero.v_kept: the v face v_index(x, y), between (x, y - 1) and
// (x, y).
bool v_kept(int x, int y) {
    return kept(side_type(x, y - 1), side_type(x, y));
}

// LiqWallZero.run
void main() {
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
