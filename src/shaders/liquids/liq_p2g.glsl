#[compute]
#version 450

// liq_p2g: the two particle-to-grid stages of the substep (liquids design
// 2026-11-02, 6.1 stages 2 and 3b, 6.2 and 6.6; bounds B2 and B3; rulings
// R10, R11, R23 and R24; the settling design's amendment 1 of 2026-12-14,
// S19, S21 and S25 with its call C23), each the transcription of its twin
// class and bit-equal to it, selected by the push block's `part`:
//   part 0  LiqP2g.run (src/liquids/twin/stage_p2g.gd), stage 2: every
//           live particle adds vel * weight and weight to the four u faces
//           and the four v faces around it, and its amount, its energy
//           and, for a liquid, its viscosity to its cell; its amount to
//           cell_sub_amount at its cell's entry of its substance, and,
//           unless it is a bubble (KIND_GAS), to cell_amount_liquid and to
//           cell_sub_condensed at that entry (S19: the sums stage 3 ranks
//           in a cell that holds liquid) and, when its velocity is inside
//           QUIET_SPEED_Q in magnitude on both axes, to rest_liquid, the
//           cell's liquid at rest (S21; stage 3c reads it for the pressure
//           of a pressing AIR cell). The bound is tested by four two-sided
//           comparisons, -QUIET_SPEED_Q < v < QUIET_SPEED_Q on each axis,
//           the twin's absi(v) < QUIET_SPEED_Q for every word v (-2^31,
//           whose magnitude is no signed word, fails both forms);
//   part 1  LiqMass.run (src/liquids/twin/stage_mass.gd), stage 3b: every
//           live particle lays toward its cell's mass, by the predicate of
//           LiqBuoyancy (src/liquids/twin/stage_buoyancy.gd:
//           rests_in_medium, is_majority, supported, carried_below), which
//           reads stage 3's dominant and fill_all and the obstacle mask: a
//           gas particle adds amount * rho_used to its cell's two mass
//           words, rho_used the leading substance's density_q where the
//           predicate holds it and its own where nothing does (R24); a
//           liquid or sediment particle adds nothing to them and adds its
//           amount to one entry of its cell's slab bank, cell_slab_amount,
//           at its own substance where the predicate holds it and at the
//           leading substance where nothing does (S25, step 1). Stage 3c
//           (liq_normalise part 1) gathers the bank and adds the thrust of
//           the cell's liquid to the mass words. The leading substance's
//           id is read through dominant_of, the include's clamp to the
//           table's ids, for the density and for the bank's key alike.
// The mass was stage 2's until ruling R24 moved it behind stage 3, which
// is why the two share this file: both are a dispatch over the particles
// whose only shared writes are sums.
//
// One invocation per particle slot under `live`; a dead particle (amount
// 0) adds nothing (R10). Order-free (exact S1, S4, P3): an invocation reads
// its own particle and, in part 1, grid words stage 3 wrote before this
// dispatch began; every write is an integer atomic add, and no plain store
// is made. A one-word sum (a weight, an amount, among them the condensed
// sums, the liquid at rest and an entry of the slab bank) is the sum of
// its terms in any order. A two-word sum
// (a face's vel * weight, a cell's energy, viscosity and mass; B3) takes
// the term's low word by an atomic add and the term's high word plus the
// carry by a second one, the carry read from the value the first add
// returned (carry_of, the shared routines'): 1 when the low word wrapped at
// that add. However the adds
// interleave, the low word passes 2^32 as often as the low terms' total
// holds it, so the carries add up to the same number and the two words
// are the 64-bit sum the twin forms through LiquidMath.add64 in index
// order.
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
layout(set = 0, binding = 1, std430) restrict readonly buffer Particles { int particles[]; };
layout(set = 0, binding = 2, std430) restrict buffer AccULo { int acc_u_lo[]; };
layout(set = 0, binding = 3, std430) restrict buffer AccUHi { int acc_u_hi[]; };
layout(set = 0, binding = 4, std430) restrict buffer AccUW { int acc_u_w[]; };
layout(set = 0, binding = 5, std430) restrict buffer AccVLo { int acc_v_lo[]; };
layout(set = 0, binding = 6, std430) restrict buffer AccVHi { int acc_v_hi[]; };
layout(set = 0, binding = 7, std430) restrict buffer AccVW { int acc_v_w[]; };
layout(set = 0, binding = 8, std430) restrict buffer CellAmountLiquid { int cell_amount_liquid[]; };
layout(set = 0, binding = 9, std430) restrict buffer CellAmountAll { int cell_amount_all[]; };
layout(set = 0, binding = 10, std430) restrict buffer CellEnergyLo { int cell_energy_lo[]; };
layout(set = 0, binding = 11, std430) restrict buffer CellEnergyHi { int cell_energy_hi[]; };
layout(set = 0, binding = 12, std430) restrict buffer CellViscLo { int cell_visc_lo[]; };
layout(set = 0, binding = 13, std430) restrict buffer CellViscHi { int cell_visc_hi[]; };
layout(set = 0, binding = 14, std430) restrict buffer CellViscW { int cell_visc_w[]; };
layout(set = 0, binding = 15, std430) restrict buffer CellSubAmount { int cell_sub_amount[]; };
layout(set = 0, binding = 16, std430) restrict readonly buffer SubstanceViscosity { int substance_viscosity[]; };
layout(set = 0, binding = 17, std430) restrict readonly buffer SubstanceDensity { int substance_density[]; };
layout(set = 0, binding = 18, std430) restrict readonly buffer Dominant { int dominant[]; };
layout(set = 0, binding = 19, std430) restrict readonly buffer FillAll { int fill_all[]; };
layout(set = 0, binding = 20, std430) restrict readonly buffer Obstacle { int obstacle[]; };
layout(set = 0, binding = 21, std430) restrict buffer CellMassLo { int cell_mass_lo[]; };
layout(set = 0, binding = 22, std430) restrict buffer CellMassHi { int cell_mass_hi[]; };
layout(set = 0, binding = 23, std430) restrict readonly buffer Driver { int driver[]; };
layout(set = 0, binding = 24, std430) restrict buffer CellSubCondensed { int cell_sub_condensed[]; };
layout(set = 0, binding = 25, std430) restrict buffer RestLiquid { int rest_liquid[]; };
layout(set = 0, binding = 26, std430) restrict buffer CellSlabAmount { int cell_slab_amount[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#define LIQUID_GRID_PARTICLES
#define LIQUID_GRID_SUPPORT
#define LIQUID_GRID_DRIVER
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc e3e230612a0b823dd402c30c37ef8f86

// LiquidConstants.QUIET_SPEED_Q: the speed from which the settling design's
// S5 calls a pair loud, a quarter of a cell a tick; a condensed particle
// under it in magnitude on both axes is at rest to stage 2 (S21). The
// stage's own line, beside the include's HALF; the unit suite holds it to
// the solver's constant by name and value.
const int QUIET_SPEED_Q = 16384;

// LiqP2g.run for particle i: LiqP2g._scatter on each lattice, LiqP2g._add
// for every face of the stencil that exists, then the cell's sums.
void p2g(int i) {
    int w = k.width;
    int h = k.height;
    int base = i * PARTICLE_WORDS;
    int px = particles[base + W_POS_X];
    int py = particles[base + W_POS_Y];
    int vx = particles[base + W_VEL_X];
    int vy = particles[base + W_VEL_Y];
    int sub = particles[base + W_SUBSTANCE];
    int kind = particles[base + W_KIND];
    int amount = particles[base + W_AMOUNT];
    int energy = particles[base + W_ENERGY];
    if (amount == 0) {
        return;
    }
    int face[4];
    int weight[4];
    stencil(px, py - HALF, w, h - 1, w + 1, face, weight);
    for (int n = 0; n < 4; n++) {
        if (face[n] >= 0) {
            int prod_hi;
            uint prod_lo;
            mul64(vx, weight[n], prod_hi, prod_lo);
            uint was = uint(atomicAdd(acc_u_lo[face[n]], int(prod_lo)));
            atomicAdd(acc_u_hi[face[n]], prod_hi + carry_of(was, prod_lo));
            atomicAdd(acc_u_w[face[n]], weight[n]);
        }
    }
    stencil(px - HALF, py, w - 1, h, w, face, weight);
    for (int n = 0; n < 4; n++) {
        if (face[n] >= 0) {
            int prod_hi;
            uint prod_lo;
            mul64(vy, weight[n], prod_hi, prod_lo);
            uint was = uint(atomicAdd(acc_v_lo[face[n]], int(prod_lo)));
            atomicAdd(acc_v_hi[face[n]], prod_hi + carry_of(was, prod_lo));
            atomicAdd(acc_v_w[face[n]], weight[n]);
        }
    }
    int c = cell_of_particle(i);
    atomicAdd(cell_amount_all[c], amount);
    int at = c * k.sub_cap + sub;
    atomicAdd(cell_sub_amount[at], amount);
    if (kind != KIND_GAS) {
        atomicAdd(cell_amount_liquid[c], amount);
        atomicAdd(cell_sub_condensed[at], amount);
        if (vx > -QUIET_SPEED_Q && vx < QUIET_SPEED_Q && vy > -QUIET_SPEED_Q && vy < QUIET_SPEED_Q) {
            atomicAdd(rest_liquid[c], amount);
        }
    }
    uint energy_was = uint(atomicAdd(cell_energy_lo[c], energy));
    atomicAdd(cell_energy_hi[c], carry_of(energy_was, uint(energy)));
    if (kind == KIND_LIQUID) {
        int visc_hi;
        uint visc_lo;
        mul64(amount, substance_viscosity[sub], visc_hi, visc_lo);
        uint visc_was = uint(atomicAdd(cell_visc_lo[c], int(visc_lo)));
        atomicAdd(cell_visc_hi[c], visc_hi + carry_of(visc_was, visc_lo));
        atomicAdd(cell_visc_w[c], amount);
    }
}

// LiqMass.run for particle i: a gas particle's product into the mass
// words, a liquid or sediment particle's amount into its slab's entry of
// the bank.
void mass_of(int i) {
    int base = i * PARTICLE_WORDS;
    int amount = particles[base + W_AMOUNT];
    if (amount == 0) {
        return;
    }
    int c = cell_of_particle(i);
    int own = particles[base + W_SUBSTANCE];
    bool held = rests_in_medium(i);
    if (particles[base + W_KIND] == KIND_GAS) {
        int mass_hi;
        uint mass_lo;
        mul64(amount, substance_density[held ? dominant_of(c) : own], mass_hi, mass_lo);
        uint was = uint(atomicAdd(cell_mass_lo[c], int(mass_lo)));
        atomicAdd(cell_mass_hi[c], mass_hi + carry_of(was, mass_lo));
        return;
    }
    atomicAdd(cell_slab_amount[c * k.sub_cap + (held ? own : dominant_of(c))], amount);
}

void main() {
    if (idle()) {
        return;
    }
    int i = int(gl_GlobalInvocationID.x);
    if (i >= sc.live) {
        return;
    }
    if (k.part == 0) {
        p2g(i);
    } else {
        mass_of(i);
    }
}
