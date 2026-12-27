#[compute]
#version 450

// liq_surface: stage 15 of the substep (liquids design 2026-11-02, 6.1
// stage 15, 7.2 and 7.5; bounds B1 and B3; rulings R9, R10, R17, R19 and
// R21), the transcription of LiqSurface.run (src/liquids/twin/
// stage_surface.gd), bit-equal to it: the free-surface conversion of
// bubbles. Every live KIND_GAS particle whose cell's fill_liquid is under
// LIQ_MIN_Q and that no liquid covers (covered: the cell above is open
// and holds LIQ_MIN_Q of liquid or more, or it is an obstacle and the
// particle's own cell is at least half full; a cell of the top row is
// open to the sky) adds its amount to escaped_amount[cell * sub_cap +
// substance] and its energy to the two words of escaped_energy of the
// same entry, and dies: its amount and its energy are set to 0, the
// amount setting the changed flag (it is a motion word), the energy not.
// The escaped sums accumulate over the tick's substeps; stage 1 leaves
// them.
//
// One invocation per particle slot under `live`; a dead particle (amount
// 0) is skipped, so a converted bubble is converted once (R10).
// Order-free (exact S1, S4, P3): an invocation reads its own particle and
// the fills and the mask, which this dispatch does not write, and writes
// its own particle's amount and energy; the escaped sums take integer
// atomic adds, the energy's two words as a face accumulator's are added
// (the low word by an atomic add, the carry read from the word that add
// found, carry_of), so they are the twin's sums in any order; the changed
// flag takes an atomic OR of 1.
//
// A substep the solver sleeps through runs no stage (design 6.4): every
// invocation returns first when idle() holds (liquid_grid.glslinc), before
// it reads or writes a word of the state.

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 1, std430) restrict buffer Particles { int particles[]; };
layout(set = 0, binding = 2, std430) restrict buffer Changed { int changed[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer FillLiquid { int fill_liquid[]; };
layout(set = 0, binding = 4, std430) restrict readonly buffer FillAll { int fill_all[]; };
layout(set = 0, binding = 5, std430) restrict readonly buffer Obstacle { int obstacle[]; };
layout(set = 0, binding = 6, std430) restrict buffer EscapedAmount { int escaped_amount[]; };
layout(set = 0, binding = 7, std430) restrict buffer EscapedEnergyLo { int escaped_energy_lo[]; };
layout(set = 0, binding = 8, std430) restrict buffer EscapedEnergyHi { int escaped_energy_hi[]; };
layout(set = 0, binding = 9, std430) restrict readonly buffer Driver { int driver[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#define LIQUID_GRID_PARTICLES
#define LIQUID_GRID_DRIVER
#define LIQUID_GRID_STORE
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc d3634fd7758421b3683b16246e70270a

// LiqSurface._covered: whether cell c is covered, the cell above it open
// and holding LIQ_MIN_Q of liquid or more, or an obstacle with c itself at
// least half full; a cell of the top row is open to the sky.
bool covered(int c) {
    if (c < k.width) {
        return false;
    }
    int above = c - k.width;
    if (obstacle[above] == 1) {
        return fill_all[c] >= k.fluid_fill_q;
    }
    return fill_liquid[above] >= k.liq_min_q;
}

// LiqSurface.run for particle i
void surface(int i) {
    int base = i * PARTICLE_WORDS;
    int amount = particles[base + W_AMOUNT];
    if (amount == 0 || particles[base + W_KIND] != KIND_GAS) {
        return;
    }
    int c = cell_of_particle(i);
    if (fill_liquid[c] >= k.liq_min_q || covered(c)) {
        return;
    }
    int at = c * k.sub_cap + particles[base + W_SUBSTANCE];
    int energy = particles[base + W_ENERGY];
    atomicAdd(escaped_amount[at], amount);
    uint was = uint(atomicAdd(escaped_energy_lo[at], energy));
    atomicAdd(escaped_energy_hi[at], carry_of(was, uint(energy)));
    set_particle(i, W_AMOUNT, 0);
    set_particle(i, W_ENERGY, 0);
}

// LiqSurface.run
void main() {
    if (idle()) {
        return;
    }
    int i = int(gl_GlobalInvocationID.x);
    if (i >= sc.live) {
        return;
    }
    surface(i);
}
