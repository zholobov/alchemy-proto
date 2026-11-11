#[compute]
#version 450

// liq_cell_lists: the per-cell particle lists up to their order (liquids
// design 2026-11-02, sections 5 and 13; exact P3), the counting part of
// LiqCellLists.run (src/liquids/twin/stage_cell_lists.gd); liq_cell_sort
// then puts every run in the twin's order, and the two together are
// bit-equal to the twin: cell c's particles are
// cell_particles[cell_start[c] .. cell_start[c + 1]) ascending by particle
// index, cell_start has cell_count + 1 entries, the lists hold `live`
// entries and the scalars' `listed` says so.
//
// The twin counts into cell_start[c + 1], turns the counts into starts by a
// prefix sum, scatters in index order with cell_start[c] as the cell's
// cursor and shifts the array down by one entry. Threads have no index
// order, so the same lists are built here in four parts, the dispatches of
// one stage selected by the push block's `part`:
//   part 0  one invocation per entry of cell_start: the entry is zeroed
//           (the twin's cell_start.fill(0));
//   part 1  one invocation per live particle: an atomic add of 1 to
//           cell_start[c], c its cell (the twin's count, here at c);
//   part 2  the invocation of index 0 alone, a serial walk over the cells:
//           the running sum of the counts is stored back, so cell_start[c]
//           is the END of cell c's run, and cell_start[cell_count] is the
//           total; the lists' length, `listed`, is set to `live` (the
//           twin's cell_particles.resize(live));
//   part 3  one invocation per live particle: an atomic add of -1 to
//           cell_start[c] hands the particle the slot under the value
//           returned, and its index is stored there. When every particle
//           of a cell has taken its slot the cursor has come down from
//           the run's end to its start, so the starts need no shift.
//
// Order-free (exact S1, S4, P3). Part 0 writes each entry once. Part 1's
// only writes are integer atomic adds, whose sum is the count whatever the
// order. Part 2 is one invocation. In part 3 the atomic add gives the
// invocations of one cell distinct returned values, the count down to 1,
// so they write distinct slots of the cell's own run and the run holds
// exactly the cell's particles; which particle gets which slot depends on
// the schedule, and liq_cell_sort removes that. Every value is a count or
// an index at most `live`, which fits a word (B1). A particle's cell is
// read as the twin reads it; positions are inside the grid (design 4's
// invariant, which stage 14 keeps), so the cell is one of the grid's.

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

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

layout(set = 0, binding = 0, std430) restrict buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 1, std430) restrict readonly buffer Particles { int particles[]; };
layout(set = 0, binding = 2, std430) restrict buffer CellStart { int cell_start[]; };
layout(set = 0, binding = 3, std430) restrict buffer CellParticles { int cell_particles[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc af5bfbe62ac0d9dba2067bbba9daacf5

const int POS_SHIFT = 16;
const int PARTICLE_WORDS = 16;
const int W_POS_X = 0;
const int W_POS_Y = 1;

// LiquidState.cell_of_particle
int cell_of_particle(int i) {
    int base = i * PARTICLE_WORDS;
    int cx = particles[base + W_POS_X] >> POS_SHIFT;
    int cy = particles[base + W_POS_Y] >> POS_SHIFT;
    return cy * k.width + cx;
}

// LiqCellLists.run, its four passes as the parts above
void main() {
    int i = int(gl_GlobalInvocationID.x);
    int n = k.width * k.height;
    if (k.part == 0) {
        if (i <= n) {
            cell_start[i] = 0;
        }
    } else if (k.part == 1) {
        if (i < sc.live) {
            atomicAdd(cell_start[cell_of_particle(i)], 1);
        }
    } else if (k.part == 2) {
        if (i == 0) {
            int running = 0;
            for (int c = 0; c < n; c++) {
                running += cell_start[c];
                cell_start[c] = running;
            }
            cell_start[n] = running;
            sc.listed = sc.live;
        }
    } else {
        if (i < sc.live) {
            int slot = atomicAdd(cell_start[cell_of_particle(i)], -1) - 1;
            cell_particles[slot] = i;
        }
    }
}
