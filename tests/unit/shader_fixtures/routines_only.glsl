#[compute]
#version 450

// A guard fixture, not a stage of the solver (tests/unit/test_static_guards.gd,
// guard_liquids_spirv_no_float_type): the stages' shared code compiled on its
// own, through the stage importer's #include, so that the module it makes is
// read for a float type whether or not a stage calls each function yet. The
// five includes of src/shaders/liquids are here: the shared integer routines
// (liquid_math.glslinc), the grid as every stage reads it
// (liquid_grid.glslinc), the readback buffer as the boundary's stages write
// it (liquid_readback.glslinc), the apply's buffers as its stages read
// them (liquid_apply.glslinc) and the settle stages' constants and shared
// functions (liquid_settle.glslinc, its three sections since amendment
// 3's Task F8), with every section of the grid's, the readback's, the
// apply's and the settle include's turned on and the buffers their
// sections read or write declared under the solver's names. The
// compiler leaves out a function nothing calls, so main calls every
// function of all five; the guard fails when an include gains
// one that is not called here, and when the directory gains an include this
// file does not name. The line under each #include names the include's text
// by its hash, as every stage's does: when an include changes the guard
// gives the line to write, and the changed line has Godot import this file
// again.

layout(local_size_x = 1, local_size_y = 1, local_size_z = 1) in;
layout(set = 0, binding = 0, std430) restrict buffer Out { int rows[]; };
layout(set = 0, binding = 1, std430) restrict readonly buffer Type { int type[]; };
layout(set = 0, binding = 2, std430) restrict buffer Particles { int particles[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer Dominant { int dominant[]; };
layout(set = 0, binding = 4, std430) restrict readonly buffer FillAll { int fill_all[]; };
layout(set = 0, binding = 5, std430) restrict readonly buffer Obstacle { int obstacle[]; };
layout(set = 0, binding = 6, std430) restrict readonly buffer SubstanceDensity { int substance_density[]; };
layout(set = 0, binding = 7, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 8, std430) restrict buffer Changed { int changed[]; };
layout(set = 0, binding = 9, std430) restrict readonly buffer Driver { int driver[]; };
layout(set = 0, binding = 10, std430) restrict readonly buffer MergeSoluteA { int merge_solute_a[]; };
layout(set = 0, binding = 11, std430) restrict readonly buffer MergeSoluteB { int merge_solute_b[]; };
layout(set = 0, binding = 12, std430) restrict buffer Readback { int readback[]; };
layout(set = 0, binding = 13, std430) restrict readonly buffer CellStart { int cell_start[]; };
layout(set = 0, binding = 14, std430) restrict readonly buffer CellParticles { int cell_particles[]; };
layout(set = 0, binding = 15, std430) restrict readonly buffer SubstanceViscosity { int substance_viscosity[]; };

#include "res://src/shaders/liquids/liquid_math.glslinc"
// include-hash res://src/shaders/liquids/liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#define LIQUID_GRID_TYPE
#define LIQUID_GRID_PARTICLES
#define LIQUID_GRID_SUPPORT
#define LIQUID_GRID_DRIVER
#define LIQUID_GRID_STORE
#define LIQUID_GRID_FLIGHT
#include "res://src/shaders/liquids/liquid_grid.glslinc"
// include-hash res://src/shaders/liquids/liquid_grid.glslinc e3e230612a0b823dd402c30c37ef8f86
#define LIQUID_READBACK_PARTICLES
#define LIQUID_READBACK_CLAIMS
#define LIQUID_READBACK_BUFFER
#define LIQUID_READBACK_KEY
#include "res://src/shaders/liquids/liquid_readback.glslinc"
// include-hash res://src/shaders/liquids/liquid_readback.glslinc c3e029dec45552827e4088557ebe06a3
#define LIQUID_APPLY_HALT
#define LIQUID_APPLY_RUNS
#include "res://src/shaders/liquids/liquid_apply.glslinc"
// include-hash res://src/shaders/liquids/liquid_apply.glslinc 9164ee20e5d7f4694990514428326916
#define LIQUID_SETTLE_WORDS
#define LIQUID_SETTLE_CLASSES
#define LIQUID_SETTLE_LAW
#include "res://src/shaders/liquids/liquid_settle.glslinc"
// include-hash res://src/shaders/liquids/liquid_settle.glslinc 007d0b1d185461cb5bff62272739a5cd

void main() {
    uint low = uint(rows[1]);
    uint q;
    uint r;
    udivmod64_32(0u, low, 7u, q, r);
    int sum_hi;
    uint sum_lo;
    add64(rows[2], uint(rows[3]), rows[4], uint(rows[5]), sum_hi, sum_lo);
    int prod_hi;
    uint prod_lo;
    mul64(rows[2], rows[4], prod_hi, prod_lo);
    int diff_hi;
    uint diff_lo;
    sub64(rows[2], uint(rows[3]), rows[4], uint(rows[5]), diff_hi, diff_lo);
    int wide_hi;
    uint wide_lo;
    mul64_32(rows[2], uint(rows[3]), rows[4], wide_hi, wide_lo);
    int settle = (less64(rows[2], uint(rows[3]), rows[4], uint(rows[5])) ? 1 : 0) + diff_hi + int(diff_lo) + wide_hi + int(wide_lo)
            + (same_key(rows[2], rows[3]) ? 1 : 0) + SETTLE_CLASSES;
    int slope_hi;
    uint slope_lo;
    slope_of(rows[2], rows[3], rows[4], rows[5], low, rows[2], slope_hi, slope_lo);
    int held_hi;
    uint held_lo;
    held_to(slope_hi, slope_lo, rows[2], uint(rows[3]), rows[4], uint(rows[5]), held_hi, held_lo);
    settle += word_of(rows[4], W_KIND) + amount_of(rows[4]) + class_of(rows[4]) + viscosity_of(rows[4]) + (speeds(rows[5]) ? 1 : 0)
            + (guard_open(rows[2], rows[3], rows[4]) ? 1 : 0) + held_hi + int(held_lo) + (paces(rows[5]) ? 1 : 0)
            + paced_amount(rows[2], rows[5]) + sink_gain(rows[3], rows[2], rows[5]) + xshare_amount(slope_hi, slope_lo, rows[4], rows[5]);
    uint low_hi;
    uint low_lo;
    umul64_low(low, uint(rows[2]), uint(rows[3]), uint(rows[4]), low_hi, low_lo);
    uint fold_hi;
    uint fold_lo;
    hash_fold(low, uint(rows[2]), uint(rows[3]), uint(rows[4]), fold_hi, fold_lo);
    uint draw = hash32(low, uint(rows[2]), uint(rows[3]), uint(rows[4]), low, uint(rows[5]), fold_hi, fold_lo);
    int face[4];
    int weight[4];
    stencil(rows[2], rows[3], k.width, k.height - 1, k.width + 1, face, weight);
    int grid = (kept(rows[2], rows[3]) ? 1 : 0) + side_type(rows[2], rows[3])
            + (u_kept(rows[2], rows[3]) ? 1 : 0) + (v_kept(rows[2], rows[3]) ? 1 : 0)
            + cell_of_particle(rows[4]) + dominant_of(rows[5]) + (is_majority(rows[4]) ? 1 : 0) + (carried_below(rows[4]) ? 1 : 0)
            + (supported(rows[4]) ? 1 : 0) + (rests_in_medium(rows[4]) ? 1 : 0) + (in_flight(rows[4]) ? 1 : 0) + face[0] + weight[3]
            + flag_word() + (sleeps() ? 1 : 0) + (idle() ? 1 : 0);
    set_particle(rows[4], W_ENERGY, grid);
    int first = first_id(merge_entry(rows[4]));
    int packed = merge_index(rows[2], rows[3], rows[4]) + sign_word(rows[5]) + build_nonce() + list_room() + slot_base(rows[2]) + vel_base()
            + escaped_base(rows[3]) + overflow_base() + row_base() + first_of(rows[4]) + other_id(rows[4], first)
            + second_id(merge_entry(rows[4]), first);
    put_pair(slot_base(RB_SLOT_AMOUNT), rows[4], packed, sign_word(packed));
    int applied = edit_rows_room() + edit_rows_base() + block_count() + (halted() ? 1 : 0) + run_first(rows[2]) + run_count(rows[2])
            + run_particle(rows[3]);
    rows[0] = int(q + r + udiv64_32(0u, low, 5u) + umod64_32(0u, low, 5u) + mul_div_u(low, 3u, 5u)
            + shr64(0u, low, 3u) + mul_shr(low, 3u, 5u) + low_hi + low_lo + draw
            + thermal_mass_fine(low & 1023u, 3u, 5u))
            + div_oriented(rows[2], 3) + mul_div_oriented(rows[2], rows[3], 5) + div_oriented64(rows[4], uint(rows[5]), 3)
            + sum_hi + int(sum_lo) + prod_hi + int(prod_lo) + carry_of(low, sum_lo)
            + ambient_energy_of(rows[2] & 1023, 3, 5, k.t_ambient_q) + grid + applied + settle;
}
